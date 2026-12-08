param([switch]$ValidateOnly, [string]$PlayerPath)
$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot '../../../UnityProject/tools/webgl/cloud/upload-release.ps1') -ValidateOnly:$ValidateOnly -PlayerPath $PlayerPath
if (-not $?) { exit 1 }
