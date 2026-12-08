# Blender Headless — GrandAutoLife

Воспроизводимый офлайн-пайплайн моделирования, отдельный от игрового runtime. Blender 4.5.11 LTS скачивается с официального сервера и проверяется по SHA-256 перед запуском. CPU Cycles используется для превью на стандартном Ubuntu runner. Нет MCP, API-ключей или платных генераторов.

[Blender Headless workflow](../../.github/workflows/blender.yml) запускается при изменении этого каталога или самого workflow в main, а также вручную в Actions. После успешного запуска скачай артефакт **blender-road-smoke** (хранение 14 дней). Он содержит исходник BLEND, GLB, PNG, validation.json и roundtrip.json. Публикация игры и изменение assets/ отсутствуют.

Локально, из корня проекта с Blender 4.5.11 в PATH:

```sh
blender --background --factory-startup --python-exit-code 1 --python tools/blender/road_smoke.py -- --output /tmp/gal-blender
python3 tools/blender/validate.py /tmp/gal-blender
blender --background --factory-startup --python-exit-code 1 --python tools/blender/roundtrip.py -- --output /tmp/gal-blender
```

Дорога — технический smoke test, не утверждённая модель. Длина 16 м, ширина полотна 7 м; тротуары и бордюры симметричны. Модель имеет отдельные именованные детали и простые PBR-материалы, не использует внешние текстуры или сжатие, требующее декодера. Blender Z-up, GLB Y-up, метры. Свет и камера только для превью. Бюджет теста: до 5000 треугольников, до 1 MiB GLB.

Для новых моделей используй отдельные сценарии, фиксируй версию, происхождение материалов, размеры, именованные подвижные части, UV/текстуры и бюджет для целевого устройства. Утверждение модели требует визуальной проверки в игре и проверки фактического импорта в Unity, не только Blender round-trip. После согласования интегрируй экспорт отдельным коммитом в UnityProject/Assets/ (с подходящим импортёром; для Unity предпочтителен FBX, GLB требует совместимого импортёра). Не добавляй тестовые рендеры к художественным эталонам GDD.
