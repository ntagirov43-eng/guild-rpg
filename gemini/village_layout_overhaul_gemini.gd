class_name VillageLayoutOverhaul
extends RefCounted

## Логичная планировка деревни Осколье (96x72) с делением на кварталы:
## Центр (торговая площадь), СЗ (Гильдия и сторожка Бориса), СВ (Кузня Олега,
## дом Марты, столярка Тома у леса), Юг (дом Антонио, староста Фёдор, травница Анна).

const HERO_SPAWN_CELL: Vector2i = Vector2i(26, 50)

## Обновлённые двери домов Осколья (синхронизируются с PORTAL_LINKS и RESIDENT_DOORS).
const RESIDENT_DOORS: Dictionary = {
	"boris": Vector2i(38, 19),
	"oleg": Vector2i(56, 18),
	"marta": Vector2i(70, 26),
	"tom": Vector2i(78, 43),
	"anna": Vector2i(58, 48),
	"elder": Vector2i(40, 48),
}

## Уличные рабочие посты жителей — прямо у их мастерских и прилавков.
const RESIDENT_POSTS: Dictionary = {
	"marta": Vector2i(45, 33),
	"boris": Vector2i(44, 24),
	"oleg": Vector2i(59, 21),
	"tom": Vector2i(74, 46),
	"anna": Vector2i(61, 49),
	"elder": Vector2i(42, 50),
}

## Обновлённые двусторонние переходы дверей village <-> интерьеры (18x14 / 24x18).
const VILLAGE_DOOR_LINKS: Dictionary = {
	"village:door_guild": ["guild_interior", Vector2i(11, 15)],
	"guild_interior:door_exit": ["village", Vector2i(28, 25)],
	"village:door_boris_house": ["boris_house", Vector2i(8, 11)],
	"boris_house:door_exit": ["village", Vector2i(38, 21)],
	"village:door_oleg_house": ["oleg_house", Vector2i(8, 11)],
	"oleg_house:door_exit": ["village", Vector2i(56, 20)],
	"village:door_marta_house": ["marta_house", Vector2i(8, 11)],
	"marta_house:door_exit": ["village", Vector2i(70, 28)],
	"village:door_tom_house": ["tom_house", Vector2i(8, 11)],
	"tom_house:door_exit": ["village", Vector2i(78, 45)],
	"village:door_hero_house": ["house_interior", Vector2i(8, 11)],
	"house_interior:door_exit": ["village", Vector2i(26, 50)],
	"village:door_elder_house": ["elder_house", Vector2i(8, 11)],
	"elder_house:door_exit": ["village", Vector2i(40, 50)],
	"village:door_anna_house": ["anna_house", Vector2i(8, 11)],
	"anna_house:door_exit": ["village", Vector2i(58, 50)],
}

## Живые маршруты прогулок по Осколью для SocialVillageLife (каждая точка на дороге/площади).
const NPC_STROLL_ROUTES: Dictionary = {
	"marta": [
		Vector2i(45, 33), Vector2i(51, 33), Vector2i(53, 35),
		Vector2i(62, 28), Vector2i(70, 28), Vector2i(56, 33),
	],
	"boris": [
		Vector2i(44, 24), Vector2i(47, 14), Vector2i(47, 29),
		Vector2i(41, 36), Vector2i(30, 36), Vector2i(28, 26),
		Vector2i(38, 21),
	],
	"oleg": [
		Vector2i(59, 21), Vector2i(56, 20), Vector2i(53, 22),
		Vector2i(47, 27), Vector2i(50, 33), Vector2i(56, 27),
	],
	"tom": [
		Vector2i(74, 46), Vector2i(78, 45), Vector2i(73, 39),
		Vector2i(66, 36), Vector2i(55, 36), Vector2i(68, 46),
	],
	"anna": [
		Vector2i(61, 49), Vector2i(58, 51), Vector2i(48, 52),
		Vector2i(47, 40), Vector2i(51, 38), Vector2i(55, 51),
	],
	"elder": [
		Vector2i(42, 50), Vector2i(47, 52), Vector2i(47, 41),
		Vector2i(44, 38), Vector2i(33, 52), Vector2i(26, 51),
	],
}

## Связная сеть дорог и брусчатых дворов Осколья.
const VILLAGE_ROADS: Array = [
	# Главная торговая площадь
	{"tile": "cobble", "x1": 40, "y1": 30, "x2": 56, "y2": 42},
	# 4 магистрали от площади (Север -> шахта, Восток -> лес, Запад -> луга, Юг -> жилой квартал)
	{"tile": "dirt", "x1": 46, "y1": 0, "x2": 48, "y2": 29},
	{"tile": "dirt", "x1": 57, "y1": 35, "x2": 95, "y2": 37},
	{"tile": "dirt", "x1": 0, "y1": 35, "x2": 39, "y2": 37},
	{"tile": "dirt", "x1": 46, "y1": 43, "x2": 48, "y2": 54},
	# Площадка перед Гильдией и дорога к площади / северному тракту
	{"tile": "cobble", "x1": 24, "y1": 24, "x2": 32, "y2": 27},
	{"tile": "dirt", "x1": 27, "y1": 28, "x2": 29, "y2": 34},
	{"tile": "dirt", "x1": 33, "y1": 25, "x2": 45, "y2": 27},
	# Подход к сторожке Бориса (38, 19)
	{"tile": "cobble", "x1": 36, "y1": 20, "x2": 45, "y2": 22},
	# Кузнечный двор Олега (56, 18) и связь с трактом и площадью
	{"tile": "cobble", "x1": 52, "y1": 19, "x2": 64, "y2": 24},
	{"tile": "dirt", "x1": 49, "y1": 20, "x2": 51, "y2": 22},
	{"tile": "dirt", "x1": 54, "y1": 25, "x2": 56, "y2": 29},
	# Улица к дому Марты (70, 26)
	{"tile": "dirt", "x1": 57, "y1": 27, "x2": 73, "y2": 29},
	{"tile": "dirt", "x1": 69, "y1": 30, "x2": 71, "y2": 34},
	# Мастерская и двор плотника Тома (78, 43) у восточного тракта
	{"tile": "dirt", "x1": 72, "y1": 38, "x2": 74, "y2": 44},
	{"tile": "dirt", "x1": 71, "y1": 44, "x2": 82, "y2": 48},
	# Южный жилой променад (Антонио 26,48 — Фёдор 40,48 — Анна 58,48)
	{"tile": "dirt", "x1": 22, "y1": 51, "x2": 66, "y2": 53},
	{"tile": "dirt", "x1": 25, "y1": 49, "x2": 27, "y2": 50},
	{"tile": "dirt", "x1": 39, "y1": 49, "x2": 41, "y2": 50},
	{"tile": "dirt", "x1": 57, "y1": 49, "x2": 59, "y2": 50},
	{"tile": "dirt", "x1": 20, "y1": 38, "x2": 22, "y2": 52},
	{"tile": "dirt", "x1": 66, "y1": 45, "x2": 70, "y2": 53},
]

## Все ключевые объекты логичной деревни Осколье.
const VILLAGE_BASE_OBJECTS: Array = [
	# Порталы на краях карты
	{"type": "portal_mine", "x": 47, "y": 0},
	{"type": "portal_forest", "x": 95, "y": 36},
	{"type": "portal_west_meadow", "x": 0, "y": 36},
	{"type": "spawn_hero", "x": 26, "y": 50},

	# --- ЦЕНТР: Торговая площадь ---
	{"type": "fountain", "x": 48, "y": 36},
	{"type": "stall", "x": 43, "y": 31},
	{"type": "stall", "x": 52, "y": 31},
	{"type": "lantern", "x": 40, "y": 30},
	{"type": "lantern", "x": 56, "y": 30},
	{"type": "lantern", "x": 40, "y": 42},
	{"type": "lantern", "x": 56, "y": 42},
	{"type": "sign", "x": 55, "y": 34},
	{"type": "barrel", "x": 41, "y": 32},
	{"type": "crate", "x": 55, "y": 32},

	# --- СЕВЕРО-ЗАПАД: Гильдия и сторожка Бориса ---
	{"type": "guild_house", "x": 24, "y": 18},
	{"type": "door_guild", "x": 28, "y": 23},
	{"type": "lantern", "x": 25, "y": 24},
	{"type": "lantern", "x": 31, "y": 24},
	{"type": "sign", "x": 32, "y": 26},

	{"type": "villager_house", "x": 36, "y": 15},
	{"type": "door_boris_house", "x": 38, "y": 19},
	{"type": "lantern", "x": 36, "y": 20},
	{"type": "barrel", "x": 35, "y": 19},
	{"type": "crate", "x": 41, "y": 19},

	# --- СЕВЕРО-ВОСТОК: Ремесленный квартал (Олег, Марта, Том) ---
	{"type": "villager_house_5", "x": 54, "y": 14},
	{"type": "door_oleg_house", "x": 56, "y": 18},
	{"type": "forge", "x": 61, "y": 18},
	{"type": "anvil", "x": 61, "y": 21},
	{"type": "barrel", "x": 63, "y": 21},
	{"type": "crate", "x": 63, "y": 19},
	{"type": "lantern", "x": 53, "y": 19},

	{"type": "villager_house_2", "x": 68, "y": 22},
	{"type": "door_marta_house", "x": 70, "y": 26},
	{"type": "crate", "x": 67, "y": 26},
	{"type": "barrel", "x": 73, "y": 26},
	{"type": "lantern", "x": 68, "y": 27},

	{"type": "villager_house_3", "x": 76, "y": 39},
	{"type": "door_tom_house", "x": 78, "y": 43},
	{"type": "workbench", "x": 73, "y": 45},
	{"type": "crate", "x": 71, "y": 45},
	{"type": "barrel", "x": 81, "y": 43},
	{"type": "lantern", "x": 75, "y": 44},

	# --- ЮГ: Дом Антонио, Староста Фёдор, Травница Анна ---
	{"type": "hero_house", "x": 24, "y": 44},
	{"type": "door_hero_house", "x": 26, "y": 48},
	{"type": "well", "x": 31, "y": 47},
	{"type": "lantern", "x": 24, "y": 49},
	{"type": "barrel", "x": 29, "y": 48},
	{"type": "fence_h", "x": 24, "y": 42},
	{"type": "fence_h", "x": 25, "y": 42},
	{"type": "fence_h", "x": 26, "y": 42},
	{"type": "fence_h", "x": 27, "y": 42},
	{"type": "fence_h", "x": 28, "y": 42},

	{"type": "villager_house_2", "x": 38, "y": 44},
	{"type": "door_elder_house", "x": 40, "y": 48},
	{"type": "lantern", "x": 38, "y": 49},
	{"type": "sign", "x": 43, "y": 49},

	{"type": "villager_house_4", "x": 56, "y": 44},
	{"type": "door_anna_house", "x": 58, "y": 48},
	{"type": "cauldron", "x": 62, "y": 47},
	{"type": "plant_decor", "x": 62, "y": 45},
	{"type": "plant_decor", "x": 63, "y": 45},
	{"type": "plant_decor", "x": 63, "y": 46},
	{"type": "lantern", "x": 56, "y": 49},

	# Уютные дополнительные дома деревни и дорожные фонари
	{"type": "villager_house_3", "x": 66, "y": 55},
	{"type": "villager_house", "x": 13, "y": 24},
	{"type": "lantern", "x": 45, "y": 6},
	{"type": "lantern", "x": 49, "y": 6},
	{"type": "lantern", "x": 90, "y": 34},
	{"type": "lantern", "x": 90, "y": 38},
	{"type": "lantern", "x": 5, "y": 34},
	{"type": "lantern", "x": 5, "y": 38},
	{"type": "sign", "x": 49, "y": 4},
	{"type": "sign", "x": 91, "y": 34},
	{"type": "sign", "x": 4, "y": 34},

	# Посты жителей (для спавна ResidentLife и SocialVillageLife)
	{"type": "npc_post_marta", "x": 45, "y": 33},
	{"type": "npc_post_boris", "x": 44, "y": 24},
	{"type": "npc_post_oleg", "x": 59, "y": 21},
	{"type": "npc_post_tom", "x": 74, "y": 46},
	{"type": "npc_post_anna", "x": 61, "y": 49},
	{"type": "npc_post_elder", "x": 42, "y": 50},
]


## Возвращает полный список объектов Осколья (база + естественная лесная рамка по краям).
static func get_village_objects() -> Array:
	var out: Array = []
	for o_var: Variant in VILLAGE_BASE_OBJECTS:
		var o: Dictionary = o_var
		var t: String = String(o["type"])
		out.append({"zone": "village", "type": t, "object": t, "x": int(o["x"]), "y": int(o["y"])})

	var rng := RandomNumberGenerator.new()
	rng.seed = 90712026
	var occupied: Dictionary = {}

	# Защищаем все дороги и здания с отступом
	for r_var: Variant in VILLAGE_ROADS:
		var r: Dictionary = r_var
		for x: int in range(int(r["x1"]) - 2, int(r["x2"]) + 3):
			for y: int in range(int(r["y1"]) - 2, int(r["y2"]) + 3):
				occupied[Vector2i(x, y)] = true
	for o_var: Variant in VILLAGE_BASE_OBJECTS:
		var o: Dictionary = o_var
		var ox: int = int(o["x"])
		var oy: int = int(o["y"])
		for dx: int in range(-4, 9):
			for dy: int in range(-4, 8):
				occupied[Vector2i(ox + dx, oy + dy)] = true

	# Высаживаем аккуратную зелёную окантовку по краям деревни и в скверах
	var placed := 0
	for _i: int in range(520):
		if placed >= 88:
			break
		var cx: int = rng.randi_range(2, 93)
		var cy: int = rng.randi_range(2, 69)
		var near_edge: bool = cx <= 11 or cx >= 84 or cy <= 8 or cy >= 62
		if not near_edge and rng.randf() < 0.78:
			continue
		var cell := Vector2i(cx, cy)
		if occupied.has(cell):
			continue
		var tree_t: String = "tree_pine_whole" if rng.randf() < 0.45 else "tree_leafy_whole"
		out.append({"zone": "village", "type": tree_t, "object": tree_t, "x": cx, "y": cy})
		placed += 1
		for dx: int in range(-2, 3):
			for dy: int in range(-2, 3):
				occupied[Vector2i(cx + dx, cy + dy)] = true
	return out