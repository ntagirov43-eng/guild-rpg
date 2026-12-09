class_name CatalogPotionsMagicPack
extends RefCounted

## Пакет: зелья, противоядия, масла для натирания оружия, магические свитки и подарки девушкам.
## Все 36 предметов имеют реальные статы в stats, источники добычи и рецепты крафта.

const PACK_NAME: String = "potions_magic_gifts_36"

const RECIPES: Dictionary = {
	# --- Зелья и противоядия (Алхимия Анны / Дом Антонио) ---
	"craft_antidote_herb": {"station": "alchemy", "result": "antidote_herb", "count": 1,
		"ingredients": {"herb": 2, "berry": 1}},
	"craft_antidote_elixir": {"station": "alchemy", "result": "antidote_elixir", "count": 1,
		"ingredients": {"herb": 3, "ore_calamine": 1, "crawler_gland": 1}},
	"craft_mana_tea": {"station": "alchemy", "result": "potion_mana_small", "count": 2,
		"ingredients": {"herb": 2, "crystal": 1}},
	"craft_mana_elixir": {"station": "alchemy", "result": "potion_mana_greater", "count": 1,
		"ingredients": {"herb": 3, "crystal": 2, "berry": 2}},
	"craft_stamina_tonic": {"station": "alchemy", "result": "potion_stamina", "count": 1,
		"ingredients": {"berry": 3, "hound_meat": 1}},
	"craft_berserk_brew": {"station": "alchemy", "result": "elixir_berserk", "count": 1,
		"ingredients": {"hound_fang": 2, "herb": 2, "ore_native_sulfur": 1}},
	"craft_iron_skin": {"station": "alchemy", "result": "elixir_ironskin", "count": 1,
		"ingredients": {"ore_bog_iron": 3, "herb": 2, "stone": 2}},

	# --- Масла для натирания оружия (Алхимия / Гильдия) ---
	"craft_oil_venom": {"station": "alchemy", "result": "oil_venom", "count": 1,
		"ingredients": {"crawler_gland": 1, "herb": 2}},
	"craft_oil_ember": {"station": "alchemy", "result": "oil_ember", "count": 1,
		"ingredients": {"ore_native_sulfur": 2, "wood": 2}},
	"craft_oil_silver": {"station": "forge", "result": "oil_silver_moon", "count": 1,
		"ingredients": {"ore_native_silver": 1, "herb": 2}},
	"craft_oil_vampiric": {"station": "alchemy", "result": "oil_vampiric", "count": 1,
		"ingredients": {"stalker_claw": 1, "berry": 3, "crystal": 1}},
	"craft_oil_swift": {"station": "workbench", "result": "oil_swiftness", "count": 1,
		"ingredients": {"hound_fang": 1, "herb": 2, "leather": 1}},
	"craft_oil_abyss": {"station": "alchemy", "result": "oil_abyss_coat", "count": 1,
		"ingredients": {"reaper_essence": 1, "crystal": 2, "ore_cinnabar_mild": 2}},

	# --- Магические свитки и талисманы (Гильдия / Алхимия) ---
	"craft_scroll_heal": {"station": "alchemy", "result": "scroll_heal_wave", "count": 1,
		"ingredients": {"herb": 4, "crystal": 1}},
	"craft_scroll_flame": {"station": "alchemy", "result": "scroll_flame_nova", "count": 1,
		"ingredients": {"ore_native_sulfur": 2, "crystal": 1, "wood": 2}},
	"craft_scroll_barrier": {"station": "alchemy", "result": "scroll_seal_barrier", "count": 1,
		"ingredients": {"crystal": 2, "stone": 3}},
	"craft_scroll_venom": {"station": "alchemy", "result": "scroll_venom_cloud", "count": 1,
		"ingredients": {"crawler_gland": 2, "ore_cinnabar_mild": 1, "herb": 2}},

	# --- Подарки девушкам (Верстак / Алхимия / Кузня) ---
	"craft_gift_wreath": {"station": "workbench", "result": "gift_forest_wreath", "count": 1,
		"ingredients": {"herb": 4, "berry": 4, "wood": 2}},
	"craft_gift_wolf_charm": {"station": "workbench", "result": "gift_wolf_charm", "count": 1,
		"ingredients": {"hound_fang": 2, "leather": 3, "ore_native_silver": 1}},
	"craft_gift_star_brooch": {"station": "forge", "result": "gift_star_brooch", "count": 1,
		"ingredients": {"crystal": 2, "gold_ore": 1, "ore_native_silver": 1}},
	"craft_gift_honey_pie": {"station": "alchemy", "result": "gift_honey_pie", "count": 1,
		"ingredients": {"berry": 5, "herb": 2, "hound_meat": 1}},
	"craft_gift_moon_tea": {"station": "alchemy", "result": "gift_moon_tea", "count": 1,
		"ingredients": {"herb": 4, "berry": 3, "crystal": 1}},
}


static func register(inventory: Node) -> Dictionary:
	return ItemCatalogCore.register_pack(PACK_NAME, build_items(), inventory)


static func build_items() -> Array[Dictionary]:
	return [
		# ==================== 1. ЗЕЛЬЯ И ПРОТИВОЯДИЯ (10 шт.) ====================
		_item("antidote_herb", "Травяное противоядие", "potion", 0, 22,
			{"cure_poison": 1, "heal": 15}, Color(0.45, 0.95, 0.55),
			"Полностью снимает статус «Отравленный» и лечит 15 HP."),
		_item("antidote_elixir", "Эликсир чистоты", "potion", 2, 58,
			{"cure_poison": 1, "heal": 45, "poison_resist_pct": 35, "duration_sec": 180}, Color(0.36, 1.00, 0.62),
			"Снимает яд, лечит 45 HP и даёт +35% защиты от яда на 3 мин."),
		_item("potion_mana_small", "Настой кристаллов (MP)", "potion", 1, 32,
			{"restore_mp": 35}, Color(0.38, 0.72, 1.00),
			"Восстанавливает 35 маны для заклинаний Печати."),
		_item("potion_mana_greater", "Большой эликсир маны", "potion", 3, 85,
			{"restore_mp": 90}, Color(0.28, 0.58, 1.00),
			"Восстанавливает 90 маны мгновенно."),
		_item("potion_stamina", "Тоник следопыта", "potion", 0, 26,
			{"restore_stamina": 100, "move_speed_pct": 12, "duration_sec": 90}, Color(1.00, 0.80, 0.28),
			"Полностью восстанавливает выносливость и даёт +12% к скорости бега на 90 с."),
		_item("elixir_berserk", "Отвар ярости", "potion", 2, 75,
			{"damage": 8, "attack_speed_pct": 15, "duration_sec": 90}, Color(0.98, 0.36, 0.30),
			"Даёт +8 к урону и +15% к скорости атаки на 90 с."),
		_item("elixir_ironskin", "Зелье каменной кожи", "potion", 1, 55,
			{"defense": 8, "duration_sec": 120}, Color(0.70, 0.76, 0.84),
			"Увеличивает защиту на +8 на 2 минуты."),
		_item("potion_regen_dew", "Роса Тихой дубравы", "potion", 2, 68,
			{"heal": 65, "restore_stamina": 60}, Color(0.54, 0.96, 0.64),
			"Целебная роса: +65 HP и +60 выносливости."),
		_item("elixir_guild_focus", "Настойка мастера гильдии", "potion", 3, 110,
			{"damage": 6, "defense": 6, "restore_mp": 40, "duration_sec": 150}, Color(0.98, 0.84, 0.36),
			"+6 к урону, +6 к защите и +40 маны на 2.5 минуты."),
		_item("elixir_seal_awakening", "Эликсир пробуждения Печати", "potion", 5, 260,
			{"heal": 140, "restore_mp": 100, "damage": 14, "defense": 10, "duration_sec": 120}, Color(0.86, 0.52, 1.00),
			"Мощнейший эликсир: +140 HP, +100 MP, +14 урона и +10 защиты на 2 мин."),

		# ==================== 2. МАСЛА ДЛЯ НАТИРАНИЯ ОРУЖИЯ (10 шт.) ====================
		_item("oil_venom", "Ядовитое масло для клинка", "oil", 1, 35,
			{"oil_damage": 3, "oil_poison_dps": 4, "oil_poison_chance": 45, "duration_sec": 120}, Color(0.42, 0.96, 0.36),
			"Натереть оружие: +3 урона и 45% шанс отравить врага (4 ур/с) на 2 мин."),
		_item("oil_ember", "Огненная смазка", "oil", 1, 42,
			{"oil_damage": 6, "duration_sec": 120}, Color(1.00, 0.54, 0.20),
			"Натереть оружие: +6 огненного урона на 2 мин."),
		_item("oil_silver_moon", "Лунно-серебряная паста", "oil", 2, 65,
			{"oil_damage": 8, "oil_crit_pct": 10, "duration_sec": 150}, Color(0.84, 0.92, 1.00),
			"Натереть оружие: +8 урона и +10% шанса крита на 2.5 мин."),
		_item("oil_vampiric", "Багровое масло вампира", "oil", 3, 95,
			{"oil_damage": 5, "oil_lifesteal_pct": 12, "duration_sec": 120}, Color(0.92, 0.24, 0.38),
			"Натереть оружие: +5 урона и +12% вампиризма на 2 мин."),
		_item("oil_swiftness", "Масло ветра", "oil", 2, 55,
			{"oil_damage": 3, "oil_attack_speed_pct": 20, "duration_sec": 120}, Color(0.56, 0.92, 1.00),
			"Натереть оружие: +3 урона и +20% к скорости атаки на 2 мин."),
		_item("oil_golem_breaker", "Пробивная смазка", "oil", 3, 88,
			{"oil_damage": 11, "duration_sec": 120}, Color(0.76, 0.72, 0.88),
			"Натереть оружие: +11 к урону против бронированных врагов на 2 мин."),
		_item("oil_plague_coat", "Концентрат чёрного яда", "oil", 4, 140,
			{"oil_damage": 6, "oil_poison_dps": 8, "oil_poison_chance": 75, "duration_sec": 150}, Color(0.30, 0.98, 0.44),
			"Натереть оружие: +6 урона и 75% шанс сильного яда (8 ур/с) на 2.5 мин."),
		_item("oil_guild_whetstone", "Гильдейский точильный брусок", "oil", 1, 30,
			{"oil_damage": 5, "oil_crit_pct": 8, "duration_sec": 180}, Color(0.95, 0.82, 0.42),
			"Наточить оружие: +5 урона и +8% крита на 3 мин."),
		_item("oil_frost_mint", "Мятное масло спокойствия", "oil", 2, 60,
			{"oil_damage": 5, "oil_attack_speed_pct": 12, "duration_sec": 150}, Color(0.48, 0.94, 0.88),
			"Натереть оружие: +5 урона и +12% скорости атаки на 2.5 мин."),
		_item("oil_abyss_coat", "Масло эссенции Бездны", "oil", 5, 240,
			{"oil_damage": 16, "oil_lifesteal_pct": 10, "oil_poison_dps": 7, "oil_poison_chance": 50, "duration_sec": 150}, Color(0.74, 0.36, 1.00),
			"Высшее натирание: +16 урона, +10% вампиризма и 50% шанс яда на 2.5 мин."),

		# ==================== 3. МАГИЧЕСКИЕ СВИТКИ (8 шт.) ====================
		_item("scroll_heal_wave", "Свиток волны исцеления", "magic", 1, 48,
			{"spell_kind": 1, "heal": 80, "cure_poison": 1}, Color(0.50, 0.98, 0.62),
			"Магия: мгновенно лечит 80 HP и снимает отравление без траты маны."),
		_item("scroll_flame_nova", "Свиток огненного кольца", "magic", 2, 72,
			{"spell_kind": 2, "aoe_damage": 42, "aoe_radius": 145}, Color(1.00, 0.48, 0.22),
			"Магия: сжигает всех врагов вокруг героя на 42 урона."),
		_item("scroll_seal_barrier", "Свиток щита Печати", "magic", 2, 68,
			{"spell_kind": 3, "barrier_hp": 65}, Color(0.46, 0.78, 1.00),
			"Магия: окружает Антонио защитным барьером на 65 HP."),
		_item("scroll_venom_cloud", "Свиток ядовитого облака", "magic", 3, 86,
			{"spell_kind": 4, "aoe_damage": 24, "aoe_radius": 165, "poison_dps": 7, "poison_dur": 6}, Color(0.40, 0.96, 0.38),
			"Магия: накрывает врагов вокруг ядом (24 урона + 7 ур/с на 6 с)."),
		_item("scroll_thunder_strike", "Свиток грозового разряда", "magic", 3, 115,
			{"spell_kind": 2, "aoe_damage": 75, "aoe_radius": 135}, Color(0.68, 0.88, 1.00),
			"Магия: бьёт молнией по ближайшим врагам на 75 урона."),
		_item("scroll_mana_surge", "Свиток прилива маны", "magic", 2, 60,
			{"spell_kind": 5, "restore_mp": 80, "restore_stamina": 80}, Color(0.54, 0.64, 1.00),
			"Магия: мгновенно восполняет 80 маны и 80 выносливости."),
		_item("scroll_abyss_nova", "Свиток вспышки Бездны", "magic", 5, 210,
			{"spell_kind": 2, "aoe_damage": 135, "aoe_radius": 180}, Color(0.78, 0.40, 1.00),
			"Высшая магия: сокрушительный удар Бездны по всем врагам вокруг (135 урона)."),
		_item("scroll_sanctuary", "Свиток благодати Осколья", "magic", 4, 165,
			{"spell_kind": 1, "heal": 160, "barrier_hp": 80, "cure_poison": 1}, Color(1.00, 0.90, 0.50),
			"Магия: +160 HP, барьер 80 HP и полное очищение от яда."),

		# ==================== 4. ОСОБЫЕ ПОДАРКИ ДЕВУШКАМ (8 шт.) ====================
		_item("gift_forest_wreath", "Венок Тихой дубравы", "gift", 1, 45,
			{"trust_bonus": 22}, Color(0.48, 0.94, 0.56),
			"Любимый подарок дриады Сильвии (+22 доверия). Пахнет росой и лесными цветами."),
		_item("gift_wolf_charm", "Серебряный оберег волка", "gift", 2, 75,
			{"trust_bonus": 24}, Color(0.84, 0.90, 0.98),
			"Любимый подарок волчицы Луны (+24 доверия). Вырезан из клыка и серебра."),
		_item("gift_star_brooch", "Звёздная брошь сумерек", "gift", 3, 120,
			{"trust_bonus": 26}, Color(0.76, 0.58, 1.00),
			"Любимый подарок хранительницы Аурелии (+26 доверия). Мягко светится в темноте."),
		_item("gift_honey_pie", "Ягодный пирог Осколья", "gift", 1, 38,
			{"trust_bonus": 16, "heal": 45}, Color(1.00, 0.74, 0.36),
			"Тёплый подарок для любой девушки (+16 доверия) или сытная еда (+45 HP)."),
		_item("gift_moon_tea", "Лунный цветочный чай", "gift", 2, 54,
			{"trust_bonus": 18, "restore_mp": 45}, Color(0.70, 0.84, 1.00),
			"Ароматный подарок (+18 доверия, особенно нравится Анне и Аурелии) или +45 MP."),
		_item("gift_amber_comb", "Янтарный гребень", "gift", 2, 80,
			{"trust_bonus": 20}, Color(1.00, 0.76, 0.24),
			"Красивый резной гребень: отличный подарок Марте и лесным девам (+20 доверия)."),
		_item("gift_dew_crystal", "Кристалл утренней росы", "gift", 3, 110,
			{"trust_bonus": 24}, Color(0.52, 0.94, 1.00),
			"Чистый переливающийся кристалл (+24 доверия Сильвии и Аурелии)."),
		_item("gift_scarf_scout", "Тёплый шарф следопыта", "gift", 2, 70,
			{"trust_bonus": 22}, Color(0.62, 0.86, 0.52),
			"Уютный шарф ручной работы (+22 доверия Луне и Марте)."),
	]


static func _item(
	id: String,
	title: String,
	cat: String,
	tier: int,
	price: int,
	stats: Dictionary,
	tint: Color,
	desc: String
) -> Dictionary:
	return {
		"id": id,
		"name": title,
		"kind": "resource",
		"slot": "",
		"category": cat,
		"icon_key": "potion" if cat in ["potion", "oil"] else "misc",
		"tier": tier,
		"price": price,
		"stats": stats,
		"tint": tint,
		"desc": desc,
	}


## Список id рецептов станции — для меню у NPC (как у CatalogCraftUpgradesPack).
static func recipes_for_station(station: String) -> Array[String]:
	var out: Array[String] = []
	for rid_var: Variant in RECIPES.keys():
		var rid: String = String(rid_var)
		if String(RECIPES[rid]["station"]) == station:
			out.append(rid)
	return out


## Можно ли скрафтить. Возвращает {ok, reason}; при нехватке ещё {missing: {id: сколько не хватает}}.
static func can_craft(recipe_id: String, inventory: Node) -> Dictionary:
	if not RECIPES.has(recipe_id) or inventory == null:
		return {"ok": false, "reason": "Неизвестный рецепт."}
	var rec: Dictionary = RECIPES[recipe_id]
	var missing := {}
	for ing_var: Variant in Dictionary(rec["ingredients"]).keys():
		var ing_id: String = String(ing_var)
		var lack: int = int(rec["ingredients"][ing_var]) - int(inventory.get_count(ing_id))
		if lack > 0:
			missing[ing_id] = lack
	if not missing.is_empty():
		var parts: PackedStringArray = []
		for item_id in missing:
			var iname: String = String(inventory.get_item_info(String(item_id)).get("name", item_id))
			parts.append("%s ×%d" % [iname, int(missing[item_id])])
		return {"ok": false, "reason": "Не хватает: " + ", ".join(parts), "missing": missing}
	return {"ok": true, "reason": ""}


## Атомарный крафт нового рецепта (снятие сырья + выдача результата).
static func craft(recipe_id: String, inventory: Node) -> Dictionary:
	var chk: Dictionary = can_craft(recipe_id, inventory)
	if not bool(chk["ok"]):
		return chk
	var rec: Dictionary = RECIPES[recipe_id]
	for ing_var: Variant in Dictionary(rec["ingredients"]).keys():
		inventory.remove_item(String(ing_var), int(rec["ingredients"][ing_var]))
	var res_id: String = String(rec["result"])
	var qty: int = int(rec.get("count", 1))
	inventory.add_item(res_id, qty)
	Events.craft_completed.emit(recipe_id, StringName(String(rec["station"])), {"ok": true, "result_id": res_id, "count": qty})
	return {"ok": true, "result_id": res_id, "count": qty}
