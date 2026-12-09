extends Node
## Скриншоты сценария Gemini (части 1–3), 2026-12-08:
## 220 — диалог с Мирой в трактире Стоунфорда (портрет, эмоция wink, реакция на подарок);
## 221 — диалог сдачи story_02 у Эдварда в гильдии (портрет из листа);
## 222 — окно профиля с титулом (job_hunter_1 сдан → титул Призвания);
## 223 — трекер HUD с активным job-квестом «Первый след».
## Запуск ТОЛЬКО с настоящим рендером:
##   timeout 240 xvfb-run -a godot --path . res://tools/scenario_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("SCENARIO SCREENSHOTS DONE")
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
			combat.grant_invuln(120.0)


func _advance_dialogue(main: Node, times: int) -> void:
	var hud: Node = main.get("hud") as Node
	for i in times:
		if hud != null and hud.has_method("advance_dialogue"):
			hud.advance_dialogue()
		await _wait_sec(0.35)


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
	var hud: Node = main.get("hud") as Node

	# 220: Мира в трактире Стоунфорда — реакция на подарок (портрет, wink).
	main.load_zone("stoneford_inn_interior", Vector2i(12, 4))
	await _wait_sec(1.0)
	_protect(main)
	print("SHOT220 mira spawned: ", main.new_npcs.is_spawned("mira"))
	Inventory.add_item("berry", 1)
	var acts: Array = main._resident_actions("mira")
	var gift_act: Callable = Callable()
	for a_var: Variant in acts:
		var a: Dictionary = a_var
		if String(a.get("label", "")).begins_with("Подарить"):
			gift_act = a.get("action", Callable())
	if gift_act.is_valid():
		gift_act.call()
		print("SHOT220 gift action invoked")
	else:
		print("SHOT220 NO gift action; acts: ", acts.size())
	await _wait_sec(0.8)
	await _shot("res://screenshots/220_mira_dialogue.png")
	_advance_dialogue(main, 2)
	await _wait_sec(0.3)

	# 221: Эдвард в гильдии — сдача story_02 (диалог с портретом).
	StoryQuests.set_guild_rank("F")
	StoryQuests.start_quest("story_01")
	Inventory.add_item("wood", 6)
	Inventory.add_item("berry", 4)
	Inventory.add_item("skinning_knife", 1)
	StoryQuests.try_turn_in("story_01", "elder")
	StoryQuests.notify_talked_to("elder")
	print("SHOT221 story_01 done: ", StoryQuests.is_completed("story_01"))
	StoryQuests.start_quest("story_02")
	for i in 4:
		StoryQuests.notify_monster_killed("shadow_hound")
	Inventory.add_item("leather", 3)
	Inventory.add_item("hound_meat", 2)
	print("SHOT221 story_02 can_turn_in: ", StoryQuests.can_turn_in("story_02"))
	main.load_zone("guild_hall", Vector2i(10, 5))
	await _wait_sec(1.0)
	_protect(main)
	main.handle_interaction("guild_master")
	await _wait_sec(0.8)
	await _shot("res://screenshots/221_edward_dialogue.png")
	_advance_dialogue(main, 6)
	await _wait_sec(0.3)
	print("SHOT221 story_02 done: ", StoryQuests.is_completed("story_02"))

	# 223: трекер HUD с активным job-квестом (до сдачи — трекер показывает цели).
	StoryQuests.start_quest("job_hunter_1")
	print("SHOT223 active: ", StoryQuests.get_active_quest_id(), " tracker: ", main.get_story_tracker_text())
	if hud != null:
		hud.refresh()
	await _wait_sec(0.8)
	await _shot("res://screenshots/223_job_tracker.png")

	# 222: профиль с титулом — сдаём job_hunter_1, открываем меню (раздел «Обзор»).
	for i in 3:
		StoryQuests.notify_monster_killed("shadow_hound")
	Inventory.add_item("leather", 3)
	Inventory.add_item("hound_meat", 2)
	StoryQuests.try_turn_in("job_hunter_1", "luna")
	StoryQuests.notify_talked_to("boris")
	print("SHOT222 job_hunter_1 done: ", StoryQuests.is_completed("job_hunter_1"),
		" title: ", GuildProfessionsData.get_primary_title(StoryQuests.get_completed_ids()))
	Events.menu_opened.emit()
	await _wait_sec(0.8)
	await _shot("res://screenshots/222_profile_title.png")
	Events.menu_closed.emit()
	await _wait_sec(0.3)
