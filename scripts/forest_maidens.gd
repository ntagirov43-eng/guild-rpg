class_name ForestMaidensSystem
extends Node

## Контроллер лесных монстро-дев: спавн в лесных зонах, диалоги со сменой PNG-эмоций
## на каждой реплике, доверие (0..5), 1 подарок и 1 благословение в игровой день.
## Совместим с DialogWindow2, GuildCardUI, Inventory, TimeSystem и пультами Events.

const Data := preload("res://scripts/forest_maidens_data.gd")
const MaidenMemoryScript := preload("res://scripts/maidens_ai/maiden_memory.gd")
const MaidenAIScript := preload("res://scripts/maidens_ai/maiden_ai.gd")
const MaidenLLMScript := preload("res://scripts/maidens_ai/maiden_llm.gd")
const MaidenChatWindowScript := preload("res://scripts/maidens_ai/maiden_chat_window.gd")
const MAX_TRUST: int = 5
const INTERACT_RADIUS_PX: float = 72.0
const RANK_NAMES: Array[String] = ["F", "E", "D", "C", "B", "A", "S"]

var _met: Dictionary = {}             # maiden_id -> bool
var _trust: Dictionary = {}           # maiden_id -> int (0..5)
var _chat_idx: Dictionary = {}        # maiden_id -> int
var _gifted_day: Dictionary = {}      # maiden_id -> int (игровой день)
var _blessed_day: Dictionary = {}     # maiden_id -> int (игровой день)
var _activity_day: Dictionary = {}    # maiden_id -> int (игровой день совместного действия)
var _spawned_nodes: Array[Node2D] = []
var _events: Node = null
var _event_conns: Array = []  # [signal_name, Callable] — для чистой отписки в _exit_tree
var _memory: MaidenMemory = MaidenMemoryScript.new()
var _ai: MaidenAI = MaidenAIScript.new()
var _llm: MaidenLLM = null
var _chat_window: MaidenChatWindow = null
var _game_ref: WeakRef = null


func _ready() -> void:
	_memory.load_memory()
	_llm = MaidenLLMScript.new()
	_llm.name = "MaidenLLM"
	add_child(_llm)
	_chat_window = MaidenChatWindowScript.new()
	_chat_window.name = "MaidenChatWindow"
	add_child(_chat_window)
	_connect_events()


func _process(delta: float) -> void:
	if _spawned_nodes.is_empty() or _game_ref == null:
		return
	var g: Node = _game_ref.get_ref() as Node
	if g == null or not is_instance_valid(g):
		return
	_ai.tick(g, delta)


func get_trust(maiden_id: String) -> int:
	return clampi(int(_trust.get(maiden_id, 0)), 0, MAX_TRUST)


## Определяет текущую зону девы по расписанию день/ночь (Задача 7.3).
## Если интерьер дома ещё не добавлен в MapLayout, дева остаётся в лесу.
func get_active_zone_for_maiden(maiden_id: String) -> String:
	if not Data.MAIDENS.has(maiden_id):
		return ""
	var cfg: Dictionary = Data.MAIDENS[maiden_id]
	var outdoor_zone: String = String(cfg["zone"])
	var house_zone: String = String(cfg.get("house_zone", ""))
	if house_zone == "" or not MapLayout.ZONE_SIZES.has(house_zone + "_interior"):
		return outdoor_zone
	var hours: Array = cfg.get("outdoors_hours", [6, 20])
	var start_h: int = int(hours[0])
	var end_h: int = int(hours[1])
	var cur_h: int = int(TimeSystem.now().get("hour", 12))
	var is_outdoors: bool = (cur_h >= start_h and cur_h <= end_h) if start_h <= end_h else (cur_h >= start_h or cur_h <= end_h)
	return outdoor_zone if is_outdoors else house_zone


## Спавнит лесных монстро-дев, закреплённых за текущей зоной (лес или их дом).
func spawn_for_zone(game: Node, zone_id: String) -> void:
	clear_spawned()
	_game_ref = weakref(game)
	var world_node: Node = game.get("world") as Node
	if world_node == null:
		return

	for mid_var: Variant in Data.MAIDENS.keys():
		var mid: String = String(mid_var)
		var cfg: Dictionary = Data.MAIDENS[mid]
		var target_zone: String = get_active_zone_for_maiden(mid)
		if target_zone != zone_id:
			continue
		var is_indoor: bool = (zone_id == String(cfg.get("house_zone", "")))

		var body := StaticBody2D.new()
		body.name = "ForestMaiden_" + mid
		body.add_to_group("forest_maidens")
		body.set_meta("maiden_id", mid)
		var cell: Vector2i = Vector2i(cfg.get("house_cell", Vector2i(8, 5))) if is_indoor else Vector2i(cfg["cell"])
		body.position = game.cell_center(cell) if game.has_method("cell_center") else Vector2(cell.x * 32 + 16, cell.y * 32 + 16)
		body.z_index = 0

		var col := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 12.0
		col.shape = shape
		body.add_child(col)

		var spr := Sprite2D.new()
		spr.texture = Data.get_map_sprite(mid)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if spr.texture != null:
			var h: float = maxf(1.0, float(spr.texture.get_height()))
			var target_h: float = 52.0
			var sc: float = target_h / h
			spr.scale = Vector2(sc, sc)
			spr.position = Vector2(0.0, -target_h * 0.42)
		body.add_child(spr)

		body.add_child(_make_nameplate(String(cfg["title"]), String(cfg["name"]), Color(cfg["accent"])))

		world_node.add_child(body)
		_spawned_nodes.append(body)
		_ai.register_actor(game, mid, zone_id, body, spr, is_indoor)

		# Лёгкое живое «дыхание» спрайта на опушке (твин — после
		# add_child: create_tween до входа в дерево может не стартовать).
		var tw := body.create_tween().set_loops()
		var base_sc: Vector2 = spr.scale
		tw.tween_property(spr, "scale", Vector2(base_sc.x * 1.03, base_sc.y * 0.97), 1.35).set_trans(Tween.TRANS_SINE)
		tw.tween_property(spr, "scale", Vector2(base_sc.x * 0.98, base_sc.y * 1.02), 1.35).set_trans(Tween.TRANS_SINE)


func clear_spawned() -> void:
	_ai.clear()
	for n: Node2D in _spawned_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_spawned_nodes.clear()


## Проверяет, стоит ли герой рядом с лесной девой. Возвращает true, если открыл общение.
func try_interact_near(game: Node, player_pos: Vector2) -> bool:
	var best_id: String = ""
	var best_dist: float = INTERACT_RADIUS_PX
	for n: Node2D in _spawned_nodes:
		if not is_instance_valid(n):
			continue
		var d: float = player_pos.distance_to(n.global_position)
		if d <= best_dist:
			best_dist = d
			best_id = String(n.get_meta("maiden_id", ""))
	if best_id == "":
		return false
	interact(game, best_id)
	return true


## Точка входа общения: при первой встрече сразу запускает знакомство с портретами,
## затем открывает карточную панель общения (разговор, подарок, благословение, история).
func interact(game: Node, maiden_id: String) -> void:
	if not Data.MAIDENS.has(maiden_id):
		return
	_sync_player_snapshot(game)
	if _memory.get_offended_day(maiden_id) == TimeSystem.get_day():
		play_dialogue(game, maiden_id, Data.MAIDENS[maiden_id]["offended_chat"])
		return
	if not bool(_met.get(maiden_id, false)):
		_met[maiden_id] = true
		_memory.sync_maiden_state(maiden_id, get_trust(maiden_id), TimeSystem.get_day(), TimeSystem.get_day())
		var intro_lines: Array = Data.MAIDENS[maiden_id]["intro"]
		play_dialogue(game, maiden_id, intro_lines, func() -> void:
			_open_maiden_panel(game, maiden_id))
		return
	_open_maiden_panel(game, maiden_id)


func _open_maiden_panel(game: Node, maiden_id: String) -> void:
	var hud: Node = game.get("hud") as Node
	if hud == null or not hud.has_method("open_npc_panel"):
		return
	var cfg: Dictionary = Data.MAIDENS[maiden_id]
	var day: int = TimeSystem.get_day()
	var trust: int = get_trust(maiden_id)
	var stars: String = "★".repeat(trust) + "☆".repeat(MAX_TRUST - trust)
	var mood_ru: String = Data.mood_label(_memory.get_last_mood(maiden_id))
	var day_state: String = _get_day_state(maiden_id, day)
	var inv_summary: String = _get_maiden_inventory_summary(maiden_id)
	var subtitle: String = "%s • Доверие: %s (%d/%d)\nНастроение: %s • %s\nЗапасы: %s" % [
		String(cfg["title"]), stars, trust, MAX_TRUST, mood_ru, day_state, inv_summary,
	]
	hud.open_npc_panel(String(cfg["full_label"]), subtitle, func() -> Array:
		return _build_panel_actions(game, maiden_id))


func _build_panel_actions(game: Node, maiden_id: String) -> Array:
	var cfg: Dictionary = Data.MAIDENS[maiden_id]
	var day: int = TimeSystem.get_day()
	var trust: int = get_trust(maiden_id)
	var actions: Array = []

	# 1) Разговор со сменой PNG-эмоций (Этап Б / fallback на Этап А с тостом ошибки)
	actions.append({
		"label": "Поговорить с %s — свежие новости леса и советы путнику" % String(cfg["name"]),
		"disabled": false,
		"action": func() -> void:
			_close_hud_panel(game)
			_start_smart_talk(game, maiden_id),
	})

	# 1б) Свободный чат с текстовым вводом (отдельное окно MaidenChatWindow)
	var chat_tail: String = "написать своё сообщение (ИИ включён)" if (_llm != null and _llm.is_available()) else "открыть чат (ИИ: %s)" % MaidenLLMScript.format_error(_llm.get_unavailable_reason() if _llm != null else "unavailable")
	actions.append({
		"label": "Свободный чат с %s — %s" % [String(cfg["name"]), chat_tail],
		"disabled": false,
		"action": func() -> void:
			_close_hud_panel(game)
			_open_chat_window(game, maiden_id),
	})

	# 2) Подарки из сумки (1 раз в день, повышают доверие)
	var gifted_today: bool = int(_gifted_day.get(maiden_id, -1)) == day
	for gift_var: Variant in cfg["gifts"]:
		var gid: String = String(gift_var)
		var gname: String = String(Inventory.get_item_info(gid).get("name", gid))
		var have: int = Inventory.get_count(gid)
		var can_gift: bool = (not gifted_today) and have >= 1 and trust < MAX_TRUST
		var tail: String = "Уже был подарок сегодня" if gifted_today else (
			"Максимальное доверие" if trust >= MAX_TRUST else (
				"У вас: %d (+1 к доверию)" % have if have >= 1 else "Нет в сумке"
			)
		)
		actions.append({
			"label": "Подарить: %s — %s" % [gname, tail],
			"disabled": not can_gift,
			"action": func() -> void:
				if Inventory.remove_item(gid, 1):
					_gifted_day[maiden_id] = TimeSystem.get_day()
					_trust[maiden_id] = mini(MAX_TRUST, get_trust(maiden_id) + 1)
					_memory.sync_maiden_state(maiden_id, get_trust(maiden_id), -1, TimeSystem.get_day())
					_memory.record_gift_received(maiden_id, gid)
					_memory.set_last_mood(maiden_id, "happy")
					_memory.record_fact(maiden_id, "подарил %s" % gname, TimeSystem.get_day())
					_close_hud_panel(game)
					play_dialogue(game, maiden_id, cfg["gift_react"], func() -> void:
						if game.has_method("show_message"):
							game.show_message("Доверие с %s выросло (%d/%d)!" % [String(cfg["name"]), get_trust(maiden_id), MAX_TRUST])
						_open_maiden_panel(game, maiden_id)),
		})

	# 3) Лесное благословение (1 раз в день, открывается с доверия 1+)
	var blessed_today: bool = int(_blessed_day.get(maiden_id, -1)) == day
	var can_bless: bool = trust >= 1 and not blessed_today
	var bless_tail: String = "Откроется на доверии 1+" if trust < 1 else (
		"Уже получено сегодня" if blessed_today else String(cfg["blessing_desc"])
	)
	actions.append({
		"label": "%s — %s" % [String(cfg["blessing_title"]), bless_tail],
		"disabled": not can_bless,
		"action": func() -> void:
			_apply_blessing(game, maiden_id)
			_close_hud_panel(game)
			play_dialogue(game, maiden_id, cfg["blessing_chat"], func() -> void:
				var hud_n: Node = game.get("hud") as Node
				if hud_n != null and hud_n.has_method("refresh"):
					hud_n.refresh()),
	})

	# 4) Логичное совместное действие по личности девы (Задача 4, 1 раз в день)
	if cfg.has("activity"):
		var act: Dictionary = cfg["activity"]
		var min_tr: int = int(act.get("min_trust", 1))
		var act_done: bool = int(_activity_day.get(maiden_id, -1)) == day
		var can_act: bool = trust >= min_tr and not act_done
		var act_tail: String = "Откроется на доверии %d+" % min_tr if trust < min_tr else (
			"Уже выполняли сегодня" if act_done else String(act.get("desc", ""))
		)
		actions.append({
			"label": "%s — %s" % [String(act.get("title", "")), act_tail],
			"disabled": not can_act,
			"action": func() -> void:
				_activity_day[maiden_id] = TimeSystem.get_day()
				for rw_var: Variant in act.get("rewards", []):
					var rw: Dictionary = rw_var
					Inventory.add_item(String(rw.get("item", "")), int(rw.get("count", 0)))
				if bool(act.get("follow", false)):
					_ai.execute_action(maiden_id, "follow_player", 0, game)
				_memory.set_last_mood(maiden_id, "happy")
				_memory.record_fact(maiden_id, String(act.get("fact", "")), TimeSystem.get_day())
				_close_hud_panel(game)
				play_dialogue(game, maiden_id, act.get("chat", []), func() -> void:
					_open_maiden_panel(game, maiden_id)),
		})

	# 5) Обмен из запасов девы (Задача 9.4, 1 раз в день)
	var shared_today: bool = _memory.get_shared_day(maiden_id) == day
	for si_var: Variant in cfg.get("share_items", []):
		var si: Dictionary = si_var
		var sid: String = String(si.get("id", ""))
		var scnt: int = int(si.get("count", 1))
		var smin: int = int(si.get("min_trust", 1))
		var sname: String = String(Inventory.get_item_info(sid).get("name", sid))
		var can_share: bool = (not shared_today) and trust >= smin
		var share_tail: String = "Уже делилась сегодня" if shared_today else (
			"Нужно доверие %d+" % smin if trust < smin else "Получить ×%d из запасов (1 раз в день)" % scnt
		)
		actions.append({
			"label": "Попросить: %s — %s" % [sname, share_tail],
			"disabled": not can_share,
			"action": func() -> void:
				if Inventory.add_item(sid, scnt):
					_memory.set_shared_day(maiden_id, TimeSystem.get_day())
					_memory.set_last_mood(maiden_id, "wink")
					_memory.record_fact(maiden_id, "поделилась: %s ×%d" % [sname, scnt], TimeSystem.get_day())
					if game.has_method("show_message"):
						game.show_message("%s поделилась: %s ×%d." % [String(cfg["name"]), sname, scnt]),
		})

	# 6) Простые офлайн-темы «сказать то-то» (Задача 8.3 — без ИИ, пишутся в память)
	for topic_var: Variant in cfg.get("topics", []):
		var topic: Dictionary = topic_var
		var tlabel: String = String(topic.get("label", ""))
		var treply: Array = topic.get("reply", [])
		actions.append({
			"label": "Сказать: «%s» — короткий разговор (без ИИ)" % tlabel,
			"disabled": false,
			"action": func() -> void:
				_memory.record_fact(maiden_id, "сказал: %s" % tlabel, TimeSystem.get_day())
				if not treply.is_empty():
					_memory.set_last_mood(maiden_id, String(Dictionary(treply[treply.size() - 1]).get("mood", "neutral")))
				_close_hud_panel(game)
				play_dialogue(game, maiden_id, treply, func() -> void:
					_open_maiden_panel(game, maiden_id)),
		})

	# 7) Особая история о Печати и прошлом Осколья (открывается с доверия 3+)
	var lore_unlocked: bool = trust >= 3
	actions.append({
		"label": "Откровенный разговор о прошлом — %s" % ("Доступно" if lore_unlocked else "Нужно доверие 3+"),
		"disabled": not lore_unlocked,
		"action": func() -> void:
			_close_hud_panel(game)
			play_dialogue(game, maiden_id, cfg["lore_chat"], func() -> void:
				_open_maiden_panel(game, maiden_id)),
	})

	return actions


## Показывает цепочку реплик через DialogWindow2, подставляя нужный PNG-портрет эмоции в каждую строку!
func play_dialogue(game: Node, maiden_id: String, lines: Array, on_done: Callable = Callable()) -> void:
	var hud: Node = game.get("hud") as Node
	var dlg2: Node = hud.get("_dlg2") as Node if hud != null else null
	if dlg2 == null or not dlg2.has_method("show_dialogue"):
		if on_done.is_valid():
			on_done.call()
		return

	var cfg: Dictionary = Data.MAIDENS[maiden_id]
	var speaker_title: String = String(cfg["full_label"])
	var formatted: Array = []
	for raw_var: Variant in lines:
		var raw: Dictionary = raw_var
		var mood: String = String(raw.get("mood", "neutral"))
		var entry: Dictionary = {
			"speaker": speaker_title,
			"text": String(raw.get("text", "")),
		}
		var tex: Texture2D = Data.get_portrait(maiden_id, mood)
		if tex != null:
			entry["portrait"] = tex
		formatted.append(entry)

	if game.has_method("set_ui_open"):
		game.set_ui_open(true)
	# weakref, а не прямой захват game: on_done может вызваться отложенно
	# при сносе сцены (выход посреди диалога) — с прямым захватом движок
	# при вызове печатает «Lambda capture ... was freed», даже если тело
	# лямбды guarded; weakref даёт null и тихий выход.
	var game_ref: WeakRef = weakref(game)
	dlg2.show_dialogue(formatted, func() -> void:
		var g: Node = game_ref.get_ref() as Node
		if g == null:
			return
		if g.has_method("set_ui_open"):
			g.set_ui_open(false)
		if on_done.is_valid():
			on_done.call())


func save_data() -> Dictionary:
	_memory.save_memory()
	return {
		"met": _met.duplicate(),
		"trust": _trust.duplicate(),
		"chat_idx": _chat_idx.duplicate(),
		"gifted_day": _gifted_day.duplicate(),
		"blessed_day": _blessed_day.duplicate(),
		"activity_day": _activity_day.duplicate(),
	}


func load_data(data: Dictionary) -> void:
	_met = Dictionary(data.get("met", {})).duplicate()
	_trust = Dictionary(data.get("trust", {})).duplicate()
	_chat_idx = Dictionary(data.get("chat_idx", {})).duplicate()
	_gifted_day = Dictionary(data.get("gifted_day", {})).duplicate()
	_blessed_day = Dictionary(data.get("blessed_day", {})).duplicate()
	_activity_day = Dictionary(data.get("activity_day", {})).duplicate()
	_memory.load_memory()
	for mid_var: Variant in Data.MAIDENS.keys():
		_memory.sync_maiden_state(String(mid_var), get_trust(String(mid_var)))


func _close_hud_panel(game: Node) -> void:
	var hud: Node = game.get("hud") as Node
	if hud != null and hud.has_method("close_panels"):
		hud.close_panels(true)


func _make_nameplate(role_text: String, person_name: String, accent: Color) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.z_index = 25
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.10, 0.80)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.65)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	plate.add_theme_stylebox_override("panel", sb)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	plate.add_child(row)

	for pair: Array in [[role_text, accent], [person_name, Color(0.97, 0.96, 0.92)]]:
		var lbl := Label.new()
		lbl.text = String(pair[0])
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(pair[1]))
		lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.06, 0.95))
		lbl.add_theme_constant_override("outline_size", 3)
		row.add_child(lbl)

	# Плашка висит ВЫШЕ спрайта (спрайт 52 px: верх −48): y=−78 даёт
	# зазор ~3 px до макушки; при −52 плашка закрывала голову девы.
	plate.resized.connect(func() -> void:
		plate.position = Vector2(-plate.size.x * 0.5, -78.0))
	plate.position = Vector2(-56.0, -78.0)
	return plate


func _exit_tree() -> void:
	if _events == null or not is_instance_valid(_events):
		return
	for pair: Array in _event_conns:
		if _events.is_connected(pair[0], pair[1]):
			_events.disconnect(pair[0], pair[1])
	_event_conns.clear()


func _safe_connect(sig: StringName, cb: Callable) -> void:
	if _events != null and _events.has_signal(sig) and not _events.is_connected(sig, cb):
		_events.connect(sig, cb)
		_event_conns.append([sig, cb])


func _connect_events() -> void:
	_events = get_node_or_null("/root/Events")
	if _events == null:
		return
	_safe_connect(&"save_collect", _on_save_collect)
	_safe_connect(&"load_apply", _on_load_apply)
	_safe_connect(&"monster_killed", _on_monster_killed)
	_safe_connect(&"story_quest_completed", _on_story_quest_completed)
	_safe_connect(&"guild_rank_up", _on_guild_rank_up)
	_safe_connect(&"llm_config_save_requested", _on_llm_config_save_requested)
	_safe_connect(&"llm_config_requested", _on_llm_config_requested)
	_safe_connect(&"maiden_suggestion_accepted", _on_maiden_suggestion_accepted)
	_safe_connect(&"maiden_suggestion_declined", _on_maiden_suggestion_declined)
	_safe_connect(&"maiden_hit_requested", _on_maiden_hit_requested)


func _on_save_collect(bucket: Dictionary) -> void:
	bucket["forest_maidens"] = save_data()


func _on_load_apply(bucket: Dictionary) -> void:
	if bucket.has("forest_maidens"):
		load_data(Dictionary(bucket["forest_maidens"]))


func _start_smart_talk(game: Node, maiden_id: String) -> void:
	_sync_player_snapshot(game)
	var day: int = TimeSystem.get_day()
	var trust: int = get_trust(maiden_id)
	var blessed_today: bool = int(_blessed_day.get(maiden_id, -1)) == day
	_memory.sync_maiden_state(maiden_id, trust, -1, day)

	if _llm != null and _llm.is_available():
		var g_ref: WeakRef = weakref(game)
		_llm.request_reply(game, maiden_id, _memory, _ai, trust, blessed_today, func(res: Dictionary) -> void:
			var g: Node = g_ref.get_ref() as Node
			if g == null or not is_instance_valid(g):
				return
			if bool(res.get("ok", false)):
				var mood: String = String(res.get("mood", "neutral"))
				var text: String = String(res.get("text", ""))
				_memory.set_last_mood(maiden_id, mood)
				var act: String = _ai.execute_action(maiden_id, String(res.get("action", "stay")), int(res.get("waypoint", 0)), g)
				if act == "bless":
					_apply_blessing(g, maiden_id)
				_memory.record_fact(maiden_id, "поговорили на опушке", TimeSystem.get_day())
				play_dialogue(g, maiden_id, [{"mood": mood, "text": text}], func() -> void:
					_open_maiden_panel(g, maiden_id))
			else:
				_show_llm_error_toast(g, String(res.get("reason", "")), int(res.get("code", 0)))
				_play_offline_talk(g, maiden_id, trust, blessed_today))
		return

	_play_offline_talk(game, maiden_id, trust, blessed_today)


func _open_chat_window(game: Node, maiden_id: String) -> void:
	if _chat_window == null or not Data.MAIDENS.has(maiden_id):
		return
	_sync_player_snapshot(game)
	var ready: bool = _llm != null and _llm.is_available()
	var unavail_txt: String = MaidenLLMScript.format_error(_llm.get_unavailable_reason() if _llm != null else "unavailable")
	var g_ref: WeakRef = weakref(game)
	_chat_window.open(
		game,
		maiden_id,
		_memory.get_chat(maiden_id, 20),
		_memory.get_last_mood(maiden_id),
		ready,
		unavail_txt,
		_memory.get_pending_suggestion(maiden_id),
		func(player_text: String) -> void:
			var g: Node = g_ref.get_ref() as Node
			if g != null and is_instance_valid(g):
				_send_chat_message(g, maiden_id, player_text),
		func() -> void:
			var g: Node = g_ref.get_ref() as Node
			if g != null and is_instance_valid(g):
				_open_maiden_panel(g, maiden_id)
	)


func _send_chat_message(game: Node, maiden_id: String, player_text: String) -> void:
	var day: int = TimeSystem.get_day()
	var trust: int = get_trust(maiden_id)
	var blessed_today: bool = int(_blessed_day.get(maiden_id, -1)) == day
	_memory.sync_maiden_state(maiden_id, trust, -1, day)
	_memory.record_chat(maiden_id, "player", player_text, day)
	_chat_window.append_message("player", player_text)

	if _llm == null or not _llm.is_available():
		_chat_window.show_error(MaidenLLMScript.format_error(_llm.get_unavailable_reason() if _llm != null else "unavailable"))
		return

	var allow_sugg: bool = _memory.get_pending_suggestion(maiden_id).is_empty()
	var g_ref: WeakRef = weakref(game)
	_llm.request_reply(game, maiden_id, _memory, _ai, trust, blessed_today, func(res: Dictionary) -> void:
		var g: Node = g_ref.get_ref() as Node
		if not bool(res.get("ok", false)):
			var err_txt: String = MaidenLLMScript.format_error(String(res.get("reason", "")), int(res.get("code", 0)))
			if _chat_window != null and _chat_window.is_chat_open():
				_chat_window.show_error(err_txt)
			return
		var mood: String = String(res.get("mood", "neutral"))
		var reply_text: String = String(res.get("text", ""))
		_memory.set_last_mood(maiden_id, mood)
		_memory.record_chat(maiden_id, "maiden", reply_text, TimeSystem.get_day(), mood)
		if g != null and is_instance_valid(g):
			var act: String = _ai.execute_action(maiden_id, String(res.get("action", "stay")), int(res.get("waypoint", 0)), g)
			if act == "bless":
				_apply_blessing(g, maiden_id)
		var sugg: Dictionary = Dictionary(res.get("suggestion", {}))
		if not sugg.is_empty():
			var skind: String = String(sugg.get("kind", ""))
			var stext: String = String(sugg.get("text", ""))
			_memory.set_pending_suggestion(maiden_id, skind, stext, TimeSystem.get_day())
			if _events != null and _events.has_signal(&"maiden_suggestion_offered"):
				_events.emit_signal(&"maiden_suggestion_offered", maiden_id, skind, stext)
		if _chat_window != null and _chat_window.is_chat_open():
			_chat_window.append_message("maiden", reply_text, mood)
			if not sugg.is_empty():
				_chat_window.show_suggestion(sugg)
			_chat_window.finish_waiting()
	, player_text, allow_sugg)


func _show_llm_error_toast(game: Node, reason: String, code: int) -> void:
	if game == null or not game.has_method("show_message"):
		return
	if reason == "bad_json":
		game.show_message("ИИ ответил непонятно — говорю как обычно")
	else:
		game.show_message("ИИ не ответил (%s) — говорю как обычно" % MaidenLLMScript.format_error(reason, code))


func _play_offline_talk(game: Node, maiden_id: String, trust: int, blessed_today: bool) -> void:
	var cfg: Dictionary = Data.MAIDENS[maiden_id]
	var cur_zone: String = String(game.get("current_zone")) if game != null else ""
	var is_indoor: bool = (cur_zone != "" and cur_zone == String(cfg.get("house_zone", "")))
	if is_indoor and cfg.has("home_chats") and not Array(cfg["home_chats"]).is_empty():
		var hchats: Array = cfg["home_chats"]
		var hidx: int = int(_chat_idx.get(maiden_id, 0)) % hchats.size()
		_chat_idx[maiden_id] = hidx + 1
		play_dialogue(game, maiden_id, hchats[hidx], func() -> void:
			_open_maiden_panel(game, maiden_id))
		return
	var idx: int = int(_chat_idx.get(maiden_id, 0))
	_chat_idx[maiden_id] = idx + 1
	var lines: Array = _ai.build_dialogue_lines(game, maiden_id, _memory, trust, blessed_today, idx)
	play_dialogue(game, maiden_id, lines, func() -> void:
		_open_maiden_panel(game, maiden_id))


func _on_maiden_suggestion_accepted(maiden_id: String, _kind: String, text: String) -> void:
	_memory.clear_pending_suggestion(maiden_id)
	_memory.record_fact(maiden_id, "принял совет: %s" % text, TimeSystem.get_day())
	var g: Node = _game_ref.get_ref() as Node if _game_ref != null else null
	if g != null and is_instance_valid(g) and g.has_method("show_message"):
		g.show_message("Совет принят: %s" % text)


func _on_maiden_suggestion_declined(maiden_id: String, kind: String) -> void:
	_memory.clear_pending_suggestion(maiden_id)
	_memory.record_fact(maiden_id, "отложил совет (%s)" % kind, TimeSystem.get_day())


func _on_maiden_hit_requested(maiden_id: String, _from_pos: Vector2) -> void:
	if not Data.MAIDENS.has(maiden_id):
		return
	var day: int = TimeSystem.get_day()
	var already_offended: bool = _memory.get_offended_day(maiden_id) == day
	if not already_offended:
		_trust[maiden_id] = maxi(0, get_trust(maiden_id) - 1)
		_memory.set_offended_day(maiden_id, day)
		_memory.sync_maiden_state(maiden_id, get_trust(maiden_id), -1, day)
		_memory.record_fact(maiden_id, "ударил меня", day)
	_memory.set_last_mood(maiden_id, "serious")
	_ai.retreat_home(maiden_id)
	var g: Node = _game_ref.get_ref() as Node if _game_ref != null else null
	if g != null and is_instance_valid(g):
		var lines: Array = Data.MAIDENS[maiden_id]["offended_chat"] if already_offended else Data.MAIDENS[maiden_id]["hit_react"]
		play_dialogue(g, maiden_id, lines)


func _get_day_state(maiden_id: String, day: int) -> String:
	if _memory.get_offended_day(maiden_id) == day:
		return "Обижена до завтра"
	var gifted: bool = int(_gifted_day.get(maiden_id, -1)) == day
	var blessed: bool = int(_blessed_day.get(maiden_id, -1)) == day
	if gifted and blessed:
		return "Вдохновлена (подарок и благословение)"
	if gifted:
		return "Обрадована подарком"
	if blessed:
		return "Поделилась силой"
	return "Открыта к общению"


func _get_maiden_inventory_summary(maiden_id: String) -> String:
	var cfg: Dictionary = Data.MAIDENS[maiden_id]
	var parts: Array[String] = []
	for si_var: Variant in cfg.get("share_items", []):
		var si: Dictionary = si_var
		var sid: String = String(si.get("id", ""))
		var nm: String = String(Inventory.get_item_info(sid).get("name", sid))
		parts.append("%s ×%d" % [nm, int(si.get("count", 1))])
	var rec: Dictionary = _memory.get_gifts_received(maiden_id)
	var total_gifts: int = 0
	for v: Variant in rec.values():
		total_gifts += int(v)
	if total_gifts > 0:
		parts.append("подарков принято: %d" % total_gifts)
	return ", ".join(parts) if not parts.is_empty() else "пусто"



func _apply_blessing(game: Node, maiden_id: String) -> void:
	var cfg: Dictionary = Data.MAIDENS[maiden_id]
	var day: int = TimeSystem.get_day()
	_blessed_day[maiden_id] = day
	var rew: Dictionary = cfg["blessing_reward"]
	if bool(rew.get("heal_full", false)) and game.has_method("set_player_hp"):
		game.set_player_hp(int(game.get("player_max_hp")))
	var r_item: String = String(rew.get("item", ""))
	var r_cnt: int = int(rew.get("count", 0))
	if r_item != "" and r_cnt > 0:
		Inventory.add_item(r_item, r_cnt)
	_memory.record_fact(maiden_id, "получил %s" % String(cfg["blessing_title"]), day)


func _sync_player_snapshot(game: Node) -> void:
	if game == null:
		return
	var patch: Dictionary = {
		"level": maxi(1, int(game.get("player_level"))),
		"rank": String(game.get("guild_rank_name")),
	}
	var active_sq: String = StoryQuests.get_active_quest_id()
	if active_sq != "":
		patch["story_step"] = active_sq
	_memory.update_player_profile(patch)


func _met_maidens_list() -> Array[String]:
	var out: Array[String] = []
	for mid_var: Variant in Data.MAIDENS.keys():
		if bool(_met.get(String(mid_var), false)):
			out.append(String(mid_var))
	return out


func on_prayer_completed() -> void:
	var day: int = TimeSystem.get_day()
	_memory.update_player_profile({"last_prayer_day": day})
	_memory.record_fact_for_maidens(_met_maidens_list(), "совершил молитву в пути", day)


func _on_monster_killed(monster_id: String, zone_id: String, world_pos: Vector2) -> void:
	var day: int = TimeSystem.get_day()
	if monster_id == "shadow_hound" and zone_id == "hound_forest":
		var luna_pos: Vector2 = _ai.get_actor_pos("luna")
		if luna_pos == Vector2.ZERO:
			var lc: Vector2i = Data.MAIDENS["luna"]["cell"]
			luna_pos = Vector2(lc.x * 32 + 16, lc.y * 32 + 16)
		if world_pos.distance_to(luna_pos) <= 320.0:
			_memory.record_fact("luna", "одолели теневую гончую рядом с привалом", day)
	elif monster_id == "abyss_reaver":
		_memory.record_boss_kill("abyss_reaver")
		_memory.record_fact_for_maidens(_met_maidens_list(), "одолел Жнеца Бездны", day)


func _on_story_quest_completed(quest_id: String, _reward: Dictionary) -> void:
	var q: Dictionary = StoryQuests.get_quest(quest_id)
	if String(q.get("category", "story")) != "story":
		return
	var title: String = String(q.get("title", ""))
	_memory.update_player_profile({"story_step": quest_id})
	_memory.record_fact_for_maidens(_met_maidens_list(),
		("прошёл шаг сюжета «%s»" % title) if title != "" else "продвинулся в деле Печати",
		TimeSystem.get_day())


func _on_guild_rank_up(new_rank: int) -> void:
	var rstr: String = RANK_NAMES[clampi(new_rank, 0, RANK_NAMES.size() - 1)]
	_memory.update_player_profile({"rank": rstr})
	_memory.record_fact_for_maidens(_met_maidens_list(), "получил ранг гильдии %s" % rstr, TimeSystem.get_day())


func get_llm_status() -> Dictionary:
	if _llm == null:
		return {"enabled": false, "base_url": "", "model": "", "has_key": false}
	_llm.load_config()
	return {
		"enabled": bool(_llm.get("_enabled")),
		"base_url": String(_llm.get("_base_url")),
		"model": String(_llm.get("_model")),
		"has_key": String(_llm.get("_api_key")) != "",
	}


func _on_llm_config_save_requested(api_key: String, base_url: String, model: String, enabled: bool) -> void:
	if _llm == null:
		Events.llm_config_saved.emit(false)
		return
	var key_to_save: String = api_key.strip_edges()
	if key_to_save == "":
		key_to_save = String(_llm.get("_api_key"))
	var ok: bool = _llm.save_config(key_to_save, base_url, model, enabled)
	Events.llm_config_saved.emit(ok)


func _on_llm_config_requested() -> void:
	Events.llm_config_loaded.emit(get_llm_status())
