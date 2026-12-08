# GameDev Agent Skills — интеграция GrandAutoLife

Источник: https://github.com/gamedev-skills/awesome-gamedev-agent-skills

Закреплённая ревизия: [`38c4a0267b7fc7e454a53186992ba30d209f04ac`](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/commit/38c4a0267b7fc7e454a53186992ba30d209f04ac).

Подключено 2026-12-08. Лицензия Apache-2.0: [LICENSE](LICENSE), [NOTICE](NOTICE).

## Что находится в репозитории

- `skills/` — локальные каталоги router, create-game-assets, Unity C# и Unity Build Pipeline; три Three.js навыка сохранены как справочные для архивного прототипа с оригинальными references, assets, scripts и agent metadata, где они предусмотрены upstream.
- `vendor/awesome-gamedev-agent-skills` — Git-субмодуль полного оригинального каталога (79 навыков + router), закреплённый на указанной ревизии. Он не загружается обычным checkout без инициализации субмодулей.
- `../AGENTS.md` — обязательные правила использования для задач GrandAutoLife.

Для ChatGPT через GitHub локальные навыки читаются непосредственно из этого репозитория, остальные — по [каталогу на закреплённом коммите](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/tree/38c4a0267b7fc7e454a53186992ba30d209f04ac/skills). Router содержит таблицу выбора, исходный путь навыка определяется по категории. Загружать только выбранные навыки.

## Локальный Codex / другие совместимые агенты

Основные навыки уже находятся в стандартном проектном каталоге `.agents/skills/` и не требуют установки npm.

Для доступа ко всему каталогу в локальном checkout, из корня проекта:

```sh
git submodule update --init -- .agents/vendor/awesome-gamedev-agent-skills
```

Если нужна нативная регистрация всех 79 навыков, после инициализации можно скопировать оригинальные каталоги в `.agents/skills/` (POSIX shell; не перезаписывает существующие локальные навыки):

```sh
for dir in .agents/vendor/awesome-gamedev-agent-skills/skills/*/*; do
  [ -f "$dir/SKILL.md" ] || continue
  name=${dir##*/}
  [ -e ".agents/skills/$name" ] || cp -R "$dir" ".agents/skills/$name"
done
```

Эта команда опциональна, не выполняется автоматически в CI и не требуется для использования навыков через GitHub. Проверка в Codex CLI: `/skills`.

Сторонние навыки не входят в игровую сборку, не меняют версию Unity и не требуют установки runtime-библиотек. Обновлять субмодуль и локальные копии согласованно, после проверки изменений.
