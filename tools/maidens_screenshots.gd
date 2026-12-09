extends Node
## Скриншоты захода лесных дев (2026-12-07): 209 — Сильвия в forest_2,
## 210 — интро-диалог с портретом Сильвии, 211 — Луна в hound_forest,
## 212 — Аурелия в gloam_grove, 213 — диалог благословения.
## Запуск ТОЛЬКО с настоящим рендером:
##   timeout 240 xvfb-run -a godot --path . res://tools/maidens_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("MAIDENS SCREENSHOTS DONE")
	get_tree().quit(0)


func _shot(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT: ", path, " ", img.get_size())


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _protect(main: Node) -> void:
	# Герой не должен умереть между кадрами: полное HP + неуязвимость.
	main.set_player_hp(int(main.get("player_max_hp")))
	var player: Node = main.get("player") as Node
	if player != null:
		var combat: Variant = player.get("_combat")
		if combat != null and combat.has_method("grant_invuln"):
			combat.grant_invuln(300.0)


func _maiden_node(mid: String) -> Node2D:
	for n in get_tree().get_nodes_in_group("forest_maidens"):
		if String(n.get_meta("maiden_id", "")) == mid:
			return n as Node2D
	return null


func _finish_dialogue(main: Node) -> void:
	# Докрутить текущий диалог до конца (для чистого кадра следующего шага).
	var hud: Node = main.get("hud") as Node
	var dlg2: Node = hud.get("_dlg2") as Node
	var guard := 0
	while dlg2 != null and dlg2.is_active() and guard < 80:
		guard += 1
		if bool(dlg2.get("_typing")):
			dlg2.call("_complete_line")
		else:
			dlg2.call("_next_line")
		await _wait(1)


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
	_protect(main)

	# 209: Сильвия в Тихой дубраве — игрок рядом, камера досъехала.
	main.load_zone("forest_2", Vector2i(2, 35))
	await _wait_sec(1.0)
	_protect(main)
	var sylvia := _maiden_node("sylvia")
	if sylvia != null:
		var player = main.player
		player.global_position = sylvia.global_position + Vector2(90, 40)
		await _wait_sec(1.0)
		_protect(main)
		await _shot("res://screenshots/209_maiden_sylvia_forest.png")

	# 210: интро-диалог Сильвии с портретом — первая реплика допечатана.
	if sylvia != null and is_instance_valid(sylvia):
		var player2 = main.player
		player2.global_position = sylvia.global_position + Vector2(48, 0)
		await _wait(3)
		_protect(main)
		main.try_interact()
		await _wait_sec(1.2)
		_protect(main)
		await _shot("res://screenshots/210_maiden_sylvia_dialogue.png")
		_finish_dialogue(main)
		await _wait_sec(0.5)

	# 211: Луна в угодьях гончих — игрок рядом, стая далеко.
	# Панель Сильвии закрываем до смены зоны, иначе она висит поверх кадра.
	main.hud.close_panels(true)
	await _wait_sec(0.3)
	main.load_zone("hound_forest", Vector2i(2, 35))
	await _wait_sec(1.0)
	_protect(main)
	var luna := _maiden_node("luna")
	if luna != null:
		var player3 = main.player
		player3.global_position = luna.global_position + Vector2(90, 40)
		await _wait_sec(1.0)
		_protect(main)
		await _shot("res://screenshots/211_maiden_luna_forest.png")

	# 212: Аурелия в Сумеречной роще.
	main.hud.close_panels(true)
	await _wait_sec(0.3)
	main.load_zone("gloam_grove", Vector2i(2, 35))
	await _wait_sec(1.0)
	_protect(main)
	var aurelia := _maiden_node("aurelia")
	if aurelia != null:
		var player4 = main.player
		player4.global_position = aurelia.global_position + Vector2(90, 40)
		await _wait_sec(1.0)
		_protect(main)
		await _shot("res://screenshots/212_maiden_aurelia_forest.png")

	# 213: диалог благословения Сильвии — доверие 1 ставим напрямую,
	# интро пропускаем (_met), панель открывается сразу.
	main.hud.close_panels(true)
	await _wait_sec(0.3)
	main.load_zone("forest_2", Vector2i(2, 35))
	await _wait_sec(1.0)
	_protect(main)
	var maidens: Node = main.get("forest_maidens") as Node
	maidens.load_data({"met": {"sylvia": true}, "trust": {"sylvia": 1},
		"chat_idx": {}, "gifted_day": {}, "blessed_day": {}})
	sylvia = _maiden_node("sylvia")
	if sylvia != null:
		var player5 = main.player
		player5.global_position = sylvia.global_position + Vector2(48, 0)
		await _wait(3)
		_protect(main)
		main.try_interact()
		await _wait_sec(0.5)
		var hud: Node = main.get("hud") as Node
		var provider: Variant = hud.get("_npc_provider")
		if provider is Callable and (provider as Callable).is_valid():
			var acts: Array = (provider as Callable).call()
			for a_var: Variant in acts:
				var a: Dictionary = a_var
				if String(a.get("label", "")).contains("Благословение"):
					(a.get("action", Callable()) as Callable).call()
					break
		await _wait_sec(1.2)
		_protect(main)
		await _shot("res://screenshots/213_maiden_blessing_dialogue.png")
