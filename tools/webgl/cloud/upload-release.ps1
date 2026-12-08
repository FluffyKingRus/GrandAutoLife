# Windows Unity Cloud post-build uploader. No credentials in arguments or logs.
param([switch]$ValidateOnly, [string]$PlayerPath)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$stage = 'initialization'
$temp = $null
try {
    if (-not $PlayerPath) { $PlayerPath = $env:GAL_PLAYER_PATH }
    $stage = 'locate WebGL output'
    if (-not $PlayerPath -or -not (Test-Path -LiteralPath $PlayerPath)) { throw 'Player path missing' }
    $item = Get-Item -LiteralPath $PlayerPath
    $root = if ($item.PSIsContainer) { $item.FullName } else { $item.DirectoryName }
    function Test-Player([string]$p) {
        (Test-Path -LiteralPath (Join-Path $p 'index.html') -PathType Leaf) -and
        (Test-Path -LiteralPath (Join-Path $p 'Build') -PathType Container) -and
        @(Get-ChildItem -LiteralPath (Join-Path $p 'Build') -Filter '*.loader.js' -File).Count -gt 0
    }
    if (-not (Test-Player $root)) {
        $matches = @(Get-ChildItem -LiteralPath $root -Directory -Recurse | Where-Object { Test-Player $_.FullName })
        if ($matches.Count -ne 1) { throw 'Expected exactly one WebGL player' }
        $root = $matches[0].FullName
    }
    $stage = 'validate player'
    $build = Join-Path $root 'Build'
    foreach ($pattern in @('*.loader.js','*.framework.js','*.wasm','*.data')) {
        if (@(Get-ChildItem -LiteralPath $build -Filter $pattern -File).Count -eq 0 -and
            @(Get-ChildItem -LiteralPath $build -Filter ($pattern + '.unityweb') -File).Count -eq 0) { throw 'Incomplete player' }
    }
    if (@(Get-ChildItem -LiteralPath $build -File -Recurse | Where-Object { $_.Extension -in @('.br','.gz') }).Count -gt 0) { throw 'Unsupported server-side compression' }
    if ((Get-Content -LiteralPath (Join-Path $root 'index.html') -Raw) -notmatch 'createUnityInstance') { throw 'Unexpected template' }
    $stage = 'archive'
    $temp = Join-Path ([System.IO.Path]::GetTempPath()) ('gal-webgl-' + [guid]::NewGuid().ToString('N'))
    $staging = Join-Path $temp 'site'
    $null = New-Item -ItemType Directory -Path $staging -Force
    foreach ($name in @('index.html','Build','TemplateData','StreamingAssets')) {
        $source = Join-Path $root $name
        if (Test-Path -LiteralPath $source) {
            if (@(Get-Item -LiteralPath $source | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint }).Count -gt 0) { throw 'Unexpected reparse point' }
            if ((Get-Item -LiteralPath $source).PSIsContainer -and @(Get-ChildItem -LiteralPath $source -Recurse -Force | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint }).Count -gt 0) { throw 'Unexpected reparse point' }
            Copy-Item -LiteralPath $source -Destination (Join-Path $staging $name) -Recurse -Force
        }
    }
    $total = (Get-ChildItem -LiteralPath $staging -File -Recurse -Force | Measure-Object Length -Sum).Sum
    if ($total -gt 900MB) { throw 'Player exceeds Pages import limit' }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = Join-Path $temp 'webgl.zip'
    [IO.Compression.ZipFile]::CreateFromDirectory($staging, $zip, [IO.Compression.CompressionLevel]::Optimal, $false)
    $size = (Get-Item -LiteralPath $zip).Length
    if ($size -le 0 -or $size -gt 900MB) { throw 'Invalid ZIP size' }
    Write-Output "GAL_WEBGL_ZIP_READY bytes=$size"
    if ($ValidateOnly) { return }
    $stage = 'validate credentials and metadata'
    if (-not $env:GAL_GITHUB_PUBLISH_TOKEN) { throw 'Missing token' }
    if ($env:GAL_SOURCE_SHA -notmatch '^[a-f0-9]{40}$') { throw 'Invalid source commit' }
    if ($env:UCB_BUILD_NUMBER -notmatch '^[0-9]+$') { throw 'Invalid cloud build number' }
    $tag = 'unity-build-cloud-' + $env:UCB_BUILD_NUMBER + '-' + $env:GAL_SOURCE_SHA.Substring(0,8) + '-' + [guid]::NewGuid().ToString('N').Substring(0,8)
    $base = 'https://api.github.com/repos/FluffyKingRus/GrandAutoLife/releases'
    $headers = @{ Authorization = 'Bearer ' + $env:GAL_GITHUB_PUBLISH_TOKEN; Accept = 'application/vnd.github+json'; 'X-GitHub-Api-Version' = '2022-11-28'; 'User-Agent' = 'GrandAutoLife-Unity-Publisher' }
    $stage = 'create draft release'
    $payload = @{ tag_name=$tag; target_commitish=$env:GAL_SOURCE_SHA; name=('Unity Cloud build #' + $env:UCB_BUILD_NUMBER); draft=$true; prerelease=$true; body=('Automated WebGL export from commit ' + $env:GAL_SOURCE_SHA) } | ConvertTo-Json -Compress
    $release = Invoke-RestMethod -Uri $base -Method Post -Headers $headers -ContentType 'application/json' -Body $payload -TimeoutSec 60
    if (-not $release.id -or $release.tag_name -ne $tag -or -not $release.draft) { throw 'Unexpected release response' }
    $id = [long]$release.id
    $stage = 'upload ZIP'
    $upload = 'https://uploads.github.com/repos/FluffyKingRus/GrandAutoLife/releases/' + $id + '/assets?name=webgl.zip'
    $asset = Invoke-RestMethod -Uri $upload -Method Post -Headers $headers -ContentType 'application/zip' -InFile $zip -TimeoutSec 600
    if ($asset.name -ne 'webgl.zip' -or $asset.state -ne 'uploaded' -or [long]$asset.size -ne $size) { throw 'Asset upload not confirmed' }
    $stage = 'publish release'
    $published = Invoke-RestMethod -Uri ($base + '/' + $id) -Method Patch -Headers $headers -ContentType 'application/json' -Body '{"draft":false,"prerelease":true}' -TimeoutSec 60
    if ($published.draft -or $published.tag_name -ne $tag) { throw 'Publication not confirmed' }
    Write-Output "GAL_GITHUB_RELEASE_OK tag=$tag"
    Write-Output 'GitHub Actions will deploy the release separately.'
} catch {
    # Never print exception bodies, tokens, request headers, or signed URLs.
    $status = ''
    if ($_.Exception.Response -and $_.Exception.Response.StatusCode) { $status = ' HTTP=' + [int]$_.Exception.Response.StatusCode }
    Write-Output "GAL_PAGES_UPLOAD_FAILED stage=$stage$status"
    exit 1
} finally {
    if ($temp -and (Test-Path -LiteralPath $temp)) { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
}
