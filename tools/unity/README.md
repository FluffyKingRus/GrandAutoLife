# Unity CLI — GrandAutoLife

Официальный Unity CLI устанавливается на временный GitHub Actions runner. На push проверяются CLI и минимальная структура проекта без активации Unity. Опциональный ручной запуск editor-download скачивает закреплённый Editor с Android/WebGL; runner удаляется после задания, постоянной установки на GitHub нет. GitHub workflow не активирует редактор; для реальных сборок подключён Unity Cloud Build Automation. Автосборки отключены, квоту проверяем перед запуском.

Локально:
```sh
curl -fsSL https://unity.com/install.sh | bash
export PATH="$HOME/.local/bin:$PATH"
unity --version
unity install 6000.6.12f1 -m android webgl --cm
unity open ./UnityProject
```

**Лицензия:** перед запуском редактора активируй подходящую лицензию Unity. Для Unity Personal официальный способ — Unity Hub. Для CI используй только поддерживаемый Unity способ лицензирования, соответствующий своему тарифу. Не коммить лицензии, аккаунты, токены или пароли. Unity Cloud подключён; успешная лицензированная сборка пока не подтверждена.

После открытия проекта с лицензией: дождись импорта пакетов, создай URP Pipeline Asset и Renderer (или перенеси настройки из официального URP Blank template), назначь pipeline в Graphics и Quality, создай пустую стартовую сцену и проверь её в Play Mode. Для CLI-управления редактором установи Unity Pipeline:
```sh
cd UnityProject
unity auth login
unity pipeline install
unity pipeline editors
unity command
```
Для CI без UI настрой поддерживаемую лицензию и отдельную сборку; текущий workflow намеренно не пытается обходить активацию.

Документы:
- https://docs.unity.com/en-us/unity-cli/use-unity-cli
- https://docs.unity.com/en-us/unity-cli/unity-pipeline/unity-pipeline-package
- https://unity.com/releases/editor/whats-new/6000.6.12f1

## Облачные сборки

Используем ручной WebGL target GrandAutoLife-Web в Unity Cloud. [Build 001: настройка Pre-Export и чек-лист](BUILD001.md). Не требовать локальной активации ПК для этого варианта.
