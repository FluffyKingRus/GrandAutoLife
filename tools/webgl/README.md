# GrandAutoLife — WebGL на GitHub Pages

Постоянный адрес: https://fluffykingrus.github.io/GrandAutoLife/

Unity Cloud компилирует игру вручную. GitHub Actions получает только готовый WebGL, проверяет ZIP и публикует его. Новая компиляция Unity не запускается. Не коммитить сборки в main. В Unity оставить WebGL compression Disabled или decompression fallback, не использовать потоки, требующие COOP/COEP, без отдельной настройки хостинга.

1. Settings → Pages → Build and deployment → Source: GitHub Actions (однократно).
2. В Unity Build History выбрать успешную WebGL-сборку → Share Link (не URL приватной страницы Build details). Использовать именно Share Link из меню Build History, не Copy link из окна Play. Поддерживаются публичные ссылки cloud.unity.com/public/build-automation/ с shareId в query или пути, старые developer.cloud.unity3d.com/share/ и сам shareId.
3. В GitHub Settings → Secrets and variables → Actions создать/обновить repository secret UNITY_WEBGL_SHARE_LINK. Значение — публичная ссылка на конкретную сборку (или shareId). Не присылать ключи аккаунтов.
4. Actions → Publish Unity WebGL → Run workflow → main, source unity-share. После успешного деплоя открыть постоянную ссылку. Для следующего билда обновить секрет и повторить запуск. Ссылки Unity обычно истекают; уже опубликованные файлы от них не зависят.

Запасной способ: скачать ZIP успешной сборки из Unity → создать GitHub Release с прикреплённым файлом webgl.zip (не автоматически создаваемый GitHub архив исходников), затем запустить workflow с source release-zip и тегом этого релиза. Не загружать приватные логи, APK или лишние файлы.

Публикация запускается вручную или намеренным коммитом в main с маркером [publish-existing-webgl] при изменении webgl pipeline. Обычный push выполняет только офлайн-тесты, без скачивания и деплоя. Проверка структуры: один корневой Unity index.html, Build/loader, framework, data, wasm; безопасное извлечение и ограничение размера. Адаптивный CSS добавляется в стандартный Unity HTML-шаблон. Проверить реальные WebGL/WASM-запросы, работу HUD и паузы, обе ориентации на телефоне. Не считать тест ZIP полноценным браузерным тестом.

Unity Build 001: облачный запуск #2 подтверждён скриншотом Руслана 2026-12-08; URP, тестовая геометрия, FPS видны. Публикация Pages ожидает передачи артефакта.

API share metadata: https://docs.unity.com/en-us/oas-build-automation-client/2.0.0 (GET /v2/shares/{shareid}). GitHub Pages: https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages

2026-12-08: ручной запуск #2 остановился при разборе секрета до обращения к Unity API. Добавлена поддержка альтернативных форматов и отдельное сообщение о пустом секрете. После обновления запускай Run workflow заново из main, не Re-run старого коммита.

2026-12-08: ручной запуск #4 снова остановился на парсере до HTTP. Расширена обработка параметров, экранирование ID в API и добавлена диагностика только фиксированных категорий без раскрытия ссылки. Для проверки уже сохранённого секрета запущена целевая публикация коммитом с маркером; Unity не компилируется повторно.

Диагностика запуска 47981968619: HTTPS и доверенный домен Unity, один параметр shareId, но маршрут отличается от прежнего публичного префикса. Принимаем явный shareId на доверенном домене независимо от пути; URL пользователя не открывается, запрос направляется исключительно на фиксированный Unity API. Без явного shareId прежнее ограничение путей сохранено.

2026-12-08, run 47982069593: share ID parsed, Unity metadata returned a primary artifact, URL validation failed before download. Normalize relative and legacy HTTP URLs from trusted hosts to HTTPS before any network request; preserve query signature, handle JSON 303, reject untrusted hosts and credentials. Mocked download + extraction regression test. Actual artifact retrieval still requires CI verification.

Run 47982568739: offline tests succeeded, actual HTTPS artifact URL used an origin outside the allowlist and a nonstandard port. Do not remove the network checks. Try the alternative download_primary link from Unity metadata if present. If neither candidate passes validation, use the existing release-zip import instead of repeated share retries.

## Основной способ с 2026-12-08: ZIP через GitHub Release

Run 47982765825 подтвердил: обе ссылки из Unity API ведут на origin вне allowlist и нестандартный порт. Прекращаем автоматические повторы share. Проверки безопасности не ослабляем. Скачай ZIP успешного билда Unity, переименуй в webgl.zip, создай GitHub Release с тегом unity-build-001 (следующие — unity-build-002 и т. д.), приложи webgl.zip до публикации релиза. При событии release.published workflow автоматически скачает архив из этого релиза и опубликует Pages. Это публичный релиз: прикладывай только предназначенный для публикации WebGL, не логи/секреты. Ручной Run workflow с release-zip и тегом остаётся резервом. Для Pages Source должен быть GitHub Actions. Обычный push теперь только проверяет тесты; маркер автоповтора share отключён. Unity share можно проверять отдельно вручную, но не основной способ. Не требуется новая компиляция Unity.
