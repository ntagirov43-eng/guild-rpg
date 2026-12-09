extends Node
## Скриншоты настоящим рендером (Xvfb) после пересборки вида на top-down 3/4:
## титул, деревня со всеми персонажами, герой в разной экипировке, лес, шахта,
## Тёмные земли (бой), зал гильдии, дом, профиль, инвентарь, торговля.
## Кадры 13–15 — закрывающие правки этапа 2: intro-диалог story_01 у Тома,
## трекер сюжетного задания в HUD, торговля с ценами продажи BalanceSystem (50%).
## xvfb-run -a godot --path . res://tools/screenshot.tscn
## Для группового кадра деревни Эдвард добавлен временным спрайтом из его же
## листа LPC (его настоящий пост — зал гильдии, он есть на отдельном кадре);
## остальные NPC — настоящие узлы, переставленные к герою на время кадра.

const EDWARD_TEX := preload("res://assets/characters/lpc/edward.png")

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	await _snap("01_title")
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout

	# --- Деревня: герой + Марта + Том + Анна + Олег рядом, Эдвард — временный спрайт ---
	_main.load_zone("village", Vector2i(20, 16))
	await get_tree().create_timer(0.5).timeout
	var player = _main.player
	_stage_npc("trader", player.global_position + Vector2(-135, 0))
	_stage_npc("villager", player.global_position + Vector2(135, 0))
	_stage_npc("villager_c", player.global_position + Vector2(-105, 62))
	_stage_npc("villager_a", player.global_position + Vector2(105, 62))
	var edward := Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = EDWARD_TEX
	at.region = Rect2(0, 10 * 64, 64, 64)
	edward.texture = at
	edward.centered = false
	edward.offset = Vector2(-32, -64)
	edward.position = player.global_position + Vector2(0, -70)
	_main.world.add_child(edward)
	_set_zoom(2.2)
	await get_tree().create_timer(3.5).timeout # ждём, пока приветствие погаснет
	await _snap("02_village_group")
	edward.queue_free()

	# --- Экипировка 1: стартовая кожа (уже надета) ---
	await _snap("03_equip_leather")
	# --- Экипировка 2: кольчуга + щит + стальной топор ---
	_main.gold = 999
	_main.buy_item("chainmail")
	_main.buy_item("wooden_shield")
	_main.buy_item("steel_axe")
	_main.toggle_equip("chainmail")
	_main.toggle_equip("wooden_shield")
	_main.toggle_equip("steel_axe")
	await get_tree().create_timer(0.4).timeout
	await _snap("04_equip_chainmail")
	_set_zoom(1.0)

	# --- Лес: добыча дерева ---
	_main.load_zone("forest", Vector2i(10, 14))
	await get_tree().create_timer(0.5).timeout
	var wood_node: Node = null
	for n in get_tree().get_nodes_in_group("resource_nodes"):
		if n.get("kind") == "wood":
			wood_node = n
			break
	if wood_node:
		_main.player.global_position = wood_node.global_position + Vector2(-46, 4)
	_set_zoom(1.6)
	await get_tree().create_timer(0.4).timeout
	await _snap("05_forest_gather")
	_set_zoom(1.0)

	# --- Шахта: кристаллы ---
	_main.load_zone("mine", Vector2i(20, 13))
	await get_tree().create_timer(0.6).timeout
	await _snap("06_mine")

	# --- Тёмные земли: бой с именной гончей ---
	_main.load_zone("darklands", Vector2i(10, 15))
	await get_tree().create_timer(0.5).timeout
	var hound: Node = null
	for m in get_tree().get_nodes_in_group("monsters"):
		if String(m.get("monster_id")) == "shadow_hound":
			hound = m
			break
	if hound:
		_main.player.global_position = hound.global_position + Vector2(-58, 2)
		await get_tree().create_timer(0.3).timeout
		_main.player.try_attack()
	await get_tree().create_timer(0.25).timeout
	await _snap("07_darklands_combat")

	# --- Зал гильдии: Эдвард на своём посту и доска заданий ---
	_main.load_zone("guild_interior", Vector2i(12, 9))
	await get_tree().create_timer(0.6).timeout
	await _snap("08_guild_hall")

	# --- Дом героя ---
	_main.load_zone("house_interior", Vector2i(11, 9))
	await get_tree().create_timer(0.6).timeout
	await _snap("09_house")

	# --- Экраны: ресурсы и прогресс для наглядности ---
	_main.load_zone("village", Vector2i(20, 16))
	Inventory.add_item("wood", 14)
	Inventory.add_item("stone", 6)
	Inventory.add_item("herb", 3)
	Inventory.add_item("berry", 5)
	Inventory.add_item("leather", 2)
	_main.accept_quest("f_supplies")
	_main.hud.refresh()
	await get_tree().create_timer(0.4).timeout
	_main.hud.open_profile()
	await get_tree().create_timer(0.6).timeout
	await _snap("10_profile")
	_main.hud.open_inventory()
	await get_tree().create_timer(0.6).timeout
	await _snap("11_inventory")
	_main.hud.open_trade()
	await get_tree().create_timer(0.6).timeout
	await _snap("12_trade")
	_main.hud.close_panels()

	# --- Сюжет и баланс (закрывающие правки этапа 2) ---
	# 13: разговор с Томом — intro-диалог story_01 в диалоговом окне.
	_main.load_zone("village", Vector2i(13, 17))
	await get_tree().create_timer(0.4).timeout
	_main.handle_interaction("villager")
	await get_tree().create_timer(0.6).timeout
	await _snap("13_story_dialogue")
	# 14: диалог пролистан до конца — задание взято, трекер сюжета в HUD.
	for i in 8:
		if StoryQuests.get_active_quest_id() == "story_01":
			break
		_main.hud.advance_dialogue()
		await get_tree().create_timer(0.2).timeout
	Inventory.add_item("wood", 3) # частичный прогресс: «Дерево: 3/6»
	_main.hud.refresh()
	await get_tree().create_timer(0.4).timeout
	await _snap("14_story_tracker")
	# 15: торговля с ценами продажи BalanceSystem (50% от базовой цены).
	_main.hud.open_trade()
	await get_tree().create_timer(0.6).timeout
	await _snap("15_trade_sell_prices")
	_main.hud.close_panels()

	# --- Финальный проход: расстановка Gemini, крафт, достижения, экономика ---
	# 16: деревня по новой расстановке — площадь, фонтан, дороги, участки.
	_main.load_zone("village", Vector2i(20, 16))
	await get_tree().create_timer(0.6).timeout
	await _snap("16_village_layout")
	# 17: вход в Тёмные земли — безопасный буфер у портала, монстров рядом нет.
	_main.load_zone("darklands", Vector2i(3, 15))
	await get_tree().create_timer(0.6).timeout
	await _snap("17_darklands_entrance")
	# 18: крафт у Марты — окно торговли проскроллено к разделу «Крафт».
	_main.load_zone("village", Vector2i(20, 16))
	Inventory.add_item("herb", 6)
	Inventory.add_item("berry", 6)
	Inventory.add_item("crystal", 2)
	_main.hud.open_trade()
	await get_tree().create_timer(0.6).timeout
	_scroll_panel_bottom()
	await get_tree().create_timer(0.4).timeout
	await _snap("18_craft")
	_main.hud.close_panels()
	# 19: достижения в профиле (пара открытых — для наглядности).
	Achievements.notify_monster_killed("shadow_hound")
	for z in ["village", "forest", "mine", "darklands"]:
		Achievements.notify_zone_visited(z)
	_main.hud.open_profile()
	await get_tree().create_timer(0.6).timeout
	_scroll_panel_bottom()
	await get_tree().create_timer(0.4).timeout
	await _snap("19_achievements")
	_main.hud.close_panels()
	# 20: скупка у Тома — его панель с ценами и дневными лимитами. К этому
	# моменту у героя есть ресурсы на сдачу story_01, и первый разговор честно
	# открывает сюжетную сдачу (приоритет сюжета) — досдаём задание и говорим
	# с Томом второй раз, уже ради его панели.
	Inventory.add_item("wood", 10)
	_main.handle_interaction("villager")
	await get_tree().create_timer(0.4).timeout
	for i in 12:
		if StoryQuests.is_completed("story_01"):
			break
		_main.hud.advance_dialogue()
		await get_tree().create_timer(0.2).timeout
	_main.hud.close_panels()
	_clear_toast()
	_main.handle_interaction("villager")
	await get_tree().create_timer(0.6).timeout
	await _snap("20_buyback_tom")
	_main.hud.close_panels()
	# 21: заточка у Олега — список снаряжения с ценами улучшений.
	_clear_toast()
	_main.gold = 1000
	_main.buy_item("iron_sword")
	Inventory.add_item("ore", 5)
	_main.hud.open_enchant()
	await get_tree().create_timer(0.6).timeout
	await _snap("21_enchant")
	_main.hud.close_panels()
	print("SCREENSHOTS DONE")
	get_tree().quit(0)


func _clear_toast() -> void:
	_main.hud._toast_queue.clear()
	_main.hud._toast_left = 0.0
	_main.hud._toast_panel.visible = false


func _scroll_panel_bottom() -> void:
	var stack: Array = [_main.hud]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is ScrollContainer:
			(n as ScrollContainer).scroll_vertical = 1000000
			return
		for c in n.get_children():
			stack.append(c)


func _stage_npc(action_id: String, pos: Vector2) -> void:
	for n in get_tree().get_nodes_in_group("interactables"):
		if n.get("action_id") == action_id:
			n.global_position = pos
			return


func _set_zoom(z: float) -> void:
	var cam := _main.player.get_node_or_null("Camera") as Camera2D
	if cam:
		cam.zoom = Vector2.ONE * z


func _snap(snap_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/%s.png" % snap_name)
	print("saved ", snap_name)
