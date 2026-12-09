class_name TreeChoppingSystem
extends Node

## Рубка живых деревьев в лесных зонах вместо искусственных пней wood_node.
## Требует топор в руке (tool_axe или steel_axe). Общение строго через шину Events.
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
const PROTECTED_ZONES: Array[StringName] = [&"village"]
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
	_connect_events()


func is_tree_felled(zone_id: StringName, cell: Vector2i) -> bool:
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


func _connect_events() -> void:
	var events := _get_events()
	if events == null:
		return
	_safe_connect(events, &"tree_hit_requested", _on_tree_hit_requested)
	_safe_connect(events, &"active_hand_changed", _on_active_hand_changed)
	_safe_connect(events, &"skill_bonuses_changed", _on_skill_bonuses_changed)
	_safe_connect(events, &"day_started", _on_day_started)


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
		_emit(&"trees_regrown", [_current_day])


func _on_tree_hit_requested(zone_id: StringName, cell: Vector2i, tree_type: StringName) -> void:
	if PROTECTED_ZONES.has(zone_id):
		_emit(&"tree_chop_rejected", ["В деревне Осколье рубить деревья запрещено."])
		return
	if not CHOPPABLE_TREES.has(tree_type):
		return
	if is_tree_felled(zone_id, cell):
		return
	if not AXE_HITS.has(_active_hand_item):
		_emit(&"tree_chop_rejected", ["Возьми топор в руку, чтобы рубить лес."])
		return

	var key := _cell_key(zone_id, cell)
	var reduce := int(round(float(_bonuses.get(&"dig_hits_reduce", 0.0))))
	var max_hits := maxi(1, int(AXE_HITS[_active_hand_item]) - reduce)
	var hits_left := int(_tree_hits.get(key, max_hits)) - 1
	if hits_left > 0:
		_tree_hits[key] = hits_left
		_emit(&"tree_damaged", [zone_id, cell, hits_left, max_hits])
		return

	_tree_hits.erase(key)
	_felled_trees[key] = _current_day + REGROW_DAYS
	var qty := _rng.randi_range(1, 3)
	if _rng.randf() <= clampf(float(_bonuses.get(&"wood_stone_bonus_chance", 0.0)), 0.0, 1.0):
		qty += 1
	_emit(&"inventory_add_requested", [&"wood", qty, &"tree_chop"])
	_emit(&"tree_felled", [zone_id, cell, qty])


func _cell_key(zone_id: StringName, cell: Vector2i) -> String:
	return "%s:%d,%d" % [String(zone_id), cell.x, cell.y]


func _get_events() -> Node:
	return get_node_or_null("/root/Events")


func _safe_connect(events: Node, sig: StringName, cb: Callable) -> void:
	if events.has_signal(sig) and not events.is_connected(sig, cb):
		events.connect(sig, cb)


func _emit(sig: StringName, args: Array) -> void:
	var events := _get_events()
	if events == null or not events.has_signal(sig):
		return
	events.callv(&"emit_signal", [sig] + args)