# Месторождения ресурсов (Gemini, блок 7, получен 2026-12-05)

> Проверка Muse (механическая, против map_layout_biomes_gemini.gd): 99 узлов, нарушений наложений нет, дистанции до порталов ≥13 везде, между кластерами ≥14,14. Единственное нарушение: crystal_node (58,23) в mine_depths не имел ортогонального доступа с пола — сдвинут на (58,22) правкой ниже.

Все ресурсные узлы из MapLayout сведены в компактные месторождения по принципу «один вид ресурса = один кластер из 5–6 узлов в зоне» с шагом 1–2 пустых тайла между соседними узлами, дистанцией между разными месторождениями не менее 12,8 тайла (при минимуме 10) и удалением от всех порталов минимум на 13 тайлов. Ни одна координата не попадает на прямоугольники ROAD_RECTS, порталы, точки спавна или существующие объекты; в mine и mine_depths жилы вынесены на 1 тайл за кромку пола mine_floor / deep_mine_floor, чтобы они буквально сидели в скальной стене и оставались доступны с пола без перекрытия проходов.

## 1. village (Деревня)
Мирный стартовый хаб без монстров и точек добычи — в самой деревне ресурсных месторождений нет.
"village": [],

## 2. forest (Лес)
Делянка wood_node (9..13, 7..10), поляна herb_node (33..39, 19..23), заросль berry_node (20..26, 39..43). Мин. расстояние между месторождениями 17,4; до портала 15,8.
"forest": [
	{"type": "wood_node",  "x": 9,  "y": 7},
	{"type": "wood_node",  "x": 11, "y": 7},
	{"type": "wood_node",  "x": 13, "y": 7},
	{"type": "wood_node",  "x": 9,  "y": 10},
	{"type": "wood_node",  "x": 11, "y": 9},
	{"type": "wood_node",  "x": 13, "y": 10},
	{"type": "herb_node",  "x": 33, "y": 19},
	{"type": "herb_node",  "x": 36, "y": 19},
	{"type": "herb_node",  "x": 39, "y": 19},
	{"type": "herb_node",  "x": 34, "y": 21},
	{"type": "herb_node",  "x": 37, "y": 21},
	{"type": "herb_node",  "x": 35, "y": 23},
	{"type": "berry_node", "x": 20, "y": 39},
	{"type": "berry_node", "x": 23, "y": 39},
	{"type": "berry_node", "x": 26, "y": 39},
	{"type": "berry_node", "x": 21, "y": 41},
	{"type": "berry_node", "x": 24, "y": 41},
	{"type": "berry_node", "x": 22, "y": 43},
],

## 3. ash_wastes (Пепельные пустоши)
Каменоломня stone_node (9..13, 5..8), жила ore_rock (33..39, 17..20), травы herb_node (32..38, 39..42). Мин. между участками 19; до портала 17,5.
"ash_wastes": [
	{"type": "stone_node", "x": 9,  "y": 5},
	{"type": "stone_node", "x": 11, "y": 5},
	{"type": "stone_node", "x": 13, "y": 5},
	{"type": "stone_node", "x": 9,  "y": 7},
	{"type": "stone_node", "x": 11, "y": 7},
	{"type": "stone_node", "x": 13, "y": 8},
	{"type": "ore_rock",   "x": 33, "y": 17},
	{"type": "ore_rock",   "x": 35, "y": 18},
	{"type": "ore_rock",   "x": 37, "y": 17},
	{"type": "ore_rock",   "x": 39, "y": 18},
	{"type": "ore_rock",   "x": 37, "y": 20},
	{"type": "herb_node",  "x": 32, "y": 39},
	{"type": "herb_node",  "x": 35, "y": 39},
	{"type": "herb_node",  "x": 38, "y": 39},
	{"type": "herb_node",  "x": 33, "y": 41},
	{"type": "herb_node",  "x": 36, "y": 42},
],

## 4. gloam_grove (Сумеречная роща)
wood_node СЗ роща (8..13, 8..13), herb_node поляна (34..38, 16..20), berry_node ЮЗ (11..15, 36..41), crystal_node у алтаря ЮВ (48..52, 28..32). Мин. между 12,8; до портала 13.
"gloam_grove": [
	{"type": "wood_node",    "x": 8,  "y": 9},
	{"type": "wood_node",    "x": 11, "y": 8},
	{"type": "wood_node",    "x": 13, "y": 10},
	{"type": "wood_node",    "x": 9,  "y": 12},
	{"type": "wood_node",    "x": 12, "y": 13},
	{"type": "herb_node",    "x": 34, "y": 16},
	{"type": "herb_node",    "x": 37, "y": 16},
	{"type": "herb_node",    "x": 35, "y": 18},
	{"type": "herb_node",    "x": 38, "y": 18},
	{"type": "herb_node",    "x": 36, "y": 20},
	{"type": "berry_node",   "x": 11, "y": 36},
	{"type": "berry_node",   "x": 14, "y": 36},
	{"type": "berry_node",   "x": 12, "y": 38},
	{"type": "berry_node",   "x": 15, "y": 38},
	{"type": "berry_node",   "x": 13, "y": 41},
	{"type": "crystal_node", "x": 48, "y": 28},
	{"type": "crystal_node", "x": 51, "y": 28},
	{"type": "crystal_node", "x": 48, "y": 30},
	{"type": "crystal_node", "x": 52, "y": 30},
	{"type": "crystal_node", "x": 50, "y": 32},
],

## 5. mine (Шахта)
stone_node ЮВ карман (48..56, 33..37), ore_rock ЮЗ карман (7..13, 32..37), crystal_node СЗ зал (6..13, 10..16). Мин. между 16; до порталов 19,7.
"mine": [
	{"type": "stone_node",   "x": 48, "y": 37},
	{"type": "stone_node",   "x": 50, "y": 37},
	{"type": "stone_node",   "x": 52, "y": 37},
	{"type": "stone_node",   "x": 54, "y": 37},
	{"type": "stone_node",   "x": 56, "y": 35},
	{"type": "stone_node",   "x": 56, "y": 33},
	{"type": "ore_rock",     "x": 7,  "y": 32},
	{"type": "ore_rock",     "x": 7,  "y": 34},
	{"type": "ore_rock",     "x": 7,  "y": 36},
	{"type": "ore_rock",     "x": 9,  "y": 37},
	{"type": "ore_rock",     "x": 11, "y": 37},
	{"type": "ore_rock",     "x": 13, "y": 37},
	{"type": "crystal_node", "x": 6,  "y": 16},
	{"type": "crystal_node", "x": 6,  "y": 14},
	{"type": "crystal_node", "x": 6,  "y": 12},
	{"type": "crystal_node", "x": 8,  "y": 10},
	{"type": "crystal_node", "x": 10, "y": 10},
	{"type": "crystal_node", "x": 13, "y": 10},
],

## 6. mine_depths (Глубины шахты)
ore_rock западный зал (5..7, 15..23), crystal_node восточный зал (56..58, 15..23), gold_ore_node северный чертог (25..38, 5). Мин. между 20,6; до портала 33,9.
"mine_depths": [
	{"type": "ore_rock",      "x": 5,  "y": 15},
	{"type": "ore_rock",      "x": 5,  "y": 17},
	{"type": "ore_rock",      "x": 5,  "y": 19},
	{"type": "ore_rock",      "x": 5,  "y": 21},
	{"type": "ore_rock",      "x": 7,  "y": 23},
	{"type": "crystal_node",  "x": 58, "y": 15},
	{"type": "crystal_node",  "x": 58, "y": 17},
	{"type": "crystal_node",  "x": 58, "y": 19},
	{"type": "crystal_node",  "x": 58, "y": 21},
	{"type": "crystal_node",  "x": 58, "y": 22},
	{"type": "gold_ore_node", "x": 25, "y": 5},
	{"type": "gold_ore_node", "x": 27, "y": 5},
	{"type": "gold_ore_node", "x": 30, "y": 5},
	{"type": "gold_ore_node", "x": 33, "y": 5},
	{"type": "gold_ore_node", "x": 36, "y": 5},
	{"type": "gold_ore_node", "x": 38, "y": 5},
],

## 7. abyss_rift (Разлом Бездны)
crystal_node северный гребень (27..34, 6..8), gold_ore_node восточный уступ за ареной (59..61, 20..26). Между 27,7; до портала (0, 23) мин. 30,9.
"abyss_rift": [
	{"type": "crystal_node",  "x": 28, "y": 6},
	{"type": "crystal_node",  "x": 31, "y": 6},
	{"type": "crystal_node",  "x": 34, "y": 6},
	{"type": "crystal_node",  "x": 27, "y": 8},
	{"type": "crystal_node",  "x": 30, "y": 8},
	{"type": "crystal_node",  "x": 33, "y": 8},
	{"type": "gold_ore_node", "x": 59, "y": 20},
	{"type": "gold_ore_node", "x": 59, "y": 23},
	{"type": "gold_ore_node", "x": 59, "y": 26},
	{"type": "gold_ore_node", "x": 61, "y": 21},
	{"type": "gold_ore_node", "x": 61, "y": 25},
],
