class_name GuildSystem
extends Node

## Ранги гильдии авантюристов.
enum Rank { F, E, D, C, B, A, S }

## Типы заданий.
enum QuestType { GATHER, KILL, DELIVER }

## Сигнал завершения задания: передаёт id и копию словаря награды.
signal quest_completed(quest_id: String, reward: Dictionary)
## Сигнал повышения ранга гильдии.
signal rank_up(new_rank: Rank)
## Сигнал обновления прогресса активного задания (удобно для HUD).
signal quest_progress_updated(quest_id: String, current: int, required: int)

## Строковые названия рангов для UI.
const RANK_NAMES: Array[String] = ["F", "E", "D", "C", "B", "A", "S"]

## Пороги очков гильдии для каждого ранга.
const RANK_THRESHOLDS: Dictionary = {
	Rank.F: 0,
	Rank.E: 100,
	Rank.D: 300,
	Rank.C: 700,
	Rank.B: 1500,
	Rank.A: 3000,
	Rank.S: 4500, # фикс аудита экономики: было 6000 — недостижимо честной игрой (максимум до S: 4810)
}

## Текущее состояние игрока в гильдии.
var guild_points: int = 0
var current_rank: Rank = Rank.F
var current_day: int = 1

## Активные задания: { quest_id (String): текущий_прогресс (int) }.
var active_quests: Dictionary = {}

## История выполненных заданий: [{ "title": String, "day": int, "reward": Dictionary }].
var completed_history: Array[Dictionary] = []

## База всех заданий гильдии: { quest_id (String): Dictionary }.
var quests_db: Dictionary = {}


func _init() -> void:
	_init_default_quests()


## Заполняет базу заданий «Гильдии авантюристов» (ранги F, E, D, C).
## АДАПТАЦИЯ под проект Guild RPG: цели и награды приведены к реальным
## ресурсам и вещам базы InventorySystem (wood/herb/leather/crystal/gold_ore;
## wooden_shield/iron_helmet/steel_axe/hunter_bow/chainmail) и к видам
## монстров базы MonsterStats (shadow_hound, crystal_golem).
## Очки гильдии подобраны так, чтобы каждый следующий ранг открывался
## выполнением всех заданий текущего: F: 50+60=110 ≥ 100 (E);
## E: +110+100=320 ≥ 300 (D); D: +200+220=740 ≥ 700 (C).
func _init_default_quests() -> void:
	var presets: Array[Dictionary] = [
		# --- Ранг F ---
		_make_quest(
			"f_supplies",
			"Припасы для гильдии",
			"Принесите 8 дерева: рубите деревья в лесу к востоку от деревни.",
			QuestType.DELIVER, "wood", 8, Rank.F,
			30, 25, 50, ""
		),
		_make_quest(
			"f_hunt",
			"Зачистка охотничьих угодий",
			"Победите 3 теневых гончих в охотничьих угодьях к востоку от деревни.",
			QuestType.KILL, "shadow_hound", 3, Rank.F,
			45, 35, 60, ""
		),
		# --- Ранг E ---
		_make_quest(
			"e_leather",
			"Кожа для бронника",
			"Принесите 3 кожи с теневых гончих — бронник сошьёт из них снаряжение.",
			QuestType.DELIVER, "leather", 3, Rank.E,
			70, 50, 110, "wooden_shield"
		),
		_make_quest(
			"e_herbs",
			"Травы для лавки",
			"Соберите 6 пучков трав в лесу — лавка деревни осталась без припасов.",
			QuestType.GATHER, "herb", 6, Rank.E,
			55, 45, 100, "iron_helmet"
		),
		# --- Ранг D ---
		_make_quest(
			"d_crystals",
			"Кристаллы из шахты",
			"Добудьте 4 кристалла в шахте к северу от деревни.",
			QuestType.GATHER, "crystal", 4, Rank.D,
			120, 80, 200, "steel_axe"
		),
		_make_quest(
			"d_gold",
			"Золотая руда для казны",
			"Принесите 2 золотые руды из шахты в казну гильдии.",
			QuestType.DELIVER, "gold_ore", 2, Rank.D,
			150, 95, 220, ""
		),
		# --- Ранг C ---
		_make_quest(
			"c_hunt",
			"Кристальные големы",
			"Разбейте 2 кристальных големов в глубине шахты.",
			QuestType.KILL, "crystal_golem", 2, Rank.C,
			180, 120, 320, "hunter_bow"
		),
		_make_quest(
			"c_leather",
			"Кожа сумеречных тварей",
			"Принесите 6 кож с гончих и сталкеров для лучшей брони гильдии.",
			QuestType.DELIVER, "leather", 6, Rank.C,
			200, 140, 400, "chainmail"
		),
	]

	for q: Dictionary in presets:
		quests_db[q["id"]] = q


## Вспомогательный конструктор словаря задания.
func _make_quest(
	id: String,
	title: String,
	description: String,
	type: QuestType,
	target: String,
	required_amount: int,
	required_rank: Rank,
	gold: int,
	exp_amount: int,
	gp: int,
	item_id: String
) -> Dictionary:
	return {
		"id": id,
		"title": title,
		"description": description,
		"type": type,
		"target": target,
		"required_amount": required_amount,
		"required_rank": required_rank,
		"reward": {
			"gold": gold,
			"exp": exp_amount,
			"guild_points": gp,
			"item": item_id,
		},
	}


## Проверяет, может ли игрок взять задание (существование, ранг, не взято уже).
func can_take_quest(quest_id: String) -> bool:
	if not quests_db.has(quest_id):
		return false
	if active_quests.has(quest_id):
		return false
	var quest: Dictionary = quests_db[quest_id]
	return current_rank >= int(quest["required_rank"])


## Берёт задание в список активных. Возвращает true при успехе.
func take_quest(quest_id: String) -> bool:
	if not can_take_quest(quest_id):
		return false
	active_quests[quest_id] = 0
	var required: int = int(quests_db[quest_id]["required_amount"])
	quest_progress_updated.emit(quest_id, 0, required)
	return true


## Добавляет прогресс по активному заданию.
func add_progress(quest_id: String, amount: int = 1) -> void:
	if amount <= 0 or not active_quests.has(quest_id):
		return
	var required: int = int(quests_db[quest_id]["required_amount"])
	var next_value: int = mini(int(active_quests[quest_id]) + amount, required)
	if next_value == int(active_quests[quest_id]):
		return
	active_quests[quest_id] = next_value
	quest_progress_updated.emit(quest_id, next_value, required)


## Проверяет, выполнен ли требуемый объём по активному заданию.
func is_quest_ready(quest_id: String) -> bool:
	if not active_quests.has(quest_id):
		return false
	var required: int = int(quests_db[quest_id]["required_amount"])
	return int(active_quests[quest_id]) >= required


## Сдаёт выполненное задание, начисляет очки гильдии, пишет историю и шлёт сигналы.
## Возвращает словарь награды или пустой словарь, если задание не готово.
func complete_quest(quest_id: String, game_day: int = -1) -> Dictionary:
	if not is_quest_ready(quest_id):
		return {}

	var quest: Dictionary = quests_db[quest_id]
	var reward: Dictionary = (quest["reward"] as Dictionary).duplicate(true)
	var day: int = game_day if game_day > 0 else current_day

	active_quests.erase(quest_id)

	completed_history.append({
		"title": String(quest["title"]),
		"day": day,
		"reward": reward.duplicate(true),
	})

	guild_points += int(reward["guild_points"])
	quest_completed.emit(quest_id, reward)
	_check_rank_up()

	return reward


## Возвращает строковое имя ранга (по умолчанию — текущего).
func get_rank_name(rank: Rank = current_rank) -> String:
	return RANK_NAMES[clampi(int(rank), 0, RANK_NAMES.size() - 1)]


## Возвращает список заданий, доступных игроку прямо сейчас.
func get_available_quests() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for quest_id: String in quests_db.keys():
		if can_take_quest(quest_id):
			result.append(quests_db[quest_id])
	return result


## Сериализация состояния гильдии в словарь для JSON.stringify().
func save_data() -> Dictionary:
	return {
		"guild_points": guild_points,
		"current_rank": int(current_rank),
		"current_day": current_day,
		"active_quests": active_quests.duplicate(true),
		"completed_history": completed_history.duplicate(true),
	}


## Восстановление состояния из словаря, полученного через JSON.parse_string().
func load_data(d: Dictionary) -> void:
	guild_points = int(d.get("guild_points", 0))
	current_day = int(d.get("current_day", 1))
	current_rank = _calculate_rank(guild_points)

	active_quests.clear()
	var raw_active: Variant = d.get("active_quests", {})
	if raw_active is Dictionary:
		for quest_id: Variant in raw_active.keys():
			var key: String = String(quest_id)
			if quests_db.has(key):
				var required: int = int(quests_db[key]["required_amount"])
				active_quests[key] = clampi(int(raw_active[quest_id]), 0, required)

	completed_history.clear()
	var raw_history: Variant = d.get("completed_history", [])
	if raw_history is Array:
		for entry: Variant in raw_history:
			if entry is Dictionary:
				var raw_reward: Dictionary = entry.get("reward", {}) as Dictionary
				completed_history.append({
					"title": String(entry.get("title", "")),
					"day": int(entry.get("day", 1)),
					"reward": {
						"gold": int(raw_reward.get("gold", 0)),
						"exp": int(raw_reward.get("exp", 0)),
						"guild_points": int(raw_reward.get("guild_points", 0)),
						"item": String(raw_reward.get("item", "")),
					},
				})


## Проверяет достижение нового порога ранга и испускает rank_up.
func _check_rank_up() -> void:
	var calculated: Rank = _calculate_rank(guild_points)
	if calculated > current_rank:
		current_rank = calculated
		rank_up.emit(current_rank)


## Вычисляет ранг по текущему количеству очков гильдии.
func _calculate_rank(points: int) -> Rank:
	var result: Rank = Rank.F
	for rank_key: int in RANK_THRESHOLDS.keys():
		if points >= int(RANK_THRESHOLDS[rank_key]) and rank_key > int(result):
			result = rank_key as Rank
	return result
