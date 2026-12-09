class_name PoisonSystem
extends Node

## Статус «Отравленный» для героя и монстров.
## Стаки (1..5), тики раз в 0.5 с, сопротивление яду, противоядия и очистка при смене зоны.

signal hero_poison_changed(stacks: int, time_left: float, dps: float)
signal target_poisoned(target_id: String, stacks: int, duration: float)
signal target_cured(target_id: String, reason: StringName)

const MAX_STACKS: int = 5
const TICK_INTERVAL: float = 0.5
const MAX_RESIST: float = 0.85

## Какие предметы из сумки снимают или ослабляют отравление при Events.item_used.
## stacks_removed = -1 означает полное снятие всех стаков.
const CURE_ITEMS: Dictionary = {
	"herb": 1,
	"health_potion": 2,
	"greater_potion": -1,
	"potion_hp_greater": -1,
	"antidote_herb": -1,
	"antidote_elixir": -1,
}

var _hero_poison: Dictionary = {}      # {stacks, remaining, dps, source}
var _monster_poisons: Dictionary = {}  # instance_id (int) -> {node, stacks, remaining, dps, source}
var _tick_accum: float = 0.0
var _hero_resist_provider: Callable = Callable()


func _ready() -> void:
	# При паузе игры (меню/диалог) яд НЕ тикает.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_connect_events()


## Позволяет main.gd передать расчёт сопротивления героя яду (0.0..0.85) из брони и навыков.
func set_hero_resist_provider(provider: Callable) -> void:
	_hero_resist_provider = provider


func is_hero_poisoned() -> bool:
	return not _hero_poison.is_empty() and int(_hero_poison.get("stacks", 0)) > 0


func get_hero_poison_info() -> Dictionary:
	return _hero_poison.duplicate()


func get_hero_status_text() -> String:
	if not is_hero_poisoned():
		return ""
	return "Отравлен ×%d (%.0fс)" % [
		int(_hero_poison["stacks"]),
		ceilf(float(_hero_poison["remaining"])),
	]


## Накладывает отравление на героя с учётом сопротивления.
func apply_poison_to_hero(dps: float = 3.0, duration: float = 5.0, stacks_add: int = 1, source: String = "Яд") -> bool:
	if not Progress.is_alive() or dps <= 0.0 or duration <= 0.0 or stacks_add <= 0:
		return false
	var resist: float = _get_hero_resist()
	if resist >= 0.99:
		return false

	var eff_dur: float = maxf(1.0, duration * (1.0 - resist * 0.5))
	var eff_dps: float = maxf(1.0, dps * (1.0 - resist))

	if _hero_poison.is_empty():
		_hero_poison = {
			"stacks": mini(MAX_STACKS, stacks_add),
			"remaining": eff_dur,
			"dps": eff_dps,
			"source": source,
		}
	else:
		_hero_poison["stacks"] = mini(MAX_STACKS, int(_hero_poison["stacks"]) + stacks_add)
		_hero_poison["remaining"] = maxf(float(_hero_poison["remaining"]), eff_dur)
		_hero_poison["dps"] = maxf(float(_hero_poison["dps"]), eff_dps)
		if source != "":
			_hero_poison["source"] = source

	hero_poison_changed.emit(int(_hero_poison["stacks"]), float(_hero_poison["remaining"]), float(_hero_poison["dps"]))
	target_poisoned.emit("hero", int(_hero_poison["stacks"]), float(_hero_poison["remaining"]))
	return true


## Снимает указанное число стаков яда с героя (-1 = полностью).
func cure_hero(stacks_to_remove: int = -1, reason: StringName = &"cure") -> void:
	if _hero_poison.is_empty():
		return
	if stacks_to_remove < 0 or int(_hero_poison["stacks"]) <= stacks_to_remove:
		_hero_poison.clear()
		hero_poison_changed.emit(0, 0.0, 0.0)
		target_cured.emit("hero", reason)
	else:
		_hero_poison["stacks"] = int(_hero_poison["stacks"]) - stacks_to_remove
		hero_poison_changed.emit(int(_hero_poison["stacks"]), float(_hero_poison["remaining"]), float(_hero_poison["dps"]))


## Накладывает отравление на монстра (например, от ядовитого оружия из Части 2).
func apply_poison_to_monster(monster: Node, dps: float = 4.0, duration: float = 5.0, stacks_add: int = 1) -> bool:
	if monster == null or not is_instance_valid(monster) or bool(monster.get("is_dead")):
		return false
	if dps <= 0.0 or duration <= 0.0 or stacks_add <= 0:
		return false

	var iid: int = monster.get_instance_id()
	if _monster_poisons.has(iid):
		var rec: Dictionary = _monster_poisons[iid]
		rec["stacks"] = mini(MAX_STACKS, int(rec["stacks"]) + stacks_add)
		rec["remaining"] = maxf(float(rec["remaining"]), duration)
		rec["dps"] = maxf(float(rec["dps"]), dps)
	else:
		_monster_poisons[iid] = {
			"node": monster,
			"stacks": mini(MAX_STACKS, stacks_add),
			"remaining": duration,
			"dps": dps,
		}
	target_poisoned.emit(String(monster.get("monster_id")), int(_monster_poisons[iid]["stacks"]), duration)
	return true


func clear_all() -> void:
	if not _hero_poison.is_empty():
		_hero_poison.clear()
		hero_poison_changed.emit(0, 0.0, 0.0)
	_monster_poisons.clear()
	_tick_accum = 0.0


func _process(delta: float) -> void:
	if _hero_poison.is_empty() and _monster_poisons.is_empty():
		_tick_accum = 0.0
		return

	_step_timers(delta)
	_tick_accum += delta
	if _tick_accum < TICK_INTERVAL:
		return
	_tick_accum -= TICK_INTERVAL

	_tick_hero_damage()
	_tick_monsters_damage()


func _step_timers(delta: float) -> void:
	if not _hero_poison.is_empty():
		if not Progress.is_alive():
			cure_hero(-1, &"death")
		else:
			_hero_poison["remaining"] = float(_hero_poison["remaining"]) - delta
			if float(_hero_poison["remaining"]) <= 0.0:
				cure_hero(-1, &"expired")

	var expired_ids: Array[int] = []
	for iid_var: Variant in _monster_poisons.keys():
		var iid: int = int(iid_var)
		var rec: Dictionary = _monster_poisons[iid]
		var node: Variant = rec.get("node")
		if node == null or not is_instance_valid(node) or bool((node as Node).get("is_dead")):
			expired_ids.append(iid)
			continue
		rec["remaining"] = float(rec["remaining"]) - delta
		if float(rec["remaining"]) <= 0.0:
			expired_ids.append(iid)
	for iid: int in expired_ids:
		_monster_poisons.erase(iid)


func _tick_hero_damage() -> void:
	if _hero_poison.is_empty() or not Progress.is_alive():
		return
	var stacks: int = int(_hero_poison["stacks"])
	var dps: float = float(_hero_poison["dps"])
	var dmg: int = maxi(1, roundi(dps * float(stacks) * TICK_INTERVAL))
	Progress.apply_damage(dmg, String(_hero_poison.get("source", "Отравление")))
	if not _hero_poison.is_empty():
		hero_poison_changed.emit(stacks, float(_hero_poison["remaining"]), dps)


func _tick_monsters_damage() -> void:
	var dead_ids: Array[int] = []
	for iid_var: Variant in _monster_poisons.keys():
		var iid: int = int(iid_var)
		var rec: Dictionary = _monster_poisons[iid]
		var node: Variant = rec.get("node")
		if node == null or not is_instance_valid(node) or bool((node as Node).get("is_dead")):
			dead_ids.append(iid)
			continue
		var m := node as Node2D
		var dmg: int = maxi(1, roundi(float(rec["dps"]) * float(int(rec["stacks"])) * TICK_INTERVAL))
		if m.has_method("take_damage"):
			m.take_damage(dmg, m.global_position)
	for iid: int in dead_ids:
		_monster_poisons.erase(iid)


func _get_hero_resist() -> float:
	if _hero_resist_provider.is_valid():
		return clampf(float(_hero_resist_provider.call()), 0.0, MAX_RESIST)
	return 0.0


func _connect_events() -> void:
	var events := get_node_or_null("/root/Events")
	if events == null:
		return
	if events.has_signal(&"hero_slept"):
		events.connect(&"hero_slept", func(_m: int, _d: int) -> void: cure_hero(-1, &"sleep"))
	if events.has_signal(&"game_loaded"):
		events.connect(&"game_loaded", func() -> void: clear_all())
	if events.has_signal(&"new_game_started"):
		events.connect(&"new_game_started", func() -> void: clear_all())
	if events.has_signal(&"zone_changed"):
		events.connect(&"zone_changed", func(_from: String, _to: String) -> void: _monster_poisons.clear())
	if events.has_signal(&"item_used"):
		events.connect(&"item_used", func(item_id: String) -> void:
			if CURE_ITEMS.has(item_id):
				cure_hero(int(CURE_ITEMS[item_id]), StringName("item:" + item_id)))
