class_name WorldExpansionPack
extends RefCounted

## Пакет расширения мира: 4 зоны влево от Осколья (с новой деревней «Каменный Брод»
## и 3 её интерьерами) + 3 зоны вправо за Разломом Бездны, а также органическое
## заполнение лесных и пустошных биомов деревьями, скалами и ориентирами.

const ZONE_TITLES: Dictionary = {
	"west_meadow": "Западные луга",
	"west_thicket": "Волчья чаща",
	"west_canyon": "Каменное ущелье",
	"stoneford_village": "Каменный Брод",
	"stoneford_inn_interior": "Постоялый двор «У брода»",
	"stoneford_forge_interior": "Мастерская Каменного Брода",
	"stoneford_herb_house": "Травница Каменного Брода",
	"east_ashlands": "Выжженный кряж",
	"east_spire": "Кристальные шпили",
	"east_sanctum": "Край Печати",
}

const ZONE_SUBTITLES: Dictionary = {
	"west_meadow": "Тихий западный тракт • Лес, травы и ягоды",
	"west_thicket": "Густой хвойный бор • Теневые гончие",
	"west_canyon": "Скалистая дорога к броду • Пепельные ползуны",
	"stoneford_village": "Вторая деревня тракта • Отдых, доска заданий и мастерские",
	"stoneford_inn_interior": "Тёплый приют путников: кровать сохраняет игру",
	"stoneford_forge_interior": "Верстак и наковальня Каменного Брода",
	"stoneford_herb_house": "Алхимический стол и сушёные травы",
	"east_ashlands": "Земли за Разломом • Сумеречные сталкеры",
	"east_spire": "Древние шпили • Кристальные големы и богатые жилы",
	"east_sanctum": "Дальний край Печати • Стражи Бездны и золотые жилы",
}

const ZONE_SIZES: Dictionary = {
	"west_meadow": Vector2i(96, 72),
	"west_thicket": Vector2i(96, 72),
	"west_canyon": Vector2i(96, 72),
	"stoneford_village": Vector2i(96, 72),
	"stoneford_inn_interior": Vector2i(18, 14),
	"stoneford_forge_interior": Vector2i(18, 14),
	"stoneford_herb_house": Vector2i(18, 14),
	"east_ashlands": Vector2i(96, 72),
	"east_spire": Vector2i(96, 72),
	"east_sanctum": Vector2i(96, 72),
}

const ZONE_AMBIENCE: Dictionary = {
	"west_meadow": Color(0.96, 1.05, 0.94),
	"west_thicket": Color(0.86, 0.98, 0.88),
	"west_canyon": Color(1.00, 0.93, 0.84),
	"stoneford_village": Color(1.04, 1.00, 0.92),
	"stoneford_inn_interior": Color(1.05, 0.98, 0.88),
	"stoneford_forge_interior": Color(1.04, 0.96, 0.88),
	"stoneford_herb_house": Color(0.98, 1.04, 0.94),
	"east_ashlands": Color(0.96, 0.86, 0.80),
	"east_spire": Color(0.70, 0.80, 0.98),
	"east_sanctum": Color(0.60, 0.50, 0.88),
}

const DANGER_MUSIC_ZONES: Array[String] = [
	"west_thicket",
	"west_canyon",
	"east_ashlands",
	"east_spire",
	"east_sanctum",
]

const INTERIOR_ZONES: Array[String] = [
	"stoneford_inn_interior",
	"stoneford_forge_interior",
	"stoneford_herb_house",
]

## Стили земли для _build_ground в main.gd:
## "meadow" | "ash" | "gloam" | "obsidian" | "interior"
const GROUND_THEMES: Dictionary = {
	"west_meadow": "meadow",
	"west_thicket": "meadow",
	"stoneford_village": "meadow",
	"west_canyon": "ash",
	"east_ashlands": "ash",
	"east_spire": "gloam",
	"east_sanctum": "obsidian",
	"stoneford_inn_interior": "interior",
	"stoneford_forge_interior": "interior",
	"stoneford_herb_house": "interior",
}

## Двусторонние связи порталов (включая стык с village на западе и abyss_rift на востоке).
const PORTAL_LINKS: Dictionary = {
	# Западная ветка от Осколья к новой деревне «Каменный Брод»
	"village:portal_west_meadow": ["west_meadow", Vector2i(93, 35)],
	"west_meadow:portal_village": ["village", Vector2i(2, 36)],
	"west_meadow:portal_west_thicket": ["west_thicket", Vector2i(93, 35)],
	"west_thicket:portal_west_meadow": ["west_meadow", Vector2i(2, 35)],
	"west_thicket:portal_west_canyon": ["west_canyon", Vector2i(93, 35)],
	"west_canyon:portal_west_thicket": ["west_thicket", Vector2i(2, 35)],
	"west_canyon:portal_stoneford": ["stoneford_village", Vector2i(93, 35)],
	"stoneford_village:portal_west_canyon": ["west_canyon", Vector2i(2, 35)],
	# Двери новой деревни «Каменный Брод»
	"stoneford_village:door_stoneford_inn": ["stoneford_inn_interior", Vector2i(8, 11)],
	"stoneford_inn_interior:door_exit": ["stoneford_village", Vector2i(24, 22)],
	"stoneford_village:door_stoneford_forge": ["stoneford_forge_interior", Vector2i(8, 11)],
	"stoneford_forge_interior:door_exit": ["stoneford_village", Vector2i(60, 20)],
	"stoneford_village:door_stoneford_herb": ["stoneford_herb_house", Vector2i(8, 11)],
	"stoneford_herb_house:door_exit": ["stoneford_village", Vector2i(30, 54)],
	# Восточная ветка за Разломом Бездны
	"abyss_rift:portal_east_ashlands": ["east_ashlands", Vector2i(2, 35)],
	"east_ashlands:portal_abyss_rift": ["abyss_rift", Vector2i(93, 35)],
	"east_ashlands:portal_east_spire": ["east_spire", Vector2i(2, 35)],
	"east_spire:portal_east_ashlands": ["east_ashlands", Vector2i(93, 35)],
	"east_spire:portal_east_sanctum": ["east_sanctum", Vector2i(2, 35)],
	"east_sanctum:portal_east_spire": ["east_spire", Vector2i(93, 35)],
}

const PORTAL_LABELS: Dictionary = {
	"portal_west_meadow": "← Западные луга",
	"portal_west_thicket": "← Волчья чаща",
	"portal_west_canyon": "← Каменное ущелье",
	"portal_stoneford": "← Деревня Каменный Брод",
	"door_stoneford_inn": "Вход: Постоялый двор «У брода»",
	"door_stoneford_forge": "Вход: Мастерская Брода",
	"door_stoneford_herb": "Вход: Травница Брода",
	"portal_east_ashlands": "Выжженный кряж →",
	"portal_east_spire": "Кристальные шпили →",
	"portal_east_sanctum": "Край Печати →",
	"portal_abyss_rift": "← Разлом Бездны",
}

## Дополнительные дороги для существующих зон (соединяют Осколье с западом и Разлом с востоком).
const EXTRA_ROAD_RECTS: Dictionary = {
	"village": [
		{"tile": "dirt", "x1": 0, "y1": 35, "x2": 16, "y2": 37},
	],
	"abyss_rift": [
		{"tile": "obsidian_road", "x1": 81, "y1": 34, "x2": 95, "y2": 36},
	],
}

## Дополнительные порталы и ориентиры в существующих зонах.
const EXTRA_ZONE_OBJECTS: Dictionary = {
	"village": [
		{"type": "portal_west_meadow", "x": 0, "y": 36},
		{"type": "sign", "x": 3, "y": 34},
		{"type": "lantern", "x": 3, "y": 38},
	],
	"abyss_rift": [
		{"type": "portal_east_ashlands", "x": 95, "y": 35},
		{"type": "lantern", "x": 91, "y": 33},
		{"type": "abyss_obelisk", "x": 85, "y": 32},
		{"type": "abyss_obelisk", "x": 85, "y": 38},
	],
}

## Дороги всех 10 новых зон.
const ROAD_RECTS: Dictionary = {
	"west_meadow": [
		{"tile": "dirt", "x1": 0, "y1": 34, "x2": 30, "y2": 36},
		{"tile": "dirt", "x1": 28, "y1": 26, "x2": 30, "y2": 36},
		{"tile": "dirt", "x1": 28, "y1": 26, "x2": 64, "y2": 28},
		{"tile": "dirt", "x1": 62, "y1": 26, "x2": 64, "y2": 36},
		{"tile": "dirt", "x1": 62, "y1": 34, "x2": 95, "y2": 36},
		{"tile": "dirt", "x1": 45, "y1": 29, "x2": 47, "y2": 52},
	],
	"west_thicket": [
		{"tile": "dirt", "x1": 0, "y1": 34, "x2": 32, "y2": 36},
		{"tile": "dirt", "x1": 30, "y1": 34, "x2": 32, "y2": 46},
		{"tile": "dirt", "x1": 30, "y1": 44, "x2": 66, "y2": 46},
		{"tile": "dirt", "x1": 64, "y1": 34, "x2": 66, "y2": 46},
		{"tile": "dirt", "x1": 64, "y1": 34, "x2": 95, "y2": 36},
	],
	"west_canyon": [
		{"tile": "ash_road", "x1": 0, "y1": 34, "x2": 40, "y2": 36},
		{"tile": "ash_road", "x1": 41, "y1": 30, "x2": 55, "y2": 40},
		{"tile": "ash_road", "x1": 56, "y1": 34, "x2": 95, "y2": 36},
		{"tile": "ash_road", "x1": 47, "y1": 16, "x2": 49, "y2": 29},
		{"tile": "ash_road", "x1": 47, "y1": 41, "x2": 49, "y2": 54},
	],
	"stoneford_village": [
		# Центральная брусчатая площадь
		{"tile": "cobble", "x1": 40, "y1": 30, "x2": 56, "y2": 42},
		# Главный тракт с востока и западный сквер
		{"tile": "dirt", "x1": 57, "y1": 34, "x2": 95, "y2": 36},
		{"tile": "dirt", "x1": 20, "y1": 34, "x2": 39, "y2": 36},
		# К постоялому двору (дверь 24,20)
		{"tile": "dirt", "x1": 23, "y1": 21, "x2": 25, "y2": 33},
		# К мастерской Брода (дверь 60,18)
		{"tile": "cobble", "x1": 56, "y1": 19, "x2": 65, "y2": 23},
		{"tile": "dirt", "x1": 59, "y1": 24, "x2": 61, "y2": 33},
		# К травнице Брода (дверь 30,52)
		{"tile": "dirt", "x1": 29, "y1": 37, "x2": 31, "y2": 55},
		{"tile": "dirt", "x1": 32, "y1": 53, "x2": 48, "y2": 55},
		# Южная улица к жилым домам
		{"tile": "dirt", "x1": 47, "y1": 43, "x2": 49, "y2": 55},
		{"tile": "dirt", "x1": 50, "y1": 53, "x2": 68, "y2": 55},
		# К восточному двору
		{"tile": "dirt", "x1": 75, "y1": 23, "x2": 77, "y2": 33},
	],
	"east_ashlands": [
		{"tile": "ash_road", "x1": 0, "y1": 34, "x2": 34, "y2": 36},
		{"tile": "ash_road", "x1": 32, "y1": 24, "x2": 34, "y2": 36},
		{"tile": "ash_road", "x1": 32, "y1": 24, "x2": 64, "y2": 26},
		{"tile": "ash_road", "x1": 62, "y1": 24, "x2": 64, "y2": 36},
		{"tile": "ash_road", "x1": 62, "y1": 34, "x2": 95, "y2": 36},
	],
	"east_spire": [
		{"tile": "dark_dirt", "x1": 0, "y1": 34, "x2": 40, "y2": 36},
		{"tile": "obsidian_road", "x1": 41, "y1": 29, "x2": 55, "y2": 41},
		{"tile": "dark_dirt", "x1": 56, "y1": 34, "x2": 95, "y2": 36},
		{"tile": "dark_dirt", "x1": 47, "y1": 15, "x2": 49, "y2": 28},
		{"tile": "dark_dirt", "x1": 47, "y1": 42, "x2": 49, "y2": 55},
	],
	"east_sanctum": [
		{"tile": "obsidian_road", "x1": 0, "y1": 34, "x2": 54, "y2": 36},
		{"tile": "obsidian_road", "x1": 55, "y1": 24, "x2": 82, "y2": 46},
		{"tile": "obsidian_road", "x1": 27, "y1": 18, "x2": 29, "y2": 52},
	],
}

## Узлы добычи новых зон (кластеры <= 2 тайлов от центра, >= 20 между видами, >= 8 до порталов).
const DEPOSITS: Dictionary = {
	"west_meadow": [
		{"type": "herb_node", "x": 22, "y": 55}, {"type": "herb_node", "x": 24, "y": 54},
		{"type": "herb_node", "x": 26, "y": 56}, {"type": "herb_node", "x": 23, "y": 57},
		{"type": "herb_node", "x": 25, "y": 58}, {"type": "herb_node", "x": 22, "y": 58},
		{"type": "berry_node", "x": 74, "y": 15}, {"type": "berry_node", "x": 76, "y": 14},
		{"type": "berry_node", "x": 78, "y": 16}, {"type": "berry_node", "x": 75, "y": 17},
		{"type": "berry_node", "x": 77, "y": 18}, {"type": "berry_node", "x": 74, "y": 18},
	],
	"west_thicket": [
		{"type": "herb_node", "x": 18, "y": 57}, {"type": "herb_node", "x": 20, "y": 56},
		{"type": "herb_node", "x": 22, "y": 58}, {"type": "herb_node", "x": 19, "y": 59},
		{"type": "herb_node", "x": 21, "y": 60}, {"type": "herb_node", "x": 18, "y": 60},
		{"type": "berry_node", "x": 76, "y": 15}, {"type": "berry_node", "x": 78, "y": 14},
		{"type": "berry_node", "x": 80, "y": 16}, {"type": "berry_node", "x": 77, "y": 17},
		{"type": "berry_node", "x": 79, "y": 18}, {"type": "berry_node", "x": 76, "y": 18},
	],
	"west_canyon": [
		{"type": "stone_node", "x": 22, "y": 57}, {"type": "stone_node", "x": 24, "y": 56},
		{"type": "stone_node", "x": 26, "y": 58}, {"type": "stone_node", "x": 23, "y": 59},
		{"type": "stone_node", "x": 25, "y": 60}, {"type": "stone_node", "x": 22, "y": 60},
		{"type": "ore_rock", "x": 72, "y": 15}, {"type": "ore_rock", "x": 74, "y": 14},
		{"type": "ore_rock", "x": 76, "y": 16}, {"type": "ore_rock", "x": 74, "y": 17},
	],
	"east_ashlands": [
		{"type": "ore_rock", "x": 20, "y": 15}, {"type": "ore_rock", "x": 22, "y": 14},
		{"type": "ore_rock", "x": 23, "y": 17},
		{"type": "crystal_node", "x": 74, "y": 55}, {"type": "crystal_node", "x": 76, "y": 54},
		{"type": "crystal_node", "x": 77, "y": 57},
	],
	"east_spire": [
		{"type": "crystal_node", "x": 20, "y": 55}, {"type": "crystal_node", "x": 22, "y": 54},
		{"type": "crystal_node", "x": 24, "y": 56}, {"type": "crystal_node", "x": 21, "y": 57},
		{"type": "gold_ore_node", "x": 74, "y": 55}, {"type": "gold_ore_node", "x": 76, "y": 54},
		{"type": "gold_ore_node", "x": 77, "y": 57},
	],
	"east_sanctum": [
		{"type": "gold_ore_node", "x": 46, "y": 13}, {"type": "gold_ore_node", "x": 48, "y": 12},
		{"type": "gold_ore_node", "x": 50, "y": 14},
		{"type": "crystal_node", "x": 46, "y": 57}, {"type": "crystal_node", "x": 48, "y": 56},
		{"type": "crystal_node", "x": 50, "y": 58}, {"type": "crystal_node", "x": 48, "y": 59},
	],
}

## Базовые ключевые объекты новых зон (порталы, здания, спавны, ориентиры и мебель).
const BASE_OBJECTS: Dictionary = {
	"west_meadow": [
		{"type": "portal_west_thicket", "x": 0, "y": 35},
		{"type": "portal_village", "x": 95, "y": 35},
		{"type": "sign", "x": 91, "y": 33},
		{"type": "sign", "x": 4, "y": 33},
		{"type": "lantern", "x": 91, "y": 37},
		{"type": "lantern", "x": 61, "y": 29},
		{"type": "lantern", "x": 31, "y": 29},
		{"type": "lantern", "x": 4, "y": 37},
		{"type": "well", "x": 43, "y": 24},
		{"type": "barrel", "x": 49, "y": 24},
		{"type": "crate", "x": 50, "y": 24},
		{"type": "fence_h", "x": 41, "y": 23},
		{"type": "fence_h", "x": 42, "y": 23},
		{"type": "fence_h", "x": 43, "y": 23},
	],
	"west_thicket": [
		{"type": "portal_west_canyon", "x": 0, "y": 35},
		{"type": "portal_west_meadow", "x": 95, "y": 35},
		{"type": "sign", "x": 91, "y": 33},
		{"type": "sign", "x": 4, "y": 33},
		{"type": "lantern", "x": 91, "y": 37},
		{"type": "lantern", "x": 48, "y": 43},
		{"type": "lantern", "x": 4, "y": 37},
		# Стаи shadow_hound (8 особей, >= 15 от порталов)
		{"type": "spawn_shadow_hound", "x": 22, "y": 17},
		{"type": "spawn_shadow_hound", "x": 25, "y": 19},
		{"type": "spawn_shadow_hound", "x": 24, "y": 21},
		{"type": "spawn_shadow_hound", "x": 47, "y": 20},
		{"type": "spawn_shadow_hound", "x": 50, "y": 22},
		{"type": "spawn_shadow_hound", "x": 48, "y": 24},
		{"type": "spawn_shadow_hound", "x": 74, "y": 54},
		{"type": "spawn_shadow_hound", "x": 77, "y": 56},
	],
	"west_canyon": [
		{"type": "portal_stoneford", "x": 0, "y": 35},
		{"type": "portal_west_thicket", "x": 95, "y": 35},
		{"type": "sign", "x": 91, "y": 33},
		{"type": "sign", "x": 4, "y": 33},
		{"type": "lantern", "x": 42, "y": 31},
		{"type": "lantern", "x": 54, "y": 39},
		{"type": "ruin_pillar", "x": 42, "y": 39},
		{"type": "ruin_pillar", "x": 54, "y": 31},
		# Стаи ash_crawler (9 особей)
		{"type": "spawn_ash_crawler", "x": 24, "y": 15},
		{"type": "spawn_ash_crawler", "x": 27, "y": 17},
		{"type": "spawn_ash_crawler", "x": 25, "y": 19},
		{"type": "spawn_ash_crawler", "x": 46, "y": 56},
		{"type": "spawn_ash_crawler", "x": 49, "y": 58},
		{"type": "spawn_ash_crawler", "x": 51, "y": 56},
		{"type": "spawn_ash_crawler", "x": 72, "y": 52},
		{"type": "spawn_ash_crawler", "x": 75, "y": 54},
		{"type": "spawn_ash_crawler", "x": 74, "y": 57},
	],
	"stoneford_village": [
		{"type": "portal_west_canyon", "x": 95, "y": 35},
		{"type": "sign", "x": 91, "y": 33},
		{"type": "sign", "x": 58, "y": 33},
		# Центральная площадь «Каменного Брода»
		{"type": "fountain", "x": 48, "y": 36},
		{"type": "quest_board", "x": 42, "y": 31},
		{"type": "well", "x": 54, "y": 41},
		{"type": "stall", "x": 45, "y": 31},
		{"type": "stall", "x": 52, "y": 31},
		{"type": "lantern", "x": 40, "y": 30},
		{"type": "lantern", "x": 56, "y": 30},
		{"type": "lantern", "x": 40, "y": 42},
		{"type": "lantern", "x": 56, "y": 42},
		{"type": "lantern", "x": 91, "y": 37},
		# 3 главных здания с рабочими входами
		{"type": "villager_house_2", "x": 22, "y": 16},
		{"type": "door_stoneford_inn", "x": 24, "y": 20},
		{"type": "lantern", "x": 22, "y": 21},
		{"type": "lantern", "x": 26, "y": 21},
		{"type": "villager_house_5", "x": 58, "y": 14},
		{"type": "door_stoneford_forge", "x": 60, "y": 18},
		{"type": "forge", "x": 64, "y": 19},
		{"type": "anvil", "x": 64, "y": 22},
		{"type": "villager_house_4", "x": 28, "y": 48},
		{"type": "door_stoneford_herb", "x": 30, "y": 52},
		{"type": "cauldron", "x": 34, "y": 52},
		# 3 жилых дома деревни для уюта
		{"type": "villager_house", "x": 64, "y": 48},
		{"type": "villager_house_3", "x": 14, "y": 30},
		{"type": "villager_house_2", "x": 74, "y": 18},
		# Дворовый декор
		{"type": "barrel", "x": 27, "y": 21},
		{"type": "crate", "x": 28, "y": 21},
		{"type": "barrel", "x": 57, "y": 19},
		{"type": "crate", "x": 63, "y": 53},
		{"type": "barrel", "x": 69, "y": 53},
		{"type": "fence_h", "x": 34, "y": 28},
		{"type": "fence_h", "x": 35, "y": 28},
		{"type": "fence_h", "x": 36, "y": 28},
		{"type": "fence_h", "x": 37, "y": 28},
	],
	# --- 3 интерьера новой деревни (18x14, спавн 8,11, выход 8,13) ---
	"stoneford_inn_interior": [
		{"type": "door_exit", "x": 8, "y": 13},
		{"type": "bed", "x": 2, "y": 3},
		{"type": "lamp", "x": 4, "y": 2},
		{"type": "lamp", "x": 14, "y": 2},
		{"type": "counter", "x": 12, "y": 3},
		{"type": "bookshelf", "x": 7, "y": 2},
		{"type": "table", "x": 5, "y": 7},
		{"type": "chair", "x": 3, "y": 7},
		{"type": "chair", "x": 7, "y": 7},
		{"type": "table", "x": 13, "y": 7},
		{"type": "chair", "x": 11, "y": 7},
		{"type": "chair", "x": 15, "y": 7},
		{"type": "barrel", "x": 1, "y": 10},
		{"type": "crate", "x": 16, "y": 10},
		{"type": "potted_plant", "x": 1, "y": 2},
		{"type": "potted_plant", "x": 16, "y": 2},
	],
	"stoneford_forge_interior": [
		{"type": "door_exit", "x": 8, "y": 13},
		{"type": "forge", "x": 14, "y": 3},
		{"type": "anvil", "x": 15, "y": 6},
		{"type": "home_workbench", "x": 3, "y": 3},
		{"type": "armor_shelf", "x": 10, "y": 2},
		{"type": "wall_swords", "x": 7, "y": 1},
		{"type": "table", "x": 8, "y": 7},
		{"type": "chair", "x": 6, "y": 7},
		{"type": "chair", "x": 10, "y": 7},
		{"type": "lamp", "x": 5, "y": 2},
		{"type": "barrel", "x": 1, "y": 10},
		{"type": "crate", "x": 2, "y": 11},
		{"type": "crate", "x": 16, "y": 11},
	],
	"stoneford_herb_house": [
		{"type": "door_exit", "x": 8, "y": 13},
		{"type": "home_alchemy", "x": 13, "y": 4},
		{"type": "cauldron", "x": 14, "y": 7},
		{"type": "bookshelf", "x": 3, "y": 2},
		{"type": "shelf", "x": 8, "y": 2},
		{"type": "lamp", "x": 5, "y": 2},
		{"type": "table", "x": 7, "y": 7},
		{"type": "chair", "x": 5, "y": 7},
		{"type": "chair", "x": 9, "y": 7},
		{"type": "potted_plant", "x": 1, "y": 3},
		{"type": "potted_plant", "x": 16, "y": 3},
		{"type": "potted_plant", "x": 1, "y": 10},
		{"type": "potted_plant", "x": 16, "y": 10},
		{"type": "barrel", "x": 2, "y": 11},
	],
	# --- 3 новые восточные зоны за Разломом Бездны ---
	"east_ashlands": [
		{"type": "portal_abyss_rift", "x": 0, "y": 35},
		{"type": "portal_east_spire", "x": 95, "y": 35},
		{"type": "sign", "x": 4, "y": 33},
		{"type": "sign", "x": 91, "y": 33},
		{"type": "lantern", "x": 4, "y": 37},
		{"type": "lantern", "x": 48, "y": 23},
		{"type": "lantern", "x": 91, "y": 37},
		{"type": "ruin_pillar", "x": 35, "y": 22},
		{"type": "ruin_pillar", "x": 61, "y": 22},
		{"type": "abyss_obelisk", "x": 48, "y": 28},
		# Стаи gloam_stalker (9 особей)
		{"type": "spawn_gloam_stalker", "x": 24, "y": 53},
		{"type": "spawn_gloam_stalker", "x": 27, "y": 55},
		{"type": "spawn_gloam_stalker", "x": 25, "y": 57},
		{"type": "spawn_gloam_stalker", "x": 46, "y": 45},
		{"type": "spawn_gloam_stalker", "x": 49, "y": 47},
		{"type": "spawn_gloam_stalker", "x": 51, "y": 45},
		{"type": "spawn_gloam_stalker", "x": 74, "y": 17},
		{"type": "spawn_gloam_stalker", "x": 77, "y": 19},
		{"type": "spawn_gloam_stalker", "x": 75, "y": 21},
	],
	"east_spire": [
		{"type": "portal_east_ashlands", "x": 0, "y": 35},
		{"type": "portal_east_sanctum", "x": 95, "y": 35},
		{"type": "sign", "x": 4, "y": 33},
		{"type": "sign", "x": 91, "y": 33},
		{"type": "abyss_obelisk", "x": 42, "y": 30},
		{"type": "abyss_obelisk", "x": 54, "y": 30},
		{"type": "abyss_obelisk", "x": 42, "y": 40},
		{"type": "abyss_obelisk", "x": 54, "y": 40},
		# Стаи crystal_golem (8 особей)
		{"type": "spawn_crystal_golem", "x": 23, "y": 17},
		{"type": "spawn_crystal_golem", "x": 26, "y": 19},
		{"type": "spawn_crystal_golem", "x": 46, "y": 55},
		{"type": "spawn_crystal_golem", "x": 49, "y": 57},
		{"type": "spawn_crystal_golem", "x": 51, "y": 55},
		{"type": "spawn_crystal_golem", "x": 74, "y": 17},
		{"type": "spawn_crystal_golem", "x": 77, "y": 19},
		{"type": "spawn_crystal_golem", "x": 75, "y": 21},
	],
	"east_sanctum": [
		{"type": "portal_east_spire", "x": 0, "y": 35},
		{"type": "sign", "x": 4, "y": 33},
		{"type": "lantern", "x": 4, "y": 37},
		{"type": "abyss_obelisk", "x": 56, "y": 25},
		{"type": "abyss_obelisk", "x": 80, "y": 25},
		{"type": "abyss_obelisk", "x": 56, "y": 45},
		{"type": "abyss_obelisk", "x": 80, "y": 45},
		{"type": "ruin_pillar", "x": 62, "y": 31},
		{"type": "ruin_pillar", "x": 74, "y": 31},
		{"type": "ruin_pillar", "x": 62, "y": 39},
		{"type": "ruin_pillar", "x": 74, "y": 39},
		# Стражи abyss_reaver (6 особей)
		{"type": "spawn_abyss_reaver", "x": 26, "y": 17},
		{"type": "spawn_abyss_reaver", "x": 30, "y": 19},
		{"type": "spawn_abyss_reaver", "x": 26, "y": 53},
		{"type": "spawn_abyss_reaver", "x": 30, "y": 55},
		{"type": "spawn_abyss_reaver", "x": 66, "y": 35},
		{"type": "spawn_abyss_reaver", "x": 72, "y": 35},
	],
}

# --- Быстрые хелперы проверки ---

static func has_zone(zone_id: String) -> bool:
	return ZONE_SIZES.has(zone_id)


static func is_interior(zone_id: String) -> bool:
	return INTERIOR_ZONES.has(zone_id)


static func get_road_rects(zone_id: String) -> Array:
	if ROAD_RECTS.has(zone_id):
		return ROAD_RECTS[zone_id]
	return []


static func get_extra_road_rects(zone_id: String) -> Array:
	return EXTRA_ROAD_RECTS.get(zone_id, [])


static func get_deposits(zone_id: String) -> Array:
	return DEPOSITS.get(zone_id, [])


## Возвращает полный список объектов для любой из 10 новых зон (включая живой лес,
## опушки, скалы и ориентиры) в том же формате, что и MapLayout.get_zone_objects().
static func get_zone_objects(zone_id: String) -> Array:
	var out: Array = []
	var base: Array = BASE_OBJECTS.get(zone_id, [])
	for o_var: Variant in base:
		var o: Dictionary = o_var
		var t: String = String(o["type"])
		out.append({"zone": zone_id, "type": t, "object": t, "x": int(o["x"]), "y": int(o["y"])})

	if is_interior(zone_id) or not ZONE_SIZES.has(zone_id):
		return out

	var extra_decor: Array = build_organic_decor(
		zone_id,
		ZONE_SIZES[zone_id],
		out,
		get_road_rects(zone_id),
		get_deposits(zone_id)
	)
	out.append_array(extra_decor)
	return out


## Дополнительные объекты для существующих зон (западный выход village, восточный
## выход abyss_rift + плотные живые деревья в пустых лесах вроде hound_forest).
static func get_extra_objects_for_existing(
	zone_id: String,
	existing_objects: Array,
	road_rects: Array,
	deposits: Array
) -> Array:
	var out: Array = []
	for o_var: Variant in EXTRA_ZONE_OBJECTS.get(zone_id, []):
		var o: Dictionary = o_var
		var t: String = String(o["type"])
		out.append({"zone": zone_id, "type": t, "object": t, "x": int(o["x"]), "y": int(o["y"])})

	# Делаем существующие леса и пустоши живыми и плотными (без перекрытия дорог/узлов/спавнов).
	if zone_id in ["forest", "forest_2", "forest_3", "hound_forest", "north_forest_1", "north_forest_2", "ash_wastes", "gloam_grove"]:
		var combined: Array = existing_objects.duplicate()
		combined.append_array(out)
		var lush: Array = build_organic_decor(zone_id, Vector2i(96, 72), combined, road_rects, deposits)
		out.append_array(lush)
	return out


## Детерминированный генератор рощ, опушек, скал и руин.
## Гарантированно обходит дороги (+1 тайл), дома (+3 тайла), порталы (+5),
## узлы добычи и точки спавна (+4), чтобы нигде не было блокировок.
static func build_organic_decor(
	zone_id: String,
	size: Vector2i,
	existing_objects: Array,
	road_rects: Array,
	deposits: Array
) -> Array:
	var blocked: Dictionary = {}

	# 1) Защищаем дороги с обочиной в 1 тайл
	for r_var: Variant in road_rects:
		var r: Dictionary = r_var
		for x: int in range(int(r["x1"]) - 1, int(r["x2"]) + 2):
			for y: int in range(int(r["y1"]) - 1, int(r["y2"]) + 2):
				blocked[Vector2i(x, y)] = true

	# 2) Защищаем все существующие объекты, здания, порталы и спавны
	for o_var: Variant in existing_objects:
		var o: Dictionary = o_var
		var ox: int = int(o["x"])
		var oy: int = int(o["y"])
		var t: String = String(o.get("object", o.get("type", "")))
		var pad: int = 2
		if t.begins_with("portal_") or t.begins_with("door_"):
			pad = 5
		elif t.begins_with("spawn_"):
			pad = 4
		elif t.ends_with("_house") or t.contains("villager_house") or t == "guild_house":
			var bw: int = 8 if t == "guild_house" else 5
			var bh: int = 6 if t == "guild_house" else 5
			for dx: int in range(-2, bw + 2):
				for dy: int in range(-2, bh + 3):
					blocked[Vector2i(ox + dx, oy + dy)] = true
			continue
		for dx: int in range(-pad, pad + 1):
			for dy: int in range(-pad, pad + 1):
				blocked[Vector2i(ox + dx, oy + dy)] = true

	# 3) Защищаем все узлы добычи DEPOSITS
	for d_var: Variant in deposits:
		var d: Dictionary = d_var
		var dx0: int = int(d["x"])
		var dy0: int = int(d["y"])
		for dx: int in range(-3, 4):
			for dy: int in range(-3, 4):
				blocked[Vector2i(dx0 + dx, dy0 + dy)] = true

	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash("decor_v2|" + zone_id))

	var palette: Array[String] = ["tree_leafy_whole", "tree_pine_whole"]
	var target_count: int = 115
	var rock_chance: float = 0.08
	match zone_id:
		"stoneford_village":
			palette = ["tree_leafy_whole", "tree_pine_whole"]
			target_count = 65
			rock_chance = 0.05
		"west_thicket", "north_forest_1", "north_forest_2":
			palette = ["tree_pine_whole", "tree_pine_whole", "tree_leafy_whole"]
			target_count = 135
			rock_chance = 0.10
		"west_canyon", "ash_wastes", "east_ashlands":
			palette = ["tree_dead_whole", "rock", "rock"]
			target_count = 75
			rock_chance = 0.45
		"gloam_grove", "east_spire":
			palette = ["tree_gloam_whole", "tree_gloam_whole", "tree_dead_whole"]
			target_count = 110
			rock_chance = 0.16
		"east_sanctum":
			palette = ["tree_dead_whole", "rock", "ruin_pillar"]
			target_count = 65
			rock_chance = 0.35

	var result: Array = []
	var attempts: int = target_count * 7
	for _i: int in range(attempts):
		if result.size() >= target_count:
			break
		var cx: int = rng.randi_range(2, size.x - 3)
		var cy: int = rng.randi_range(2, size.y - 3)
		var cell := Vector2i(cx, cy)
		if blocked.has(cell):
			continue
		# По краям карты лес гуще, ближе к центру — просторнее для манёвра
		var edge_dist: int = mini(mini(cx, size.x - 1 - cx), mini(cy, size.y - 1 - cy))
		if edge_dist > 14 and rng.randf() < 0.48:
			continue

		var obj_type: String = "rock" if rng.randf() < rock_chance else palette[rng.randi() % palette.size()]
		result.append({"zone": zone_id, "type": obj_type, "object": obj_type, "x": cx, "y": cy})
		# Держим шаг 2 тайла между деревьями, чтобы герой спокойно проходил между стволами
		for ox: int in range(-2, 3):
			for oy: int in range(-2, 3):
				blocked[Vector2i(cx + ox, cy + oy)] = true

	return result