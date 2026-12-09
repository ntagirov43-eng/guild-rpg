extends Node
## Этап 2 полной встройки: Skinning / Spells / Mining / Settings на живом
## проекте + домашние станции Антонио + три музыкальных трека.
## Запуск: godot --headless --path . res://tests/stage2_probe.tscn

var _passes := 0
var _failures: Array[String] = []


func check(cond: bool, test_name: String) -> void:
	if cond:
		_passes += 1
		print("PASS: ", test_name)
	else:
		_failures.append(test_name)
		print("FAIL: ", test_name)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("RESULT: %d passed, %d failed" % [_passes, _failures.size()])
	if _failures.is_empty():
		print("ALL TESTS PASSED")
		get_tree().quit(0)
	else:
		print("FAILED TESTS: ", _failures)
		get_tree().quit(1)


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait(5)
	var player = main.player

	# ---------- Музыка: три трека по зонам ----------
	var music = main.get("_music_player")
	main.load_zone("mine", Vector2i(31, 40))
	await _wait(2)
	check(music.stream.resource_path.ends_with("butterfly_affection.mp3"), "music: mine level 1 plays Butterfly Affection")
	main.load_zone("mine_depths", Vector2i(31, 40))
	await _wait(2)
	check(music.stream.resource_path.ends_with("mine_depths_theme.ogg"), "music: mine_depths plays the depths theme")
	check((music.stream as AudioStreamOggVorbis).loop, "music: depths theme loops (import flag)")
	main.load_zone("mine_depth_5", Vector2i(48, 35))
	await _wait(2)
	check(music.stream.resource_path.ends_with("mine_depths_theme.ogg") and music.playing, "music: depths theme keeps playing at level 5")

	# ---------- Skinning: туша гончей, нож, освежевание ----------
	main.load_zone("hound_forest", Vector2i(4, 23))
	await _wait(3)
	player = main.player
	main.set_player_hp(main.player_max_hp)
	Inventory.load_data({})
	var hound = main._spawn_monster(Vector2i(5, 20), "shadow_hound")
	await _wait(2)
	hound.take_damage(99999, player.global_position)
	await _wait(3)
	var corpses: Array = Skinning.get_corpses_for_zone("hound_forest")
	check(corpses.size() == 1, "skinning: hound death leaves a corpse (got %d)" % corpses.size())
	check((main.get("_corpse_nodes") as Dictionary).size() == 1, "skinning: corpse node drawn in the world")
	var corpse_id := ""
	if corpses.size() == 1:
		corpse_id = String(corpses[0]["corpse_id"])
	# Без ножа: отказ, туша цела.
	var knife_msg := {"v": false}
	Events.skinning_knife_required.connect(func(_id: String, _m: String) -> void: knife_msg["v"] = true)
	Events.skin_corpse_requested.emit(corpse_id)
	await _wait(2)
	check(knife_msg["v"], "skinning: without the knife — hint emitted")
	check(Skinning.get_corpses_for_zone("hound_forest").size() == 1, "skinning: corpse stays intact without the knife")
	# С ножом: добыча по таблице, туша убрана.
	Inventory.add_item("skinning_knife")
	var leather_before: int = Inventory.get_count("leather")
	var meat_before: int = Inventory.get_count("hound_meat")
	Events.skin_corpse_requested.emit(corpse_id)
	await _wait(2)
	check(Skinning.get_corpses_for_zone("hound_forest").is_empty(), "skinning: corpse consumed after skinning")
	check(Inventory.get_count("leather") + Inventory.get_count("hound_meat") > leather_before + meat_before,
		"skinning: loot (leather/meat) granted")
	check((main.get("_corpse_nodes") as Dictionary).is_empty(), "skinning: corpse node removed from the world")
	# Нож продаётся у Тома с ранга F.
	var tom_stock: Array = Merchants.get_shop_items("tom")
	var knife_listed := false
	for row in tom_stock:
		if String(row.get("id", "")) == "skinning_knife":
			knife_listed = true
	check(knife_listed, "skinning: skinning_knife in Tom's stock")
	check(not Inventory.get_item_info("skinning_knife").is_empty(), "skinning: skinning_knife registered in Inventory")

	# ---------- Spells: открытие, слот, каст Искры ----------
	var rejected := {"reason": ""}
	Events.spell_cast_rejected.connect(func(_id: String, r: String) -> void: rejected["reason"] = r)
	Events.spell_unlock_requested.emit("spark_bolt")
	await _wait(1)
	check(Spells.unlocked_spells().has("spark_bolt"), "spells: spark_bolt unlocked via bus")
	Events.spell_equip_requested.emit(0, "spark_bolt")
	await _wait(1)
	check(String(Spells.active_slots()[0]) == "spark_bolt", "spells: spark_bolt equipped in slot 1")
	var hound2 = main._spawn_monster(Vector2i(6, 20), "shadow_hound")
	await _wait(2)
	player.global_position = hound2.global_position + Vector2(-64, 0)
	await _wait(1)
	var hp_before: int = int(hound2.get("hp"))
	var mp_before: int = int(Spells.save_data()["current_mp"])
	Events.spell_cast_requested.emit("spark_bolt", Vector2.RIGHT)
	await _wait(2)
	check(int(hound2.get("hp")) == hp_before - 15, "spells: Spark hits for 15 at level 1, Этап 2 (17 - защита гончей 12; hp %d -> %d)" % [hp_before, int(hound2.get("hp"))])
	check(int(Spells.save_data()["current_mp"]) == mp_before - 8, "spells: Spark costs 8 MP")
	Events.spell_cast_requested.emit("flame_arc", Vector2.RIGHT)
	await _wait(1)
	check(rejected["reason"] == "not_unlocked", "spells: locked spell rejected (flame_arc)")

	# ---------- Mining: слои копания по клеткам ----------
	# Слой 1 (шахта, деревянная кирка — 3 удара).
	main.load_zone("mine", Vector2i(31, 40))
	await _wait(3)
	player = main.player
	Inventory.load_data({})
	Inventory.add_item("pickaxe_wood")
	await _wait(1)
	var dig1: Dictionary = main.get("_dig_nodes")
	check(not dig1.is_empty(), "dig: mine has dig_stone cells")
	var cell1: Vector2i = dig1.keys()[0]
	player.global_position = main.cell_center(cell1)
	for i in 3:
		main.handle_interaction("dig_stone")
		await _wait(1)
	check(Mining.is_dig_broken("mine", cell1), "dig: layer 1 broken with wooden pickaxe in 3 hits")
	check(not (main.get("_dig_nodes") as Dictionary).has(cell1), "dig: broken cell node removed, wall cleared")
	check(Inventory.get_count("stone") >= 1, "dig: digging yields stone")
	# Слой 2 (глубина 3): деревянная — отказ, железная — 5 ударов.
	main.load_zone("mine_depth_3", Vector2i(48, 35))
	await _wait(3)
	player = main.player
	var rejected2 := {"v": false}
	Events.mining_rejected.connect(func(_r: String) -> void: rejected2["v"] = true)
	var dig3: Dictionary = main.get("_dig_nodes")
	var cell3: Vector2i = dig3.keys()[0]
	player.global_position = main.cell_center(cell3)
	main.handle_interaction("dig_stone")
	await _wait(1)
	check(rejected2["v"] and not Mining.is_dig_broken("mine_depth_3", cell3), "dig: layer 2 rejects the wooden pickaxe")
	Inventory.add_item("pickaxe_iron")
	await _wait(1)
	for i in 5:
		main.handle_interaction("dig_stone")
		await _wait(1)
	check(Mining.is_dig_broken("mine_depth_3", cell3), "dig: layer 2 broken with iron pickaxe in 5 hits")
	# Слой 3 (Золотое дно): железная — отказ, стальная — 7 ударов.
	main.load_zone("mine_depth_5", Vector2i(48, 35))
	await _wait(3)
	player = main.player
	rejected2["v"] = false
	var dig5: Dictionary = main.get("_dig_nodes")
	var cell5: Vector2i = dig5.keys()[0]
	player.global_position = main.cell_center(cell5)
	main.handle_interaction("dig_stone")
	await _wait(1)
	check(rejected2["v"] and not Mining.is_dig_broken("mine_depth_5", cell5), "dig: layer 3 rejects the iron pickaxe")
	Inventory.add_item("pickaxe_steel")
	await _wait(1)
	for i in 7:
		main.handle_interaction("dig_stone")
		await _wait(1)
	check(Mining.is_dig_broken("mine_depth_5", cell5), "dig: layer 3 broken with steel pickaxe in 7 hits")
	# Свет шахты: факел сообщает настоящую зону и темноту.
	var light := {"zone": "", "dark": -1.0}
	Events.mine_light_updated.connect(func(z: String, d: float, _r: float, _s: String, _t: float) -> void:
		light["zone"] = z
		light["dark"] = d)
	Events.item_used.emit("torch_resin")
	await _wait(1)
	check(String(light["zone"]) == "mine_depth_5" and is_equal_approx(float(light["dark"]), 0.92),
		"mining: mine_light_updated carries real zone and darkness (got %s / %s)" % [light["zone"], light["dark"]])

	# ---------- Settings: запись в user://settings.cfg, шина Music ----------
	Events.setting_change_requested.emit("music_volume", 0.5)
	await _wait(1)
	var cfg := ConfigFile.new()
	var err := cfg.load("user://settings.cfg")
	check(err == OK and is_equal_approx(float(cfg.get_value("audio", "music_volume", -1.0)), 0.5),
		"settings: music_volume 0.5 written to user://settings.cfg")
	var music_bus := AudioServer.get_bus_index("Music")
	check(music_bus >= 0 and is_equal_approx(AudioServer.get_bus_volume_db(music_bus), linear_to_db(0.5)),
		"settings: Music bus volume follows the setting")

	# ---------- Дом Антонио: станции и книга ----------
	main.load_zone("house_interior", Vector2i(5, 7))
	await _wait(3)
	var actions_found := {}
	for node in get_tree().get_nodes_in_group("interactables"):
		actions_found[String(node.get("action_id"))] = true
	check(actions_found.has("home_workbench") and actions_found.has("home_alchemy") and actions_found.has("spellbook_stand"),
		"home: workbench, alchemy table and spellbook stand are in Antonio's house")
	Inventory.add_item("leather", 4)
	main.craft_at_station("leather_vest", "workbench")
	await _wait(1)
	check(Inventory.get_count("leather_vest") >= 1, "home: leather_vest crafted (home workbench recipe list)")
	# Книга: слот уже занят Искрой из секции Spells — проверяем список действий.
	var book_actions: Array = main._spellbook_actions()
	check(not book_actions.is_empty(), "home: spellbook offers actions for unlocked spells")
	# Контракт действий панелей и реальные кнопки в hud (регрессия фикса:
	# домашние панели слали {"text","call"} вместо {"label","action"} —
	# hud строил кнопки с пустым текстом и невалидным Callable).
	var wb_actions: Array = main._recipe_actions(main.HOME_WORKBENCH_RECIPES)
	check(wb_actions.size() == main.HOME_WORKBENCH_RECIPES.size()
		and _actions_contract_ok(wb_actions),
		"home: workbench recipe actions follow the {label, action} contract")
	var al_actions: Array = main._recipe_actions(main.HOME_ALCHEMY_RECIPES)
	check(al_actions.size() == main.HOME_ALCHEMY_RECIPES.size()
		and _actions_contract_ok(al_actions),
		"home: alchemy recipe actions follow the {label, action} contract")
	check(_actions_contract_ok(book_actions),
		"home: spellbook actions follow the {label, action} contract")
	main._open_home_station("home_workbench")
	await _wait(2)
	check(_panel_button_count(main.hud) >= main.HOME_WORKBENCH_RECIPES.size(),
		"home: workbench panel shows recipe buttons (got %d)" % _panel_button_count(main.hud))
	main._open_home_station("home_alchemy")
	await _wait(2)
	check(_panel_button_count(main.hud) >= main.HOME_ALCHEMY_RECIPES.size(),
		"home: alchemy panel shows recipe buttons (got %d)" % _panel_button_count(main.hud))
	main._open_spellbook()
	await _wait(2)
	check(_panel_button_count(main.hud) >= 1,
		"home: spellbook panel shows spell buttons (got %d)" % _panel_button_count(main.hud))
	main.hud.close_panels(true)

	# ---------- Сейв/загрузка круг с новыми системами ----------
	check(main.save_game(), "save: game saved with new systems")
	Spells.load_data({})
	Mining.load_data({})
	check(Spells.unlocked_spells().is_empty() and not Mining.is_dig_broken("mine", cell1),
		"save: systems cleared before load (control)")
	check(main.load_game(), "save: game loaded")
	await _wait(3)
	check(Spells.unlocked_spells().has("spark_bolt"), "save: spells restored after load")
	check(Mining.is_dig_broken("mine", cell1) and Mining.is_dig_broken("mine_depth_5", cell5),
		"save: broken dig cells restored after load")


## Контракт действий панели жителя: непустой "label" + валидный "action".
func _actions_contract_ok(actions: Array) -> bool:
	for a in actions:
		if not (a is Dictionary):
			return false
		if String(a.get("label", "")).is_empty():
			return false
		var act: Variant = a.get("action", null)
		if not (act is Callable) or not (act as Callable).is_valid():
			return false
	return true


## Кнопки с непустым текстом в теле открытой панели hud.
func _panel_button_count(hud: Node) -> int:
	var body = hud.get("_panel_body")
	if body == null:
		return 0
	var count := 0
	var stack: Array = body.get_children()
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button and not (n as Button).text.is_empty():
			count += 1
		for c in n.get_children():
			stack.append(c)
	return count
