class_name SkillTreeSystem
extends Node

## Древо навыков Антонио: 3 ветки (magic, holiness, intellect) по 36 навыков (108 всего).
## Каталог навыков хранится в SkillTreeData (skill_tree_data.gd).
## Взаимодействие с остальными системами — строго через шину Events.
##
## Входящие сигналы Events:
##   skill_learn_requested(skill_id: StringName)
##   skill_tree_reset_requested()
##   hero_leveled_up(new_level: int)   [адаптация Muse: живого player_level_changed в шине нет]
##   guild_rank_up(new_rank: int)      [адаптация Muse: живого guild_rank_changed в шине нет]
##   skill_tree_sync_requested()
##   save_collect(data) / load_apply(data) — секция "skill_tree" общего сейва
##   new_game_started() — сброс древа к стартовому состоянию забега
##
## Исходящие сигналы Events:
##   skill_learned(skill_id: StringName, branch: StringName, skill_data: Dictionary)
##   skill_learn_rejected(skill_id: StringName, reason: String)
##   skill_points_changed(available_sp: int, total_spent: int)
##   skill_bonuses_changed(bonuses: Dictionary)
##   skill_tree_synced(state: Dictionary)

## Прогрессия SP (живые значения до части 1): старт 2 SP, +3 SP за каждый
## уровень героя, +2 SP за каждый ранг гильдии (F=0 … S=6). Максимум за
## забег: ур. 20 + ранг S = 2 + 19×3 + 6×2 = 71 SP. Цены навыков — по ярусам
## 1/1/1/1/2/2 (см. SkillTreeData), полное дерево 144 SP.
## Доступное SP всегда выводится из earned − spent: старые сейвы при
## загрузке пересчитываются по той же формуле, лишних очков не возникает.
const STARTING_SP: int = 2
const SP_PER_LEVEL: int = 3
const SP_PER_RANK: int = 2

const BRANCH_META: Dictionary = {
	&"magic": {"title": "Магия", "color": Color(0.45, 0.72, 1.0)},
	&"holiness": {"title": "Святость", "color": Color(1.0, 0.86, 0.42)},
	&"intellect": {"title": "Интеллект", "color": Color(0.48, 0.92, 0.62)},
}

var _player_level: int = 1
var _guild_rank: int = 0
var _highest_level_awarded: int = 1
var _highest_rank_awarded: int = 0

var _learned: Dictionary = {}  # StringName(skill_id) -> true
var _bonuses: Dictionary = {}  # StringName(stat_key) -> float


func _ready() -> void:
	_recalculate_bonuses()
	_connect_events()
	_broadcast_state()


func get_available_sp() -> int:
	return maxi(0, get_total_earned_sp() - get_total_spent_sp())


## Всего SP, заработанных за забег к текущему уровню/рангу.
func get_total_earned_sp() -> int:
	return _earned_sp_for_level(_player_level) + maxi(0, _guild_rank) * SP_PER_RANK


func _earned_sp_for_level(level: int) -> int:
	return STARTING_SP + (maxi(1, level) - 1) * SP_PER_LEVEL


func get_total_spent_sp() -> int:
	var spent := 0
	for skill_id: StringName in _learned.keys():
		if bool(_learned[skill_id]) and SkillTreeData.SKILLS.has(skill_id):
			spent += int(SkillTreeData.SKILLS[skill_id].get("cost", 1))
	return spent


func is_learned(skill_id: StringName) -> bool:
	return bool(_learned.get(skill_id, false))


func get_bonuses() -> Dictionary:
	return _bonuses.duplicate(true)


func get_bonus(key: StringName, default_value: float = 0.0) -> float:
	return float(_bonuses.get(key, default_value))


func get_branch_skills(branch: StringName, kind_filter: StringName = &"all") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for skill_id: StringName in SkillTreeData.ORDER:
		var data: Dictionary = SkillTreeData.SKILLS[skill_id]
		if data["branch"] != branch:
			continue
		if kind_filter != &"all" and data["kind"] != kind_filter:
			continue
		var entry := data.duplicate(true)
		entry["learned"] = is_learned(skill_id)
		var check := can_learn(skill_id)
		entry["can_learn"] = bool(check["ok"])
		entry["lock_reason"] = String(check["reason"])
		result.append(entry)
	return result


func can_learn(skill_id: StringName) -> Dictionary:
	if not SkillTreeData.SKILLS.has(skill_id):
		return {"ok": false, "reason": "Навык не найден."}
	if is_learned(skill_id):
		return {"ok": false, "reason": "Навык уже изучен."}

	var data: Dictionary = SkillTreeData.SKILLS[skill_id]
	var req_lv := int(data.get("req_lv", 1))
	if _player_level < req_lv:
		return {"ok": false, "reason": "Нужен уровень %d." % req_lv}

	var req_list: Array = data.get("req", [])
	for req_id: Variant in req_list:
		var req_sn := StringName(req_id)
		if not is_learned(req_sn):
			var req_name := String(SkillTreeData.SKILLS.get(req_sn, {}).get("name", "предыдущий навык"))
			return {"ok": false, "reason": "Сначала изучи: %s." % req_name}

	var cost := int(data.get("cost", 1))
	if get_available_sp() < cost:
		return {"ok": false, "reason": "Недостаточно очков навыков (нужно %d SP)." % cost}

	return {"ok": true, "reason": ""}


func get_snapshot() -> Dictionary:
	var learned_arr: Array[String] = []
	for skill_id: StringName in _learned.keys():
		if bool(_learned[skill_id]):
			learned_arr.append(String(skill_id))
	return {
		"level": _player_level,
		"rank": _guild_rank,
		"available_sp": get_available_sp(),
		"spent_sp": get_total_spent_sp(),
		"earned_sp": get_total_earned_sp(),
		"learned": learned_arr,
		"bonuses": _bonuses.duplicate(true),
	}


func save_data() -> Dictionary:
	var learned_arr: Array[String] = []
	for skill_id: StringName in _learned.keys():
		if bool(_learned[skill_id]):
			learned_arr.append(String(skill_id))
	return {
		"available_sp": get_available_sp(),
		# total_sp — весь объём SP, выданный за забег (стартовые + уровни + ранги).
		"total_sp": _earned_sp_for_level(_highest_level_awarded) + _highest_rank_awarded * SP_PER_RANK,
		"highest_level_awarded": _highest_level_awarded,
		"highest_rank_awarded": _highest_rank_awarded,
		"learned": learned_arr,
	}


## Синхронизация с фактическими уровнем/рангом после загрузки (main зовёт из
## apply_save_data ПОСЛЕ Progress и GuildSystem: по шине load_apply приходит
## раньше, чем main применит прогресс). had_section == false — сейв старого
## формата без секции древа: навыков в таком сейве быть не может, spent = 0.
## Доступное SP нигде не хранится — оно выводится как earned − spent, поэтому
## миграция старых сейвов автоматическая: пересчёт 2+(lv−1)×3+rank×2−spent.
func sync_progression(level: int, rank_index: int, had_section: bool) -> void:
	_player_level = maxi(1, level)
	_guild_rank = maxi(0, rank_index)
	if had_section:
		_highest_level_awarded = maxi(_highest_level_awarded, _player_level)
		_highest_rank_awarded = maxi(_highest_rank_awarded, _guild_rank)
	else:
		_highest_level_awarded = _player_level
		_highest_rank_awarded = _guild_rank
	_broadcast_state()


func load_data(data: Dictionary) -> void:
	_learned.clear()
	_highest_level_awarded = maxi(1, int(data.get("highest_level_awarded", 1)))
	_highest_rank_awarded = maxi(0, int(data.get("highest_rank_awarded", 0)))
	_player_level = _highest_level_awarded
	_guild_rank = _highest_rank_awarded
	# Ключ "available_sp" из сейвов намеренно НЕ читается: доступное SP
	# выводится как earned − spent по формуле 2+(lv−1)×3+rank×2−spent.
	var learned_raw: Variant = data.get("learned", [])
	if learned_raw is Array:
		for raw_id: Variant in learned_raw:
			var s_id := StringName(String(raw_id))
			if SkillTreeData.SKILLS.has(s_id):
				_learned[s_id] = true
	_recalculate_bonuses()
	_broadcast_state()


var _connections: Array = []  # [signal_name, Callable] — для чистой отписки в _exit_tree


func _connect_events() -> void:
	var events := _get_events()
	if events == null:
		return
	_safe_connect(events, &"skill_learn_requested", _on_skill_learn_requested)
	_safe_connect(events, &"skill_tree_reset_requested", _on_skill_tree_reset_requested)
	_safe_connect(events, &"hero_leveled_up", _on_player_level_changed)
	_safe_connect(events, &"guild_rank_up", _on_guild_rank_changed)
	_safe_connect(events, &"skill_tree_sync_requested", _on_skill_tree_sync_requested)
	_safe_connect(events, &"save_collect", _on_save_collect)
	_safe_connect(events, &"load_apply", _on_load_apply)
	_safe_connect(events, &"new_game_started", _on_new_game_started)


func _exit_tree() -> void:
	var events := _get_events()
	if events == null:
		return
	for pair: Array in _connections:
		if events.is_connected(pair[0], pair[1]):
			events.disconnect(pair[0], pair[1])
	_connections.clear()


func _on_save_collect(data: Dictionary) -> void:
	data["skill_tree"] = save_data()


func _on_load_apply(data: Dictionary) -> void:
	load_data(data.get("skill_tree", {}))


func _on_new_game_started() -> void:
	_learned.clear()
	_player_level = 1
	_guild_rank = 0
	_highest_level_awarded = 1
	_highest_rank_awarded = 0
	_recalculate_bonuses()
	_broadcast_state()


func _on_player_level_changed(level: int) -> void:
	_player_level = maxi(1, level)
	if _player_level > _highest_level_awarded:
		_highest_level_awarded = _player_level
	_broadcast_state()


func _on_guild_rank_changed(rank_index: int) -> void:
	_guild_rank = maxi(0, rank_index)
	if _guild_rank > _highest_rank_awarded:
		_highest_rank_awarded = _guild_rank
	_broadcast_state()


func _on_skill_learn_requested(skill_id: StringName) -> void:
	var check := can_learn(skill_id)
	if not bool(check["ok"]):
		_emit(&"skill_learn_rejected", [skill_id, String(check["reason"])])
		return

	var data: Dictionary = SkillTreeData.SKILLS[skill_id]
	_learned[skill_id] = true
	_recalculate_bonuses()

	_emit(&"skill_learned", [skill_id, data["branch"], data.duplicate(true)])
	_broadcast_state()


func _on_skill_tree_reset_requested() -> void:
	if _learned.is_empty():
		return
	_learned.clear()
	_recalculate_bonuses()
	_broadcast_state()


func _on_skill_tree_sync_requested() -> void:
	_broadcast_state()


func _recalculate_bonuses() -> void:
	_bonuses.clear()
	for skill_id: StringName in _learned.keys():
		if not bool(_learned[skill_id]) or not SkillTreeData.SKILLS.has(skill_id):
			continue
		var effects: Dictionary = SkillTreeData.SKILLS[skill_id].get("eff", {})
		for stat_key: Variant in effects.keys():
			var key_sn := StringName(stat_key)
			_bonuses[key_sn] = float(_bonuses.get(key_sn, 0.0)) + float(effects[stat_key])


func _broadcast_state() -> void:
	_emit(&"skill_points_changed", [get_available_sp(), get_total_spent_sp()])
	_emit(&"skill_bonuses_changed", [_bonuses.duplicate(true)])
	_emit(&"skill_tree_synced", [get_snapshot()])


func _get_events() -> Node:
	return get_node_or_null("/root/Events")


func _safe_connect(events: Node, sig: StringName, cb: Callable) -> void:
	if events.has_signal(sig) and not events.is_connected(sig, cb):
		events.connect(sig, cb)
		_connections.append([sig, cb])


func _emit(sig: StringName, args: Array) -> void:
	var events := _get_events()
	if events == null or not events.has_signal(sig):
		return
	events.callv(&"emit_signal", [sig] + args)