extends Node
## Изолированная проверка моргания: герой один на тёмном фоне, камера
## без сглаживания, зум 8. Кадр A — overlay включён, кадр B — выключен.
## xvfb-run -a godot --path . res://tools/blink_check.tscn

const PlayerScript := preload("res://scripts/player.gd")


func _ready() -> void:
	# Экшены движения/сбора/спринта в обычной игре создаёт main.gd;
	# здесь их нет — регистрируем те же самые, иначе get_vector падает.
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])
	_add_key_action("move_up", [KEY_W, KEY_UP])
	_add_key_action("move_down", [KEY_S, KEY_DOWN])
	_add_key_action("gather", [KEY_E])
	_add_key_action("attack", [KEY_F])
	_add_key_action("sprint", [KEY_SHIFT])
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.12, 0.14)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var player := PlayerScript.new()
	player.position = Vector2.ZERO
	add_child(player)
	await get_tree().create_timer(0.5).timeout
	player._dir = "down"
	player._attack_anim_left = 0.0
	var cam := player.get_node("Camera") as Camera2D
	cam.position_smoothing_enabled = false
	cam.zoom = Vector2.ONE * 8.0
	# Моргание включено принудительно (таймер не ждём).
	player._blink_left = 10.0
	player._idle_time = 10.0
	player._next_blink_at = 100.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	var ov: Sprite2D = player.get_node("Visual/BlinkOverlay")
	print("blink on, overlay visible: ", ov.visible)
	print("centered: ", ov.centered, " rect: ", ov.get_rect(), " pos: ", ov.position, " scale: ", ov.scale)
	print("global canvas xform: ", ov.get_global_transform_with_canvas())
	print("overlay screen rect: ", ov.get_global_transform_with_canvas() * ov.get_rect())
	print("player screen pos: ", get_viewport().get_canvas_transform() * player.global_position)
	await _snap("50_blink_on")
	player._blink_left = 0.0
	player._idle_time = 0.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	print("blink off, overlay visible: ", ov.visible)
	await _snap("51_blink_off")
	get_tree().quit(0)


func _add_key_action(action_name: StringName, keycodes: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for kc in keycodes:
		var ev := InputEventKey.new()
		ev.physical_keycode = kc
		InputMap.action_add_event(action_name, ev)


func _snap(snap_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/%s.png" % snap_name)
	print("saved ", snap_name)
