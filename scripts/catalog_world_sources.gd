class_name CatalogWorldSources
extends Node

## Источники новых ресурсов на карте (20 богатых рудных жил в 5 зонах),
## побочная добыча с dig_stone/узлов и выпадение новых предметов с 6 видов монстров.
## Не трогает Data.DEPOSITS (137 базовых узлов из BRIEF v2cfbaa остаются неизменными).

const TEX_ROCK_TAN: Texture2D = preload("res://assets/sprites_new/objects/rock_tan.png")
const TEX_GOLD_ROCK: Texture2D = preload("res://assets/sprites_new/objects/gold_rock.png")
const TEX_CRYSTAL: Texture2D = preload("res://assets/sprites_new/objects/crystal.png")
const INTERACT_RADIUS_PX: float = 74.0

## Типы богатых рудных жил на карте: тир кирки, удары, цвет и группы руд из CatalogOresSurfacePack.
const VEIN_TYPES: Dictionary = {
	"vein_iron_copper": {
		"title": "Богатая железо-медная жила",
		"min_pick_tier": 1,
		"hits": 3,
		"groups": ["iron", "copper"],
		"tex": "rock",
		"tint": Color(0.95, 0.68, 0.50, 1.0),
	},
	"vein_tin_bronze": {
		"title": "Оловянно-бронзовая жила",
		"min_pick_tier": 1,
		"hits": 3,
		"groups": ["tin", "copper"],
		"tex": "rock",
		"tint": Color(0.84, 0.86, 0.72, 1.0),
	},
	"vein_coal_sulfur": {
		"title": "Угольно-серный пласт",
		"min_pick_tier": 1,
		"hits": 3,
		"groups": ["coal_sulfur", "lead_zinc"],
		"tex": "rock",
		"tint": Color(0.96, 0.88, 0.40, 1.0),
	},
	"vein_cobalt_nickel": {
		"title": "Кобальто-никелевая жила",
		"min_pick_tier": 2,
		"hits": 4,
		"groups": ["nickel_cobalt", "alloy_steel"],
		"tex": "crystal",
		"tint": Color(0.46, 0.76, 1.00, 1.0),
	},
	"vein_silver_alloy": {
		"title": "Серебряно-стальная жила",
		"min_pick_tier": 2,
		"hits": 4,
		"groups": ["silver", "alloy_steel"],
		"tex": "crystal",
		"tint": Color(0.90, 0.96, 1.00, 1.0),
	},
	"vein_titan_gold": {
		"title": "Титаново-золотая жила",
		"min_pick_tier": 3,
		"hits": 5,
		"groups": ["titan_tungsten", "gold_rare"],
		"tex": "gold",
		"tint": Color(1.00, 0.84, 0.42, 1.0),
	},
}

## Размещение 20 новых рудных источников на карте по зонам BRIEF v2cfbaa.
## В пещерных зонах (mine..mine_depth_3) при спавне выполняется авто-привязка к ближайшей свободной клетке пола.
const WORLD_VEINS: Dictionary = {
	"north_forest_2": [
		{"id": "nf2_v1", "type": "vein_iron_copper", "cell": Vector2i(24, 24)},
		{"id": "nf2_v2", "type": "vein_coal_sulfur", "cell": Vector2i(27, 26)},
		{"id": "nf2_v3", "type": "vein_tin_bronze", "cell": Vector2i(70, 16)},
	],
	"ash_wastes": [
		{"id": "ash_v1", "type": "vein_iron_copper", "cell": Vector2i(14, 18)},
		{"id": "ash_v2", "type": "vein_coal_sulfur", "cell": Vector2i(17, 21)},
		{"id": "ash_v3", "type": "vein_tin_bronze", "cell": Vector2i(44, 16)},
		{"id": "ash_v4", "type": "vein_coal_sulfur", "cell": Vector2i(84, 48)},
	],
	"mine": [
		{"id": "m1_v1", "type": "vein_iron_copper", "cell": Vector2i(24, 12)},
		{"id": "m1_v2", "type": "vein_tin_bronze", "cell": Vector2i(23, 60)},
		{"id": "m1_v3", "type": "vein_coal_sulfur", "cell": Vector2i(42, 65)},
		{"id": "m1_v4", "type": "vein_cobalt_nickel", "cell": Vector2i(83, 21)},
		{"id": "m1_v5", "type": "vein_silver_alloy", "cell": Vector2i(72, 56)},
	],
	"mine_depths": [
		{"id": "m2_v1", "type": "vein_cobalt_nickel", "cell": Vector2i(10, 30)},
		{"id": "m2_v2", "type": "vein_silver_alloy", "cell": Vector2i(11, 39)},
		{"id": "m2_v3", "type": "vein_cobalt_nickel", "cell": Vector2i(85, 30)},
		{"id": "m2_v4", "type": "vein_silver_alloy", "cell": Vector2i(84, 39)},
	],
	"mine_depth_3": [
		{"id": "m3_v1", "type": "vein_cobalt_nickel", "cell": Vector2i(21, 22)},
		{"id": "m3_v2", "type": "vein_silver_alloy", "cell": Vector2i(48, 22)},
		{"id": "m3_v3", "type": "vein_titan_gold", "cell": Vector2i(76, 18)},
		{"id": "m3_v4", "type": "vein_titan_gold", "cell": Vector2i(48, 56)},
	],
}

## Таблица выпадения новых предметов с 6 монстров паспорта (шансы — доли 0..1).
const MONSTER_EXTRA_DROPS: Dictionary = {
	"shadow_hound": [
		{"id": "ore_bog_iron", "chance": 0.25, "min": 1, "max": 2},
		{"id": "wpn_thorn_knife", "chance": 0.05, "min": 1, "max": 1},
		{"id": "arm_boar_helm", "chance": 0.05, "min": 1, "max": 1},
		{"id": "axe_fang_notched", "chance": 0.03, "min": 1, "max": 1},
	],
	"ash_crawler": [
		{"id": "ore_ash_iron", "chance": 0.40, "min": 1, "max": 2},
		{"id": "ore_native_sulfur", "chance": 0.30, "min": 1, "max": 2},
		{"id": "ore_cinnabar_mild", "chance": 0.14, "min": 1, "max": 1},
		{"id": "wpn_viper_dagger", "chance": 0.06, "min": 1, "max": 1},
		{"id": "arm_crawler_carapace", "chance": 0.04, "min": 1, "max": 1},
		{"id": "pick_venom_tip", "chance": 0.04, "min": 1, "max": 1},
	],
	"gloam_stalker": [
		{"id": "ore_native_silver", "chance": 0.30, "min": 1, "max": 2},
		{"id": "ore_moon_silver", "chance": 0.14, "min": 1, "max": 1},
		{"id": "wpn_stalker_claws", "chance": 0.05, "min": 1, "max": 1},
		{"id": "arm_stalker_jerkin", "chance": 0.05, "min": 1, "max": 1},
		{"id": "axe_gloam_blade", "chance": 0.04, "min": 1, "max": 1},
	],
	"crystal_golem": [
		{"id": "ore_cobaltite", "chance": 0.45, "min": 1, "max": 2},
		{"id": "ore_chromite", "chance": 0.35, "min": 1, "max": 2},
		{"id": "ore_wolframite", "chance": 0.20, "min": 1, "max": 1},
		{"id": "arm_crystal_crown", "chance": 0.04, "min": 1, "max": 1},
		{"id": "pick_crystal_edge", "chance": 0.05, "min": 1, "max": 1},
		{"id": "wpn_golem_crusher", "chance": 0.03, "min": 1, "max": 1},
	],
	"dread_miner": [
		{"id": "ore_quartz_gold", "chance": 0.42, "min": 1, "max": 2},
		{"id": "ore_ilmenite", "chance": 0.36, "min": 1, "max": 2},
		{"id": "ore_electrum_rich", "chance": 0.20, "min": 1, "max": 1},
		{"id": "pick_dread_miner", "chance": 0.06, "min": 1, "max": 1},
		{"id": "wpn_ash_warhammer", "chance": 0.05, "min": 1, "max": 1},
		{"id": "arm_cobalt_cuirass", "chance": 0.04, "min": 1, "max": 1},
	],
	"abyss_reaver": [
		{"id": "ore_electrum_rich", "chance": 0.85, "min": 2, "max": 3},
		{"id": "ore_sylvanite", "chance": 0.70, "min": 1, "max": 2},
		{"id": "wpn_abyss_halberd", "chance": 0.16, "min": 1, "max": 1},
		{"id": "arm_abyss_mantle", "chance": 0.16, "min": 1, "max": 1},
		{"id": "pick_abyss_spike", "chance": 0.14, "min": 1, "max": 1},
		{"id": "axe_abyss_lumber", "chance": 0.14, "min": 1, "max": 1},
	],
}

var _game: Node = null
var _depleted_day: Dictionary = {} # vein_uid -> day (int)
var _nodes: Array[Node2D] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_connect_events()


func bind(game: Node) -> void:
	_game = game


## Спавнит богатые рудные жилы текущей зоны (вызывать в main.load_zone после _build_zone_objects).
func spawn_for_zone(game: Node, zone_id: String) -> void:
	_game = game
	clear_spawned()
	var world_node: Node = game.get("world") as Node
	if world_node == null or not WORLD_VEINS.has(zone_id):
		return

	var today: int = TimeSystem.get_day()
	var is_cave: bool = game.get("CAVE_ZONES") is Array and Array(game.get("CAVE_ZONES")).has(zone_id)
	var floors: Dictionary = game._road_cells(zone_id) if (is_cave and game.has_method("_road_cells")) else {}
	var walls: Dictionary = game.get("_grid_walls") if game.get("_grid_walls") is Dictionary else {}

	for entry_var: Variant in WORLD_VEINS[zone_id]:
		var entry: Dictionary = entry_var
		var uid: String = zone_id + ":" + String(entry["id"])
		if int(_depleted_day.get(uid, -1)) == today:
			continue

		var vtype: String = String(entry["type"])
		var cfg: Dictionary = VEIN_TYPES[vtype]
		var cell: Vector2i = entry["cell"]
		if is_cave:
			cell = _ensure_cave_floor_cell(cell, floors, walls)

		var node := _create_vein_node(game, uid, vtype, cfg, cell)
		world_node.add_child(node)
		_nodes.append(node)


func clear_spawned() -> void:
	for n: Node2D in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()


## Вызывать из player.try_action / main.try_interact — проверяет удар киркой по ближайшей богатой жиле.
func try_mine_near(game: Node, player_pos: Vector2) -> bool:
	var best: Node2D = null
	var best_dist: float = INTERACT_RADIUS_PX
	for n: Node2D in _nodes:
		if not is_instance_valid(n):
			continue
		var d: float = player_pos.distance_to(n.global_position)
		if d <= best_dist:
			best_dist = d
			best = n
	if best == null:
		return false

	_hit_vein(game, best)
	return true


func _hit_vein(game: Node, vein: Node2D) -> void:
	var vtype: String = String(vein.get_meta("vein_type"))
	var cfg: Dictionary = VEIN_TYPES[vtype]
	var need_tier: int = int(cfg["min_pick_tier"])
	var pick_info: Dictionary = _find_best_pickaxe()

	if int(pick_info["tier"]) < need_tier:
		if game.has_method("show_message"):
			game.show_message("Для «%s» нужна кирка тира %d+ (у вас: %d)." % [
				String(cfg["title"]), need_tier, int(pick_info["tier"])])
		return

	if game.has_method("play_gather_sound"):
		game.play_gather_sound("ore")

	var hits_left: int = int(vein.get_meta("hits_left")) - 1
	vein.set_meta("hits_left", hits_left)

	# Лёгкая встряска жилы при ударе
	var spr := vein.get_node_or_null("VeinSprite") as Sprite2D
	if spr != null:
		var tw := vein.create_tween()
		tw.tween_property(spr, "scale", Vector2(0.95, 0.72), 0.06)
		tw.tween_property(spr, "scale", Vector2(0.85, 0.85), 0.12)

	if hits_left > 0:
		if game.has_method("show_message"):
			game.show_message("%s — осталось ударов: %d." % [String(cfg["title"]), hits_left])
		return

	# Жила выработана: выдаём 1..3 единицы руды из её групп + бонусы кирки и улучшений
	var uid: String = String(vein.get_meta("vein_uid"))
	_depleted_day[uid] = TimeSystem.get_day()
	var zone_id: String = String(game.get("current_zone"))
	var pick_tier: int = int(pick_info["tier"])
	var bonus_yield: int = int(pick_info["yield_bonus"]) + CatalogCraftUpgradesPack.get_upgrade_int("mining_yield_bonus")
	var rare_ch: float = float(pick_info["rare_chance"]) + CatalogCraftUpgradesPack.get_upgrade_float("rare_ore_chance")

	var pool: Array[String] = _ores_for_vein(zone_id, Array(cfg["groups"]), pick_tier)
	if pool.is_empty():
		pool.append("ore")

	var primary_id: String = pool[_rng.randi() % pool.size()]
	var qty: int = _rng.randi_range(1, 2) + bonus_yield
	Inventory.add_item(primary_id, qty)
	var parts: Array[String] = ["%s ×%d" % [_item_name(primary_id), qty]]

	# Шанс отколоть вторую редкую руду из этой же жилы
	if pool.size() > 1 and _rng.randf() < (0.35 + rare_ch):
		var rare_id: String = pool[_rng.randi() % pool.size()]
		Inventory.add_item(rare_id, 1)
		parts.append("%s ×1" % _item_name(rare_id))

	if game.has_method("show_message"):
		game.show_message("Добыто из жилы: %s!" % ", ".join(parts))
	var hud_n: Node = game.get("hud") as Node
	if hud_n != null and hud_n.has_method("refresh"):
		hud_n.refresh()

	_nodes.erase(vein)
	vein.queue_free()


## Ищет лучшую кирку героя (в слоте tool или в сумке) среди базовых и 40 новых.
func _find_best_pickaxe() -> Dictionary:
	var best: Dictionary = {"id": "", "tier": 0, "yield_bonus": 0, "rare_chance": 0.0}
	var candidates: Array[String] = []
	var eq_tool: String = Inventory.get_equipped("tool")
	if eq_tool != "":
		candidates.append(eq_tool)
	for id_var: Variant in Inventory.get_bag().keys():
		var cid: String = String(id_var)
		if Inventory.get_count(cid) > 0:
			candidates.append(cid)

	for cid: String in candidates:
		var tier_val: int = 0
		var y_bonus: int = 0
		var r_ch: float = 0.0
		match cid:
			"pickaxe_wood": tier_val = 1
			"pickaxe_iron": tier_val = 2
			"pickaxe_steel": tier_val = 3
			_:
				var meta: Dictionary = ItemCatalogCore.get_item_meta(cid)
				if String(meta.get("category", "")) == "pickaxe":
					var st: Dictionary = meta.get("stats", {})
					tier_val = int(st.get("tool_tier", 1))
					y_bonus = int(st.get("yield_bonus", 0))
					r_ch = float(meta.get("rare_ore_chance", 0.0))
		if tier_val > int(best["tier"]) or (tier_val == int(best["tier"]) and y_bonus > int(best["yield_bonus"])):
			best = {"id": cid, "tier": tier_val, "yield_bonus": y_bonus, "rare_chance": r_ch}
	return best


func _ores_for_vein(zone_id: String, groups: Array, pick_tier: int) -> Array[String]:
	var out: Array[String] = []
	for row_var: Variant in CatalogOresSurfacePack.RAW_ORES:
		var row: Array = row_var
		if int(row[4]) <= pick_tier and groups.has(String(row[5])):
			if Array(row[6]).has(zone_id):
				out.append(String(row[0]))
	if out.is_empty():
		for row_var: Variant in CatalogOresSurfacePack.RAW_ORES:
			var row: Array = row_var
			if int(row[4]) <= pick_tier and groups.has(String(row[5])):
				out.append(String(row[0]))
	return out


func _create_vein_node(game: Node, uid: String, vtype: String, cfg: Dictionary, cell: Vector2i) -> Node2D:
	var body := StaticBody2D.new()
	body.name = "RichVein_" + uid.replace(":", "_")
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
	var t_key: String = String(cfg["tex"])
	spr.texture = TEX_GOLD_ROCK if t_key == "gold" else (TEX_CRYSTAL if t_key == "crystal" else TEX_ROCK_TAN)
	spr.scale = Vector2(0.85, 0.85)
	spr.position = Vector2(0, -14)
	spr.modulate = Color(cfg["tint"])
	body.add_child(spr)

	var lbl := Label.new()
	lbl.text = "%s [T%d]" % [String(cfg["title"]), int(cfg["min_pick_tier"])]
	lbl.position = Vector2(-95, -46)
	lbl.size = Vector2(190, 20)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(cfg["tint"]).lightened(0.35))
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.95))
	lbl.add_theme_constant_override("outline_size", 3)
	body.add_child(lbl)
	return body


func _ensure_cave_floor_cell(target: Vector2i, floors: Dictionary, walls: Dictionary) -> Vector2i:
	if floors.has(target) and not walls.has(target):
		return target
	var best: Vector2i = target
	var best_d: float = 1e9
	for cell_var: Variant in floors.keys():
		var c: Vector2i = cell_var
		if walls.has(c) or c.y <= 3 or c.y >= 68:
			continue
		var d: float = Vector2(c).distance_to(Vector2(target))
		if d < best_d:
			best_d = d
			best = c
	return best


# ---------------------------------------------------------------- Побочная добыча и лут с монстров
func _connect_events() -> void:
	var events := get_node_or_null("/root/Events")
	if events == null:
		return
	if events.has_signal(&"dig_stone_broken"):
		events.connect(&"dig_stone_broken", _on_dig_stone_broken)
	if events.has_signal(&"monster_killed"):
		events.connect(&"monster_killed", _on_monster_killed)
	if events.has_signal(&"day_started"):
		events.connect(&"day_started", func(_d: int) -> void: _depleted_day.clear())
	if events.has_signal(&"tree_felled"):
		events.connect(&"tree_felled", _on_tree_felled)
	if events.has_signal(&"new_game_started"):
		events.connect(&"new_game_started", func() -> void: _depleted_day.clear())
	if events.has_signal(&"save_collect"):
		events.connect(&"save_collect", func(bucket: Dictionary) -> void:
			bucket["rich_veins_depleted"] = _depleted_day.duplicate())
	if events.has_signal(&"load_apply"):
		events.connect(&"load_apply", func(bucket: Dictionary) -> void:
			_depleted_day = Dictionary(bucket.get("rich_veins_depleted", {})).duplicate())


## При разбитии любого dig_stone в шахте с шансом 45% (+ улучшение геологов) откалывается 1 новая руда.
func _on_dig_stone_broken(zone_id: String, _cell: Vector2i, _loot: Dictionary) -> void:
	var pick_info: Dictionary = _find_best_pickaxe()
	var chance: float = minf(1.0, 0.45 + float(pick_info["rare_chance"]) + CatalogCraftUpgradesPack.get_upgrade_float("rare_ore_chance"))
	if _rng.randf() > chance:
		return
	var pickaxe_tier: int = maxi(1, int(pick_info["tier"]))
	var ores: Array[String] = []
	for ore_id in CatalogOresSurfacePack.get_ores_for_zone(zone_id, pickaxe_tier):
		var id: String = String(ore_id)
		if not ores.has(id):
			ores.append(id)
	for ore_id in CatalogOresDeepPack.get_deep_ores_for_zone(zone_id, pickaxe_tier):
		var id: String = String(ore_id)
		if not ores.has(id):
			ores.append(id)
	if ores.is_empty():
		return
	var bonus_ore: String = ores[_rng.randi() % ores.size()]
	Inventory.add_item(bonus_ore, 1)
	if _game != null and _game.has_method("show_message"):
		_game.show_message("В породе найдена редкая жила: +1 %s!" % _item_name(bonus_ore))


## Улучшение лесоруба (upgrade_lumber_wedge) и топоры с yield_bonus дают дополнительную древесину.
func _on_tree_felled(_zone_id: String, _cell: Vector2i, _wood_amount: int) -> void:
	var extra_wood: int = CatalogCraftUpgradesPack.get_upgrade_int("wood_yield_bonus")
	var tool_id: String = Inventory.get_equipped("tool")
	var meta: Dictionary = ItemCatalogCore.get_item_meta(tool_id)
	if String(meta.get("category", "")) == "axe":
		extra_wood += int(Dictionary(meta.get("stats", {})).get("yield_bonus", 0))
	if extra_wood > 0:
		Inventory.add_item("wood", extra_wood)


## Выпадение новых руд и редкого снаряжения с 6 видов монстров.
func _on_monster_killed(monster_id: String, _zone_id: String, _world_pos: Vector2) -> void:
	var entries: Array = MONSTER_EXTRA_DROPS.get(monster_id, [])
	if entries.is_empty():
		return
	var got_names: Array[String] = []
	for e_var: Variant in entries:
		var e: Dictionary = e_var
		if _rng.randf() <= float(e["chance"]):
			var item_id: String = String(e["id"])
			var qty: int = _rng.randi_range(int(e["min"]), int(e["max"]))
			if Inventory.add_item(item_id, qty):
				got_names.append("+%d %s" % [qty, _item_name(item_id)])
	if not got_names.is_empty() and _game != null and _game.has_method("show_message"):
		_game.show_message("Дополнительная добыча: %s" % ", ".join(got_names))


func _item_name(item_id: String) -> String:
	return String(Inventory.get_item_info(item_id).get("name", item_id))
