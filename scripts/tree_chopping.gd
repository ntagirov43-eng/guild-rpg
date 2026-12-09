extends Node

## Рубка живых деревьев в лесных зонах вместо искусственных пней wood_node.
## Адаптация gemini/tree_chopping_part1_gemini.gd к живой шине Events:
## сейв/загрузка — через save_collect/load_apply (ключ "tree_chopping"),
## как у Mining; день берётся из day_started, топор — из active_hand_changed
## (с запасным чтением Inventory.get_equipped("tool"/"weapon")).
##
## Входящие сигналы Events:
##   tree_hit_requested(zone_id: StringName, cell: Vector2i, tree_type: StringName)
##   active_hand_changed(hand_mode: StringName, item_id: StringName)
##   skill_bonuses_changed(bonuses: Dictionary)
##   day_started(day: int)
##
## Исходящие сигналы Events:
##   tree_damaged(zone_id: StringName, cell: Vector2i, hits_left: int, max_hits: int)
##   tree_felled(zone_id: StringName, cell: Vector2i, wood_amount: int)
##   tree_chop_rejected(reason: String)
##   trees_regrown(day: int)
##   inventory_add_requested(item_id: StringName, count: int, source: StringName)

const CHOPPABLE_TREES: Array[StringName] = [
	&"tree_leafy_whole",
	&"tree_pine_whole",
	&"tree_gloam_whole",
]
const PROTECTED_ZONES: Array[StringName] = [&"village", &"stoneford_village"]
const REGROW_DAYS: int = 1

const AXE_HITS: Dictionary = {
	&"tool_axe": 3,
	&"steel_axe": 2,
}

var _current_day: int = 1
var _active_hand_item: StringName = &""
var _bonuses: Dictionary = {}
var _felled_trees: Dictionary = {}  # "zone:x,y" -> int (день отрастания)
var _tree_hits: Dictionary = {}     # "zone:x,y" -> int
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	Events.tree_hit_requested.connect(_on_tree_hit_requested)
	Events.active_hand_changed.connect(_on_active_hand_changed)
	Events.skill_bonuses_changed.connect(_on_skill_bonuses_changed)
	Events.day_started.connect(_on_day_started)
	Events.save_collect.connect(_on_save_collect)
	Events.load_apply.connect(_on_load_apply)


func is_tree_felled(zone_id: String, cell: Vector2i) -> bool:
	var key := _cell_key(zone_id, cell)
	return _felled_trees.has(key) and int(_felled_trees[key]) > _current_day


func save_data() -> Dictionary:
	return {
		"current_day": _current_day,
		"felled_trees": _felled_trees.duplicate(),
	}


func load_data(data: Dictionary) -> void:
	_current_day = maxi(1, int(data.get("current_day", 1)))
	_felled_trees = Dictionary(data.get("felled_trees", {})).duplicate()
	_tree_hits.clear()


func _on_save_collect(data: Dictionary) -> void:
	data["tree_chopping"] = save_data()


func _on_load_apply(data: Dictionary) -> void:
	load_data(data.get("tree_chopping", {}))


func _on_active_hand_changed(_hand_mode: StringName, item_id: StringName) -> void:
	_active_hand_item = item_id


func _on_skill_bonuses_changed(bonuses: Dictionary) -> void:
	_bonuses = bonuses.duplicate(true)


func _on_day_started(day: int) -> void:
	var target_day := maxi(1, day) if day > 0 else (_current_day + 1)
	if target_day <= _current_day:
		return
	_current_day = target_day
	var regrown := false
	for key: Variant in _felled_trees.keys():
		if int(_felled_trees[key]) <= _current_day:
			_felled_trees.erase(key)
			regrown = true
	if regrown:
		Events.trees_regrown.emit(_current_day)


func _on_tree_hit_requested(zone_id: String, cell: Vector2i, tree_type: StringName) -> void:
	if PROTECTED_ZONES.has(StringName(zone_id)):
		Events.tree_chop_rejected.emit("В деревне Осколье рубить деревья запрещено.")
		return
	if not CHOPPABLE_TREES.has(StringName(tree_type)):
		return
	if is_tree_felled(zone_id, cell):
		return
	var hand := _active_hand_item
	if hand == StringName(""):
		# Запасной путь: рука не объявлялась (загрузка сейва до первого
		# переключения экипировки) — читаем слоты напрямую.
		hand = StringName(Inventory.get_equipped("tool"))
		if hand == StringName(""):
			hand = StringName(Inventory.get_equipped("weapon"))
	if not AXE_HITS.has(hand):
		Events.tree_chop_rejected.emit("Возьми топор в руку, чтобы рубить лес.")
		return

	var key := _cell_key(zone_id, cell)
	var reduce := int(round(float(_bonuses.get(&"dig_hits_reduce", 0.0))))
	var max_hits := maxi(1, int(AXE_HITS[hand]) - reduce)
	var hits_left := int(_tree_hits.get(key, max_hits)) - 1
	if hits_left > 0:
		_tree_hits[key] = hits_left
		Events.tree_damaged.emit(zone_id, cell, hits_left, max_hits)
		return

	_tree_hits.erase(key)
	_felled_trees[key] = _current_day + REGROW_DAYS
	var qty := _rng.randi_range(1, 3)
	if _rng.randf() <= clampf(float(_bonuses.get(&"wood_stone_bonus_chance", 0.0)), 0.0, 1.0):
		qty += 1
	Events.inventory_add_requested.emit(&"wood", qty, &"tree_chop")
	Events.tree_felled.emit(zone_id, cell, qty)


func _cell_key(zone_id: String, cell: Vector2i) -> String:
	return "%s:%d,%d" % [zone_id, cell.x, cell.y]
