extends Node

## Система заклинаний Антонио. Общение строго через шину Events;
## прямых вызовов других систем нет. Сохраняет: unlocked, slots, mp.

const SPELLS: Dictionary = {
	"spark_bolt": {
		"title": "Искра Печати", "type": "combat",
		"mp_cost": 8, "cooldown_sec": 2.5, "damage": "14 + 3 * lv",
		"range_tiles": 6, "unlock": "story_02",
	},
	"seal_light": {
		"title": "Свет Печати", "type": "utility",
		"mp_cost": 10, "cooldown_sec": 5.0, "light_mult": 1.8,
		"light_radius_tiles": 7, "duration_sec": 180.0, "unlock": "story_03",
	},
	"stone_ward": {
		"title": "Каменный оберег", "type": "defense",
		"mp_cost": 14, "cooldown_sec": 12.0, "barrier_hp": 35,
		"defense_bonus": 6, "duration_sec": 30.0, "unlock": "guild_rank_D",
	},
	"hunter_pulse": {
		"title": "Зов следопыта", "type": "utility",
		"mp_cost": 12, "cooldown_sec": 15.0, "radius_tiles": 10,
		"duration_sec": 20.0, "crit_bonus": 0.15, "unlock": "level_5_rank_D",
	},
	"flame_arc": {
		"title": "Дуга жара", "type": "combat",
		"mp_cost": 18, "cooldown_sec": 6.0, "damage": "24 + 4 * lv",
		"cone_degrees": 90, "radius_tiles": 3, "stun_sec": 1.2,
		"unlock": "story_06",
	},
	"aegis_of_seal": {
		"title": "Эгида Печати", "type": "defense",
		"mp_cost": 26, "cooldown_sec": 20.0, "barrier_hp": 80,
		"retaliation_dps": 15, "abyss_damage_bonus": 0.20,
		"duration_sec": 25.0, "unlock": "story_08",
	},
}

const MAX_SLOTS: int = 3
const REGEN_EVERY_SEC: float = 4.0
const REGEN_AMOUNT: int = 1

var _unlocked: Array[String] = []
var _slots: Array[String] = ["", "", ""]
var _current_mp: int = 30
var _max_mp: int = 30
var _level: int = 1
## Бонусы древа навыков (кэш по skill_bonuses_changed): мана, реген, урон и
## цена/кулдаун заклинаний, длительность Света, прочность барьеров, радиусы.
var _bonuses: Dictionary = {}
var _cooldowns: Dictionary = {}
var _regen_timer: float = 0.0
var _in_combat: bool = false

func _ready() -> void:
	Events.spell_cast_requested.connect(_on_spell_cast_requested)
	Events.spell_unlock_requested.connect(_on_spell_unlock_requested)
	Events.spell_equip_requested.connect(_on_spell_equip_requested)
	# Адаптация к живой шине: уровень — hero_leveled_up, сон — hero_slept.
	Events.hero_leveled_up.connect(_on_player_level_changed)
	Events.hero_slept.connect(_on_player_slept)
	Events.save_collect.connect(_on_save_collect)
	Events.load_apply.connect(_on_load_apply)
	Events.combat_state_changed.connect(_on_combat_state_changed)
	Events.skill_bonuses_changed.connect(_on_skill_bonuses_changed)

func _process(delta: float) -> void:
	if _in_combat:
		return
	_regen_timer += delta
	# Регенерация маны: бонус древа mp_regen_pct ускоряет тик восстановления.
	var regen_every := REGEN_EVERY_SEC / (1.0 + float(_bonuses.get(&"mp_regen_pct", 0.0)))
	if _regen_timer >= regen_every:
		_regen_timer = 0.0
		_add_mp(REGEN_AMOUNT)

func _on_player_level_changed(level: int) -> void:
	_level = maxi(1, level)
	_recalc_max_mp()
	Events.mana_changed.emit(_current_mp, _max_mp)


func _on_skill_bonuses_changed(bonuses: Dictionary) -> void:
	_bonuses = bonuses.duplicate(true)
	_recalc_max_mp()
	Events.mana_changed.emit(_current_mp, _max_mp)


## Потолок маны: база по уровню + бонус древа max_mp.
func _recalc_max_mp() -> void:
	_max_mp = 30 + 5 * (_level - 1) + int(float(_bonuses.get(&"max_mp", 0.0)))
	_current_mp = mini(_current_mp, _max_mp)


func get_current_mp() -> int:
	return _current_mp


func get_max_mp() -> int:
	return _max_mp

func _on_player_slept(_minutes: int, _wake_day: int) -> void:
	_current_mp = _max_mp
	Events.mana_changed.emit(_current_mp, _max_mp)

func _on_combat_state_changed(in_combat: bool) -> void:
	_in_combat = in_combat

func _on_spell_unlock_requested(spell_id: String) -> void:
	if not SPELLS.has(spell_id):
		return
	if _unlocked.has(spell_id):
		return
	_unlocked.append(spell_id)
	Events.spell_unlocked.emit(spell_id, String(SPELLS[spell_id]["title"]))

func _on_spell_equip_requested(slot_index: int, spell_id: String) -> void:
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return
	if spell_id != "" and not _unlocked.has(spell_id):
		return
	_slots[slot_index] = spell_id
	Events.spell_slots_changed.emit(_slots.duplicate())

func _on_spell_cast_requested(spell_id: String, aim_dir: Vector2) -> void:
	if not _unlocked.has(spell_id):
		Events.spell_cast_rejected.emit(spell_id, "not_unlocked")
		return
	if not _slots.has(spell_id):
		Events.spell_cast_rejected.emit(spell_id, "not_equipped")
		return
	var now_sec: float = Time.get_ticks_msec() / 1000.0
	if _cooldowns.has(spell_id) and now_sec < float(_cooldowns[spell_id]):
		Events.spell_cast_rejected.emit(spell_id, "cooldown")
		return
	# Цена и кулдаун — с бонусами древа (mp_cost_reduce_pct / spell_cd_reduce_pct).
	var cost: int = maxi(1, roundi(float(int(SPELLS[spell_id]["mp_cost"])) * (1.0 - float(_bonuses.get(&"mp_cost_reduce_pct", 0.0)))))
	if _current_mp < cost:
		Events.spell_cast_rejected.emit(spell_id, "not_enough_mp")
		return
	_current_mp -= cost
	Events.mana_changed.emit(_current_mp, _max_mp)
	_cooldowns[spell_id] = now_sec + float(SPELLS[spell_id]["cooldown_sec"]) * (1.0 - float(_bonuses.get(&"spell_cd_reduce_pct", 0.0)))
	Events.spell_cast_started.emit(spell_id, cost, _current_mp)
	var payload: Dictionary = {"aim_dir": aim_dir}
	# Бонусы древа в эффектах: урон (+крит заклинаний), дальность, длительность
	# Света Печати, прочность барьеров, радиус Зова (scan_radius_add).
	var dmg_mult := 1.0 + float(_bonuses.get(&"spell_dmg_pct", 0.0))
	var range_add := float(_bonuses.get(&"spell_range_add", 0.0))
	var shield_mult := 1.0 + float(_bonuses.get(&"shield_hp_pct", 0.0))
	match spell_id:
		"spark_bolt":
			payload["damage"] = _spell_damage(14 + 3 * _level, dmg_mult)
			payload["range_tiles"] = 6.0 + range_add
		"seal_light":
			payload["light_radius_tiles"] = 7
			payload["duration_sec"] = 180.0 * (1.0 + float(_bonuses.get(&"seal_light_dur_pct", 0.0)))
		"stone_ward":
			payload["barrier_hp"] = roundi(35.0 * shield_mult)
			payload["defense_bonus"] = 6
			payload["duration_sec"] = 30.0
		"hunter_pulse":
			payload["radius_tiles"] = 10.0 + float(_bonuses.get(&"scan_radius_add", 0.0))
			payload["duration_sec"] = 20.0
			payload["crit_bonus"] = 0.15
		"flame_arc":
			payload["damage"] = _spell_damage(24 + 4 * _level, dmg_mult)
			payload["cone_degrees"] = 90
			payload["radius_tiles"] = 3.0 + range_add + float(_bonuses.get(&"flame_arc_range_add", 0.0))
			payload["stun_sec"] = 1.2
		"aegis_of_seal":
			payload["barrier_hp"] = roundi(80.0 * shield_mult)
			payload["retaliation_dps"] = 15
			payload["abyss_damage_bonus"] = 0.20
			payload["duration_sec"] = 25.0
	Events.spell_effect_triggered.emit(spell_id, payload)

func _add_mp(amount: int) -> void:
	if _current_mp >= _max_mp:
		return
	_current_mp = mini(_current_mp + amount, _max_mp)
	Events.mana_changed.emit(_current_mp, _max_mp)


## Публичное восполнение маны (зелья/эликсиры каталога, свитки).
func restore_mp(amount: int) -> void:
	_add_mp(amount)

## Урон боевого заклинания с множителем древа и шансом крита заклинаний (×1.5).
func _spell_damage(base: int, mult: float) -> int:
	var dmg := roundi(float(base) * mult)
	if float(_bonuses.get(&"spell_crit_chance", 0.0)) > 0.0 and randf() < float(_bonuses[&"spell_crit_chance"]):
		dmg = roundi(float(dmg) * 1.5)
	return dmg

## Для книги заклинаний и проб: открытые заклинания и текущие слоты.
func unlocked_spells() -> Array:
	return _unlocked.duplicate()


func active_slots() -> Array:
	return _slots.duplicate()


func _on_save_collect(data: Dictionary) -> void:
	data["spells"] = save_data()


func _on_load_apply(data: Dictionary) -> void:
	load_data(data.get("spells", {}))


func save_data() -> Dictionary:
	return {
		"unlocked": _unlocked.duplicate(),
		"slots": _slots.duplicate(),
		"current_mp": _current_mp,
		"max_mp": _max_mp,
	}

func load_data(data: Dictionary) -> void:
	_unlocked = []
	for spell_id in data.get("unlocked", []):
		_unlocked.append(String(spell_id))
	_slots = ["", "", ""]
	var saved_slots: Array = data.get("slots", [])
	for i in range(mini(3, saved_slots.size())):
		_slots[i] = String(saved_slots[i])
	# Уровень берём у владельца (Progress): потолок маны пересчитываем по
	# формуле, а не из сейва — иначе бонус древа max_mp потерялся бы.
	_level = Progress.get_level()
	_recalc_max_mp()
	_current_mp = clampi(int(data.get("current_mp", _max_mp)), 0, _max_mp)
	Events.mana_changed.emit(_current_mp, _max_mp)
