extends Node
## Проба портретов сценария (2026-12-08): 14 листов 3×2 (7 жителей + 7 новых NPC),
## все 6 эмоций каждого — AtlasTexture без ошибок, регион внутри листа.
## Запуск: godot --headless --path . res://tests/scenario_portraits_probe.tscn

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
const MOODS := ["neutral", "happy", "surprised", "shy", "serious", "wink"]


func _run() -> void:
	check(NPCS.size() == 14, "NPC с портретами: 14")
	for npc_id in NPCS:
		check(NpcSocialData.has_portrait(npc_id), "лист существует: %s" % npc_id)
		var first_tex: Texture2D = null
		for mood in MOODS:
			var tex := NpcSocialData.get_portrait(npc_id, mood)
			check(tex != null, "портрет не null: %s %s" % [npc_id, mood])
			if tex == null:
				continue
			if first_tex == null:
				first_tex = tex
			# Все эмоции — из одного листа 3×2: ячейка > 0, регион внутри листа.
			if tex is AtlasTexture:
				var at := tex as AtlasTexture
				var sheet := at.atlas
				check(sheet != null, "атлас листа задан: %s %s" % [npc_id, mood])
				if sheet != null:
					var w := float(sheet.get_width())
					var h := float(sheet.get_height())
					check(w > 0.0 and h > 0.0, "лист имеет размер: %s" % npc_id)
					var reg := at.region
					check(reg.size.x > 0.0 and reg.size.y > 0.0, "регион непустой: %s %s" % [npc_id, mood])
					check(absf(reg.size.x - w / 3.0) < 1.5, "ширина ячейки = лист/3: %s %s" % [npc_id, mood])
					check(absf(reg.size.y - h / 2.0) < 1.5, "высота ячейки = лист/2: %s %s" % [npc_id, mood])
					check(reg.end.x <= w + 0.5 and reg.end.y <= h + 0.5, "регион внутри листа: %s %s" % [npc_id, mood])
		# Кэш: повторный вызов отдаёт ту же текстуру.
		if first_tex != null:
			check(NpcSocialData.get_portrait(npc_id, "neutral") == first_tex, "портрет кэшируется: %s" % npc_id)

	# Неизвестные id и девы (у них свой слой) — null, без падения.
	check(NpcSocialData.get_portrait("sylvia") == null, "дева не в NpcSocialData: sylvia null")
	check(NpcSocialData.get_portrait("nobody") == null, "неизвестный NPC: null")
	check(not NpcSocialData.has_portrait("nobody"), "has_portrait неизвестного: false")
	check(NpcSocialData.is_new_npc("mira"), "mira — новый NPC")
	check(not NpcSocialData.is_new_npc("elder"), "elder — не новый NPC")

	# Портреты дев — через свой слой (регрессия: hud fallback не сломан).
	for maiden_id in ["sylvia", "luna", "aurelia"]:
		var mtex := ForestMaidensData.get_portrait(maiden_id, "neutral")
		check(mtex != null, "портрет девы жив: %s" % maiden_id)
