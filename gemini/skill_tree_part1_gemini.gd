# class_name SkillTreeSystem — НЕ объявлять: живая реализация с тем же
# именем — scripts/skill_tree.gd; дубль ломает загрузку автозагрузки.
extends Node

## Древо навыков Антонио: 3 ветки (magic, holiness, intellect), 108 навыков.
## Прогрессия SP: строго 1 SP за каждые 3 уровня героя (ур. 3, 6, 9, 12, 15, 18).
## Общение строго через шину Events.

const STARTING_SP: int = 0
const LEVELS_PER_SP: int = 3
const SP_PER_RANK: int = 0  # Поставь 1, если захочешь бонусный SP за ранги E–S.

const BRANCH_META: Dictionary = {
	&"magic": {"title": "Магия", "color": Color(0.45, 0.72, 1.0)},
	&"holiness": {"title": "Святость", "color": Color(1.0, 0.86, 0.42)},
	&"intellect": {"title": "Интеллект", "color": Color(0.48, 0.92, 0.62)},
}

var _player_level: int = 1
var _guild_rank: int = 0
var _learned: Dictionary = {}  # StringName -> true
var _bonuses: Dictionary = {}  # StringName -> float


func _ready() -> void:
	_recalculate_bonuses()
	_connect_events()
	_broadcast_state()


func get_total_earned_sp() -> int:
	var from_levels := int(_player_level / LEVELS_PER_SP)
	var from_ranks := maxi(0, _guild_rank) * SP_PER_RANK
	return STARTING_SP + from_levels + from_ranks


func get_total_spent_sp() -> int:
	var spent := 0
	for skill_id: StringName in _learned.keys():
		if bool(_learned[skill_id]) and SkillTreeData.SKILLS.has(skill_id):
			spent += get_skill_cost(skill_id)
	return spent


func get_available_sp() -> int:
	return maxi(0, get_total_earned_sp() - get_total_spent_sp())


## При темпе 1 SP за 3 уровня каждый навык стоит 1 SP, чтобы ветка до 6-го яруса была достижима.
func get_skill_cost(_skill_id: StringName) -> int:
	return 1


func get_levels_to_next_sp() -> int:
	var rem := _player_level % LEVELS_PER_SP
	return LEVELS_PER_SP - rem


func is_learned(skill_id: StringName) -> bool:
	return bool(_learned.get(skill_id, false))


func get_bonuses() -> Dictionary:
	return _bonuses.duplicate(true)


func get_bonus(key: StringName, default_value: float = 0.0) -> float:
	return float(_bonuses.get(key, default_value))


func can_learn(skill_id: StringName) -> Dictionary:
	if not SkillTreeData.SKILLS.has(skill_id):
		return {"ok": false, "reason": "Навык не найден."}
	if is_learned(skill_id):
		return {"ok": false, "reason": "Навык уже изучен."}

	var data: Dictionary = SkillTreeData.SKILLS[skill_id]
	var req_lv := int(data.get("req_lv", 1))
	if _player_level < req_lv:
		return {"ok": false, "reason": "Нужен уровень %d." % req_lv}

	for req_id: Variant in data.get("req", []):
		var req_sn := StringName(req_id)
		if not is_learned(req_sn):
			var req_name := String(SkillTreeData.SKILLS.get(req_sn, {}).get("name", "предыдущий навык"))
			return {"ok": false, "reason": "Сначала изучи: %s." % req_name}

	var cost := get_skill_cost(skill_id)
	if get_available_sp() < cost:
		return {"ok": false, "reason": "Нет SP (следующее очко через %d ур.)." % get_levels_to_next_sp()}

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
		"levels_to_next_sp": get_levels_to_next_sp(),
		"learned": learned_arr,
		"bonuses": _bonuses.duplicate(true),
	}


func save_data() -> Dictionary:
	var learned_arr: Array[String] = []
	for skill_id: StringName in _learned.keys():
		if bool(_learned[skill_id]):
			learned_arr.append(String(skill_id))
	return {
		"level": _player_level,
		"rank": _guild_rank,
		"learned": learned_arr,
	}


func load_data(data: Dictionary) -> void:
	_learned.clear()
	_player_level = maxi(1, int(data.get("level", 1)))
	_guild_rank = maxi(0, int(data.get("rank", 0)))
	var learned_raw: Variant = data.get("learned", [])
	if learned_raw is Array:
		for raw_id: Variant in learned_raw:
			var s_id := StringName(String(raw_id))
			if SkillTreeData.SKILLS.has(s_id):
				_learned[s_id] = true
	_recalculate_bonuses()
	_broadcast_state()


func _connect_events() -> void:
	var events := _get_events()
	if events == null:
		return
	_safe_connect(events, &"skill_learn_requested", _on_skill_learn_requested)
	_safe_connect(events, &"skill_tree_reset_requested", _on_skill_tree_reset_requested)
	_safe_connect(events, &"player_level_changed", _on_player_level_changed)
	_safe_connect(events, &"guild_rank_changed", _on_guild_rank_changed)
	_safe_connect(events, &"skill_tree_sync_requested", _broadcast_state)


func _on_player_level_changed(level: int) -> void:
	_player_level = maxi(1, level)
	_broadcast_state()


func _on_guild_rank_changed(rank_index: int) -> void:
	_guild_rank = maxi(0, rank_index)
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


func _emit(sig: StringName, args: Array) -> void:
	var events := _get_events()
	if events == null or not events.has_signal(sig):
		return
	events.callv(&"emit_signal", [sig] + args)