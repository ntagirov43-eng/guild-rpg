class_name WeaponOilMagicSystem
extends Node

## Обрабатывает:
## 1) Натирание оружия маслами (временные боевые баффы + яд при ударе);
## 2) Применение новых зелий, эликсиров и магических свитков из сумки;
## 3) Службу натирания и алхимии в зале Гильдии (у Эдварда);
## 4) Добучу/дроп редких зелий, масел и подарков с монстров.

var _active_oil: Dictionary = {}      # {id, name, damage, crit_pct, attack_speed_pct, lifesteal_pct, poison_dps, poison_chance, until}
var _active_elixirs: Dictionary = {}  # id -> {damage, defense, attack_speed_pct, move_speed_pct, poison_resist_pct, until}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	var events := get_node_or_null("/root/Events")
	if events != null:
		if events.has_signal(&"monster_killed"):
			events.connect(&"monster_killed", _on_monster_killed)
		if events.has_signal(&"new_game_started"):
			events.connect(&"new_game_started", func() -> void: clear_buffs())
		if events.has_signal(&"save_collect"):
			events.connect(&"save_collect", func(d: Dictionary) -> void: d["oil_magic"] = save_data())
		if events.has_signal(&"load_apply"):
			events.connect(&"load_apply", func(d: Dictionary) -> void: load_data(Dictionary(d.get("oil_magic", {}))))
	# game_loaded НЕ чистит баффы: load_apply идёт раньше game_loaded,
	# и очистка здесь стёрла бы только что восстановленные масла/эликсиры.


func clear_buffs() -> void:
	_active_oil.clear()
	_active_elixirs.clear()


func _now_sec() -> float:
	return Time.get_ticks_msec() / 1000.0


func _prune_expired() -> void:
	var now: float = _now_sec()
	if not _active_oil.is_empty() and float(_active_oil.get("until", 0.0)) <= now:
		_active_oil.clear()
	for k_var: Variant in _active_elixirs.keys():
		if float(Dictionary(_active_elixirs[k_var]).get("until", 0.0)) <= now:
			_active_elixirs.erase(k_var)


# --- Боевые бонусы для main.gd ---

func get_bonus_damage() -> int:
	_prune_expired()
	var total: int = int(_active_oil.get("damage", 0))
	for fx_var: Variant in _active_elixirs.values():
		total += int(Dictionary(fx_var).get("damage", 0))
	return total


func get_bonus_defense() -> int:
	_prune_expired()
	var total: int = 0
	for fx_var: Variant in _active_elixirs.values():
		total += int(Dictionary(fx_var).get("defense", 0))
	return total


func get_bonus_attack_speed_pct() -> float:
	_prune_expired()
	var pct: float = float(_active_oil.get("attack_speed_pct", 0.0))
	for fx_var: Variant in _active_elixirs.values():
		pct += float(Dictionary(fx_var).get("attack_speed_pct", 0.0))
	return pct / 100.0


func get_bonus_lifesteal_pct() -> float:
	_prune_expired()
	return float(_active_oil.get("lifesteal_pct", 0.0)) / 100.0


func get_bonus_crit_pct() -> float:
	_prune_expired()
	return float(_active_oil.get("crit_pct", 0.0)) / 100.0


## Сейв: храним ОСТАТОК секунд, а не абсолютный until (тики движка
## обнуляются при перезапуске — абсолютное значение дало бы бафф на часы).
func save_data() -> Dictionary:
	_prune_expired()
	var now: float = _now_sec()
	var oil_left: float = 0.0
	var oil_rec := {}
	if not _active_oil.is_empty():
		oil_left = maxf(0.0, float(_active_oil.get("until", 0.0)) - now)
		oil_rec = _active_oil.duplicate()
		oil_rec["until"] = oil_left
	var elixirs := {}
	for k_var: Variant in _active_elixirs.keys():
		var fx: Dictionary = Dictionary(_active_elixirs[k_var]).duplicate()
		fx["until"] = maxf(0.0, float(fx.get("until", 0.0)) - now)
		elixirs[String(k_var)] = fx
	return {"oil": oil_rec, "oil_left": oil_left, "elixirs": elixirs}


func load_data(data: Dictionary) -> void:
	clear_buffs()
	if data.is_empty():
		return
	var now: float = _now_sec()
	var oil_rec: Dictionary = Dictionary(data.get("oil", {}))
	var oil_left: float = float(data.get("oil_left", 0.0))
	if not oil_rec.is_empty() and oil_left > 0.0:
		oil_rec["until"] = now + oil_left
		_active_oil = oil_rec
	for k_var: Variant in Dictionary(data.get("elixirs", {})).keys():
		var fx: Dictionary = Dictionary(Dictionary(data["elixirs"])[k_var]).duplicate()
		var left: float = float(fx.get("until", 0.0))
		if left > 0.0:
			fx["until"] = now + left
			_active_elixirs[String(k_var)] = fx


func get_bonus_move_speed_pct() -> float:
	_prune_expired()
	var pct: float = 0.0
	for fx_var: Variant in _active_elixirs.values():
		pct += float(Dictionary(fx_var).get("move_speed_pct", 0.0))
	return pct / 100.0


func get_bonus_poison_resist() -> float:
	_prune_expired()
	var pct: float = 0.0
	for fx_var: Variant in _active_elixirs.values():
		pct += float(Dictionary(fx_var).get("poison_resist_pct", 0.0))
	return pct / 100.0


func get_oil_poison_hit() -> Dictionary:
	_prune_expired()
	var ch: float = float(_active_oil.get("poison_chance", 0.0))
	if ch <= 0.0:
		return {}
	return {
		"chance": ch / 100.0,
		"dps": float(_active_oil.get("poison_dps", 4.0)),
		"duration": 5.0,
		"stacks": 1,
	}


func get_active_oil_label() -> String:
	_prune_expired()
	if _active_oil.is_empty():
		return ""
	var left: int = maxi(1, ceili(float(_active_oil["until"]) - _now_sec()))
	return "%s (%dс)" % [String(_active_oil["name"]), left]


## Главная точка применения новых зелий, масел и свитков из сумки (вызывать в main.use_consumable).
func try_use_item(game: Node, item_id: String) -> bool:
	var meta: Dictionary = ItemCatalogCore.get_item_meta(item_id)
	if meta.is_empty() or Inventory.get_count(item_id) < 1:
		return false
	var cat: String = String(meta.get("category", ""))
	if not ["potion", "oil", "magic", "gift"].has(cat):
		return false

	var stats: Dictionary = Dictionary(meta.get("stats", {}))
	var iname: String = String(meta.get("name", item_id))

	# 1) Натирание оружия маслом
	if cat == "oil":
		if Inventory.get_equipped("weapon") == "":
			_msg(game, "Сначала надень оружие, чтобы натереть его «%s»." % iname)
			return false
		Inventory.remove_item(item_id, 1)
		var dur: float = float(stats.get("duration_sec", 120.0))
		_active_oil = {
			"id": item_id,
			"name": iname,
			"damage": int(stats.get("oil_damage", 0)),
			"crit_pct": float(stats.get("oil_crit_pct", 0.0)),
			"attack_speed_pct": float(stats.get("oil_attack_speed_pct", 0.0)),
			"lifesteal_pct": float(stats.get("oil_lifesteal_pct", 0.0)),
			"poison_dps": float(stats.get("oil_poison_dps", 0.0)),
			"poison_chance": float(stats.get("oil_poison_chance", 0.0)),
			"until": _now_sec() + dur,
		}
		Events.item_used.emit(item_id)
		_msg(game, "Оружие натёрто: %s (+%d урона на %d с)!" % [iname, int(_active_oil["damage"]), int(dur)])
		_refresh_hud(game)
		return true

	# 2) Магические свитки
	if cat == "magic":
		Inventory.remove_item(item_id, 1)
		_cast_scroll_effect(game, iname, stats)
		Events.item_used.emit(item_id)
		_refresh_hud(game)
		return true

	# 3) Зелья, эликсиры и съедобные подарки (пирог / чай)
	if cat == "gift" and not stats.has("heal") and not stats.has("restore_mp"):
		_msg(game, "«%s» — подарок для девушек! Отдай его при разговоре в лесу или деревне." % iname)
		return false

	Inventory.remove_item(item_id, 1)
	if int(stats.get("heal", 0)) > 0 and game.has_method("set_player_hp"):
		game.set_player_hp(int(game.get("player_hp")) + int(stats["heal"]))
	if int(stats.get("restore_mp", 0)) > 0:
		_restore_hero_mp(int(stats["restore_mp"]))
	if int(stats.get("restore_stamina", 0)) > 0:
		var p := game.get("player") as Node
		if p != null and p.has_method("restore_stamina_full"):
			p.restore_stamina_full()
	if int(stats.get("duration_sec", 0)) > 0:
		var fx: Dictionary = stats.duplicate()
		fx["until"] = _now_sec() + float(stats["duration_sec"])
		_active_elixirs[item_id] = fx
	Events.item_used.emit(item_id)
	_msg(game, "Использовано: %s!" % iname)
	_refresh_hud(game)
	return true


## Кнопки натирания оружия и покупки магии/зелий в зале Гильдии (у Эдварда).
func build_guild_alchemy_actions(game: Node) -> Array:
	var out: Array = []
	var gold: int = int(game.get("gold"))

	# Прямое натирание оружия у стойки Гильдии за золото (если нет масла в сумке)
	out.append({
		"label": "Натереть оружие в Гильдии (Ядовитая смазка, 40 з.) — +4 урона и яд на 3 мин",
		"disabled": gold < 40 or Inventory.get_equipped("weapon") == "",
		"action": func() -> void:
			if int(game.get("gold")) < 40 or Inventory.get_equipped("weapon") == "":
				return
			Events.gold_change_requested.emit(-40, &"guild_oil_coat")
			_active_oil = {
				"id": "guild_oil", "name": "Гильдейская ядовитая смазка",
				"damage": 4, "crit_pct": 5.0, "attack_speed_pct": 0.0,
				"lifesteal_pct": 0.0, "poison_dps": 4.0, "poison_chance": 40.0,
				"until": _now_sec() + 180.0,
			}
			_msg(game, "Мастер гильдии натёр твоё оружие ядовитой смазкой на 3 минуты!"),
	})

	# Быстрая покупка базовых зелий/свитков/подарков в Гильдии
	for item_id: String in ["antidote_herb", "potion_mana_small", "oil_guild_whetstone", "scroll_heal_wave", "gift_honey_pie"]:
		var info: Dictionary = Inventory.get_item_info(item_id)
		if info.is_empty():
			continue
		var price: int = int(info["price"])
		out.append({
			"label": "Гильдия: купить %s (%d з.) — %s" % [String(info["name"]), price, String(info["desc"])],
			"disabled": gold < price,
			"action": func() -> void:
				if int(game.get("gold")) >= price:
					Events.gold_change_requested.emit(-price, &"guild_supply_buy")
					Inventory.add_item(item_id, 1)
					_msg(game, "Куплено в Гильдии: %s!" % String(info["name"])),
		})
	return out


func _cast_scroll_effect(game: Node, iname: String, stats: Dictionary) -> void:
	if int(stats.get("heal", 0)) > 0 and game.has_method("set_player_hp"):
		game.set_player_hp(int(game.get("player_hp")) + int(stats["heal"]))
	if int(stats.get("restore_mp", 0)) > 0:
		_restore_hero_mp(int(stats["restore_mp"]))
	if int(stats.get("barrier_hp", 0)) > 0:
		var cur_b: int = int(game.get("_barrier_hp"))
		game.set("_barrier_hp", maxi(cur_b, int(stats["barrier_hp"])))
	if int(stats.get("aoe_damage", 0)) > 0:
		var p := game.get("player") as Node2D
		if p != null:
			var rad: float = float(stats.get("aoe_radius", 145.0))
			var dmg: int = int(stats["aoe_damage"])
			var p_dps: float = float(stats.get("poison_dps", 0.0))
			var p_dur: float = float(stats.get("poison_dur", 5.0))
			var ps: Node = game.get("poison_system") as Node
			for m: Node in game.get_tree().get_nodes_in_group("monsters"):
				if not is_instance_valid(m) or bool(m.get("is_dead")):
					continue
				if p.global_position.distance_to((m as Node2D).global_position) <= rad:
					m.take_damage(dmg, p.global_position)
					if p_dps > 0.0 and ps != null and ps.has_method("apply_poison_to_monster"):
						ps.apply_poison_to_monster(m, p_dps, p_dur, 1)
	_msg(game, "Свиток активирован: %s!" % iname)


func _restore_hero_mp(amount: int) -> void:
	var spells_node := get_node_or_null("/root/Spells")
	if spells_node == null:
		return
	if spells_node.has_method("restore_mp"):
		spells_node.restore_mp(amount)
	elif spells_node.has_method("add_mp"):
		spells_node.add_mp(amount)
	elif "current_mp" in spells_node and spells_node.has_method("get_max_mp"):
		var mx: int = int(spells_node.get_max_mp())
		var nv: int = mini(mx, int(spells_node.get("current_mp")) + amount)
		spells_node.set("current_mp", nv)
		Events.mana_changed.emit(nv, mx)


func _on_monster_killed(monster_id: String, _zone_id: String, _pos: Vector2) -> void:
	var roll := _rng.randf()
	match monster_id:
		"shadow_hound":
			if roll < 0.12: Inventory.add_item("oil_swiftness", 1)
			elif roll < 0.20: Inventory.add_item("gift_scarf_scout", 1)
		"ash_crawler":
			if roll < 0.16: Inventory.add_item("oil_venom", 1)
			elif roll < 0.26: Inventory.add_item("antidote_herb", 1)
		"gloam_stalker":
			if roll < 0.14: Inventory.add_item("oil_vampiric", 1)
			elif roll < 0.22: Inventory.add_item("gift_moon_tea", 1)
		"crystal_golem":
			if roll < 0.15: Inventory.add_item("potion_mana_small", 1)
			elif roll < 0.22: Inventory.add_item("gift_dew_crystal", 1)
		"dread_miner":
			if roll < 0.14: Inventory.add_item("scroll_flame_nova", 1)
			elif roll < 0.20: Inventory.add_item("gift_amber_comb", 1)
		"abyss_reaver":
			Inventory.add_item("oil_abyss_coat", 1)
			Inventory.add_item("gift_star_brooch", 1)


func _msg(game: Node, text: String) -> void:
	if game != null and game.has_method("show_message"):
		game.show_message(text)


func _refresh_hud(game: Node) -> void:
	var h: Node = game.get("hud") as Node if game != null else null
	if h != null and h.has_method("refresh"):
		h.refresh()
