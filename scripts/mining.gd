extends Node

## Система копания dig_stone, добычи рудных узлов, респавна (узлов — 1 день,
## монстров шахты — 7 дней) и света в глубинах. Только через шину Events.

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

var _dig_progress: Dictionary = {}
var _broken_dig: Dictionary = {}
var _deposit_progress: Dictionary = {}
var _depleted: Dictionary = {}
var _depleted_day: Dictionary = {}
var _pickaxe_tier: int = 0 # 0 — кирки в сумке нет
var _current_zone: String = ""
var _current_day_num: int = 1
var _light_time_left: float = 0.0
var _light_source: String = ""
## Бонусы древа навыков (кэш по skill_bonuses_changed).
var _dig_hits_reduce: int = 0
var _torch_duration_pct: float = 0.0
var _ore_chance_add: float = 0.0
var _crystal_bonus_chance: float = 0.0
var _gold_ore_bonus_chance: float = 0.0

func _ready() -> void:
	Events.dig_stone_hit_requested.connect(_on_dig_stone_hit_requested)
	Events.deposit_hit_requested.connect(_on_deposit_hit_requested)
	# Адаптация к живой шине: использование предмета — Events.item_used,
	# сумка — Inventory.inventory_changed; зона — Events.zone_changed.
	Events.item_used.connect(_on_light_item_used)
	Inventory.inventory_changed.connect(_on_inventory_changed)
	Events.day_started.connect(_on_day_started)
	Events.zone_changed.connect(_on_zone_changed)
	Events.save_collect.connect(_on_save_collect)
	Events.load_apply.connect(_on_load_apply)
	Events.skill_bonuses_changed.connect(_on_skill_bonuses_changed)
	# Рука сменилась (кирка надета в слот tool или снята) — пересчитать тир.
	Events.active_hand_changed.connect(_on_active_hand_changed)
	_on_inventory_changed()

func _process(delta: float) -> void:
	if _light_time_left <= 0.0:
		return
	_light_time_left -= delta
	if _light_time_left <= 0.0:
		_light_time_left = 0.0
		Events.mine_light_updated.emit(_current_zone,
			float(DARKNESS.get(_current_zone, 0.0)), 0.0, "", 0.0)

func _on_active_hand_changed(_hand_mode: StringName, _item_id: StringName) -> void:
	_on_inventory_changed()


func _on_inventory_changed() -> void:
	_pickaxe_tier = 0
	var bag: Dictionary = Inventory.get_bag()
	# Кирка считается и из сумки, и из руки (слот tool / оружие):
	# надетая кирка уходит из сумки, но копать ею должно быть можно.
	var owned: Array[String] = []
	for pick_id in ["pickaxe_steel", "pickaxe_iron", "pickaxe_wood"]:
		if bag.has(pick_id) and int(bag[pick_id]) > 0:
			owned.append(pick_id)
	for slot in ["tool", "weapon"]:
		var eq := Inventory.get_equipped(slot)
		if eq != "" and not owned.has(eq):
			owned.append(eq)
	for pick_id in ["pickaxe_steel", "pickaxe_iron", "pickaxe_wood"]:
		if owned.has(pick_id):
			_pickaxe_tier = {"pickaxe_wood": 1, "pickaxe_iron": 2, "pickaxe_steel": 3}[pick_id]
			break


func _on_zone_changed(_from_zone: String, to_zone: String) -> void:
	_current_zone = to_zone


## Разбита ли клетка dig_stone (main не ставит узел и не держит стену).
func is_dig_broken(zone_id: String, cell: Vector2i) -> bool:
	return _broken_dig.has("%s:%s" % [zone_id, str(cell)])

func _on_skill_bonuses_changed(bonuses: Dictionary) -> void:
	_dig_hits_reduce = int(float(bonuses.get(&"dig_hits_reduce", 0.0)))
	_torch_duration_pct = float(bonuses.get(&"torch_duration_pct", 0.0))
	_ore_chance_add = float(bonuses.get(&"ore_chance_add", 0.0))
	_crystal_bonus_chance = float(bonuses.get(&"crystal_bonus_chance", 0.0))
	_gold_ore_bonus_chance = float(bonuses.get(&"gold_ore_bonus_chance", 0.0))


func _on_dig_stone_hit_requested(zone_id: String, cell: Vector2i) -> void:
	var key: String = "%s:%s" % [zone_id, str(cell)]
	if _broken_dig.has(key):
		return
	var layer: int = _layer_for_cell(zone_id, cell)
	var spec: Dictionary = DIG_LAYERS[layer]
	if _pickaxe_tier < int(spec["pickaxe_tier"]):
		Events.mining_rejected.emit("need_better_pickaxe")
		return
	var hits_needed: int = int(spec["hits"])
	if _pickaxe_tier > int(spec["pickaxe_tier"]):
		hits_needed = maxi(1, hits_needed - 2)
	# Бонус древа dig_hits_reduce: минус удары по камню и узлам (минимум 1).
	hits_needed = maxi(1, hits_needed - _dig_hits_reduce)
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
		# Бонус древа складывается с базовым шансом; clampf держит шанс
		# в [0, 1] — без него сумма бонусов (до +0.49) могла превысить 1.0.
		var skill_bonus := 0.0
		match item_id:
			"ore":
				skill_bonus = _ore_chance_add
			"crystal":
				skill_bonus = _crystal_bonus_chance
			"gold_ore":
				skill_bonus = _gold_ore_bonus_chance
		if randf() <= clampf(float(bonus[item_id]) + skill_bonus, 0.0, 1.0):
			loot[item_id] = loot.get(item_id, 0) + 1
	for item_id in loot.keys():
		Events.item_gain_requested.emit(item_id, loot[item_id], &"dig_stone")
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
	var deposit_hits: int = maxi(1, int(spec["hits"]) - _dig_hits_reduce)
	var hits_left: int = int(_deposit_progress.get(key, deposit_hits)) - 1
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
		Events.item_gain_requested.emit(item_id, loot[item_id], &"mining")
	Events.deposit_harvested.emit(zone_id, deposit_type, cell, loot)

func _on_light_item_used(item_id: String) -> void:
	if not LIGHT_ITEMS.has(item_id):
		return
	_light_source = item_id
	# Длительность света: бонус древа torch_duration_pct продлевает горение.
	_light_time_left = float(LIGHT_ITEMS[item_id]["duration_sec"]) * (1.0 + _torch_duration_pct)
	Events.mine_light_updated.emit(
		_current_zone, float(DARKNESS.get(_current_zone, 0.0)),
		float(LIGHT_ITEMS[item_id]["radius_mult"]), item_id, _light_time_left
	)

func _on_day_started(day: int) -> void:
	_current_day_num = day
	for key in _depleted.keys():
		if day - int(_depleted_day[key]) >= DEPOSIT_RESPAWN_DAYS:
			_depleted.erase(key)
			_depleted_day.erase(key)
	Events.deposits_respawned.emit(day)
	# Респавн монстров НЕ дублируем: им владеет ZoneState (main регистрирует
	# спавны каждой зоны, монстры возвращаются через 7 дней во всех зонах).

## Слой камня — по КЛЕТКЕ, не по зоне: карта v2 режет зоны пополам
## (mine_depths: восток — слой 1, остальное — 2; mine_depth_4: бока — 2,
## центр и спуск — 3). Группы клеток сверены с картой при проверке v2.
## Публичный доступ к слою копаемого камня (main.gd выбирает текстуру
## dig_stone_1/2/3 нового арта по слою клетки).
func dig_layer_for(zone_id: String, cell: Vector2i) -> int:
	return _layer_for_cell(zone_id, cell)


func _layer_for_cell(zone_id: String, cell: Vector2i) -> int:
	match zone_id:
		"mine":
			return 1
		"mine_depths":
			return 1 if Rect2i(88, 37, 1, 3).has_point(cell) else 2
		"mine_depth_3":
			return 2
		"mine_depth_4":
			if Rect2i(46, 6, 3, 2).has_point(cell) or Rect2i(46, 46, 3, 2).has_point(cell):
				return 3
			return 2
		"mine_depth_5":
			return 3
	return 1

func _current_day() -> int:
	return _current_day_num


func _on_save_collect(data: Dictionary) -> void:
	data["mining"] = save_data()


func _on_load_apply(data: Dictionary) -> void:
	load_data(data.get("mining", {}))
	# Счётчик дней синхронизируем с сейвом: TimeSystem.load_data сигнал
	# day_started не шлёт, без этого _current_day() отставал до следующего утра.
	if data.has("game_day"):
		_current_day_num = maxi(1, int(data.get("game_day", _current_day_num)))

func save_data() -> Dictionary:
	return {
		"broken_dig": _broken_dig.duplicate(true),
		"depleted": _depleted.duplicate(true),
		"depleted_day": _depleted_day.duplicate(true),
		# Частичные удары переживают save/load (bugfix part1 п.2): без этих
		# ключей недобитый камень/узел после загрузки снова требовал полных hits.
		"dig_progress": _dig_progress.duplicate(true),
		"deposit_progress": _deposit_progress.duplicate(true),
	}

func load_data(data: Dictionary) -> void:
	_broken_dig = (data.get("broken_dig", {}) as Dictionary).duplicate(true)
	_depleted = (data.get("depleted", {}) as Dictionary).duplicate(true)
	_depleted_day = (data.get("depleted_day", {}) as Dictionary).duplicate(true)
	_dig_progress = (data.get("dig_progress", {}) as Dictionary).duplicate(true)
	_deposit_progress = (data.get("deposit_progress", {}) as Dictionary).duplicate(true)
