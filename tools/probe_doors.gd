extends Node
## Зонд: для каждого нового дома в деревне считает мировую X точки двери
## спрайта (door_frac от ширины текстуры) и сравнивает с центром дверной
## клетки. Запуск: xvfb-run -a godot --path . res://tools/probe_doors.tscn

var _main: Node

const DOORS := {
	"house_red_roof.png": [0.31, Vector2(82 * 32 + 16, 29 * 32)],
	"house_timber.png": [0.50, Vector2(84 * 32 + 16, 49 * 32)],
	"house_log.png": [0.68, Vector2(62 * 32 + 16, 50 * 32)],
	"house_cabin.png": [0.39, Vector2(58 * 32 + 16, 11 * 32)],
}


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout
	_main.load_zone("village", Vector2i(48, 36))
	await get_tree().create_timer(1.0).timeout

	var world: Node2D = _main.world
	var found := 0
	for body_node in world.get_children():
		var body := body_node as StaticBody2D
		if body == null:
			continue
		for ch_node in body.get_children():
			var spr := ch_node as Sprite2D
			if spr == null or spr.texture == null:
				continue
			var path: String = spr.texture.resource_path
			var fname := path.get_file()
			if not DOORS.has(fname):
				continue
			var frac: float = DOORS[fname][0]
			var expect: Vector2 = DOORS[fname][1]
			var sz: Vector2 = spr.texture.get_size()
			# Мировая точка пикселя двери: локальная точка текстуры
			# (frac*sz.x, sz.y) с учётом offset/масштаба спрайта.
			var local: Vector2 = Vector2(frac * sz.x, sz.y) + spr.offset
			var gp: Vector2 = spr.get_global_transform() * local
			print("PROBE ", fname, " door_world=", gp,
				" expected=", expect,
				" dx=", snappedf(gp.x - expect.x, 0.1),
				" dy=", snappedf(gp.y - expect.y, 0.1))
			found += 1
	print("PROBE found=", found)
	get_tree().quit(0)
