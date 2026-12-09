## Живой класс — scripts/forest_maidens.gd (class_name ForestMaidensSystem). Здесь class_name снят, чтобы не было дубля в кэше классов.
extends Node

## Контроллер лесных монстро-дев: спавн в лесных зонах, диалоги со сменой PNG-эмоций
## на каждой реплике, доверие (0..5), 1 подарок и 1 благословение в игровой день.
## Совместим с DialogWindow2, GuildCardUI, Inventory, TimeSystem и пультами Events.

const Data := ForestMaidensData
const MAX_TRUST: int = 5
const INTERACT_RADIUS_PX: float = 72.0

var _met: Dictionary = {}             # maiden_id -> bool
var _trust: Dictionary = {}           # maiden_id -> int (0..5)
var _chat_idx: Dictionary = {}        # maiden_id -> int
var _gifted_day: Dictionary = {}      # maiden_id -> int (игровой день)
var _blessed_day: Dictionary = {}     # maiden_id -> int (игровой день)
var _spawned_nodes: Array[Node2D] = []


func _ready() -> void:
	_connect_events()


func get_trust(maiden_id: String) -> int:
	return clampi(int(_trust.get(maiden_id, 0)), 0, MAX_TRUST)


## Спавнит лесных монстро-дев, закреплённых за текущей зоной (вызывать в main.gd внутри load_zone).
func spawn_for_zone(game: Node, zone_id: String) -> void:
	clear_spawned()
	var world_node: Node = game.get("world") as Node
	if world_node == null:
		return

	for mid_var: Variant in Data.MAIDENS.keys():
		var mid: String = String(mid_var)
		var cfg: Dictionary = Data.MAIDENS[mid]
		if String(cfg["zone"]) != zone_id:
			continue

		var body := StaticBody2D.new()
		body.name = "ForestMaiden_" + mid
		body.add_to_group("forest_maidens")
		body.set_meta("maiden_id", mid)
		var cell: Vector2i = cfg["cell"]
		body.position = game.cell_center(cell) if game.has_method("cell_center") else Vector2(cell.x * 32 + 16, cell.y * 32 + 16)
		body.z_index = 10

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

		# Лёгкое живое «дыхание» спрайта на опушке
		var tw := body.create_tween().set_loops()
		var base_sc: Vector2 = spr.scale
		tw.tween_property(spr, "scale", Vector2(base_sc.x * 1.03, base_sc.y * 0.97), 1.35).set_trans(Tween.TRANS_SINE)
		tw.tween_property(spr, "scale", Vector2(base_sc.x * 0.98, base_sc.y * 1.02), 1.35).set_trans(Tween.TRANS_SINE)

		world_node.add_child(body)
		_spawned_nodes.append(body)


func clear_spawned() -> void:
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
	if not bool(_met.get(maiden_id, false)):
		_met[maiden_id] = true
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
	var trust: int = get_trust(maiden_id)
	var stars: String = "★".repeat(trust) + "☆".repeat(MAX_TRUST - trust)
	var subtitle: String = "%s • Доверие: %s (%d/%d)" % [String(cfg["title"]), stars, trust, MAX_TRUST]
	hud.open_npc_panel(String(cfg["full_label"]), subtitle, func() -> Array:
		return _build_panel_actions(game, maiden_id))


func _build_panel_actions(game: Node, maiden_id: String) -> Array:
	var cfg: Dictionary = Data.MAIDENS[maiden_id]
	var day: int = TimeSystem.get_day()
	var trust: int = get_trust(maiden_id)
	var actions: Array = []

	# 1) Живой разговор со сменой PNG-эмоций на каждой фразе
	actions.append({
		"label": "Поговорить с %s — свежие новости леса и советы путнику" % String(cfg["name"]),
		"disabled": false,
		"action": func() -> void:
			_close_hud_panel(game)
			var chats: Array = cfg["chats"]
			var idx: int = int(_chat_idx.get(maiden_id, 0)) % chats.size()
			_chat_idx[maiden_id] = idx + 1
			play_dialogue(game, maiden_id, chats[idx], func() -> void:
				_open_maiden_panel(game, maiden_id)),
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
			_blessed_day[maiden_id] = TimeSystem.get_day()
			var rew: Dictionary = cfg["blessing_reward"]
			if bool(rew.get("heal_full", false)) and game.has_method("set_player_hp"):
				game.set_player_hp(int(game.get("player_max_hp")))
			var r_item: String = String(rew.get("item", ""))
			var r_cnt: int = int(rew.get("count", 0))
			if r_item != "" and r_cnt > 0:
				Inventory.add_item(r_item, r_cnt)
			_close_hud_panel(game)
			play_dialogue(game, maiden_id, cfg["blessing_chat"], func() -> void:
				var hud_n: Node = game.get("hud") as Node
				if hud_n != null and hud_n.has_method("refresh"):
					hud_n.refresh()),
	})

	# 4) Особая история о Печати и прошлом Осколья (открывается с доверия 3+)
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
	dlg2.show_dialogue(formatted, func() -> void:
		if game.has_method("set_ui_open"):
			game.set_ui_open(false)
		if on_done.is_valid():
			on_done.call())


func save_data() -> Dictionary:
	return {
		"met": _met.duplicate(),
		"trust": _trust.duplicate(),
		"chat_idx": _chat_idx.duplicate(),
		"gifted_day": _gifted_day.duplicate(),
		"blessed_day": _blessed_day.duplicate(),
	}


func load_data(data: Dictionary) -> void:
	_met = Dictionary(data.get("met", {})).duplicate()
	_trust = Dictionary(data.get("trust", {})).duplicate()
	_chat_idx = Dictionary(data.get("chat_idx", {})).duplicate()
	_gifted_day = Dictionary(data.get("gifted_day", {})).duplicate()
	_blessed_day = Dictionary(data.get("blessed_day", {})).duplicate()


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

	plate.resized.connect(func() -> void:
		plate.position = Vector2(-plate.size.x * 0.5, -52.0))
	plate.position = Vector2(-56.0, -52.0)
	return plate


func _connect_events() -> void:
	var events := get_node_or_null("/root/Events")
	if events == null:
		return
	if events.has_signal(&"save_collect"):
		events.connect(&"save_collect", func(bucket: Dictionary) -> void:
			bucket["forest_maidens"] = save_data())
	if events.has_signal(&"load_apply"):
		events.connect(&"load_apply", func(bucket: Dictionary) -> void:
			if bucket.has("forest_maidens"):
				load_data(Dictionary(bucket["forest_maidens"])))
