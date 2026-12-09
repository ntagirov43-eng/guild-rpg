class_name WolfPackSpawner
extends RefCounted

## Увеличение стай волков (shadow_hound) в волчьих локациях + спавн
## Оборотня-преследователя (WerewolfHunter), который сразу охотится за игроком.

const WerewolfScript := preload("res://scripts/werewolf_hunter.gd")

## Дополнительные волки (в дополнение к 8 штатным в hound_forest и 8 в west_thicket).
## Клетки проверены по живой карте (MapLayout OBJECTS/ROAD_RECTS, порталы,
## ноды): не на дорогах/деревьях/нодах, >= 14 тайлов от Луны (14,24).
## ОТКЛОНЕНИЕ от Gemini: (18,12) и (22,14) были в 12.6/12.8 от Луны, а не
## >= 14, как заявлено, — сдвинуты на (18,8)/(22,9); (62,16) стояла ВНУТРИ
## дерева tree_pine_whole — сдвинута на (60,15).
const EXTRA_WOLVES: Dictionary = {
	"hound_forest": [
		Vector2i(18, 8), Vector2i(22, 9), Vector2i(25, 11),   # северо-западная стая
		Vector2i(36, 52), Vector2i(40, 54), Vector2i(38, 57),   # южно-центральная стая
		Vector2i(60, 15), Vector2i(66, 18), Vector2i(64, 21),   # северо-восточная стая
		Vector2i(78, 42), Vector2i(82, 44), Vector2i(80, 47),   # восточная стая
	],
	"west_thicket": [
		Vector2i(18, 48), Vector2i(22, 50), Vector2i(25, 47),   # юго-западная стая
		Vector2i(46, 54), Vector2i(50, 56),                     # южная пара
		Vector2i(70, 22), Vector2i(74, 24), Vector2i(72, 27),   # восточная стая
	],
}

## Кандидаты точек появления Оборотня (выбирается самая дальняя от точки входа героя,
## чтобы он не ударил в первый кадр, а сразу взвыл и погнался прыжками через лес).
const WEREWOLF_SPOTS: Dictionary = {
	"hound_forest": [Vector2i(52, 18), Vector2i(54, 54), Vector2i(24, 50)],
	"west_thicket": [Vector2i(48, 22), Vector2i(52, 52), Vector2i(24, 18)],
}


## Вызывать в main.gd внутри _register_zone_spawns(zone_id) (добавляет id в ZoneState).
static func get_extra_spawn_records(zone_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var wolves: Array = EXTRA_WOLVES.get(zone_id, [])
	for i: int in range(wolves.size()):
		var c: Vector2i = wolves[i]
		out.append({"id": "extra_hound_%d:%d:%d" % [i, c.x, c.y], "kind": "monster"})
	if WEREWOLF_SPOTS.has(zone_id):
		out.append({"id": "werewolf_hunter:" + zone_id, "kind": "monster"})
	return out


## Вызывать в main.gd внутри load_zone() сразу после _spawn_player(spawn_cell).
static func spawn_for_zone(game: Node, zone_id: String, player_spawn_cell: Vector2i) -> void:
	var world_node: Node = game.get("world") as Node
	if world_node == null:
		return

	# 1) Дополнительные стаи волков
	var wolves: Array = EXTRA_WOLVES.get(zone_id, [])
	for i: int in range(wolves.size()):
		var c: Vector2i = wolves[i]
		var sid: String = "extra_hound_%d:%d:%d" % [i, c.x, c.y]
		if ZoneState.is_available(zone_id, sid) and game.has_method("_spawn_monster"):
			game._spawn_monster(c, "shadow_hound", sid)

	# 2) Оборотень-преследователь (берёт след сразу при входе в локацию)
	if not WEREWOLF_SPOTS.has(zone_id):
		return
	var ww_sid: String = "werewolf_hunter:" + zone_id
	if not ZoneState.is_available(zone_id, ww_sid):
		return

	var spots: Array = WEREWOLF_SPOTS[zone_id]
	var best_cell: Vector2i = spots[0]
	var best_dist: float = -1.0
	for s_var: Variant in spots:
		var sc: Vector2i = s_var
		var d: float = Vector2(sc).distance_to(Vector2(player_spawn_cell))
		if d > best_dist:
			best_dist = d
			best_cell = sc

	var ww: CharacterBody2D = WerewolfScript.new()
	ww.position = game.cell_center(best_cell) if game.has_method("cell_center") else Vector2(best_cell.x * 32 + 16, best_cell.y * 32 + 16)
	world_node.add_child(ww)
	var bonus_lvl: int = 1 if zone_id == "west_thicket" else 0
	ww.setup(game, ww_sid, bonus_lvl)
