extends Node
## Скриншоты части 1 (Gemini): звёздное небо в интерьере, бейдж «Кузнец Олег»,
## желейная кнопка в момент нажатия, экран GAME OVER («ВЫ ПОГИБЛИ»).
## Запуск ТОЛЬКО с настоящим рендером:
##   timeout 300 xvfb-run -a godot --path . res://tools/ui_screenshots_recovery.tscn
## Кадры: screenshots/150_interior_star_sky.png, 151_npc_badge_oleg.png,
## 152_jelly_button_press.png, 153_game_over_screen.png

var _main: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("UI SCREENSHOTS RECOVERY DONE")
	get_tree().quit(0)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/%s.png" % name)
	print("SHOT: ", name, " ", img.get_size())


func _set_zoom(z: float) -> void:
	var cam := _main.player.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2.ONE * z


func _run() -> void:
	TimeSystem.frozen = true
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _wait(1.2)
	_main.start_new_game()
	await _wait(0.6)

	# 150 — интерьер со звёздным небом (дом Антонио, 12×10 на фоне неба).
	_main.load_zone("house_interior", Vector2i(5, 7))
	await _wait(1.0)
	_set_zoom(0.9)
	await _wait(0.4)
	await _shot("150_interior_star_sky")
	_set_zoom(1.0)

	# 151 — бейдж «Кузнец Олег» над головой (Олег у кузни, деревня).
	# Олег на улице только 16:00–18:00 (расписание ResidentLife) — ставим 16:30.
	# Камера следует за игроком — ставим героя рядом с Олегом, чтобы бейдж
	# и подпись попали в центр кадра, а не на край экрана.
	TimeSystem.load_data({"day": 1, "hour": 16, "minute": 30})
	_main.load_zone("village", Vector2i(58, 14))
	await _wait(0.8)
	for n in get_tree().get_nodes_in_group("interactables"):
		if String(n.get("action_id")) == "villager_a":
			_main.player.global_position = n.global_position + Vector2(96, 48)
			break
	await _wait(0.4)
	_set_zoom(1.6)
	await _wait(0.4)
	await _shot("151_npc_badge_oleg")
	_set_zoom(1.0)

	# 152 — желейная кнопка в момент нажатия (squash 1.13/0.84).
	Events.menu_toggle_requested.emit()
	await _wait(0.8)
	var menu = _main.get("_rpg_menu")
	var btn: Button = menu.get("_command_buttons").get(&"overview")
	if btn != null:
		btn.button_down.emit()
		await _wait(0.08)
		await _shot("152_jelly_button_press")
		btn.button_up.emit()
		await _wait(0.6)
		print("JELLY: scale after rebound = ", btn.scale)
		btn.pressed.emit()
		await _wait(0.3)
	else:
		print("JELLY: overview button not found, shot skipped")
		await _shot("152_jelly_button_press")
	menu.close_menu()
	await _wait(0.4)

	# 153 — экран GAME OVER («ВЫ ПОГИБЛИ» с кнопками).
	_main.load_zone("gloam_grove", Vector2i(10, 12))
	await _wait(0.5)
	_main.set_player_hp(_main.player_max_hp)
	_main.note_attacker("Сумеречный сталкер")
	_main.player.take_damage(99999)
	await _wait(0.5)
	await _shot("153_game_over_screen")
	print("GAMEOVER: layer = ", _main.get("_game_over_layer") != null, ", hp = ", _main.player_hp)
