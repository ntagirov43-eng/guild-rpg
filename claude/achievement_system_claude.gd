class_name AchievementSystem
extends Node

## Сигнал для всплывающего уведомления при первом открытии достижения.
signal achievement_unlocked(achievement_id: String)

## Порядок рангов Гильдии авантюристов от низшего к высшему.
const RANK_ORDER: Array[String] = ["F", "E", "D", "C", "B", "A", "S"]

## Четыре зоны мира, необходимые для достижения «Исследователь».
const WORLD_ZONES: Array[String] = ["village", "forest", "ash_wastes", "gloam_grove", "mine", "mine_depths", "abyss_rift"]

## Справочник всех достижений (порядок здесь определяет порядок вывода в get_all).
const ACHIEVEMENT_DEFS: Array[Dictionary] = [
	{
		"id": "first_blood",
		"name": "Первая кровь",
		"description": "Убейте первого монстра.",
		"target": 1,
	},
	{
		"id": "hunter_50",
		"name": "Охотник",
		"description": "Убейте 50 монстров суммарно.",
		"target": 50,
	},
	{
		"id": "hunter_200",
		"name": "Истребитель",
		"description": "Убейте 200 монстров суммарно.",
		"target": 200,
	},
	{
		"id": "hound_slayer",
		"name": "Гроза гончих",
		"description": "Убейте 25 теневых гончих.",
		"target": 25,
	},
	{
		"id": "reaver_fall",
		"name": "Падение Жнеца",
		"description": "Победите Жнеца Бездны.",
		"target": 1,
	},
	{
		"id": "gatherer_100",
		"name": "Добытчик",
		"description": "Соберите 100 любых ресурсов.",
		"target": 100,
	},
	{
		"id": "lumberjack_50",
		"name": "Лесоруб",
		"description": "Соберите 50 единиц древесины.",
		"target": 50,
	},
	{
		"id": "crystal_20",
		"name": "Кристальная лихорадка",
		"description": "Соберите 20 кристаллов.",
		"target": 20,
	},
	{
		"id": "board_10",
		"name": "Завсегдатай доски",
		"description": "Выполните 10 заданий с доски.",
		"target": 10,
	},
	{
		"id": "story_done",
		"name": "Страж Деревни",
		"description": "Завершите сюжетное задание story_10.",
		"target": 1,
	},
	{
		"id": "rank_c",
		"name": "Признанный авантюрист",
		"description": "Достигните ранга гильдии C.",
		"target": 1,
	},
	{
		"id": "rank_s",
		"name": "Легенда гильдии",
		"description": "Достигните ранга гильдии S.",
		"target": 1,
	},
	{
		"id": "level_10",
		"name": "Ветеран",
		"description": "Достигните 10-го уровня героя.",
		"target": 10,
	},
	{
		"id": "rich_1000",
		"name": "Тысячник",
		"description": "Заработайте 1000 золота суммарно за игру.",
		"target": 1000,
	},
	{
		"id": "explorer",
		"name": "Исследователь",
		"description": "Посетите все 4 зоны мира.",
		"target": 4,
	},
	{
		"id": "first_death",
		"name": "Смерть — не конец",
		"description": "Погибните в первый раз.",
		"target": 1,
	},
]

# Открытые достижения (ключи — id: String, значения — true).
var _unlocked: Dictionary = {}

# Внутренние счётчики прогресса.
var _total_kills: int = 0
var _kills_by_monster: Dictionary = {}
var _total_gathered: int = 0
var _gathered_by_item: Dictionary = {}
var _board_quests_completed: int = 0
var _max_level: int = 0
var _total_gold_earned: int = 0
var _visited_world_zones: Dictionary = {}
var _deaths: int = 0


func _ready() -> void:
	# Пульт событий Events: свой кусок сейва кладём по запросу координатора Saves.
	Events.save_collect.connect(_on_save_collect)


## Подписка на пульт: секция «achievements» в общем сейве (собирает Saves).
func _on_save_collect(data: Dictionary) -> void:
	data["achievements"] = save_data()


## Вызывается при убийстве монстра.
func notify_monster_killed(monster_id: String) -> void:
	if monster_id.is_empty():
		return

	_total_kills += 1
	var monster_kills: int = int(_kills_by_monster.get(monster_id, 0)) + 1
	_kills_by_monster[monster_id] = monster_kills

	if _total_kills >= 1:
		_unlock("first_blood")
	if _total_kills >= 50:
		_unlock("hunter_50")
	if _total_kills >= 200:
		_unlock("hunter_200")
	if monster_id == "shadow_hound" and monster_kills >= 25:
		_unlock("hound_slayer")
	if monster_id == "abyss_reaver" and monster_kills >= 1:
		_unlock("reaver_fall")


## Вызывается при добыче ресурса (игнорирует нулевое и отрицательное количество).
func notify_gathered(item_id: String, count: int) -> void:
	if item_id.is_empty() or count <= 0:
		return

	_total_gathered += count
	var item_total: int = int(_gathered_by_item.get(item_id, 0)) + count
	_gathered_by_item[item_id] = item_total

	if _total_gathered >= 100:
		_unlock("gatherer_100")
	if item_id == "wood" and item_total >= 50:
		_unlock("lumberjack_50")
	if item_id == "crystal" and item_total >= 20:
		_unlock("crystal_20")


## Вызывается при выполнении задания с доски объявлений.
func notify_board_quest_completed() -> void:
	_board_quests_completed += 1
	if _board_quests_completed >= 10:
		_unlock("board_10")


## Вызывается при завершении сюжетного задания.
func notify_story_quest_completed(quest_id: String) -> void:
	if quest_id == "story_10":
		_unlock("story_done")


## Вызывается при изменении ранга гильдии (учитывает пропуск промежуточных рангов).
func notify_rank_changed(rank_name: String) -> void:
	var normalized: String = rank_name.strip_edges().to_upper()
	var rank_index: int = RANK_ORDER.find(normalized)
	if rank_index == -1:
		return

	if rank_index >= RANK_ORDER.find("C"):
		_unlock("rank_c")
	if rank_index >= RANK_ORDER.find("S"):
		_unlock("rank_s")


## Вызывается при изменении уровня героя.
func notify_level_changed(level: int) -> void:
	if level > _max_level:
		_max_level = level
	if _max_level >= 10:
		_unlock("level_10")


## Вызывается при получении золота (учитываются только положительные суммы).
func notify_gold_earned(amount: int) -> void:
	if amount <= 0:
		return

	_total_gold_earned += amount
	if _total_gold_earned >= 1000:
		_unlock("rich_1000")


## Вызывается при входе игрока в зону.
func notify_zone_visited(zone_id: String) -> void:
	if not WORLD_ZONES.has(zone_id):
		return

	_visited_world_zones[zone_id] = true
	if _visited_world_zones.size() >= WORLD_ZONES.size():
		_unlock("explorer")


## Вызывается при смерти героя.
func notify_death() -> void:
	_deaths += 1
	if _deaths >= 1:
		_unlock("first_death")


## Возвращает полный список достижений с текущим прогрессом и статусом открытия.
func get_all() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for def: Dictionary in ACHIEVEMENT_DEFS:
		var achievement_id: String = str(def["id"])
		var target: int = int(def["target"])
		var unlocked: bool = is_unlocked(achievement_id)
		var current: int = target if unlocked else _get_progress(achievement_id, target)

		result.append({
			"id": achievement_id,
			"name": str(def["name"]),
			"description": str(def["description"]),
			"unlocked": unlocked,
			"current": current,
			"target": target,
		})
	return result


## Возвращает количество открытых достижений.
func get_unlocked_count() -> int:
	return _unlocked.size()


## Проверяет, открыто ли достижение с указанным идентификатором.
func is_unlocked(achievement_id: String) -> bool:
	return _unlocked.has(achievement_id)


## Сериализует прогресс и открытые достижения в словарь для сохранения.
func save_data() -> Dictionary:
	var unlocked_list: Array[String] = []
	for key: Variant in _unlocked.keys():
		unlocked_list.append(str(key))

	var visited_list: Array[String] = []
	for key: Variant in _visited_world_zones.keys():
		visited_list.append(str(key))

	return {
		"unlocked": unlocked_list,
		"total_kills": _total_kills,
		"kills_by_monster": _kills_by_monster.duplicate(true),
		"total_gathered": _total_gathered,
		"gathered_by_item": _gathered_by_item.duplicate(true),
		"board_quests_completed": _board_quests_completed,
		"max_level": _max_level,
		"total_gold_earned": _total_gold_earned,
		"visited_world_zones": visited_list,
		"deaths": _deaths,
	}


## Загружает состояние из словаря без повторной отправки сигналов achievement_unlocked.
func load_data(d: Dictionary) -> void:
	_reset_state()
	if d.is_empty():
		return

	var unlocked_raw: Variant = d.get("unlocked", [])
	if unlocked_raw is Array:
		var unlocked_arr: Array = unlocked_raw
		for entry: Variant in unlocked_arr:
			var achievement_id: String = str(entry)
			if _is_valid_id(achievement_id):
				_unlocked[achievement_id] = true

	_total_kills = _to_non_negative_int(d.get("total_kills", 0))
	_kills_by_monster = _parse_int_dict(d.get("kills_by_monster", {}))
	_total_gathered = _to_non_negative_int(d.get("total_gathered", 0))
	_gathered_by_item = _parse_int_dict(d.get("gathered_by_item", {}))
	_board_quests_completed = _to_non_negative_int(d.get("board_quests_completed", 0))
	_max_level = _to_non_negative_int(d.get("max_level", 0))
	_total_gold_earned = _to_non_negative_int(d.get("total_gold_earned", 0))
	_deaths = _to_non_negative_int(d.get("deaths", 0))

	var visited_raw: Variant = d.get("visited_world_zones", [])
	if visited_raw is Array:
		var visited_arr: Array = visited_raw
		for entry: Variant in visited_arr:
			var zone_id: String = str(entry)
			if WORLD_ZONES.has(zone_id):
				_visited_world_zones[zone_id] = true


## Открывает достижение однократно и уведомляет подписчиков.
func _unlock(achievement_id: String) -> void:
	if _unlocked.has(achievement_id) or not _is_valid_id(achievement_id):
		return
	_unlocked[achievement_id] = true
	achievement_unlocked.emit(achievement_id)


## Возвращает текущий прогресс неоткрытого достижения, ограниченный порогом target.
func _get_progress(achievement_id: String, target: int) -> int:
	var raw_value: int = 0
	match achievement_id:
		"first_blood", "hunter_50", "hunter_200":
			raw_value = _total_kills
		"hound_slayer":
			raw_value = int(_kills_by_monster.get("shadow_hound", 0))
		"reaver_fall":
			raw_value = int(_kills_by_monster.get("abyss_reaver", 0))
		"gatherer_100":
			raw_value = _total_gathered
		"lumberjack_50":
			raw_value = int(_gathered_by_item.get("wood", 0))
		"crystal_20":
			raw_value = int(_gathered_by_item.get("crystal", 0))
		"board_10":
			raw_value = _board_quests_completed
		"level_10":
			raw_value = _max_level
		"rich_1000":
			raw_value = _total_gold_earned
		"explorer":
			raw_value = _visited_world_zones.size()
		"first_death":
			raw_value = _deaths
		_:
			raw_value = 0

	return clampi(raw_value, 0, target)


## Сбрасывает все счётчики и открытые достижения перед загрузкой.
func _reset_state() -> void:
	_unlocked.clear()
	_total_kills = 0
	_kills_by_monster.clear()
	_total_gathered = 0
	_gathered_by_item.clear()
	_board_quests_completed = 0
	_max_level = 0
	_total_gold_earned = 0
	_visited_world_zones.clear()
	_deaths = 0


## Проверяет, существует ли достижение в справочнике.
func _is_valid_id(achievement_id: String) -> bool:
	for def: Dictionary in ACHIEVEMENT_DEFS:
		if str(def["id"]) == achievement_id:
			return true
	return false


## Безопасно приводит число из JSON/сохранения к неотрицательному int.
func _to_non_negative_int(value: Variant) -> int:
	if value is int or value is float:
		return maxi(0, int(value))
	return 0


## Безопасно восстанавливает словарь счётчиков вида String -> int.
func _parse_int_dict(raw: Variant) -> Dictionary:
	var result: Dictionary = {}
	if raw is Dictionary:
		var source: Dictionary = raw
		for key: Variant in source.keys():
			var count: int = _to_non_negative_int(source[key])
			if count > 0:
				result[str(key)] = count
	return result
