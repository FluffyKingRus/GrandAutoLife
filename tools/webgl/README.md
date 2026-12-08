# GrandAutoLife: автоматическая публикация WebGL

Адрес: https://fluffykingrus.github.io/GrandAutoLife/

Unity Cloud компилирует вручную (auto-build off). После компиляции официальный Post-Build Script получает UNITY_PLAYER_PATH, проверяет и архивирует только WebGL-игру, создаёт черновик GitHub Release, загружает webgl.zip, затем публикует prerelease. Событие release.published запускает существующий Publish Unity WebGL, который проверяет ZIP и размещает сайт в Pages. ПК и ручная загрузка файлов не нужны.

## Одноразовая настройка
1. GitHub Settings → Pages → Source: GitHub Actions.
2. Создать fine-grained PAT, доступ только к GrandAutoLife, Contents read and write, Metadata read (автоматически). Ограниченный срок. Существующий read-only токен Unity для клонирования оставить без изменения. Не отправлять токен в чат и не коммитить.
3. Unity Build Automation → GrandAutoLife-Web → Advanced settings → Environment variables: GAL_GITHUB_PUBLISH_TOKEN, значение PAT, включить secret/masked при наличии.
4. Script hooks → Post-Build Script: tools/webgl/cloud/post-build.sh (путь поддерживается как относительно корня репозитория, так и относительно UnityProject). Pre-Export Method оставить GrandAutoLife.Editor.CloudBuild.PreExport. Save. Windows builder.
5. Следующая плановая сборка: Build из актуального main. Не Replay старого коммита. Облачный билд #2 ранее был успешен, но экспорт ZIP недоступен в UI (No Install). Не запускай новую платную компиляцию только ради проверки без согласования.

## Проверка
- В Unity log GAL_WEBGL_ZIP_READY и GAL_GITHUB_RELEASE_OK; в GitHub появляется публичный prerelease unity-build-cloud-... с webgl.zip.
- Actions Publish Unity WebGL: test, prepare, deploy должны быть успешными, не skipped. Открыть Pages и проверить HUD/движение/портретную ориентацию. Unity Play и Pages — разные этапы.
- Скрипт проверяет обязательные файлы и запрещает raw .br/.gz, токен не выводится. Публикация релиза только после подтверждения размера загруженного архива. Ошибка пишет этап и HTTP-код; черновик может остаться, не удаляется автоматически. Отсутствие токена пропускает загрузку с GAL_PAGES_UPLOAD_SKIPPED.
- Offline Windows CI проверяет упаковку и отказ при неполном наборе файлов, не тестирует сеть, PAT или Unity runtime.
- Публичные релизы содержат игровую сборку; не прикладывать логи/секреты. Ограничение архива и распаковки 900 MiB. При необходимости импортировать готовый ZIP вручную через release-zip.
- Share API временно оставлен как ручной диагностический вариант, не основной pipeline. Запуски 47982568739 и 47982765825 отклонили нестандартный origin артефактов. No Install на WebGL #2. Не ослаблять проверку URL.

Документация: https://docs.unity.com/en-us/build-automation/advanced-build-configuration/run-custom-scripts-during-the-build-process
https://docs.github.com/en/rest/releases/releases
https://docs.github.com/en/rest/releases/assets

2026-12-08, Unity build #4: checkout correct 20d497e, invalid dependency com.unity.modules.inputlegacy (removed; UnityEngine.Input is built in), Post-Build Script not found under tools/webgl/cloud/post-build.sh. Canonical scripts now live in UnityProject/tools/webgl/cloud; repository root hook forwards to them. Same configured path works for either resolution root. Explicit failed build skips upload, BUILD_REVISION used when provided. GAL_POSTBUILD_ENTERED confirms invocation. Rebuild latest main; actual Editor and release remain unverified.

Cloud #5: post-build hook was found and executed; it failed on CRLF line endings. Root .gitattributes now enforces LF for *.sh, and Windows CI checks checkout bytes and runs both entrypoints. Same configured hook path. The current build failed at C# compile, so there was no player to upload.
