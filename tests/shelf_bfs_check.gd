extends Node
## BFS-проверка интерьеров Марты и Бориса после перекладки части 2
## (дома 18×14, gemini/map_layout_biomes_gemini.gd):
## полка Марты — "shelf" (7,2), полка Бориса — "armor_shelf" (9,2),
## выход — "door_exit" (8,13). Клетки полок берутся из живой раскладки
## MapLayout, а не хардкодятся: тест ловит расхождение карты и стен,
## а не повторяет старые координаты (7,3) из домов 12×10.
## Путь от спавна (5,7) до выхода по настоящей сетке _grid_walls главной сцены.
## Запуск: godot --headless --path . res://tests/shelf_bfs_check.tscn

var _main: Node
var _failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout
	for zone in ["marta_house", "boris_house"]:
		await _check_zone(zone)
	print("SHELF-BFS RESULT: ", "OK" if _failures == 0 else "FAILED (%d)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _object_cell(layout_key: String, obj_type: String) -> Vector2i:
	for o in MapLayout.get_zone_objects(layout_key):
		if String(o.get("object", "")) == obj_type:
			return Vector2i(int(o["x"]), int(o["y"]))
	return Vector2i(-1, -1)


func _check_zone(zone: String) -> void:
	var layout_key: String = _main.LAYOUT_KEYS[zone]
	var shelf_type := "shelf" if zone == "marta_house" else "armor_shelf"
	var shelf := _object_cell(layout_key, shelf_type)
	_report(shelf != Vector2i(-1, -1), "%s: %s present in MapLayout" % [zone, shelf_type])
	if shelf == Vector2i(-1, -1):
		return
	var exit_cell := _object_cell(layout_key, "door_exit")
	_report(exit_cell != Vector2i(-1, -1), "%s: door_exit present in MapLayout" % zone)
	_main.load_zone(zone, Vector2i(5, 7))
	await get_tree().create_timer(0.8).timeout
	var walls: Dictionary = _main._grid_walls
	var size: Vector2i = _main.ZONE_SIZES[zone]
	var spawn := Vector2i(5, 7)
	_report(walls.has(shelf), "%s: shelf anchor %s blocked" % [zone, shelf])
	# Полка стоит вплотную под полосой верхней стены (y=0,1): клетка под
	# ней (y+1) должна быть свободна — полка не перекрыта стеной и не
	# переехала в проход.
	_report(not walls.has(shelf + Vector2i(0, 1)), "%s: cell below shelf %s free" % [zone, shelf + Vector2i(0, 1)])
	_report(not walls.has(spawn), "%s: spawn (5,7) walkable" % zone)
	if exit_cell != Vector2i(-1, -1):
		_report(not walls.has(exit_cell), "%s: exit %s walkable" % [zone, exit_cell])
		_report(_reachable(walls, size, spawn, exit_cell), "%s: BFS spawn -> exit reachable" % zone)


func _reachable(walls: Dictionary, size: Vector2i, from: Vector2i, to: Vector2i) -> bool:
	var seen := {from: true}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == to:
			return true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= size.x or n.y >= size.y:
				continue
			if seen.has(n) or walls.has(n):
				continue
			seen[n] = true
			queue.append(n)
	return false


func _report(cond: bool, name: String) -> void:
	if cond:
		print("PASS: ", name)
	else:
		_failures += 1
		print("FAIL: ", name)
