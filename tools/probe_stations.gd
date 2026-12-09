extends Node
## Зонд-4: позиции и размеры спрайтов стен (wall.png) в доме Тома.
## Запуск: xvfb-run -a godot --path . res://tools/probe_stations.tscn

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout

	_main.load_zone("tom_house", Vector2i(5, 7))
	await get_tree().create_timer(0.8).timeout

	var world: Node2D = _main.world
	for ch in world.get_children():
		var body := ch as StaticBody2D
		if body == null:
			continue
		for sub in body.get_children():
			var spr := sub as Sprite2D
			if spr == null or spr.texture == null:
				continue
			if spr.texture.resource_path.get_file() != "wall.png":
				continue
			var sz: Vector2 = spr.texture.get_size() * spr.scale
			var tl: Vector2 = spr.global_position + spr.offset
			print("WALL body_pos=", body.position, " spr_topleft=", tl, " size=", sz,
				" -> covers x ", tl.x, "..", tl.x + sz.x, " y ", tl.y, "..", tl.y + sz.y)
	print("probe4 done")
	get_tree().quit(0)
