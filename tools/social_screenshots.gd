extends Node
## Скриншоты соц-системы (часть 3, 2026-12-07): 190 — житель с облачком
## разговора на улице, 191 — панель жителя с соц-кнопками (строка доверия,
## подарок, помощь). Запуск ТОЛЬКО с настоящим рендером:
##   timeout 240 xvfb-run -a godot --path . res://tools/social_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("SOCIAL SCREENSHOTS DONE")
	get_tree().quit(0)


func _shot(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT: ", path, " ", img.get_size())


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _run() -> void:
	TimeSystem.frozen = true
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait_sec(1.0)
	main.start_new_game()
	await _wait_sec(0.5)
	TimeSystem.load_data({"day": 1, "hour": 10, "minute": 0})
	await _wait_sec(2.0)
	var social: Node = main.get("_social")
	var actors: Dictionary = main.get("_life_actors")
	var marta: Dictionary = actors.get("marta", {})
	var marta_node := marta.get("node") as Node2D
	# 190: ждём, пока Марта вернётся на пост (45,33) на открытой площади,
	# встаём ЮЖНЕЕ неё (на брусчатку, не за дом) — приветствие в облачке.
	var post_pos: Vector2 = main.cell_center(Vector2i(45, 33))
	var found_post := false
	for i in 80:
		await _wait_sec(0.25)
		marta_node = (main.get("_life_actors") as Dictionary).get("marta", {}).get("node") as Node2D
		if marta_node != null and is_instance_valid(marta_node) and marta_node.global_position.distance_to(post_pos) < 24.0:
			found_post = true
			break
	if marta_node != null and is_instance_valid(marta_node):
		var st: Dictionary = social.get("_stroll_state")
		if st.has("marta"):
			(st["marta"] as Dictionary)["bubble_cd"] = 0.0
			(st["marta"] as Dictionary)["greeted_cd"] = 0.0
		var player := main.get("player") as Node2D
		player.global_position = marta_node.global_position + Vector2(0, 48)
		print("SHOT190: post=", found_post, " marta=", marta_node.global_position, " player=", player.global_position)
		await _wait_sec(1.5)
		await _shot("res://screenshots/190_social_bubble_marta.png")
	# 191: панель Марты с соц-кнопками (доверие 20 — «Знакомый», ягода в сумке)
	Inventory.add_item("berry", 2)
	social.add_trust("marta", 20)
	main._open_resident_window("marta")
	await _wait_sec(0.8)
	await _shot("res://screenshots/191_social_panel_marta.png")
