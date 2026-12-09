class_name MapLayoutOld
extends RefCounted

## СТАРАЯ (этап 2) механическая схема расстановки. Заменена биомной картой
## map_layout_biomes_gemini.gd (class_name MapLayout) в интеграционном проходе;
## файл оставлен для истории, в игре больше не используется.
## Механическая схема расстановки объектов, дорог и спавнов для всех зон и интерьеров.
## Координаты указаны в тайлах (32x32), (0, 0) — левый верхний угол.

const ZONE_SIZES: Dictionary = {
	"village": Vector2i(40, 30),
	"guild_hall": Vector2i(16, 12),
	"hero_house_interior": Vector2i(10, 8),
	"forest": Vector2i(44, 32),
	"mine": Vector2i(40, 30),
	"darklands": Vector2i(44, 32),
}

## Прямоугольники дорожек (x1, y1, x2, y2 включительно) для заливки тайлов земли/брусчатки.
const ROAD_RECTS: Dictionary = {
	"village": [
		{"tile": "cobble", "x1": 17, "y1": 12, "x2": 22, "y2": 17}, # Центральная площадь
		{"tile": "dirt", "x1": 19, "y1": 0,  "x2": 20, "y2": 11},   # Северная дорога (Шахта)
		{"tile": "dirt", "x1": 23, "y1": 14, "x2": 39, "y2": 15},   # Восточная дорога (Лес)
		{"tile": "dirt", "x1": 9,  "y1": 14, "x2": 16, "y2": 15},   # Западная дорога
		{"tile": "dirt", "x1": 9,  "y1": 11, "x2": 10, "y2": 13},   # Подход к Гильдии
		{"tile": "dirt", "x1": 24, "y1": 12, "x2": 25, "y2": 13},   # Подход к прилавку Марты
		{"tile": "dirt", "x1": 31, "y1": 10, "x2": 32, "y2": 13},   # Подход к дому Олега/Бориса
		{"tile": "dirt", "x1": 19, "y1": 18, "x2": 20, "y2": 26},   # Южная вертикаль
		{"tile": "dirt", "x1": 8,  "y1": 25, "x2": 29, "y2": 26},   # Южная горизонталь (дом героя и Тома/Анны)
	],
	"forest": [
		{"tile": "dirt", "x1": 0,  "y1": 15, "x2": 15, "y2": 16},   # Западный вход
		{"tile": "dirt", "x1": 14, "y1": 11, "x2": 16, "y2": 16},   # Изгиб на север
		{"tile": "dirt", "x1": 16, "y1": 11, "x2": 27, "y2": 12},   # Обход центральной поляны
		{"tile": "dirt", "x1": 26, "y1": 11, "x2": 28, "y2": 16},   # Возврат на восток
		{"tile": "dirt", "x1": 28, "y1": 15, "x2": 43, "y2": 16},   # Тракт к Тёмным землям
		{"tile": "dirt", "x1": 20, "y1": 12, "x2": 21, "y2": 23},   # Тропа к ягодной поляне
	],
	"mine": [
		{"tile": "dirt", "x1": 19, "y1": 5,  "x2": 20, "y2": 29},   # Главная штольня
		{"tile": "dirt", "x1": 6,  "y1": 14, "x2": 33, "y2": 15},   # Западная и восточная галереи
		{"tile": "dirt", "x1": 9,  "y1": 5,  "x2": 30, "y2": 6},    # Северная глубокая галерея
	],
	"darklands": [
		{"tile": "dirt", "x1": 0,  "y1": 15, "x2": 14, "y2": 16},   # Вход из Леса
		{"tile": "dirt", "x1": 14, "y1": 9,  "x2": 15, "y2": 22},   # Развилка
		{"tile": "dirt", "x1": 15, "y1": 9,  "x2": 32, "y2": 10},   # Северная тропа
		{"tile": "dirt", "x1": 15, "y1": 21, "x2": 32, "y2": 22},   # Южная тропа
		{"tile": "dirt", "x1": 31, "y1": 10, "x2": 32, "y2": 21},   # Схождение троп
		{"tile": "dirt", "x1": 33, "y1": 15, "x2": 38, "y2": 16},   # Подход к восточной арене
	],
}

## Базовые списки объектов по зонам (заборы участков Деревни добавляются в get_zone_objects).
const OBJECTS: Dictionary = {
	"village": [
		# Порталы и двери
		{"zone": "village", "object": "portal_mine", "x": 19, "y": 0},
		{"zone": "village", "object": "portal_forest", "x": 39, "y": 14},
		{"zone": "village", "object": "door_guild", "x": 9, "y": 9},
		{"zone": "village", "object": "door_hero_house", "x": 8, "y": 22},
		# Здания
		{"zone": "village", "object": "guild_house", "x": 6, "y": 4},
		{"zone": "village", "object": "hero_house", "x": 6, "y": 18},
		{"zone": "village", "object": "villager_house", "x": 26, "y": 18},
		{"zone": "village", "object": "villager_house", "x": 29, "y": 4},
		# Площадь, вода и рынок
		{"zone": "village", "object": "fountain", "x": 19, "y": 14},
		{"zone": "village", "object": "well", "x": 15, "y": 22},
		{"zone": "village", "object": "stall", "x": 24, "y": 11},
		{"zone": "village", "object": "stall", "x": 25, "y": 11},
		# Точки спавна и посты NPC
		{"zone": "village", "object": "spawn_hero", "x": 8, "y": 23},
		{"zone": "village", "object": "npc_post_marta", "x": 24, "y": 10},
		{"zone": "village", "object": "npc_post_tom", "x": 35, "y": 12},
		{"zone": "village", "object": "npc_post_anna", "x": 29, "y": 23},
		{"zone": "village", "object": "npc_post_oleg", "x": 22, "y": 6},
		{"zone": "village", "object": "npc_post_boris", "x": 15, "y": 13},
		# Фонари
		{"zone": "village", "object": "lantern", "x": 8, "y": 10},
		{"zone": "village", "object": "lantern", "x": 11, "y": 10},
		{"zone": "village", "object": "lantern", "x": 7, "y": 23},
		{"zone": "village", "object": "lantern", "x": 10, "y": 23},
		{"zone": "village", "object": "lantern", "x": 27, "y": 23},
		{"zone": "village", "object": "lantern", "x": 30, "y": 23},
		{"zone": "village", "object": "lantern", "x": 30, "y": 9},
		{"zone": "village", "object": "lantern", "x": 33, "y": 9},
		{"zone": "village", "object": "lantern", "x": 23, "y": 12},
		{"zone": "village", "object": "lantern", "x": 26, "y": 12},
		{"zone": "village", "object": "lantern", "x": 17, "y": 12},
		{"zone": "village", "object": "lantern", "x": 22, "y": 12},
		# Указатели
		{"zone": "village", "object": "sign", "x": 18, "y": 2},
		{"zone": "village", "object": "sign", "x": 37, "y": 13},
		{"zone": "village", "object": "sign", "x": 16, "y": 16},
		# Бочки и ящики
		{"zone": "village", "object": "barrel", "x": 5, "y": 9},
		{"zone": "village", "object": "crate", "x": 14, "y": 9},
		{"zone": "village", "object": "barrel", "x": 5, "y": 22},
		{"zone": "village", "object": "crate", "x": 12, "y": 22},
		{"zone": "village", "object": "crate", "x": 25, "y": 22},
		{"zone": "village", "object": "barrel", "x": 32, "y": 22},
		{"zone": "village", "object": "barrel", "x": 35, "y": 7},
		{"zone": "village", "object": "crate", "x": 35, "y": 8},
		{"zone": "village", "object": "crate", "x": 23, "y": 10},
		{"zone": "village", "object": "barrel", "x": 26, "y": 10},
		{"zone": "village", "object": "crate", "x": 26, "y": 11},
		{"zone": "village", "object": "barrel", "x": 16, "y": 22},
		{"zone": "village", "object": "crate", "x": 23, "y": 5},
		{"zone": "village", "object": "barrel", "x": 23, "y": 6},
		{"zone": "village", "object": "barrel", "x": 35, "y": 11},
		{"zone": "village", "object": "crate", "x": 36, "y": 11},
		{"zone": "village", "object": "crate", "x": 37, "y": 11},
		# Деревья по краям деревни
		{"zone": "village", "object": "tree_leafy", "x": 1, "y": 2},
		{"zone": "village", "object": "tree_leafy", "x": 2, "y": 6},
		{"zone": "village", "object": "tree_leafy", "x": 1, "y": 11},
		{"zone": "village", "object": "tree_leafy", "x": 2, "y": 16},
		{"zone": "village", "object": "tree_leafy", "x": 1, "y": 21},
		{"zone": "village", "object": "tree_leafy", "x": 2, "y": 26},
		{"zone": "village", "object": "tree_pine", "x": 16, "y": 1},
		{"zone": "village", "object": "tree_pine", "x": 23, "y": 1},
		{"zone": "village", "object": "tree_pine", "x": 25, "y": 2},
		{"zone": "village", "object": "tree_pine", "x": 38, "y": 3},
		{"zone": "village", "object": "tree_pine", "x": 38, "y": 8},
		{"zone": "village", "object": "tree_leafy", "x": 6, "y": 28},
		{"zone": "village", "object": "tree_leafy", "x": 14, "y": 28},
		{"zone": "village", "object": "tree_leafy", "x": 23, "y": 28},
		{"zone": "village", "object": "tree_leafy", "x": 35, "y": 27},
		{"zone": "village", "object": "tree_leafy", "x": 37, "y": 23},
		{"zone": "village", "object": "tree_leafy", "x": 38, "y": 19},
	],

	"guild_hall": [
		{"zone": "guild_hall", "object": "door_exit", "x": 7, "y": 11},
		{"zone": "guild_hall", "object": "spawn_hero_guild", "x": 7, "y": 9},
		{"zone": "guild_hall", "object": "quest_board", "x": 3, "y": 1},
		{"zone": "guild_hall", "object": "npc_post_edward", "x": 9, "y": 2},
		{"zone": "guild_hall", "object": "chair", "x": 10, "y": 2},
		{"zone": "guild_hall", "object": "table", "x": 9, "y": 3},
		{"zone": "guild_hall", "object": "table", "x": 10, "y": 3},
		{"zone": "guild_hall", "object": "table", "x": 3, "y": 6},
		{"zone": "guild_hall", "object": "table", "x": 3, "y": 7},
		{"zone": "guild_hall", "object": "chair", "x": 2, "y": 6},
		{"zone": "guild_hall", "object": "chair", "x": 4, "y": 6},
		{"zone": "guild_hall", "object": "chair", "x": 2, "y": 7},
		{"zone": "guild_hall", "object": "chair", "x": 4, "y": 7},
		{"zone": "guild_hall", "object": "table", "x": 12, "y": 6},
		{"zone": "guild_hall", "object": "table", "x": 12, "y": 7},
		{"zone": "guild_hall", "object": "chair", "x": 11, "y": 6},
		{"zone": "guild_hall", "object": "chair", "x": 13, "y": 6},
		{"zone": "guild_hall", "object": "chair", "x": 11, "y": 7},
		{"zone": "guild_hall", "object": "chair", "x": 13, "y": 7},
		{"zone": "guild_hall", "object": "lantern", "x": 2, "y": 2},
		{"zone": "guild_hall", "object": "lantern", "x": 6, "y": 2},
		{"zone": "guild_hall", "object": "lantern", "x": 11, "y": 2},
		{"zone": "guild_hall", "object": "lantern", "x": 5, "y": 10},
		{"zone": "guild_hall", "object": "lantern", "x": 10, "y": 10},
		{"zone": "guild_hall", "object": "barrel", "x": 1, "y": 2},
		{"zone": "guild_hall", "object": "crate", "x": 1, "y": 3},
		{"zone": "guild_hall", "object": "crate", "x": 14, "y": 2},
		{"zone": "guild_hall", "object": "barrel", "x": 14, "y": 3},
		{"zone": "guild_hall", "object": "barrel", "x": 1, "y": 10},
		{"zone": "guild_hall", "object": "crate", "x": 14, "y": 10},
	],

	"hero_house_interior": [
		{"zone": "hero_house_interior", "object": "door_exit", "x": 4, "y": 7},
		{"zone": "hero_house_interior", "object": "spawn_hero_home", "x": 4, "y": 5},
		{"zone": "hero_house_interior", "object": "bed", "x": 1, "y": 2},
		{"zone": "hero_house_interior", "object": "lantern", "x": 3, "y": 2},
		{"zone": "hero_house_interior", "object": "table", "x": 7, "y": 3},
		{"zone": "hero_house_interior", "object": "chair", "x": 6, "y": 3},
		{"zone": "hero_house_interior", "object": "chair", "x": 8, "y": 3},
		{"zone": "hero_house_interior", "object": "crate", "x": 8, "y": 2},
		{"zone": "hero_house_interior", "object": "barrel", "x": 1, "y": 5},
		{"zone": "hero_house_interior", "object": "crate", "x": 1, "y": 6},
		{"zone": "hero_house_interior", "object": "lantern", "x": 7, "y": 6},
	],

	"forest": [
		# Порталы и ориентиры
		{"zone": "forest", "object": "portal_village", "x": 0, "y": 15},
		{"zone": "forest", "object": "portal_darklands", "x": 43, "y": 15},
		{"zone": "forest", "object": "sign", "x": 2, "y": 14},
		{"zone": "forest", "object": "lantern", "x": 3, "y": 17},
		{"zone": "forest", "object": "sign", "x": 40, "y": 14},
		{"zone": "forest", "object": "lantern", "x": 40, "y": 17},
		{"zone": "forest", "object": "barrel", "x": 12, "y": 13},
		{"zone": "forest", "object": "crate", "x": 13, "y": 13},
		# Роща 1 (СЗ, хвойная, 9)
		{"zone": "forest", "object": "tree_pine", "x": 3, "y": 3},
		{"zone": "forest", "object": "tree_pine", "x": 5, "y": 2},
		{"zone": "forest", "object": "tree_pine", "x": 7, "y": 4},
		{"zone": "forest", "object": "tree_pine", "x": 4, "y": 6},
		{"zone": "forest", "object": "tree_pine", "x": 6, "y": 7},
		{"zone": "forest", "object": "tree_pine", "x": 9, "y": 3},
		{"zone": "forest", "object": "tree_pine", "x": 10, "y": 6},
		{"zone": "forest", "object": "tree_pine", "x": 3, "y": 9},
		{"zone": "forest", "object": "tree_pine", "x": 8, "y": 9},
		# Роща 2 (Север, лиственная, 8)
		{"zone": "forest", "object": "tree_leafy", "x": 15, "y": 2},
		{"zone": "forest", "object": "tree_leafy", "x": 18, "y": 3},
		{"zone": "forest", "object": "tree_leafy", "x": 21, "y": 2},
		{"zone": "forest", "object": "tree_leafy", "x": 24, "y": 3},
		{"zone": "forest", "object": "tree_leafy", "x": 16, "y": 6},
		{"zone": "forest", "object": "tree_leafy", "x": 19, "y": 5},
		{"zone": "forest", "object": "tree_leafy", "x": 23, "y": 6},
		{"zone": "forest", "object": "tree_leafy", "x": 26, "y": 4},
		# Роща 3 (СВ, хвойная, 10)
		{"zone": "forest", "object": "tree_pine", "x": 31, "y": 3},
		{"zone": "forest", "object": "tree_pine", "x": 34, "y": 2},
		{"zone": "forest", "object": "tree_pine", "x": 37, "y": 4},
		{"zone": "forest", "object": "tree_pine", "x": 40, "y": 3},
		{"zone": "forest", "object": "tree_pine", "x": 32, "y": 7},
		{"zone": "forest", "object": "tree_pine", "x": 35, "y": 6},
		{"zone": "forest", "object": "tree_pine", "x": 38, "y": 8},
		{"zone": "forest", "object": "tree_pine", "x": 41, "y": 7},
		{"zone": "forest", "object": "tree_pine", "x": 33, "y": 10},
		{"zone": "forest", "object": "tree_pine", "x": 39, "y": 11},
		# Роща 4 (ЮЗ, лиственная, 9)
		{"zone": "forest", "object": "tree_leafy", "x": 3, "y": 20},
		{"zone": "forest", "object": "tree_leafy", "x": 6, "y": 19},
		{"zone": "forest", "object": "tree_leafy", "x": 9, "y": 21},
		{"zone": "forest", "object": "tree_leafy", "x": 4, "y": 24},
		{"zone": "forest", "object": "tree_leafy", "x": 7, "y": 25},
		{"zone": "forest", "object": "tree_leafy", "x": 11, "y": 23},
		{"zone": "forest", "object": "tree_leafy", "x": 5, "y": 28},
		{"zone": "forest", "object": "tree_leafy", "x": 9, "y": 28},
		{"zone": "forest", "object": "tree_leafy", "x": 13, "y": 27},
		# Роща 5 (ЮВ, переход к Тёмным землям, 9)
		{"zone": "forest", "object": "tree_pine", "x": 29, "y": 21},
		{"zone": "forest", "object": "tree_pine", "x": 32, "y": 20},
		{"zone": "forest", "object": "tree_pine", "x": 30, "y": 25},
		{"zone": "forest", "object": "tree_pine", "x": 34, "y": 24},
		{"zone": "forest", "object": "tree_pine", "x": 28, "y": 28},
		{"zone": "forest", "object": "tree_pine", "x": 33, "y": 28},
		{"zone": "forest", "object": "tree_dead", "x": 38, "y": 21},
		{"zone": "forest", "object": "tree_dead", "x": 40, "y": 24},
		{"zone": "forest", "object": "tree_dead", "x": 39, "y": 28},
		# Узлы добычи (вне дорог)
		{"zone": "forest", "object": "wood_node", "x": 11, "y": 10},
		{"zone": "forest", "object": "wood_node", "x": 12, "y": 8},
		{"zone": "forest", "object": "wood_node", "x": 13, "y": 19},
		{"zone": "forest", "object": "wood_node", "x": 15, "y": 22},
		{"zone": "forest", "object": "wood_node", "x": 29, "y": 8},
		{"zone": "forest", "object": "wood_node", "x": 31, "y": 12},
		{"zone": "forest", "object": "herb_node", "x": 18, "y": 8},
		{"zone": "forest", "object": "herb_node", "x": 21, "y": 8},
		{"zone": "forest", "object": "herb_node", "x": 24, "y": 9},
		{"zone": "forest", "object": "herb_node", "x": 17, "y": 15},
		{"zone": "forest", "object": "herb_node", "x": 23, "y": 16},
		{"zone": "forest", "object": "herb_node", "x": 25, "y": 18},
		{"zone": "forest", "object": "berry_node", "x": 17, "y": 25},
		{"zone": "forest", "object": "berry_node", "x": 19, "y": 27},
		{"zone": "forest", "object": "berry_node", "x": 22, "y": 26},
		{"zone": "forest", "object": "berry_node", "x": 24, "y": 24},
		{"zone": "forest", "object": "berry_node", "x": 25, "y": 28},
		{"zone": "forest", "object": "berry_node", "x": 18, "y": 29},
	],

	"mine": [
		# Портал и входная зона
		{"zone": "mine", "object": "portal_village", "x": 19, "y": 29},
		{"zone": "mine", "object": "sign", "x": 18, "y": 27},
		{"zone": "mine", "object": "crate", "x": 16, "y": 25},
		{"zone": "mine", "object": "barrel", "x": 16, "y": 26},
		{"zone": "mine", "object": "barrel", "x": 23, "y": 25},
		{"zone": "mine", "object": "crate", "x": 23, "y": 26},
		{"zone": "mine", "object": "fence", "x": 15, "y": 24},
		{"zone": "mine", "object": "fence", "x": 16, "y": 24},
		{"zone": "mine", "object": "fence", "x": 23, "y": 24},
		{"zone": "mine", "object": "fence", "x": 24, "y": 24},
		# Фонари штолен
		{"zone": "mine", "object": "lantern", "x": 18, "y": 25},
		{"zone": "mine", "object": "lantern", "x": 21, "y": 25},
		{"zone": "mine", "object": "lantern", "x": 18, "y": 17},
		{"zone": "mine", "object": "lantern", "x": 21, "y": 17},
		{"zone": "mine", "object": "lantern", "x": 18, "y": 10},
		{"zone": "mine", "object": "lantern", "x": 21, "y": 10},
		{"zone": "mine", "object": "lantern", "x": 11, "y": 13},
		{"zone": "mine", "object": "lantern", "x": 28, "y": 13},
		{"zone": "mine", "object": "lantern", "x": 12, "y": 7},
		{"zone": "mine", "object": "lantern", "x": 27, "y": 7},
		# Скалы-перегородки
		{"zone": "mine", "object": "rock", "x": 3, "y": 24},
		{"zone": "mine", "object": "rock", "x": 4, "y": 22},
		{"zone": "mine", "object": "rock", "x": 6, "y": 25},
		{"zone": "mine", "object": "rock", "x": 8, "y": 21},
		{"zone": "mine", "object": "rock", "x": 11, "y": 23},
		{"zone": "mine", "object": "rock", "x": 13, "y": 20},
		{"zone": "mine", "object": "rock", "x": 26, "y": 20},
		{"zone": "mine", "object": "rock", "x": 29, "y": 23},
		{"zone": "mine", "object": "rock", "x": 32, "y": 21},
		{"zone": "mine", "object": "rock", "x": 35, "y": 24},
		{"zone": "mine", "object": "rock", "x": 36, "y": 20},
		{"zone": "mine", "object": "rock", "x": 9, "y": 10},
		{"zone": "mine", "object": "rock", "x": 12, "y": 11},
		{"zone": "mine", "object": "rock", "x": 15, "y": 10},
		{"zone": "mine", "object": "rock", "x": 24, "y": 10},
		{"zone": "mine", "object": "rock", "x": 27, "y": 11},
		{"zone": "mine", "object": "rock", "x": 31, "y": 10},
		# Жилы камня, железной руды, кристаллов и золота у стен
		{"zone": "mine", "object": "stone_node", "x": 4, "y": 17},
		{"zone": "mine", "object": "stone_node", "x": 5, "y": 18},
		{"zone": "mine", "object": "stone_node", "x": 7, "y": 18},
		{"zone": "mine", "object": "stone_node", "x": 33, "y": 17},
		{"zone": "mine", "object": "stone_node", "x": 35, "y": 18},
		{"zone": "mine", "object": "stone_node", "x": 32, "y": 18},
		{"zone": "mine", "object": "ore_rock", "x": 3, "y": 13},
		{"zone": "mine", "object": "ore_rock", "x": 3, "y": 15},
		{"zone": "mine", "object": "ore_rock", "x": 4, "y": 12},
		{"zone": "mine", "object": "ore_rock", "x": 5, "y": 16},
		{"zone": "mine", "object": "ore_rock", "x": 35, "y": 13},
		{"zone": "mine", "object": "ore_rock", "x": 36, "y": 15},
		{"zone": "mine", "object": "ore_rock", "x": 35, "y": 16},
		{"zone": "mine", "object": "ore_rock", "x": 34, "y": 12},
		{"zone": "mine", "object": "crystal_node", "x": 5, "y": 4},
		{"zone": "mine", "object": "crystal_node", "x": 6, "y": 3},
		{"zone": "mine", "object": "crystal_node", "x": 8, "y": 3},
		{"zone": "mine", "object": "crystal_node", "x": 7, "y": 7},
		{"zone": "mine", "object": "crystal_node", "x": 5, "y": 6},
		{"zone": "mine", "object": "gold_ore_node", "x": 32, "y": 3},
		{"zone": "mine", "object": "gold_ore_node", "x": 34, "y": 4},
		{"zone": "mine", "object": "gold_ore_node", "x": 35, "y": 6},
		{"zone": "mine", "object": "gold_ore_node", "x": 33, "y": 7},
	],

	"darklands": [
		# Портал и безопасный буфер
		{"zone": "darklands", "object": "portal_forest", "x": 0, "y": 15},
		{"zone": "darklands", "object": "sign", "x": 2, "y": 14},
		{"zone": "darklands", "object": "lantern", "x": 3, "y": 14},
		{"zone": "darklands", "object": "lantern", "x": 3, "y": 17},
		{"zone": "darklands", "object": "fence", "x": 5, "y": 13},
		{"zone": "darklands", "object": "fence", "x": 6, "y": 13},
		{"zone": "darklands", "object": "fence", "x": 5, "y": 18},
		{"zone": "darklands", "object": "fence", "x": 6, "y": 18},
		# Мёртвые деревья и скалы
		{"zone": "darklands", "object": "tree_dead", "x": 4, "y": 6},
		{"zone": "darklands", "object": "tree_dead", "x": 7, "y": 9},
		{"zone": "darklands", "object": "tree_dead", "x": 5, "y": 22},
		{"zone": "darklands", "object": "tree_dead", "x": 8, "y": 25},
		{"zone": "darklands", "object": "tree_dead", "x": 18, "y": 4},
		{"zone": "darklands", "object": "tree_dead", "x": 21, "y": 15},
		{"zone": "darklands", "object": "tree_dead", "x": 23, "y": 16},
		{"zone": "darklands", "object": "tree_dead", "x": 19, "y": 27},
		{"zone": "darklands", "object": "tree_dead", "x": 26, "y": 14},
		{"zone": "darklands", "object": "tree_dead", "x": 35, "y": 6},
		{"zone": "darklands", "object": "tree_dead", "x": 38, "y": 9},
		{"zone": "darklands", "object": "tree_dead", "x": 36, "y": 25},
		{"zone": "darklands", "object": "tree_dead", "x": 40, "y": 22},
		{"zone": "darklands", "object": "rock", "x": 11, "y": 11},
		{"zone": "darklands", "object": "rock", "x": 12, "y": 20},
		{"zone": "darklands", "object": "rock", "x": 22, "y": 6},
		{"zone": "darklands", "object": "rock", "x": 25, "y": 17},
		{"zone": "darklands", "object": "rock", "x": 28, "y": 25},
		{"zone": "darklands", "object": "rock", "x": 34, "y": 12},
		{"zone": "darklands", "object": "rock", "x": 34, "y": 19},
		{"zone": "darklands", "object": "rock", "x": 41, "y": 13},
		{"zone": "darklands", "object": "rock", "x": 41, "y": 18},
		# Точки спавна монстров (все >= 11 тайлов от портала, усиление к востоку)
		{"zone": "darklands", "object": "spawn_shadow_hound", "x": 11, "y": 13},
		{"zone": "darklands", "object": "spawn_shadow_hound", "x": 12, "y": 18},
		{"zone": "darklands", "object": "spawn_shadow_hound", "x": 15, "y": 7},
		{"zone": "darklands", "object": "spawn_ash_crawler", "x": 13, "y": 24},
		{"zone": "darklands", "object": "spawn_ash_crawler", "x": 17, "y": 19},
		{"zone": "darklands", "object": "spawn_ash_crawler", "x": 18, "y": 13},
		{"zone": "darklands", "object": "spawn_gloam_stalker", "x": 21, "y": 7},
		{"zone": "darklands", "object": "spawn_gloam_stalker", "x": 24, "y": 12},
		{"zone": "darklands", "object": "spawn_gloam_stalker", "x": 22, "y": 24},
		{"zone": "darklands", "object": "spawn_crystal_golem", "x": 28, "y": 19},
		{"zone": "darklands", "object": "spawn_crystal_golem", "x": 29, "y": 27},
		{"zone": "darklands", "object": "spawn_dread_miner", "x": 30, "y": 5},
		{"zone": "darklands", "object": "spawn_dread_miner", "x": 34, "y": 8},
		{"zone": "darklands", "object": "spawn_abyss_reaver", "x": 40, "y": 15},
		{"zone": "darklands", "object": "spawn_abyss_reaver", "x": 38, "y": 27},
	],
}


## Возвращает полный список словарей {"zone", "object", "x", "y"} для указанной зоны,
## включая тайлы периметра заборов участков в Деревне.
static func get_zone_objects(zone_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if OBJECTS.has(zone_id):
		for item in OBJECTS[zone_id]:
			result.append(item)

	if zone_id == "village":
		_append_fence_rect(result, "village", 4, 2, 15, 11, [9, 10])    # Участок гильдии
		_append_fence_rect(result, "village", 4, 17, 13, 24, [8, 9])    # Участок героя
		_append_fence_rect(result, "village", 24, 17, 33, 24, [28, 29]) # Участок Тома и Анны
		_append_fence_rect(result, "village", 28, 2, 36, 10, [31, 32])  # Участок Олега и Бориса

	return result


## Возвращает все объекты всех зон единым плоским списком.
static func get_all_objects() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for zone_id in ZONE_SIZES.keys():
		all.append_array(get_zone_objects(zone_id))
	return all


## Строит прямоугольную ограду по периметру с проходом на южной стороне (y2).
static func _append_fence_rect(
	target: Array[Dictionary],
	zone_id: String,
	x1: int,
	y1: int,
	x2: int,
	y2: int,
	south_gate_xs: Array[int]
) -> void:
	for x in range(x1, x2 + 1):
		target.append({"zone": zone_id, "object": "fence", "x": x, "y": y1})
		if not south_gate_xs.has(x):
			target.append({"zone": zone_id, "object": "fence", "x": x, "y": y2})
	for y in range(y1 + 1, y2):
		target.append({"zone": zone_id, "object": "fence", "x": x1, "y": y})
		target.append({"zone": zone_id, "object": "fence", "x": x2, "y": y})