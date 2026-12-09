extends Node
## Скриншоты панелей жителей с портретами: Эдвард (гильдия) и Мира (трактир).
## Эдвард: рядом с его постом (10,3) try_interact открывает панель жителя
## (talk_to_npc молчит — заданий от него на старте нет).
## Мира: первый try_interact принимает leg-квест, второй открывает её панель.
## Запуск ТОЛЬКО с настоящим рендером:
##   timeout 180 xvfb-run -a godot --path . res://tests/dialog_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("SCREENSHOTS DONE")
	get_tree().quit(0)


func _shot(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT: ", path, " ", img.get_size())


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _protect(main: Node) -> void:
	main.set_player_hp(int(main.get("player_max_hp")))
	var player: Node = main.get("player") as Node
	if player != null:
		var combat: Variant = player.get("_combat")
		if combat != null and combat.has_method("grant_invuln"):
			combat.grant_invuln(300.0)


func _find_new_npc(npc_id: String) -> Node2D:
	for n in get_tree().get_nodes_in_group("new_npcs"):
		if String((n as Node).get_meta("new_npc_id", "")) == npc_id:
			return n as Node2D
	return null


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait_sec(1.0)
	main.start_new_game()
	await _wait_sec(0.6)
	_protect(main)
	# Эдвард: панель жителя в гильдии.
	main.load_zone("guild_interior", Vector2i(11, 12))
	_protect(main)
	await _wait_sec(1.0)
	var player := main.get("player") as Node2D
	player.global_position = main.cell_center(Vector2i(10, 4))
	await _wait_sec(0.3)
	var ok_edward: bool = main.try_interact()
	print("EDWARD try_interact: ", ok_edward)
	await _wait_sec(0.8)
	await _shot("res://screenshots/221_edward_dialogue.png")
	# Мира: квест, затем панель.
	main.load_zone("stoneford_inn_interior", Vector2i(8, 6))
	_protect(main)
	await _wait_sec(1.0)
	var mira := _find_new_npc("mira")
	if mira != null:
		player = main.get("player") as Node2D
		player.global_position = mira.global_position + Vector2(48, 0)
		await _wait_sec(0.3)
		print("MIRA try_interact #1 (quest): ", main.try_interact())
		await _wait_sec(0.8)
		player.global_position = mira.global_position + Vector2(48, 0)
		await _wait_sec(0.3)
		print("MIRA try_interact #2 (panel): ", main.try_interact())
		await _wait_sec(0.8)
		await _shot("res://screenshots/220_mira_dialogue.png")
	else:
		print("SHOT SKIP: mira not spawned")
	main.queue_free()
