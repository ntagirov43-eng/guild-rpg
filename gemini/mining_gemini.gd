class_name MiningSystem
extends Node

## Система копания dig_stone, добычи рудных узлов, респавна (узлов — 1 день,
## монстров шахты — 2 дня) и света в глубинах. Только через шину Events.

const DIG_LAYERS: Dictionary = {
	1: {"pickaxe_tier": 1, "hits": 3, "stone_min": 1, "stone_max": 2,
		"bonus": {
			"mine": {"ore": 0.20},
			"mine_depths": {"ore": 0.30},
		}},
	2: {"pickaxe_tier": 2, "hits": 5, "stone_min": 2, "stone_max": 3,
		"bonus": {
			"mine_depths": {"ore": 0.35, "crystal": 0.12},
			"mine_depth_3": {"ore": 0.40, "crystal": 0.20, "gold_ore": 0.08},
			"mine_depth_4": {"ore": 0.30, "crystal": 0.30, "gold_ore": 0.15},
		}},
	3: {"pickaxe_tier": 3, "hits": 7, "stone_min": 3, "stone_max": 4,
		"bonus": {
			"mine_depth_4": {"crystal": 0.35, "gold_ore": 0.25},
			"mine_depth_5": {"crystal": 0.40, "gold_ore": 0.35},
		}},
}

const DEPOSITS: Dictionary = {
	"stone_node": {"pickaxe_tier": 1, "hits": 3, "loot": {"stone": [2, 3]}},
	"ore_rock": {"pickaxe_tier": 1, "hits": 4, "loot": {"ore": [1, 2]}},
	"crystal_node": {"pickaxe_tier": 1, "hits": 5, "loot": {"crystal": [1, 2]}},
	"gold_ore_node": {"pickaxe_tier": 2, "hits": 6, "loot": {"gold_ore": [1, 2]}},
}

const DARKNESS: Dictionary = {
	"mine": 0.35, "mine_depths": 0.55, "mine_depth_3": 0.72,
	"mine_depth_4": 0.85, "mine_depth_5": 0.92,
}

const LIGHT_ITEMS: Dictionary = {
	"torch_resin": {"duration_sec": 480.0, "radius_mult": 1.25},
	"lantern_miner": {"duration_sec": 1200.0, "radius_mult": 2.0},
	"elixir_deepsight": {"duration_sec": 300.0, "radius_mult": 1.0},
}

const DEPOSIT_RESPAWN_DAYS: int = 1
const MONSTER_RESPAWN_DAYS: int = 2

var _dig_progress: Dictionary = {}
var _broken_dig: Dictionary = {}
var _deposit_progress: Dictionary = {}
var _depleted: Dictionary = {}
var _depleted_day: Dictionary = {}
var _monster_respawn_day: Dictionary = {}
var _pickaxe_tier: int = 1
var _light_time_left: float = 0.0
var _light_source: String = ""

func _ready() -> void:
	Events.dig_stone_hit_requested.connect(_on_dig_stone_hit_requested)
	Events.deposit_hit_requested.connect(_on_deposit_hit_requested)
	Events.light_item_used.connect(_on_light_item_used)
	Events.inventory_synced.connect(_on_inventory_synced)
	Events.day_started.connect(_on_day_started)

func _process(delta: float) -> void:
	if _light_time_left <= 0.0:
		return
	_light_time_left -= delta
	if _light_time_left <= 0.0:
		_light_time_left = 0.0
		Events.mine_light_updated.emit("", 0.0, 0.0, "", 0.0)

func _on_inventory_synced(bag: Dictionary) -> void:
	_pickaxe_tier = 1
	for pick_id in ["pickaxe_steel", "pickaxe_iron", "pickaxe_wood"]:
		if bag.has(pick_id) and int(bag[pick_id]) > 0:
			_pickaxe_tier = {"pickaxe_wood": 1, "pickaxe_iron": 2, "pickaxe_steel": 3}[pick_id]
			break

func _on_dig_stone_hit_requested(zone_id: String, cell: Vector2i) -> void:
	var key: String = "%s:%s" % [zone_id, str(cell)]
	if _broken_dig.has(key):
		return
	var layer: int = _layer_for_zone(zone_id)
	var spec: Dictionary = DIG_LAYERS[layer]
	if _pickaxe_tier < int(spec["pickaxe_tier"]):
		Events.mining_rejected.emit("need_better_pickaxe")
		return
	var hits_needed: int = int(spec["hits"])
	if _pickaxe_tier > int(spec["pickaxe_tier"]):
		hits_needed = maxi(1, hits_needed - 2)
	var hits_left: int = int(_dig_progress.get(key, hits_needed)) - 1
	if hits_left > 0:
		_dig_progress[key] = hits_left
		Events.dig_stone_damaged.emit(zone_id, cell, hits_left, hits_needed)
		return
	_dig_progress.erase(key)
	_broken_dig[key] = true
	var loot: Dictionary = {"stone": randi_range(int(spec["stone_min"]), int(spec["stone_max"]))}
	var bonus: Dictionary = (spec["bonus"] as Dictionary).get(zone_id, {})
	for item_id in bonus.keys():
		if randf() <= float(bonus[item_id]):
			loot[item_id] = loot.get(item_id, 0) + 1
	for item_id in loot.keys():
		Events.inventory_add_requested.emit(item_id, loot[item_id], "dig_stone")
	Events.dig_stone_broken.emit(zone_id, cell, loot)

func _on_deposit_hit_requested(zone_id: String, deposit_type: String, cell: Vector2i) -> void:
	if not DEPOSITS.has(deposit_type):
		return
	var key: String = "%s:%s:%s" % [zone_id, deposit_type, str(cell)]
	if _depleted.has(key):
		return
	var spec: Dictionary = DEPOSITS[deposit_type]
	if _pickaxe_tier < int(spec["pickaxe_tier"]):
		Events.mining_rejected.emit("need_better_pickaxe")
		return
	var hits_left: int = int(_deposit_progress.get(key, int(spec["hits"]))) - 1
	if hits_left > 0:
		_deposit_progress[key] = hits_left
		return
	_deposit_progress.erase(key)
	_depleted[key] = true
	_depleted_day[key] = _current_day()
	var loot: Dictionary = {}
	for item_id in (spec["loot"] as Dictionary).keys():
		var span: Array = (spec["loot"] as Dictionary)[item_id]
		loot[item_id] = randi_range(int(span[0]), int(span[1]))
	for item_id in loot.keys():
		Events.inventory_add_requested.emit(item_id, loot[item_id], "mining")
	Events.deposit_harvested.emit(zone_id, deposit_type, cell, loot)

func _on_light_item_used(item_id: String) -> void:
	if not LIGHT_ITEMS.has(item_id):
		return
	_light_source = item_id
	_light_time_left = float(LIGHT_ITEMS[item_id]["duration_sec"])
	Events.mine_light_updated.emit(
		"", float(DARKNESS.get("", 0.0)), float(LIGHT_ITEMS[item_id]["radius_mult"]), item_id, _light_time_left
	)

func _on_day_started(day: int) -> void:
	for key in _depleted.keys():
		if day - int(_depleted_day[key]) >= DEPOSIT_RESPAWN_DAYS:
			_depleted.erase(key)
			_depleted_day.erase(key)
	Events.deposits_respawned.emit(day)
	for zone_id in _monster_respawn_day.keys():
		if day - int(_monster_respawn_day[zone_id]) >= MONSTER_RESPAWN_DAYS:
			Events.monsters_respawned.emit(zone_id, day)
			_monster_respawn_day.erase(zone_id)

func _layer_for_zone(zone_id: String) -> int:
	match zone_id:
		"mine", "mine_depths":
			return 1
		"mine_depth_3", "mine_depth_4":
			return 2
		"mine_depth_5":
			return 3
	return 1

func _current_day() -> int:
	return 10

func save_data() -> Dictionary:
	return {
		"broken_dig": _broken_dig.duplicate(true),
		"depleted": _depleted.duplicate(true),
		"depleted_day": _depleted_day.duplicate(true),
	}

func load_data(data: Dictionary) -> void:
	_broken_dig = (data.get("broken_dig", {}) as Dictionary).duplicate(true)
	_depleted = (data.get("depleted", {}) as Dictionary).duplicate(true)
	_depleted_day = (data.get("depleted_day", {}) as Dictionary).duplicate(true)
