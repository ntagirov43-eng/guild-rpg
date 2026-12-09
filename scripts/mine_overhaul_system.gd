class_name MineOverhaulSystem
extends Node

## Обновление 5 уровней шахты (mine..mine_depth_5), gloam_grove и abyss_rift:
## - 24 глубинные рудные жилы под 100 новых руд (Часть 5) с авто-привязкой к полу пещер;
## - Крит-добыча («Удачный скол» x2) + ядовитые газовые карманы (связка с PoisonSystem);
## - Шахтёрские фонари и кристальное освещение ключевых развилок 5 ярусов.

const TEX_ROCK_TAN: Texture2D = preload("res://assets/sprites_new/objects/rock_tan.png")
const TEX_GOLD_ROCK: Texture2D = preload("res://assets/sprites_new/objects/gold_rock.png")
const TEX_CRYSTAL: Texture2D = preload("res://assets/sprites_new/objects/crystal.png")
const TEX_LANTERN: Texture2D = preload("res://assets/sprites_new/objects/lantern.png")
const INTERACT_RADIUS_PX: float = 76.0

const DEEP_VEIN_TYPES: Dictionary = {
	"vein_deep_iron": {
		"title": "Глубинная железная жила",
		"min_pick_tier": 2,
		"hits": 4,
		"groups": ["deep_iron", "crystal"],
		"tex": "rock",
		"tint": Color(0.62, 0.68, 0.84, 1.0),
		"gas_chance": 0.0,
	},
	"vein_deep_venom": {
		"title": "Ядовитый рудный карман",
		"min_pick_tier": 3,
		"hits": 4,
		"groups": ["venom"],
		"tex": "crystal",
		"tint": Color(0.40, 0.96, 0.44, 1.0),
		"gas_chance": 0.40,
	},
	"vein_deep_basalt": {
		"title": "Базальтово-магмовая жила",
		"min_pick_tier": 3,
		"hits": 5,
		"groups": ["basalt", "deep_iron"],
		"tex": "rock",
		"tint": Color(1.00, 0.54, 0.30, 1.0),
		"gas_chance": 0.0,
	},
	"vein_deep_mithril": {
		"title": "Мифриловая жила глубин",
		"min_pick_tier": 4,
		"hits": 5,
		"groups": ["mithril", "crystal"],
		"tex": "crystal",
		"tint": Color(0.66, 0.88, 1.00, 1.0),
		"gas_chance": 0.0,
	},
	"vein_deep_gold": {
		"title": "Жила Золотого дна",
		"min_pick_tier": 4,
		"hits": 5,
		"groups": ["gold_deep", "seal"],
		"tex": "gold",
		"tint": Color(1.00, 0.84, 0.34, 1.0),
		"gas_chance": 0.0,
	},
	"vein_deep_abyss": {
		"title": "Жила Разлома и Печати",
		"min_pick_tier": 5,
		"hits": 6,
		"groups": ["abyss", "obsidian", "seal"],
		"tex": "crystal",
		"tint": Color(0.84, 0.36, 1.00, 1.0),
		"gas_chance": 0.25,
	},
}

## 24 глубинные жилы по ярусам шахты, Сумеречной роще и Разлому Бездны.
const MINE_DEEP_VEINS: Dictionary = {
	"mine_depths": [
		{"id": "md_d1", "type": "vein_deep_iron", "cell": Vector2i(16, 16)},
		{"id": "md_d2", "type": "vein_deep_venom", "cell": Vector2i(76, 16)},
		{"id": "md_d3", "type": "vein_deep_iron", "cell": Vector2i(44, 12)},
	],
	"mine_depth_3": [
		{"id": "m3_d1", "type": "vein_deep_iron", "cell": Vector2i(20, 44)},
		{"id": "m3_d2", "type": "vein_deep_venom", "cell": Vector2i(48, 36)},
		{"id": "m3_d3", "type": "vein_deep_basalt", "cell": Vector2i(74, 30)},
		{"id": "m3_d4", "type": "vein_deep_gold", "cell": Vector2i(86, 26)},
	],
	"mine_depth_4": [
		{"id": "m4_d1", "type": "vein_deep_basalt", "cell": Vector2i(20, 40)},
		{"id": "m4_d2", "type": "vein_deep_mithril", "cell": Vector2i(47, 20)},
		{"id": "m4_d3", "type": "vein_deep_venom", "cell": Vector2i(76, 40)},
		{"id": "m4_d4", "type": "vein_deep_mithril", "cell": Vector2i(48, 48)},
		{"id": "m4_d5", "type": "vein_deep_gold", "cell": Vector2i(14, 48)},
	],
	"mine_depth_5": [
		{"id": "m5_d1", "type": "vein_deep_gold", "cell": Vector2i(44, 14)},
		{"id": "m5_d2", "type": "vein_deep_mithril", "cell": Vector2i(20, 36)},
		{"id": "m5_d3", "type": "vein_deep_gold", "cell": Vector2i(76, 36)},
		{"id": "m5_d4", "type": "vein_deep_abyss", "cell": Vector2i(48, 38)},
		{"id": "m5_d5", "type": "vein_deep_basalt", "cell": Vector2i(48, 56)},
	],
	"gloam_grove": [
		{"id": "gg_d1", "type": "vein_deep_mithril", "cell": Vector2i(20, 18)},
		{"id": "gg_d2", "type": "vein_deep_venom", "cell": Vector2i(74, 20)},
		{"id": "gg_d3", "type": "vein_deep_iron", "cell": Vector2i(22, 54)},
	],
	"abyss_rift": [
		{"id": "ar_d1", "type": "vein_deep_abyss", "cell": Vector2i(32, 16)},
		{"id": "ar_d2", "type": "vein_deep_abyss", "cell": Vector2i(32, 56)},
		{"id": "ar_d3", "type": "vein_deep_gold", "cell": Vector2i(72, 8)},
		{"id": "ar_d4", "type": "vein_deep_abyss", "cell": Vector2i(72, 64)},
	],
}

## Фонари и подсветка ключевых развилок всех 5 уровней шахты.
const MINE_LANTERNS: Dictionary = {
	"mine": [Vector2i(47, 64), Vector2i(47, 36), Vector2i(19, 36), Vector2i(75, 36)],
	"mine_depths": [Vector2i(47, 64), Vector2i(47, 40), Vector2i(47, 14)],
	"mine_depth_3": [Vector2i(47, 64), Vector2i(47, 36), Vector2i(22, 42), Vector2i(74, 28)],
	"mine_depth_4": [Vector2i(47, 64), Vector2i(47, 36), Vector2i(47, 18)],
	"mine_depth_5": [Vector2i(47, 64), Vector2i(47, 38), Vector2i(47, 12)],
}

var _game: Node = null
var _depleted_day: Dictionary = {}
var _nodes: Array[Node2D] = []
var _decor_nodes: Array[Node2D] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	var events := get_node_or_null("/root/Events")
	if events != null:
		if events.has_signal(&"day_started"):
			events.connect(&"day_started", func(_d: int) -> void: _depleted_day.clear())
		if events.has_signal(&"save_collect"):
			events.connect(&"save_collect", func(d: Dictionary) -> void: d["mine_deep_depleted"] = _depleted_day.duplicate())
		if events.has_signal(&"load_apply"):
			events.connect(&"load_apply", func(d: Dictionary) -> void:
				_depleted_day = Dictionary(d.get("mine_deep_depleted", {})).duplicate())
		if events.has_signal(&"new_game_started"):
			events.connect(&"new_game_started", func() -> void: _depleted_day.clear())


func spawn_for_zone(game: Node, zone_id: String) -> void:
	_game = game
	clear_spawned()
	var world_node: Node = game.get("world") as Node
	if world_node == null:
		return

	var is_cave: bool = game.get("CAVE_ZONES") is Array and Array(game.get("CAVE_ZONES")).has(zone_id)
	var floors: Dictionary = game._road_cells(zone_id) if (is_cave and game.has_method("_road_cells")) else {}
	var walls: Dictionary = game.get("_grid_walls") if game.get("_grid_walls") is Dictionary else {}

	# 1) Освещение и шахтёрские фонари развилок на всех 5 ярусах шахты
	if MINE_LANTERNS.has(zone_id):
		var light_col: Color = Color(1.0, 0.80, 0.48) if zone_id in ["mine", "mine_depths"] else Color(0.52, 0.84, 1.0)
		for raw_cell: Variant in MINE_LANTERNS[zone_id]:
			var lcell: Vector2i = raw_cell
			if is_cave:
				lcell = _snap_to_floor(lcell, floors, walls)
			var lantern := _create_mine_lantern(game, lcell, light_col)
			world_node.add_child(lantern)
			_decor_nodes.append(lantern)

	# 2) Глубинные рудные жилы
	if not MINE_DEEP_VEINS.has(zone_id):
		return
	var today: int = TimeSystem.get_day()
	for entry_var: Variant in MINE_DEEP_VEINS[zone_id]:
		var entry: Dictionary = entry_var
		var uid: String = zone_id + ":" + String(entry["id"])
		if int(_depleted_day.get(uid, -1)) == today:
			continue
		var vtype: String = String(entry["type"])
		var cfg: Dictionary = DEEP_VEIN_TYPES[vtype]
		var cell: Vector2i = entry["cell"]
		if is_cave:
			cell = _snap_to_floor(cell, floors, walls)
		var vein := _create_deep_vein(game, uid, vtype, cfg, cell)
		world_node.add_child(vein)
		_nodes.append(vein)


func clear_spawned() -> void:
	for n: Node2D in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	for d: Node2D in _decor_nodes:
		if is_instance_valid(d):
			d.queue_free()
	_decor_nodes.clear()


func try_mine_near(game: Node, player_pos: Vector2) -> bool:
	var best: Node2D = null
	var best_dist: float = INTERACT_RADIUS_PX
	for n: Node2D in _nodes:
		if not is_instance_valid(n):
			continue
		var dist: float = player_pos.distance_to(n.global_position)
		if dist <= best_dist:
			best_dist = dist
			best = n
	if best == null:
		return false
	_hit_deep_vein(game, best)
	return true


func _hit_deep_vein(game: Node, vein: Node2D) -> void:
	var vtype: String = String(vein.get_meta("vein_type"))
	var cfg: Dictionary = DEEP_VEIN_TYPES[vtype]
	var need_tier: int = int(cfg["min_pick_tier"])
	var pick: Dictionary = _best_pickaxe()

	if int(pick["tier"]) < need_tier:
		_msg(game, "Для «%s» нужна кирка тира %d+ (у вас: %d)." % [String(cfg["title"]), need_tier, int(pick["tier"])])
		return

	if game.has_method("play_gather_sound"):
		game.play_gather_sound("crystal")

	var hits_left: int = int(vein.get_meta("hits_left")) - 1
	vein.set_meta("hits_left", hits_left)

	var spr := vein.get_node_or_null("VeinSprite") as Sprite2D
	if spr != null:
		var tw := vein.create_tween()
		tw.tween_property(spr, "scale", Vector2(1.02, 0.74), 0.06)
		tw.tween_property(spr, "scale", Vector2(0.92, 0.92), 0.12)

	if hits_left > 0:
		_msg(game, "%s — осталось ударов: %d." % [String(cfg["title"]), hits_left])
		return

	# Жила вскрыта!
	var uid: String = String(vein.get_meta("vein_uid"))
	_depleted_day[uid] = TimeSystem.get_day()
	var zone_id: String = String(game.get("current_zone"))

	var pool: Array[String] = _ores_for_deep_vein(zone_id, Array(cfg["groups"]), int(pick["tier"]))
	if pool.is_empty():
		pool.append("crystal")

	var crit_chance: float = 0.20 + float(pick["rare_chance"])
	var is_crit: bool = _rng.randf() < crit_chance
	var base_qty: int = _rng.randi_range(1, 2) + int(pick["yield_bonus"]) + CatalogCraftUpgradesPack.get_upgrade_int("mining_yield_bonus")
	var final_qty: int = base_qty * 2 if is_crit else base_qty

	var main_ore: String = pool[_rng.randi() % pool.size()]
	Inventory.add_item(main_ore, final_qty)
	var parts: Array[String] = ["%s ×%d" % [_item_name(main_ore), final_qty]]

	if pool.size() > 1 and _rng.randf() < (0.40 + float(pick["rare_chance"])):
		var extra_ore: String = pool[_rng.randi() % pool.size()]
		Inventory.add_item(extra_ore, 1)
		parts.append("%s ×1" % _item_name(extra_ore))

	var prefix: String = "Удачный скол (×2)! " if is_crit else "Добыто из глубинной жилы: "
	_msg(game, prefix + ", ".join(parts) + "!")

	# Ядовитый газовый карман при вскрытии ядовитых/безднных жил
	var gas_ch: float = float(cfg.get("gas_chance", 0.0))
	if gas_ch > 0.0 and _rng.randf() < gas_ch:
		var ps: Node = game.get("poison_system") as Node
		if ps != null and ps.has_method("apply_poison_to_hero"):
			if ps.apply_poison_to_hero(4.0, 6.0, 1, "Ядовитый газ шахты"):
				_msg(game, "Из трещины вырвался ядовитый газ! Вы отравлены.")

	var h: Node = game.get("hud") as Node
	if h != null and h.has_method("refresh"):
		h.refresh()

	_nodes.erase(vein)
	vein.queue_free()


func _ores_for_deep_vein(zone_id: String, groups: Array, pick_tier: int) -> Array[String]:
	var out: Array[String] = []
	for row_var: Variant in CatalogOresDeepPack.RAW_DEEP_ORES:
		var row: Array = row_var
		if int(row[4]) <= pick_tier and groups.has(String(row[5])):
			if Array(row[6]).has(zone_id):
				out.append(String(row[0]))
	if out.is_empty():
		for row_var: Variant in CatalogOresDeepPack.RAW_DEEP_ORES:
			var row: Array = row_var
			if int(row[4]) <= pick_tier and groups.has(String(row[5])):
				out.append(String(row[0]))
	return out


func _best_pickaxe() -> Dictionary:
	var best: Dictionary = {"tier": 0, "yield_bonus": 0, "rare_chance": 0.0}
	var ids: Array[String] = []
	var eq_t: String = Inventory.get_equipped("tool")
	if eq_t != "":
		ids.append(eq_t)
	for id_var: Variant in Inventory.get_bag().keys():
		if Inventory.get_count(String(id_var)) > 0:
			ids.append(String(id_var))

	for cid: String in ids:
		var t: int = 0
		var yb: int = 0
		var rc: float = 0.0
		match cid:
			"pickaxe_wood": t = 1
			"pickaxe_iron": t = 2
			"pickaxe_steel": t = 3
			_:
				var m: Dictionary = ItemCatalogCore.get_item_meta(cid)
				if String(m.get("category", "")) == "pickaxe":
					var st: Dictionary = m.get("stats", {})
					t = int(st.get("tool_tier", 1))
					yb = int(st.get("yield_bonus", 0))
					rc = float(m.get("rare_ore_chance", 0.0))
		if t > int(best["tier"]) or (t == int(best["tier"]) and yb > int(best["yield_bonus"])):
			best = {"tier": t, "yield_bonus": yb, "rare_chance": rc}
	return best


func _create_deep_vein(game: Node, uid: String, vtype: String, cfg: Dictionary, cell: Vector2i) -> Node2D:
	var body := StaticBody2D.new()
	body.name = "DeepVein_" + uid.replace(":", "_")
	body.position = game.cell_center(cell) if game.has_method("cell_center") else Vector2(cell.x * 32 + 16, cell.y * 32 + 16)
	body.set_meta("vein_uid", uid)
	body.set_meta("vein_type", vtype)
	body.set_meta("hits_left", int(cfg["hits"]))

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(26, 18)
	col.shape = rect
	col.position = Vector2(0, -6)
	body.add_child(col)

	var spr := Sprite2D.new()
	spr.name = "VeinSprite"
	var tk: String = String(cfg["tex"])
	spr.texture = TEX_GOLD_ROCK if tk == "gold" else (TEX_CRYSTAL if tk == "crystal" else TEX_ROCK_TAN)
	spr.scale = Vector2(0.92, 0.92)
	spr.position = Vector2(0, -14)
	spr.modulate = Color(cfg["tint"])
	body.add_child(spr)

	var light := PointLight2D.new()
	light.texture = GuildData.light_texture()
	light.color = Color(cfg["tint"])
	light.energy = 0.45
	light.texture_scale = 2.0
	light.position = Vector2(0, -14)
	body.add_child(light)

	var lbl := Label.new()
	lbl.text = "%s [T%d]" % [String(cfg["title"]), int(cfg["min_pick_tier"])]
	lbl.position = Vector2(-100, -48)
	lbl.size = Vector2(200, 20)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(cfg["tint"]).lightened(0.30))
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.95))
	lbl.add_theme_constant_override("outline_size", 3)
	body.add_child(lbl)
	return body


func _create_mine_lantern(game: Node, cell: Vector2i, col: Color) -> Node2D:
	var holder := Node2D.new()
	holder.position = game.cell_center(cell) if game.has_method("cell_center") else Vector2(cell.x * 32 + 16, cell.y * 32 + 16)
	var spr := Sprite2D.new()
	spr.texture = TEX_LANTERN
	spr.scale = Vector2(0.85, 0.85)
	spr.position = Vector2(0, -16)
	holder.add_child(spr)
	var light := PointLight2D.new()
	light.texture = GuildData.light_texture()
	light.color = col
	light.energy = 0.58
	light.texture_scale = 3.1
	light.position = Vector2(0, -28)
	holder.add_child(light)
	return holder


func _snap_to_floor(target: Vector2i, floors: Dictionary, walls: Dictionary) -> Vector2i:
	if floors.has(target) and not walls.has(target):
		return target
	var best: Vector2i = target
	var best_d: float = 1e9
	for c_var: Variant in floors.keys():
		var c: Vector2i = c_var
		if walls.has(c) or c.y <= 3 or c.y >= 68:
			continue
		var d: float = Vector2(c).distance_to(Vector2(target))
		if d < best_d:
			best_d = d
			best = c
	return best


func _item_name(item_id: String) -> String:
	return String(Inventory.get_item_info(item_id).get("name", item_id))


func _msg(game: Node, text: String) -> void:
	if game != null and game.has_method("show_message"):
		game.show_message(text)
