# Где находятся файлы Sea Trader

Инвентаризация ветки на базе коммита `1c64be9`. Это карта **существующих** путей, а не утверждение, что перенос в `data/factions/` уже выполнен. Целевая структура — в `rules/REPOSITORY_STRUCTURE.md`.

## Расы

Идентификаторы каталогов: `aery`, `crystari`, `humans`, `meridians`, `nerids`, `surr`.

| Что найти | Текущий путь |
| --- | --- |
| Портреты командиров по расам | `assets/characters/commanders/<race>/` |
| Изображения зданий портов по расам | `assets/ui/ports/<race>/` |
| Точки локальных исходников 3D-кораблей | `assets/world/ships/factions/<race>/source/` |
| Список фракций | `data/world/faction_catalog.json` |
| Архитектура и гавани фракций | `data/world/faction_architecture.json`, `data/world/faction_harbors.json` |
| Визуальные данные кораблей фракций | `data/world/faction_ship_visuals.json` |
| Командиры и портреты | `data/combat/commander_catalog.json`, `data/combat/commander_portraits.json` |
| Боевые и обычные корабли | `data/ships/naval_ship_catalog.json`, `data/ships/ship_catalog.json` |
| Орудия и боевые правила | `data/combat/naval_rules.json`, `systems/combat/` |
| События мира | `data/world/world_event_catalog.json`, `systems/events/` |
| Кланы и проекты | `data/social/`, `systems/social/` |
| Окно командиров и тест | `systems/ui/garrison_commanders_view.gd`, `tests/unit/test_garrison_commanders.gd` |

Перед заменой проверяйте ссылки и соответствующие тесты. Некоторые данные общие для всех рас и не должны дублироваться.

## Очистка

На указанной ревизии дерево Git содержит 1396 элементов; рекурсивный список получен целиком. В отслеживаемых путях не найдены файлы `.glb`, `.gltf`, `.fbx`, `.obj`, `.dae`, `.blend`, `.apk`, `.aab`, `.log`, `.tmp`, `.bak` и файлы внутри `work/`, `.godot/`, `build/`, `dist/`, `outputs/`, `__pycache__/`. Это проверка по именам, не доказательство отсутствия всех возможных артефактов.

Удалены лишь пустые `.gitkeep` из каталогов, в которых уже есть другие отслеживаемые файлы. `.gitkeep` пустых каталогов, `.gdignore`, одинаковые изображения и `.import` сохранены. Совпадение содержимого не доказывает ненужность ресурса; ссылки могут быть динамическими.

Локальные файлы пользователя и игнорируемые 3D-модели эта проверка не затрагивает. Правило `.gitignore` само по себе не удаляет уже отслеживаемые файлы.
