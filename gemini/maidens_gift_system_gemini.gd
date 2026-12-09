extends Node

## Единая система подарков девушкам (Сильвия, Луна, Аурелия, Марта, Анна).
## Доверие 0..100, любимые подарки из нового и базового каталога, реальные бонусы к статам героя.

const MAX_AFFECTION: int = 100

## Профили девушек: любимые подарки (+22..26), приятные (+10..16) и бонусы за уровни доверия.
const GIRL_PROFILES: Dictionary = {
	"sylvia": {
		"name": "Сильвия",
		"loved": ["gift_forest_wreath", "gift_dew_crystal"],
		"liked": ["gift_moon_tea", "gift_honey_pie", "berry", "herb"],
		"bonus_stat": "max_hp",       # +10 макс. HP за каждые 25 доверия (до +40 HP)
		"bonus_per_tier": 10,
		"bonus_label": "+%d к макс. HP (дар Сильвии)",
	},
	"luna": {
		"name": "Луна",
		"loved": ["gift_wolf_charm", "gift_scarf_scout"],
		"liked": ["gift_honey_pie", "hound_meat", "hound_fang", "leather"],
		"bonus_stat": "damage",       # +2 к урону за каждые 25 доверия (до +8 урона)
		"bonus_per_tier": 2,
		"bonus_label": "+%d к урону (поддержка Луны)",
	},
	"aurelia": {
		"name": "Аурелия",
		"loved": ["gift_star_brooch", "gift_dew_crystal"],
		"liked": ["gift_moon_tea", "gift_amber_comb", "crystal", "torch_resin"],
		"bonus_stat": "poison_resist",# +6% защиты от яда за каждые 25 доверия (до +24%)
		"bonus_per_tier": 6,
		"bonus_label": "+%d%% защиты от яда (свет Аурелии)",
	},
	"marta": {
		"name": "Марта",
		"loved": ["gift_amber_comb", "gift_scarf_scout"],
		"liked": ["gift_honey_pie", "crystal", "gold_ore", "berry"],
		"bonus_stat": "defense",      # +1 к защите за каждые 25 доверия (до +4 защиты)
		"bonus_per_tier": 1,
		"bonus_label": "+%d к защите (забота Марты)",
	},
	"anna": {
		"name": "Анна",
		"loved": ["gift_moon_tea", "gift_forest_wreath"],
		"liked": ["gift_honey_pie", "herb", "berry", "antidote_herb"],
		"bonus_stat": "max_hp",       # +8 макс. HP за каждые 25 доверия (до +32 HP)
		"bonus_per_tier": 8,
		"bonus_label": "+%d к макс. HP (отвары Анны)",
	},
}

var _affection: Dictionary = {}   # girl_id -> int (0..100)
var _gifts_today: Dictionary = {} # "girl_id:day" -> int (лимит 2 подарка в день)


func _ready() -> void:
	var events := get_node_or_null("/root/Events")
	if events != null:
		if events.has_signal(&"save_collect"):
			events.connect(&"save_collect", func(d: Dictionary) -> void: d["maidens_gifts"] = save_data())
		if events.has_signal(&"load_apply"):
			events.connect(&"load_apply", func(d: Dictionary) -> void: load_data(Dictionary(d.get("maidens_gifts", {}))))


func get_affection(girl_id: String) -> int:
	return clampi(int(_affection.get(girl_id, 0)), 0, MAX_AFFECTION)


## Возвращает суммарные постоянные бонусы Антонио от дружбы со всеми девушками.
func get_total_bonuses() -> Dictionary:
	var out: Dictionary = {"max_hp": 0, "damage": 0, "defense": 0, "poison_resist": 0.0}
	for gid_var: Variant in GIRL_PROFILES.keys():
		var gid: String = String(gid_var)
		var tiers: int = int(get_affection(gid) / 25)
		if tiers <= 0:
			continue
		var cfg: Dictionary = GIRL_PROFILES[gid]
		var stat_k: String = String(cfg["bonus_stat"])
		var val: int = tiers * int(cfg["bonus_per_tier"])
		if stat_k == "poison_resist":
			out["poison_resist"] = float(out["poison_resist"]) + float(val) / 100.0
		else:
			out[stat_k] = int(out[stat_k]) + val
	return out


## Дарит выбранный предмет девушке. Возвращает {ok, gain, mood, text}.
func give_gift(game: Node, girl_id: String, item_id: String) -> Dictionary:
	if not GIRL_PROFILES.has(girl_id) or Inventory.get_count(item_id) < 1:
		return {"ok": false, "gain": 0, "mood": "neutral", "text": "Предмета нет в сумке."}
	var day_key: String = "%s:%d" % [girl_id, TimeSystem.get_day()]
	if int(_gifts_today.get(day_key, 0)) >= 2:
		return {"ok": false, "gain": 0, "mood": "shy", "text": "Сегодня ты уже дарил ей 2 подарка — загляни завтра!"}

	var cfg: Dictionary = GIRL_PROFILES[girl_id]
	var meta: Dictionary = ItemCatalogCore.get_meta(item_id)
	var base_bonus: int = int(Dictionary(meta.get("stats", {})).get("trust_bonus", 0))
	var gain: int = 6
	var mood: String = "neutral"
	var react: String = "Спасибо за внимание, Антонио!"

	if Array(cfg["loved"]).has(item_id):
		gain = maxi(22, base_bonus)
		mood = "happy"
		react = "Ой! Это же именно то, о чём я мечтала! Спасибо огромное, Антонио!"
	elif Array(cfg["liked"]).has(item_id):
		gain = maxi(12, base_bonus)
		mood = "wink"
		react = "Какой приятный подарок! Ты умеешь поднять настроение."

	Inventory.remove_item(item_id, 1)
	_gifts_today[day_key] = int(_gifts_today.get(day_key, 0)) + 1
	_affection[girl_id] = clampi(get_affection(girl_id) + gain, 0, MAX_AFFECTION)

	if game != null:
		if game.has_method("_recalc_stats"):
			game._recalc_stats(false)
		if game.has_method("show_message"):
			game.show_message("%s получила подарок! Доверие +%d (%d/100)." % [
				String(cfg["name"]), gain, get_affection(girl_id)])
	return {"ok": true, "gain": gain, "mood": mood, "text": react}


## Строит кнопки подарков из сумки для панели любой девушки (Сильвия, Луна, Аурелия, Марта, Анна).
func build_gift_actions(game: Node, girl_id: String) -> Array:
	if not GIRL_PROFILES.has(girl_id):
		return []
	var out: Array = []
	var cfg: Dictionary = GIRL_PROFILES[girl_id]
	var candidates: Array = []
	candidates.append_array(Array(cfg["loved"]))
	candidates.append_array(Array(cfg["liked"]))

	var day_key: String = "%s:%d" % [girl_id, TimeSystem.get_day()]
	var left_today: int = maxi(0, 2 - int(_gifts_today.get(day_key, 0)))

	for item_var: Variant in candidates:
		var iid: String = String(item_var)
		var cnt: int = Inventory.get_count(iid)
		if cnt <= 0:
			continue
		var iname: String = String(Inventory.get_item_info(iid).get("name", iid))
		var is_loved: bool = Array(cfg["loved"]).has(iid)
		out.append({
			"label": "Подарить %s: %s (у вас %d) — %s" % [
				String(cfg["name"]), iname, cnt,
				"Любимый подарок!" if is_loved else "Приятный подарок"],
			"disabled": left_today <= 0 or get_affection(girl_id) >= MAX_AFFECTION,
			"action": func() -> void: give_gift(game, girl_id, iid),
		})
	return out


func save_data() -> Dictionary:
	return {"affection": _affection.duplicate(), "gifts_today": _gifts_today.duplicate()}


func load_data(data: Dictionary) -> void:
	_affection = Dictionary(data.get("affection", {})).duplicate()
	_gifts_today = Dictionary(data.get("gifts_today", {})).duplicate()