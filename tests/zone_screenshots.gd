extends Node
## Скриншоты наполнения карты (6 зон) и диалогов с портретами (Мира, Эдвард).
## Запуск ТОЛЬКО с настоящим рендером:
##   timeout 300 xvfb-run -a godot --path . res://tests/zone_screenshots.tscn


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


func _find_new_npc(npc_id: String) -> Node2D:
	for n in get_tree().get_nodes_in_group("new_npcs"):
		if String((n as Node).get_meta("new_npc_id", "")) == npc_id:
			return n as Node2D
	return null


func _protect(main: Node) -> void:
	# Герой не должен умереть между кадрами (рудокопы в mine_depth_5 убили
	# его в первом прогоне — все кадры после шахты вышли экраном GAME OVER).
	main.set_player_hp(int(main.get("player_max_hp")))
	var player: Node = main.get("player") as Node
	if player != null:
		var combat: Variant = player.get("_combat")
		if combat != null and combat.has_method("grant_invuln"):
			combat.grant_invuln(300.0)


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait_sec(1.0)
	main.start_new_game()
	await _wait_sec(0.6)
	_protect(main)
	# 6 зон наполнения карты (площади/поляны/лагерь).
	var zones: Array = [
		["village", Vector2i(48, 36), "res://screenshots/214_village_square.png"],
		["forest_2", Vector2i(48, 40), "res://screenshots/215_sylvia_glade.png"],
		["hound_forest", Vector2i(14, 20), "res://screenshots/216_luna_camp.png"],
		["ash_wastes", Vector2i(48, 36), "res://screenshots/217_ash_wastes_square.png"],
		["mine_depth_5", Vector2i(44, 34), "res://screenshots/218_mine_depth_5.png"],
		["stoneford_village", Vector2i(48, 36), "res://screenshots/219_stoneford_square.png"],
	]
	for z in zones:
		main.load_zone(String(z[0]), z[1])
		_protect(main)
		await _wait_sec(1.5)
		await _shot(String(z[2]))
	# Диалог с Мирой в трактире Стоунфорда (портрет из NpcSocialData).
	main.load_zone("stoneford_inn_interior", Vector2i(8, 6))
	_protect(main)
	await _wait_sec(1.2)
	var mira := _find_new_npc("mira")
	if mira != null:
		var player := main.get("player") as Node2D
		player.global_position = mira.global_position + Vector2(48, 0)
		await _wait_sec(0.3)
		if main.try_interact():
			await _wait_sec(0.8)
			await _shot("res://screenshots/220_mira_dialogue.png")
	else:
		print("SHOT SKIP: mira not spawned")
	# Диалог/панель Эдварда в гильдии (портрет из NpcSocialData).
	# ВНИМАНИЕ: game-side id гильдии — "guild_interior" (ZONE_SIZES),
	# "guild_hall" — это id зоны в MapLayout (LAYOUT_KEYS). load_zone ждёт первый.
	main.load_zone("guild_interior", Vector2i(11, 12))
	await _wait_sec(1.2)
	if main.has_method("talk_to_npc"):
		main.talk_to_npc("edward")
		await _wait_sec(0.8)
		await _shot("res://screenshots/221_edward_dialogue.png")
	main.queue_free()
