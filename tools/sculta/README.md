# Дешёвые кузова для свалки

В группе Fleet.TIERS[0] остаются четыре позиции. ВАЗ-2101 использует отдельную сцену. Остальные три GLB лежат в GodotProject/world/assets/fleet. Идентификаторы, цены и порядок выбора в игре сохранены.

| Файл | Прототип | База | Треугольники с колёсами |
|---|---|---|---|
| nine.glb | ВАЗ-2109, Samara 1500i | 2,46 м | 67 110 |
| sedan.glb | Toyota Carina T210, 1996–1998 | 2,58 м | 83 320 |
| hatchback.glb | Mazda Familia BG, 1990 | 2,45 м | 83 718 |

## Сборка

Выполняйте из tools/sculta на Linux с Python 3.12, NumPy, Node.js 22 или новее и Godot 4.7.2. Установите NumPy в своё виртуальное окружение. Каждый запуск перезаписывает временные details.sculta и details.glb, поэтому запускайте последовательно.

```sh
npm ci --ignore-scripts
python nine.py
python japan.py sedan
python japan.py hatchback
sh check.sh
```

Скрипты описывают сечения кузова и геометрию колёс в метрах. Sculta 0.4.7 создаёт дополнительные детали по командам Python. mesh.py переводит координаты в glTF с осью Y вверх и передком по −Z. Узлы Body и Doors имеют окрашиваемый материал с префиксом Paint. Левые и правые колёса используют отдельные сетки с началом координат на оси вращения.

check.sh собирает временный проект с настоящим fleet.gd и зависимостью от Копейки. Проверяет импорт, два состояния комплектации, окраску, опорную высоту и центры вращения. Путь к логам выводится при запуске. Для замены игровых файлов после проверки выполните

```sh
cp nine.glb sedan.glb hatchback.glb ../../GodotProject/world/assets/fleet/
```

## Референсы и ограничения

Геометрия создана с нуля с помощью ИИ и процедурного моделирования. Фотографии использованы для визуальной сверки. Файлы чужих сеток и фотографии в GLB не включены.

- [ВАЗ-2109](https://commons.wikimedia.org/wiki/File:1996_Lada_Samara_1500I_5-Door_Hatchback_in_Purple,_Front_Left,_12-01-2022.jpg) и [вид сзади ранней версии](https://commons.wikimedia.org/wiki/File:1991_Lada_Samara_1300_5-door_hatchback_(2015-07-16)_02.jpg)
- Toyota Carina [спереди](https://commons.wikimedia.org/wiki/File:1996-1998_Toyota_Carina.jpg) и [сзади](https://commons.wikimedia.org/wiki/File:1996-1998_Toyota_Carina_rear.jpg)
- Mazda Familia [спереди](https://commons.wikimedia.org/wiki/File:1990_Mazda_Familia_in_red,_front_right,_05-25-2025.jpg) и [сзади](https://commons.wikimedia.org/wiki/File:1990_Mazda_Familia_in_red,_rear_right,_05-25-2025.jpg)

Размеры и внешний вид приближены по фото. Интерьер, днище и эмблемы упрощены. У всех дверей одна группа видимости. Используются материалы без текстур. Перед выпуском проверьте посадку в движении, обзор из кабины, прозрачность стёкол и производительность на целевых устройствах.
