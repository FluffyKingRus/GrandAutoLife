# GrandAutoLife

Чистая техническая основа; игра и художественные материалы пока не созданы.
- [Сценарий, механики и идеи](GDD.md)
- [Меню автомобиля и профиль — ТЗ, макеты и список иллюстраций](art/reference/menus/README.md)
- [Обязательный процесс разработки](AGENTS.md)
- [GameDev Skills](.agents/README.md) — 79 навыков + router.
- Godot 4.7.2 stable / GDScript / Compatibility, Blender 4.5.11 LTS.

Linux: `bash tools/godot/install.sh` (добавить `--templates` только для экспорта), `bash tools/blender/install.sh`. Версии закреплены; загрузки официальные, проверяются контрольные суммы. Windows/macOS: установить те же версии из официальных источников.

GitHub Actions Toolchain validation проверяет среду и пустую сцену, но не публикует игру и не создаёт игровой билд. Новые экспортные пресеты и публикацию подключать только при необходимости и по согласованию.
