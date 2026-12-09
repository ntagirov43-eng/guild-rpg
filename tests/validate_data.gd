extends Node
## Валидатор ДАННЫХ Guild RPG — «судья» для кода от внешних ИИ.
## Проверяет реестры проекта на согласованность (не геймплей):
## предметы, лут монстров, рецепты, квесты, депозиты, порталы, сырые id в текстах.
## Запуск: godot --headless --path . res://tests/validate_data.tscn
## Код выхода: 0 — все проверки PASS, 1 — есть FAIL.

const Main := preload("res://scripts/main.gd")

const VALID_KINDS: Array[String] = ["resource", "weapon", "armor", "tool"]
const VALID_SLOTS: Array[String] = ["", "weapon", "helmet", "chest", "shield"]
const VALID_STATIONS: Array[String] = ["workbench", "alchemy", "forge"]
# Служебные слова для проверки 7 (snake_case-токены в игровых текстах,
# которые НЕ являются id сущностей и допустимы). Пока пуст: все найденные
# в текстах токены обязаны быть настоящими id.
const TEXT_TOKEN_WHITELIST: Array[String] = []

var _passes := 0
var _failures: Array[String] = []


func check(cond: bool, name: String) -> void:
	if cond:
		_passes += 1
		print("PASS: ", name)
	else:
		_failures.append(name)
		print("FAIL: ", name)


func _ready() -> void:
	var inv := InventorySystem.new()
	var guild := GuildSystem.new()
	var mstats := MonsterStats.new()
	var story := StoryQuestSystem.new()

	var items: Dictionary = inv.get("_items")
	var monsters: Dictionary = mstats.get("monsters_db")
	var board_quests: Dictionary = guild.get("quests_db")
	var story_quests: Array = story.get("_quests")

	check(not items.is_empty(), "[setup] база предметов загружена (%d)" % items.size())
	check(not monsters.is_empty(), "[setup] база монстров загружена (%d)" % monsters.size())
	check(not board_quests.is_empty(), "[setup] квесты доски загружены (%d)" % board_quests.size())
	check(not story_quests.is_empty(), "[setup] сюжетные квесты загружены (%d)" % story_quests.size())

	_check_items(items)
	_check_loot(items, monsters)
	_check_recipes(items)
	_check_board_quests(board_quests, items, monsters)
	_check_story_quests(story_quests, items, monsters)
	_check_deposits(items)
	_check_portals()
	_check_texts(items, monsters, board_quests, story_quests)

	print("RESULT: %d passed, %d failed" % [_passes, _failures.size()])
	if _failures.is_empty():
		print("ALL DATA VALID")
		get_tree().quit(0)
	else:
		print("FAILED CHECKS: ", _failures)
		get_tree().quit(1)


# ---------------------------------------------------------------- проверка 1
## Предметы: kind из закрытого списка; слот у weapon/armor — из списка слотов
## или пуст; цена >= 0.
func _check_items(items: Dictionary) -> void:
	for id in items:
		var info: Dictionary = items[id]
		var problems: Array[String] = []
		var kind := String(info.get("type", ""))
		if kind not in VALID_KINDS:
			problems.append("kind '%s' вне %s" % [kind, VALID_KINDS])
		if kind == "weapon" or kind == "armor":
			var slot := String(info.get("slot", ""))
			if slot not in VALID_SLOTS:
				problems.append("slot '%s' вне %s" % [slot, VALID_SLOTS])
		if int(info.get("price", -1)) < 0:
			problems.append("price %d < 0" % int(info.get("price", -1)))
		var label := "[items] %s" % id
		if not problems.is_empty():
			label += " — " + "; ".join(problems)
		check(problems.is_empty(), label)


# ---------------------------------------------------------------- проверка 2
## Лут: ключи таблиц — существующие монстры; id дропа — существующие предметы;
## шансы в (0, 1]. Таблиц две: MonsterStats.monsters_db[*].loot (ключ записи
## "item") и Main.TROPHY_LOOT (ключ записи "id").
func _check_loot(items: Dictionary, monsters: Dictionary) -> void:
	for mid in monsters:
		var problems: Array[String] = []
		for entry in monsters[mid].get("loot", []):
			var iid := String(entry.get("item", ""))
			if not items.has(iid):
				problems.append("дроп '%s' не существует" % iid)
			var chance := float(entry.get("chance", 0.0))
			if chance <= 0.0 or chance > 1.0:
				problems.append("шанс %s у '%s' вне (0,1]" % [chance, iid])
		var label := "[loot:monsterstats] %s" % mid
		if not problems.is_empty():
			label += " — " + "; ".join(problems)
		check(problems.is_empty(), label)

	for mid in Main.TROPHY_LOOT:
		var problems: Array[String] = []
		if not monsters.has(mid):
			problems.append("монстра '%s' нет в базе" % mid)
		for entry in Main.TROPHY_LOOT[mid]:
			var iid := String(entry.get("id", ""))
			if not items.has(iid):
				problems.append("трофей '%s' не существует" % iid)
			var chance := float(entry.get("chance", 0.0))
			if chance <= 0.0 or chance > 1.0:
				problems.append("шанс %s у '%s' вне (0,1]" % [chance, iid])
		var label := "[loot:trophy] %s" % mid
		if not problems.is_empty():
			label += " — " + "; ".join(problems)
		check(problems.is_empty(), label)


# ---------------------------------------------------------------- проверка 3
## Рецепты CraftingStations: результат и ингредиенты существуют,
## ингредиентов >= 1, станция из закрытого списка.
func _check_recipes(items: Dictionary) -> void:
	for rid in CraftingStations.RECIPES:
		var r: Dictionary = CraftingStations.RECIPES[rid]
		var problems: Array[String] = []
		var result := String(r.get("result", ""))
		if not items.has(result):
			problems.append("результат '%s' не существует" % result)
		var ingredients: Dictionary = r.get("ingredients", {})
		if ingredients.is_empty():
			problems.append("нет ингредиентов")
		for iid in ingredients:
			if not items.has(iid):
				problems.append("ингредиент '%s' не существует" % iid)
			if int(ingredients[iid]) < 1:
				problems.append("количество '%s' < 1" % iid)
		var station := String(r.get("station", ""))
		if station not in VALID_STATIONS:
			problems.append("станция '%s' вне %s" % [station, VALID_STATIONS])
		var label := "[recipes] %s" % rid
		if not problems.is_empty():
			label += " — " + "; ".join(problems)
		check(problems.is_empty(), label)


# ---------------------------------------------------------------- проверка 4
## Квесты доски: цель существует (KILL -> монстр, GATHER/DELIVER -> предмет),
## required_amount >= 1, required_rank в 0..6, предмет-награда существует.
func _check_board_quests(quests: Dictionary, items: Dictionary, monsters: Dictionary) -> void:
	for qid in quests:
		var q: Dictionary = quests[qid]
		var problems: Array[String] = []
		var qtype := int(q.get("type", -1))
		var target := String(q.get("target", ""))
		match qtype:
			1: # KILL
				if not monsters.has(target):
					problems.append("цель-монстр '%s' не существует" % target)
			0, 2: # GATHER, DELIVER
				if not items.has(target):
					problems.append("цель-предмет '%s' не существует" % target)
			_:
				problems.append("неизвестный тип квеста %d" % qtype)
		if int(q.get("required_amount", 0)) < 1:
			problems.append("required_amount %d < 1" % int(q.get("required_amount", 0)))
		var rank := int(q.get("required_rank", -1))
		if rank < 0 or rank > 6:
			problems.append("required_rank %d вне 0..6" % rank)
		var reward: Dictionary = q.get("reward", {})
		var reward_item := String(reward.get("item", ""))
		if reward_item != "" and not items.has(reward_item):
			problems.append("предмет-награда '%s' не существует" % reward_item)
		var label := "[quests:board] %s" % qid
		if not problems.is_empty():
			label += " — " + "; ".join(problems)
		check(problems.is_empty(), label)


## Сюжетные квесты: ранг — буква из RANKS; условия шагов: kill -> монстр,
## item -> предмет, talk -> NPC (реестр NPC самой системы); количества >= 1;
## выдающий и принимающий NPC существуют; предметы наград существуют.
func _check_story_quests(quests: Array, items: Dictionary, monsters: Dictionary) -> void:
	var npc_ids: Dictionary = StoryQuestSystem.NPC_NAMES
	for q in quests:
		var problems: Array[String] = []
		var rank := String(q.get("rank", ""))
		if rank not in StoryQuestSystem.RANKS:
			problems.append("ранг '%s' вне RANKS" % rank)
		var giver := String(q.get("giver", ""))
		if not npc_ids.has(giver):
			problems.append("выдающий NPC '%s' не существует" % giver)
		for step in q.get("steps", []):
			var turn_in := String(step.get("turn_in_npc", ""))
			if turn_in != "" and not npc_ids.has(turn_in):
				problems.append("принимающий NPC '%s' не существует" % turn_in)
			for c in step.get("conditions", []):
				match String(c.get("kind", "")):
					"kill":
						var mid := String(c.get("monster", ""))
						if not monsters.has(mid):
							problems.append("цель-монстр '%s' не существует" % mid)
						if int(c.get("count", 0)) < 1:
							problems.append("count убийства '%s' < 1" % mid)
					"item":
						var iid := String(c.get("item", ""))
						if not items.has(iid):
							problems.append("цель-предмет '%s' не существует" % iid)
						if int(c.get("count", 0)) < 1:
							problems.append("count предмета '%s' < 1" % iid)
					"talk":
						var nid := String(c.get("npc", ""))
						if not npc_ids.has(nid):
							problems.append("цель-NPC '%s' не существует" % nid)
					_:
						problems.append("неизвестный вид условия '%s'" % String(c.get("kind", "")))
		var reward: Dictionary = q.get("reward", {})
		for iid in reward.get("items", {}):
			if not items.has(iid):
				problems.append("предмет-награда '%s' не существует" % iid)
		var label := "[quests:story] %s" % String(q.get("id", "?"))
		if not problems.is_empty():
			label += " — " + "; ".join(problems)
		check(problems.is_empty(), label)


# ---------------------------------------------------------------- проверка 5
## Депозиты GuildData: зона существует; тип узла известен GatheringRules и
## даёт существующий ресурс; клетка узла внутри размеров зоны (Main.ZONE_SIZES).
func _check_deposits(items: Dictionary) -> void:
	for zone in GuildData.DEPOSITS:
		var problems: Array[String] = []
		if not Main.ZONE_SIZES.has(zone):
			problems.append("зоны '%s' нет в ZONE_SIZES" % zone)
			check(false, "[deposits] %s — %s" % [zone, "; ".join(problems)])
			continue
		var size: Vector2i = Main.ZONE_SIZES[zone]
		var nodes: Array = GuildData.DEPOSITS[zone]
		for n in nodes:
			var ntype := String(n.get("type", ""))
			var x := int(n.get("x", -1))
			var y := int(n.get("y", -1))
			if not GatheringRules.NODES.has(ntype):
				problems.append("тип узла '%s' неизвестен GatheringRules" % ntype)
			else:
				var res := GatheringRules.resource_id(ntype)
				if not items.has(res):
					problems.append("ресурс '%s' узла '%s' не существует" % [res, ntype])
			if x < 0 or y < 0 or x >= size.x or y >= size.y:
				problems.append("узел '%s' @%d,%d вне зоны %dx%d" % [ntype, x, y, size.x, size.y])
		var label := "[deposits] %s (%d узлов)" % [zone, nodes.size()]
		if not problems.is_empty():
			label += " — " + "; ".join(problems)
		check(problems.is_empty(), label)


# ---------------------------------------------------------------- проверка 6
## Порталы Main.PORTAL_LINKS: зона назначения существует, клетка спавна внутри
## неё, и у каждой связи есть обратная (из зоны назначения есть связь обратно).
func _check_portals() -> void:
	# Множество пар (откуда -> куда) для поиска обратных связей.
	var pairs: Dictionary = {}
	for key in Main.PORTAL_LINKS:
		var src := String(key).split(":")[0]
		pairs[src + ">" + String(Main.PORTAL_LINKS[key][0])] = true
	for key in Main.PORTAL_LINKS:
		var problems: Array[String] = []
		var src := String(key).split(":")[0]
		var link: Array = Main.PORTAL_LINKS[key]
		var dest := String(link[0])
		var cell: Vector2i = link[1]
		if not Main.ZONE_SIZES.has(dest):
			problems.append("зоны назначения '%s' нет в ZONE_SIZES" % dest)
		else:
			var size: Vector2i = Main.ZONE_SIZES[dest]
			if cell.x < 0 or cell.y < 0 or cell.x >= size.x or cell.y >= size.y:
				problems.append("спавн @%d,%d вне зоны %dx%d" % [cell.x, cell.y, size.x, size.y])
		if not pairs.has(dest + ">" + src):
			problems.append("нет обратной связи из '%s' в '%s'" % [dest, src])
		var label := "[portals] %s -> %s" % [key, dest]
		if not problems.is_empty():
			label += " — " + "; ".join(problems)
		check(problems.is_empty(), label)


# ---------------------------------------------------------------- проверка 7
## Сырые id в игровых текстах: snake_case-токены латиницей в названиях/описаниях
## предметов и в названиях/описаниях квестов обязаны быть настоящими id
## (предметов, монстров, зон, NPC, квестов) или входить в белый список.
func _check_texts(items: Dictionary, monsters: Dictionary,
		board_quests: Dictionary, story_quests: Array) -> void:
	var known: Dictionary = {}
	for id in items:
		known[id] = true
	for id in monsters:
		known[id] = true
	for id in Main.ZONE_SIZES:
		known[id] = true
	for id in StoryQuestSystem.NPC_NAMES:
		known[id] = true
	for id in board_quests:
		known[id] = true
	for q in story_quests:
		known[String(q.get("id", ""))] = true
	for w in TEXT_TOKEN_WHITELIST:
		known[w] = true

	var re := RegEx.new()
	re.compile("[a-z][a-z0-9]*(?:_[a-z0-9]+)+")

	var sources: Array = [] # [метка, текст]
	for id in items:
		sources.append(["предмет %s (name)" % id, String(items[id].get("name", ""))])
		sources.append(["предмет %s (desc)" % id, String(items[id].get("desc", ""))])
	for qid in board_quests:
		sources.append(["квест доски %s (title)" % qid, String(board_quests[qid].get("title", ""))])
		sources.append(["квест доски %s (description)" % qid, String(board_quests[qid].get("description", ""))])
	for q in story_quests:
		var qid := String(q.get("id", "?"))
		sources.append(["сюжет %s (title)" % qid, String(q.get("title", ""))])
		sources.append(["сюжет %s (description)" % qid, String(q.get("description", ""))])

	var unknown: Array[String] = []
	var found_tokens: Dictionary = {}
	for s in sources:
		for m in re.search_all(s[1]):
			var token := m.get_string()
			found_tokens[token] = true
			if not known.has(token):
				unknown.append("%s: '%s'" % [s[0], token])
	check(unknown.is_empty(),
		"[texts] snake_case-токены в текстах (%d найдено, все — настоящие id)%s"
		% [found_tokens.size(), "" if unknown.is_empty() else " — НЕИЗВЕСТНЫЕ: " + "; ".join(unknown)])
