# Кузова для свалки

В группе Fleet.TIERS[0] остаются четыре позиции. ВАЗ-2101 использует отдельную сцену. Остальные три GLB лежат в GodotProject/world/assets/fleet. Идентификаторы, цены и порядок выбора в игре сохранены.

| Файл | Прототип | База | Треугольники с колёсами |
|---|---|---|---|
| nine.glb | ВАЗ-2109, Samara 1500i | 2,46 м | 67 110 |
| sedan.glb | Toyota Carina T210, 1996–1998 | 2,58 м | 83 320 |
| hatchback.glb | Mazda Familia BG, 1990 | 2,45 м | 83 718 |

## Стандарт

В Fleet.TIERS[1] стоят Приора, Нива, Mazda 6 и Land Cruiser 80. Индексы и ключи в Fleet.IDS сохранены для совместимости с гаражом и счётчиками. Старые ВАЗ-2114 и кроссовер в сохранениях теперь отображаются как Mazda 6 и Land Cruiser 80 соответственно. Баланс и параметры движения не менялись.

| Файл в игре | Параметр middle.py | Прототип | База | Треугольники с колёсами |
|---|---|---|---|---|
| priora.glb | priora | Лада Приора, ВАЗ-2170 | 2,492 м | 85 282 |
| niva.glb | niva | Лада Нива, ВАЗ-2121 | 2,20 м | 67 610 |
| fourteen.glb | mazda6 | Mazda 6 GG | 2,675 м | 80 336 |
| crossover.glb | lc80 | Toyota Land Cruiser 80 | 2,85 м | 77 748 |

## Сборка

Выполняйте из tools/sculta на Linux с Python 3.12, NumPy, Node.js 22 или новее и Godot 4.7.2. Установите NumPy в своё виртуальное окружение. Каждый запуск перезаписывает временные details.sculta и details.glb, поэтому запускайте последовательно.

```sh
npm ci --ignore-scripts
python nine.py
python japan.py sedan
python japan.py hatchback
python middle.py priora
python middle.py niva
python middle.py mazda6
python middle.py lc80
```

Скрипты описывают сечения кузова и геометрию колёс в метрах. Sculta 0.4.7 создаёт дополнительные детали по командам Python. mesh.py переводит координаты в glTF с осью Y вверх и передком по −Z. Узлы Body и Doors имеют окрашиваемый материал с префиксом Paint. Левые и правые колёса используют отдельные сетки с началом координат на оси вращения.

check.sh собирает временный проект с настоящим fleet.gd и зависимостью от Копейки. Проверяет импорт, два состояния комплектации, окраску, опорную высоту и центры вращения. Путь к логам выводится при запуске. Для проверки текущих файлов в игре достаточно выполнить sh check.sh. Чтобы проверить пересобранные файлы, сначала скопируйте их из tools/sculta в папку автопарка.

```sh
cp nine.glb sedan.glb hatchback.glb ../../GodotProject/world/assets/fleet/
cp priora.glb niva.glb fourteen.glb crossover.glb ../../GodotProject/world/assets/fleet/
sh check.sh
```

## Референсы и ограничения

Геометрия создана с нуля с помощью ИИ и процедурного моделирования. Фотографии использованы для визуальной сверки. Файлы чужих сеток и фотографии в GLB не включены.

- [ВАЗ-2109](https://commons.wikimedia.org/wiki/File:1996_Lada_Samara_1500I_5-Door_Hatchback_in_Purple,_Front_Left,_12-01-2022.jpg) и [вид сзади ранней версии](https://commons.wikimedia.org/wiki/File:1991_Lada_Samara_1300_5-door_hatchback_(2015-07-16)_02.jpg)
- Toyota Carina [спереди](https://commons.wikimedia.org/wiki/File:1996-1998_Toyota_Carina.jpg) и [сзади](https://commons.wikimedia.org/wiki/File:1996-1998_Toyota_Carina_rear.jpg)
- Mazda Familia [спереди](https://commons.wikimedia.org/wiki/File:1990_Mazda_Familia_in_red,_front_right,_05-25-2025.jpg) и [сзади](https://commons.wikimedia.org/wiki/File:1990_Mazda_Familia_in_red,_rear_right,_05-25-2025.jpg)

- Лада Приора [спереди](https://commons.wikimedia.org/wiki/File:Lada_Priora_2018.jpg) и [сзади](https://commons.wikimedia.org/wiki/File:2017_Lada_Priora_217020_rear.jpg)
- Лада Нива [передняя часть ВАЗ-2121](https://commons.wikimedia.org/wiki/File:1987_Lada_Niva_1600.jpg) и [задняя часть версии 1.7i](https://commons.wikimedia.org/wiki/File:1997_Lada_Niva_1.7i.jpg)
- Mazda 6 GG [спереди](https://commons.wikimedia.org/wiki/File:2006_Mazda6_TS_2.0_Front.jpg) и [сзади](https://commons.wikimedia.org/wiki/File:2006_Mazda6_TS_2.0_Rear.jpg)
- Land Cruiser 80 [спереди](https://commons.wikimedia.org/wiki/File:1995-1998_Toyota_Land_Cruiser_%28FZJ80R%29_GXL_wagon_%282011-11-17%29_01.jpg) и [сзади](https://commons.wikimedia.org/wiki/File:Toyota_Land_Cruiser_VX_80_series_1990-1997_backleft-2008-04-11_U..jpg)

Размеры и внешний вид приближены по фото. Интерьер, днище и эмблемы упрощены. У всех дверей одна группа видимости. Используются материалы без текстур. Перед выпуском проверьте посадку в движении, обзор из кабины, прозрачность стёкол и производительность на целевых устройствах.
