class_name MaidenLLM
extends Node

## Опциональный живой ИИ дев по ключу игрока (Этап Б).
## Ключ, base_url и model вводятся игроком в настройках и хранятся ТОЛЬКО
## в user://ai_llm_config.json (не в коде, не в res:// и не в APK).
## При отсутствии ключа/интернета/ошибке молча откатывается на Этап А (MaidenAI).

const Data := preload("res://scripts/forest_maidens_data.gd")
const MaidenAIScript := preload("res://scripts/maidens_ai/maiden_ai.gd")

const CONFIG_PATH: String = "user://ai_llm_config.json"
const TIMEOUT_SEC: float = 8.0
const MAX_TEXT_LEN: int = 260
const MAX_SUGGESTION_LEN: int = 120
const ALLOWED_SUGGESTION_KINDS: Array[String] = [
	"chop_wood", "mine_ore", "hunt_hound", "visit_zone",
	"talk_npc", "turn_in_quest", "pray", "rest",
]

var _enabled: bool = false
var _api_key: String = ""
var _base_url: String = ""
var _model: String = ""

var _http: HTTPRequest = null
var _busy: bool = false
var _pending_cb: Callable = Callable()
var _pending_maiden_id: String = ""
var _pending_ctx: Dictionary = {}


func _ready() -> void:
	load_config()
	_http = HTTPRequest.new()
	_http.name = "MaidenLLMHttp"
	_http.timeout = TIMEOUT_SEC
	_http.request_completed.connect(_on_request_completed)
	add_child(_http)


func load_config() -> void:
	_enabled = false
	_api_key = ""
	_base_url = ""
	_model = ""
	if not FileAccess.file_exists(CONFIG_PATH):
		return
	var f := FileAccess.open(CONFIG_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed
	_enabled = bool(d.get("enabled", false))
	_api_key = String(d.get("api_key", "")).strip_edges()
	_base_url = String(d.get("base_url", "")).strip_edges()
	_model = String(d.get("model", "")).strip_edges()


func save_config(api_key: String, base_url: String, model: String, enabled: bool) -> bool:
	_enabled = enabled
	_api_key = api_key.strip_edges()
	_base_url = base_url.strip_edges()
	_model = model.strip_edges()
	var f := FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({
		"enabled": _enabled,
		"api_key": _api_key,
		"base_url": _base_url,
		"model": _model,
	}, "\t"))
	f.close()
	return true


func is_available() -> bool:
	return _enabled and _api_key != "" and _base_url != "" and _model != "" and _http != null and not _busy


func get_unavailable_reason() -> String:
	if not _enabled:
		return "disabled"
	if _api_key == "":
		return "no_key"
	if _base_url == "":
		return "no_url"
	if _model == "":
		return "no_model"
	if _busy:
		return "busy"
	return "unavailable"


static func format_error(reason: String, code: int = 0) -> String:
	match reason:
		"bad_model":
			return "код 404: нет такой модели"
		"bad_key":
			return "код 401: неверный ключ"
		"timeout":
			return "таймаут %d с" % int(TIMEOUT_SEC)
		"no_network":
			return "нет сети"
		"bad_json":
			return "ответ не распознан"
		"disabled":
			return "живой ИИ выключен в настройках"
		"no_key":
			return "ключ API не введён"
		"no_model":
			return "модель не указана в настройках"
		"no_url":
			return "адрес API не указан"
		"busy":
			return "ИИ уже отвечает"
		_:
			if code > 0:
				return "код %d" % code
			return "ошибка соединения"


func request_reply(
	game: Node,
	maiden_id: String,
	memory: MaidenMemory,
	ai: MaidenAI,
	trust: int,
	blessed_today: bool,
	callback: Callable,
	player_text: String = "",
	allow_suggestion: bool = false
) -> void:
	if not is_available() or not Data.MAIDENS.has(maiden_id):
		if callback.is_valid():
			callback.call({"ok": false, "reason": get_unavailable_reason(), "code": 0})
		return

	var cfg: Dictionary = Data.MAIDENS[maiden_id]
	var profile: Dictionary = memory.get_player_profile()
	var facts: Array = memory.get_facts(maiden_id, 5)
	var fact_lines: Array[String] = []
	for fv: Variant in facts:
		var fd: Dictionary = fv
		fact_lines.append("день %d: %s" % [int(fd.get("day", 1)), String(fd.get("text", ""))])

	var pos: Vector2 = ai.get_actor_pos(maiden_id)
	var cell := Vector2i(int(floor(pos.x / 32.0)), int(floor(pos.y / 32.0)))
	var wp_count: int = ai.get_waypoint_count(maiden_id)
	var allowed_moods: Array = Dictionary(cfg["expressions"]).keys()
	var cur_zone: String = String(game.get("current_zone")) if game != null else String(cfg["zone"])
	var gold_val: int = int(game.get("gold")) if game != null else 0
	var hp_val: int = int(game.get("player_hp")) if game != null else 100
	var max_hp_val: int = maxi(1, int(game.get("player_max_hp")) if game != null else 100)
	var t_info: Dictionary = TimeSystem.now()
	var hour_val: int = int(t_info.get("hour", 12))
	var phase_ru: String = _phase_ru(TimeSystem.get_phase_name())
	var active_sq: String = StoryQuests.get_active_quest_id()
	var sq_title: String = String(StoryQuests.get_quest(active_sq).get("title", active_sq)) if active_sq != "" else "нет"
	var bag_summary: String = _build_bag_summary()

	var clean_player: String = player_text.strip_edges()
	var reply_rule: String = "Отвечай именно на сообщение игрока. " if clean_player != "" else ""
	var suggest_rule: String = (
		"Можешь добавить необязательное поле \"suggestion\":{\"kind\":\"...\",\"text\":\"...\"} (1 короткий дружеский совет, не приказ) с kind из: %s; если совет не нужен — \"suggestion\":null."
		% ", ".join(ALLOWED_SUGGESTION_KINDS)
	) if allow_suggestion else "Поле \"suggestion\" ставь null."

	var system_prompt: String = (
		"Ты дружественный персонаж мирной фэнтези-RPG «Гильдия авантюристов»: %s (%s). "
		+ "%sОтвечай на русском, кратко (1–2 фразы), в характере персонажа, без 18+. "
		+ "Не выдумывай новые зоны, предметы, квесты или NPC. "
		+ "Верни СТРОГО JSON без markdown: "
		+ "{\"text\":\"...\",\"mood\":\"...\",\"action\":\"stay\",\"waypoint\":0,\"suggestion\":null}. "
		+ "Допустимые mood: %s. "
		+ "Допустимые action: stay, walk_to (waypoint 0..%d), follow_player, %s%s. %s"
	) % [
		String(cfg["full_label"]),
		String(cfg["title"]),
		reply_rule,
		", ".join(allowed_moods),
		maxi(0, wp_count - 1),
		"attack_wolf (только shadow_hound), " if maiden_id == "luna" else "",
		"bless" if (trust >= 1 and not blessed_today) else "stay",
		suggest_rule,
	]

	var user_prompt: String = (
		"Зона: %s, клетка: %d,%d. Время: %02d:00 (%s). Рядом: %s. "
		+ "Игрок: %s, ур.%d, HP %d/%d, золото %d, ранг %s, активный сюжет: %s. "
		+ "Сумка: %s. Доверие: %d/5. "
		+ "Последние факты памяти: %s."
	) % [
		cur_zone, cell.x, cell.y, hour_val, phase_ru, ai.get_nearby_summary(game, maiden_id),
		String(profile.get("name", "Антонио")), int(profile.get("level", 1)),
		hp_val, max_hp_val, gold_val, String(profile.get("rank", "F")), sq_title,
		bag_summary, trust, "; ".join(fact_lines) if not fact_lines.is_empty() else "пока нет",
	]

	var messages: Array = [
		{"role": "system", "content": system_prompt},
		{"role": "user", "content": user_prompt},
	]
	if clean_player != "":
		messages.append({"role": "user", "content": clean_player})

	var endpoint: String = _base_url.trim_suffix("/") + "/chat/completions"
	var body_str: String = JSON.stringify({
		"model": _model,
		"temperature": 0.6,
		"max_tokens": 180,
		"messages": messages,
	})
	var headers := PackedStringArray([
		"Content-Type: application/json",
		"Authorization: Bearer " + _api_key,
	])

	_busy = true
	_pending_cb = callback
	_pending_maiden_id = maiden_id
	_pending_ctx = {
		"allowed_moods": allowed_moods,
		"wp_count": wp_count,
		"trust": trust,
		"blessed_today": blessed_today,
		"allow_suggestion": allow_suggestion,
	}
	if _http.request(endpoint, headers, HTTPClient.METHOD_POST, body_str) != OK:
		_finish_pending({"ok": false, "reason": "no_network", "code": 0})


func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		var net_reason: String = "timeout" if result == HTTPRequest.RESULT_TIMEOUT else "no_network"
		_finish_pending({"ok": false, "reason": net_reason, "code": 0})
		return
	if response_code == 401:
		_finish_pending({"ok": false, "reason": "bad_key", "code": 401})
		return
	if response_code == 404:
		_finish_pending({"ok": false, "reason": "bad_model", "code": 404})
		return
	if response_code < 200 or response_code >= 300:
		_finish_pending({"ok": false, "reason": "http_%d" % response_code, "code": response_code})
		return
	var outer: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (outer is Dictionary):
		_finish_pending({"ok": false, "reason": "bad_json", "code": response_code})
		return
	var choices: Variant = (outer as Dictionary).get("choices", [])
	if not (choices is Array) or (choices as Array).is_empty():
		_finish_pending({"ok": false, "reason": "bad_json", "code": response_code})
		return
	var msg: Variant = Dictionary((choices as Array)[0]).get("message", {})
	var content: String = String(Dictionary(msg).get("content", "")).strip_edges()
	_finish_pending(_parse_and_validate(_pending_maiden_id, content, _pending_ctx, response_code))


func _parse_and_validate(maiden_id: String, raw_content: String, ctx: Dictionary, response_code: int = 200) -> Dictionary:
	var start: int = raw_content.find("{")
	var end: int = raw_content.rfind("}")
	if start < 0 or end <= start:
		return {"ok": false, "reason": "bad_json", "code": response_code}
	var parsed: Variant = JSON.parse_string(raw_content.substr(start, end - start + 1))
	if not (parsed is Dictionary):
		return {"ok": false, "reason": "bad_json", "code": response_code}
	var d: Dictionary = parsed
	var text: String = String(d.get("text", "")).strip_edges()
	if text == "":
		return {"ok": false, "reason": "bad_json", "code": response_code}
	if text.length() > MAX_TEXT_LEN:
		text = text.left(MAX_TEXT_LEN)

	var allowed_moods: Array = ctx.get("allowed_moods", ["neutral"])
	var mood: String = String(d.get("mood", "neutral"))
	if not allowed_moods.has(mood):
		mood = "neutral"

	var action: String = String(d.get("action", "stay"))
	if not MaidenAIScript.ALLOWED_ACTIONS.has(action):
		action = "stay"
	if action == "attack_wolf" and maiden_id != "luna":
		action = "stay"
	if action == "bless" and (int(ctx.get("trust", 0)) < 1 or bool(ctx.get("blessed_today", false))):
		action = "stay"
	var wp_idx: int = int(d.get("waypoint", 0))
	if action == "walk_to" and (wp_idx < 0 or wp_idx >= int(ctx.get("wp_count", 0))):
		action = "stay"

	var suggestion: Dictionary = {}
	if bool(ctx.get("allow_suggestion", false)) and d.get("suggestion") is Dictionary:
		var sd: Dictionary = d["suggestion"]
		var skind: String = String(sd.get("kind", "")).strip_edges()
		var stext: String = String(sd.get("text", "")).strip_edges()
		if ALLOWED_SUGGESTION_KINDS.has(skind) and stext != "":
			suggestion = {"kind": skind, "text": stext.left(MAX_SUGGESTION_LEN)}

	return {
		"ok": true,
		"text": text,
		"mood": mood,
		"action": action,
		"waypoint": wp_idx,
		"suggestion": suggestion,
	}


func _finish_pending(res: Dictionary) -> void:
	_busy = false
	var cb: Callable = _pending_cb
	_pending_cb = Callable()
	_pending_maiden_id = ""
	_pending_ctx = {}
	if cb.is_valid():
		cb.call(res)


func _build_bag_summary() -> String:
	var potions: int = Inventory.get_count("health_potion") + Inventory.get_count("greater_potion") + Inventory.get_count("potion_hp_greater")
	var parts: Array[String] = ["зелий %d" % potions]
	var key_ids: Array[String] = ["torch_resin", "herb", "berry", "wood", "ore", "crystal", "hound_meat"]
	for iid: String in key_ids:
		var cnt: int = Inventory.get_count(iid)
		if cnt > 0:
			var nm: String = String(Inventory.get_item_info(iid).get("name", iid))
			parts.append("%s ×%d" % [nm, cnt])
			if parts.size() >= 5:
				break
	return ", ".join(parts)


static func _phase_ru(phase: StringName) -> String:
	match phase:
		&"dawn": return "рассвет"
		&"day": return "день"
		&"dusk": return "сумерки"
		_: return "ночь"

