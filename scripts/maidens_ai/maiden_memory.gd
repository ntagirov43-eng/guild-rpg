class_name MaidenMemory
extends RefCounted

## Отдельная память лесных дев (Этап А): user://ai_memory.json.
## Хранит профиль игрока и до 20 коротких фактов на деву (день + строка).
## Характер дев сюда не пишется — он живёт в ForestMaidensData.
## Удаление user://ai_memory.json не ломает загрузку и старые сейвы v6.

const MEMORY_PATH: String = "user://ai_memory.json"
const MAX_FACTS_PER_MAIDEN: int = 20
const MAX_FACT_LEN: int = 120
const MAX_CHAT_ENTRIES: int = 30
const MAX_CHAT_LEN: int = 260
const MAIDEN_IDS: Array[String] = ["sylvia", "luna", "aurelia"]

var _data: Dictionary = {}


func _init() -> void:
	_data = _make_default()


func load_memory() -> void:
	_data = _make_default()
	if not FileAccess.file_exists(MEMORY_PATH):
		return
	var f := FileAccess.open(MEMORY_PATH, FileAccess.READ)
	if f == null:
		return
	var raw_text: String = f.get_as_text()
	f.close()
	if raw_text.strip_edges() == "":
		return
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		return
	_merge_loaded(parsed as Dictionary)


func save_memory() -> void:
	var f := FileAccess.open(MEMORY_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(_data, "\t"))
	f.close()


func reset() -> void:
	_data = _make_default()
	save_memory()


func get_player_profile() -> Dictionary:
	return Dictionary(_data.get("player", {})).duplicate(true)


func update_player_profile(patch: Dictionary) -> void:
	var p: Dictionary = _data["player"]
	var changed: bool = false
	for k_var: Variant in patch.keys():
		var k: String = String(k_var)
		if k == "boss_kills":
			var incoming: Array = patch[k_var] if patch[k_var] is Array else []
			var cur: Array = p.get("boss_kills", [])
			for bid_var: Variant in incoming:
				var bid: String = String(bid_var)
				if bid != "" and not cur.has(bid):
					cur.append(bid)
					changed = true
			p["boss_kills"] = cur
		elif p.get(k) != patch[k_var]:
			p[k] = patch[k_var]
			changed = true
	if changed:
		save_memory()


func record_boss_kill(boss_id: String) -> void:
	if boss_id != "":
		update_player_profile({"boss_kills": [boss_id]})


func sync_maiden_state(maiden_id: String, trust: int, met_day: int = -1, last_talk_day: int = -1) -> void:
	var maidens: Dictionary = _data["maidens"]
	if not maidens.has(maiden_id):
		maidens[maiden_id] = _make_maiden_entry()
	var rec: Dictionary = maidens[maiden_id]
	var changed: bool = false
	if int(rec.get("trust", 0)) != trust:
		rec["trust"] = trust
		changed = true
	if met_day > 0 and int(rec.get("met_day", 0)) <= 0:
		rec["met_day"] = met_day
		changed = true
	if last_talk_day > 0 and int(rec.get("last_talk_day", 0)) != last_talk_day:
		rec["last_talk_day"] = last_talk_day
		changed = true
	if changed:
		save_memory()


## Записывает короткий факт (только от кода игры после реального события).
func record_fact(maiden_id: String, text: String, day: int) -> void:
	var clean: String = text.strip_edges()
	if maiden_id == "" or clean == "":
		return
	if clean.length() > MAX_FACT_LEN:
		clean = clean.left(MAX_FACT_LEN)
	var maidens: Dictionary = _data["maidens"]
	if not maidens.has(maiden_id):
		maidens[maiden_id] = _make_maiden_entry()
	var facts: Array = maidens[maiden_id]["facts"]
	if not facts.is_empty():
		var prev: Dictionary = facts[facts.size() - 1]
		if int(prev.get("day", -1)) == day and String(prev.get("text", "")) == clean:
			return
	facts.append({"day": maxi(1, day), "text": clean})
	while facts.size() > MAX_FACTS_PER_MAIDEN:
		facts.pop_front()
	save_memory()


func record_fact_for_maidens(maiden_ids: Array, text: String, day: int) -> void:
	for mid_var: Variant in maiden_ids:
		record_fact(String(mid_var), text, day)


func get_facts(maiden_id: String, limit: int = MAX_FACTS_PER_MAIDEN) -> Array:
	var maidens: Dictionary = _data["maidens"]
	if not maidens.has(maiden_id):
		return []
	var facts: Array = maidens[maiden_id].get("facts", [])
	var n: int = facts.size()
	if n == 0 or limit <= 0:
		return []
	var out: Array = []
	for i in range(maxi(0, n - limit), n):
		out.append(Dictionary(facts[i]).duplicate(true))
	return out


func get_last_fact(maiden_id: String) -> Dictionary:
	var list: Array = get_facts(maiden_id, 1)
	return list[0] if not list.is_empty() else {}


func record_chat(maiden_id: String, role: String, text: String, day: int, mood: String = "neutral") -> void:
	var clean: String = text.strip_edges()
	if maiden_id == "" or clean == "":
		return
	var r: String = "player" if role == "player" else "maiden"
	var rec: Dictionary = _ensure_maiden(maiden_id)
	var chat: Array = rec["chat"]
	chat.append({
		"day": maxi(1, day),
		"role": r,
		"text": clean.left(MAX_CHAT_LEN),
		"mood": mood if mood != "" else "neutral",
	})
	while chat.size() > MAX_CHAT_ENTRIES:
		chat.pop_front()
	save_memory()


func get_chat(maiden_id: String, limit: int = MAX_CHAT_ENTRIES) -> Array:
	var maidens: Dictionary = _data["maidens"]
	if not maidens.has(maiden_id) or limit <= 0:
		return []
	var chat: Array = maidens[maiden_id].get("chat", [])
	var n: int = chat.size()
	var out: Array = []
	for i in range(maxi(0, n - limit), n):
		out.append(Dictionary(chat[i]).duplicate(true))
	return out


func get_pending_suggestion(maiden_id: String) -> Dictionary:
	var maidens: Dictionary = _data["maidens"]
	if not maidens.has(maiden_id):
		return {}
	return Dictionary(maidens[maiden_id].get("pending_suggestion", {})).duplicate(true)


func set_pending_suggestion(maiden_id: String, kind: String, text: String, day: int) -> void:
	var rec: Dictionary = _ensure_maiden(maiden_id)
	if kind == "" or text.strip_edges() == "":
		rec["pending_suggestion"] = {}
	else:
		rec["pending_suggestion"] = {"kind": kind, "text": text.strip_edges().left(MAX_FACT_LEN), "day": maxi(1, day)}
	save_memory()


func clear_pending_suggestion(maiden_id: String) -> void:
	set_pending_suggestion(maiden_id, "", "", 1)


func get_offended_day(maiden_id: String) -> int:
	var maidens: Dictionary = _data["maidens"]
	if not maidens.has(maiden_id):
		return 0
	return int(maidens[maiden_id].get("offended_day", 0))


func set_offended_day(maiden_id: String, day: int) -> void:
	var rec: Dictionary = _ensure_maiden(maiden_id)
	rec["offended_day"] = maxi(0, day)
	save_memory()


func get_last_mood(maiden_id: String) -> String:
	var maidens: Dictionary = _data["maidens"]
	if not maidens.has(maiden_id):
		return "neutral"
	var m: String = String(maidens[maiden_id].get("last_mood", "neutral"))
	return m if m != "" else "neutral"


func set_last_mood(maiden_id: String, mood: String) -> void:
	if mood == "":
		return
	var rec: Dictionary = _ensure_maiden(maiden_id)
	if String(rec.get("last_mood", "neutral")) != mood:
		rec["last_mood"] = mood
		save_memory()


func record_gift_received(maiden_id: String, item_id: String) -> void:
	if item_id == "":
		return
	var rec: Dictionary = _ensure_maiden(maiden_id)
	var gifts: Dictionary = rec["gifts_received"]
	gifts[item_id] = int(gifts.get(item_id, 0)) + 1
	save_memory()


func get_gifts_received(maiden_id: String) -> Dictionary:
	var maidens: Dictionary = _data["maidens"]
	if not maidens.has(maiden_id):
		return {}
	return Dictionary(maidens[maiden_id].get("gifts_received", {})).duplicate(true)


func get_shared_day(maiden_id: String) -> int:
	var maidens: Dictionary = _data["maidens"]
	if not maidens.has(maiden_id):
		return 0
	return int(maidens[maiden_id].get("shared_day", 0))


func set_shared_day(maiden_id: String, day: int) -> void:
	var rec: Dictionary = _ensure_maiden(maiden_id)
	rec["shared_day"] = maxi(0, day)
	save_memory()


func _ensure_maiden(maiden_id: String) -> Dictionary:
	var maidens: Dictionary = _data["maidens"]
	if not maidens.has(maiden_id):
		maidens[maiden_id] = _make_maiden_entry()
	return maidens[maiden_id]


func _make_default() -> Dictionary:
	var maidens: Dictionary = {}
	for mid: String in MAIDEN_IDS:
		maidens[mid] = _make_maiden_entry()
	return {
		"player": {
			"name": "Антонио",
			"level": 1,
			"rank": "F",
			"story_step": "",
			"last_prayer_day": 0,
			"boss_kills": [],
		},
		"maidens": maidens,
	}


func _make_maiden_entry() -> Dictionary:
	return {
		"trust": 0,
		"met_day": 0,
		"last_talk_day": 0,
		"facts": [],
		"chat": [],
		"pending_suggestion": {},
		"offended_day": 0,
		"last_mood": "neutral",
		"gifts_received": {},
		"shared_day": 0,
	}


func _merge_loaded(src: Dictionary) -> void:
	if src.get("player") is Dictionary:
		var sp: Dictionary = src["player"]
		var dp: Dictionary = _data["player"]
		dp["name"] = String(sp.get("name", "Антонио"))
		dp["level"] = maxi(1, int(sp.get("level", 1)))
		dp["rank"] = String(sp.get("rank", "F"))
		dp["story_step"] = String(sp.get("story_step", ""))
		dp["last_prayer_day"] = maxi(0, int(sp.get("last_prayer_day", 0)))
		var bk: Array = []
		if sp.get("boss_kills") is Array:
			for v: Variant in sp["boss_kills"]:
				var s: String = String(v)
				if s != "" and not bk.has(s):
					bk.append(s)
		dp["boss_kills"] = bk

	if src.get("maidens") is Dictionary:
		var sm: Dictionary = src["maidens"]
		for mid_var: Variant in sm.keys():
			var mid: String = String(mid_var)
			if not (sm[mid_var] is Dictionary):
				continue
			var sr: Dictionary = sm[mid_var]
			var dr: Dictionary = _make_maiden_entry()
			dr["trust"] = clampi(int(sr.get("trust", 0)), 0, 5)
			dr["met_day"] = maxi(0, int(sr.get("met_day", 0)))
			dr["last_talk_day"] = maxi(0, int(sr.get("last_talk_day", 0)))
			var facts: Array = []
			if sr.get("facts") is Array:
				for fv: Variant in sr["facts"]:
					if fv is Dictionary:
						var ft: String = String((fv as Dictionary).get("text", "")).strip_edges()
						if ft != "":
							facts.append({"day": maxi(1, int((fv as Dictionary).get("day", 1))), "text": ft.left(MAX_FACT_LEN)})
			while facts.size() > MAX_FACTS_PER_MAIDEN:
				facts.pop_front()
			dr["facts"] = facts

			var chat: Array = []
			if sr.get("chat") is Array:
				for cv: Variant in sr["chat"]:
					if cv is Dictionary:
						var cd: Dictionary = cv
						var ct: String = String(cd.get("text", "")).strip_edges()
						if ct != "":
							chat.append({
								"day": maxi(1, int(cd.get("day", 1))),
								"role": "player" if String(cd.get("role", "")) == "player" else "maiden",
								"text": ct.left(MAX_CHAT_LEN),
								"mood": String(cd.get("mood", "neutral")),
							})
			while chat.size() > MAX_CHAT_ENTRIES:
				chat.pop_front()
			dr["chat"] = chat

			if sr.get("pending_suggestion") is Dictionary:
				var ps: Dictionary = sr["pending_suggestion"]
				var pk: String = String(ps.get("kind", "")).strip_edges()
				var pt: String = String(ps.get("text", "")).strip_edges()
				if pk != "" and pt != "":
					dr["pending_suggestion"] = {"kind": pk, "text": pt.left(MAX_FACT_LEN), "day": maxi(1, int(ps.get("day", 1)))}

			dr["offended_day"] = maxi(0, int(sr.get("offended_day", 0)))
			dr["last_mood"] = String(sr.get("last_mood", "neutral"))
			dr["shared_day"] = maxi(0, int(sr.get("shared_day", 0)))
			if sr.get("gifts_received") is Dictionary:
				var gr_out: Dictionary = {}
				for gk_var: Variant in (sr["gifts_received"] as Dictionary).keys():
					var cnt: int = int((sr["gifts_received"] as Dictionary)[gk_var])
					if cnt > 0:
						gr_out[String(gk_var)] = cnt
				dr["gifts_received"] = gr_out

			_data["maidens"][mid] = dr

