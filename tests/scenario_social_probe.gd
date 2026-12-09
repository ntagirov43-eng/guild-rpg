extends Node
## Проба соцданных сценария (2026-12-08): подарки (8 gift_* + базовые id),
## idle-реплики по 4 фазам, пост-финальные, доверие 0..5 новых NPC,
## сейв/загрузка, кнопки новых NPC, guard +8 только за сюжетные квесты.
## Запуск: godot --headless --path . res://tests/scenario_social_probe.tscn

var _passes := 0
var _failures: Array[String] = []


func check(cond: bool, test_name: String) -> void:
	if cond:
		_passes += 1
	else:
		_failures.append(test_name)
		print("FAIL: ", test_name)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("RESULT: %d passed, %d failed" % [_passes, _failures.size()])
	if _failures.is_empty():
		print("ALL TESTS PASSED")
		get_tree().quit(0)
	else:
		print("FAILED TESTS: ", _failures)
		get_tree().quit(1)


const NPCS := ["elder", "edward", "marta", "tom", "anna", "oleg", "boris",
	"mira", "torin", "elara", "kain", "garrick", "lyra", "veyra"]
const NEW_NPCS := ["mira", "torin", "elara", "kain", "garrick", "lyra", "veyra"]
const PHASES := ["dawn", "day", "dusk", "night"]
const GIFT_STARS := ["gift_moon_tea", "gift_dew_crystal", "gift_honey_pie", "gift_amber_comb",
	"gift_scarf_scout", "gift_forest_wreath", "gift_wolf_charm", "gift_star_brooch"]


func _run() -> void:
	# gift_* живут в CatalogPotionsMagicPack — регистрируем в Inventory,
	# как main.gd:1115 (без главной сцены их нет в get_item_info).
	CatalogPotionsMagicPack.register(Inventory)
	# Подарки: все id (включая 8 gift_*) — живые предметы каталога.
	var seen_gifts: Dictionary = {}
	for npc_id in NPCS:
		var gifts: Array = NpcSocialData.GIFTS.get(npc_id, [])
		check(not gifts.is_empty(), "список подарков непустой: %s" % npc_id)
		for g in gifts:
			seen_gifts[String(g)] = true
			check(not Inventory.get_item_info(String(g)).is_empty(), "подарок существует: %s -> %s" % [npc_id, String(g)])
	for gid in GIFT_STARS:
		check(seen_gifts.has(gid), "gift_* используется: %s" % gid)
		check(not Inventory.get_item_info(gid).is_empty(), "gift_* в каталоге: %s" % gid)

	# Idle-реплики по 4 фазам и пост-финальные — у всех 14.
	for npc_id in NPCS:
		for ph in PHASES:
			var line := NpcSocialData.get_idle_line(npc_id, ph, false)
			check(line != "" and line != "Доброго пути, Антонио.", "idle-реплика: %s %s" % [npc_id, ph])
		check(String(NpcSocialData.POSTGAME_LINES.get(npc_id, "")) != "", "пост-финальная реплика: %s" % npc_id)
		var react := NpcSocialData.get_gift_reaction(npc_id, true)
		check(String(react.get("mood", "")) in NpcSocialData.EXPRESSIONS, "реакция: mood валиден: %s" % npc_id)
		check(String(react.get("text", "")) != "", "реакция: текст непустой: %s" % npc_id)
		check(NpcSocialData.get_trust_title(0) == "Незнакомец", "титул доверия 0")
		check(NpcSocialData.get_trust_title(5) == "Хранитель клятвы", "титул доверия 5")

	# Доверие 0..5: только новые NPC, кламп, жители не трогаются.
	NpcSocialData.reset()
	for npc_id in NEW_NPCS:
		check(NpcSocialData.get_trust(npc_id) == 0, "доверие стартует с 0: %s" % npc_id)
		check(NpcSocialData.add_trust(npc_id, 3) == 3, "доверие +3: %s" % npc_id)
		check(NpcSocialData.add_trust(npc_id, 99) == 5, "доверие кламп 5: %s" % npc_id)
		check(NpcSocialData.add_trust(npc_id, -99) == 0, "доверие кламп 0: %s" % npc_id)
	for npc_id in ["elder", "edward", "marta", "tom", "anna", "oleg", "boris"]:
		check(NpcSocialData.add_trust(npc_id, 1) == 0, "житель не в трекере 0..5: %s" % npc_id)

	# Сейв/загрузка доверия новых NPC.
	NpcSocialData.reset()
	NpcSocialData.add_trust("mira", 2)
	NpcSocialData.add_trust("garrick", 4)
	var saved := NpcSocialData.save_data()
	NpcSocialData.reset()
	check(NpcSocialData.get_trust("mira") == 0, "reset сбрасывает доверие")
	NpcSocialData.load_data(saved)
	check(NpcSocialData.get_trust("mira") == 2, "load_data восстанавливает mira 2")
	check(NpcSocialData.get_trust("garrick") == 4, "load_data восстанавливает garrick 4")
	# Транспорт через SocialVillageLife: секция npc_social внутри social_village.
	var social := SocialVillageLife.new()
	add_child(social)
	var bucket := social.save_data()
	check((bucket.get("npc_social", {}) as Dictionary).get("trust_new", {}).get("mira", -1) == 2, "save_data SocialVillageLife несёт npc_social")
	NpcSocialData.reset()
	social.load_data(bucket)
	check(NpcSocialData.get_trust("mira") == 2, "load_data SocialVillageLife восстанавливает npc_social")

	# Кнопки: у нового NPC — разговор + подарок/подсказка, у жителя — пусто.
	var mira_actions := NpcSocialData.build_new_npc_actions(self, "mira")
	check(mira_actions.size() == 2, "у нового NPC 2 кнопки (факт %d)" % mira_actions.size())
	check(NpcSocialData.build_new_npc_actions(self, "elder").is_empty(), "у жителя кнопок нет (строит SocialVillageLife)")

	# Guard +8: побочный квест НЕ даёт доверие жителям, сюжетный — даёт.
	StoryQuests.reset()
	StoryQuests.set_guild_rank("S")
	var before_marta := social.get_trust("marta")
	Events.story_quest_completed.emit("job_hunter_1", {})
	check(social.get_trust("marta") == before_marta, "guard: side-квест не даёт +8 жителям")
	Events.story_quest_completed.emit("story_01", {})
	check(social.get_trust("marta") == before_marta + 8, "guard: сюжетный квест даёт +8 жителям")
	check(social.get_trust("edward") == before_marta + 8, "guard: +8 всем жителям за сюжет")
	# quest_completed (+4 Эдварду) — как раньше, без фильтра по категории.
	var ed_before := social.get_trust("edward")
	Events.quest_completed.emit("job_hunter_1", {})
	check(social.get_trust("edward") == ed_before + 4, "quest_completed: +4 Эдварду за любой квест")

	NpcSocialData.reset()
	StoryQuests.reset()
	social.queue_free()
