class_name ZoneGateSystem
extends RefCounted
## ZoneGateSystem — ворота между биомами (Gemini, часть 2; адаптация Muse
## к живым зонам и реестру, BRIEF vf9dbb1).
##
## АДАПТАЦИИ против текста Gemini (зоны meadow/cave_entrance/gloamwood/
## abyssal_depths/mine_depth_1/mine_depth_2 в живой игре НЕ существуют):
##   - живые id: ash_wastes, gloam_grove, abyss_rift, mine_depths,
##     mine_depth_3/4/5; перевалы ash_approach/gloam_approach/abyss_approach
##     вставлены между hound_forest→ash_wastes, ash_wastes→gloam_grove,
##     gloam_grove→abyss_rift (всего 26 зон вместо 23).
##   - кирки — только живые: pickaxe_wood (tier 1), pickaxe_iron (tier 2),
##     pickaxe_steel (tier 3). pickaxe_stone/pickaxe_copper НЕ существуют.
##   - ward_amulet НЕ существует в живом реестре — ворот с ним нет:
##     abyss_rift гейтится только рангом C + сданной story_03.
##   - ash_wastes: РЕШЕНИЕ по противоречию Gemini (req pickaxe_wood против
##     hint про torch) — нужен СВЕТ, а не кирка: req item = torch_resin.
##     Пепельные пустоши — тёмная зона (свет нужен по лору и по механике
##     темноты), а деревянная кирка — тривиальный предмет ранга F (30 з.),
##     который ничего не гейтит. torch_resin продаётся у Тома с ранга F
##     за 6 з. (и крафтится на верстаке) — доступен ДО ворот, софтлока нет.
##   - gloam_grove: req item = lantern_miner (живой id; «lantern» Gemini —
##     он же). Продаётся у Тома с ранга D за 45 з., крафтится из miner_lamp
##     (дроп dread_miner в mine_depths) + crystal (mine) — доступен ДО ворот.
##
## Правило проверяется ТОЛЬКО при входе с внешней стороны (поле "from"):
## обратный путь (из опасной зоны домой) всегда открыт — иначе игрок,
## израсходовавший факел/фонарь внутри, застрял бы за воротами.
## Прямые вызовы load_zone (сейвы, восстановление) ворота НЕ проходят:
## гейт стоит только в main.request_zone_change (портал/перевал).
##
## Ранги: F=0, E=1, D=2, C=3, B=4, A=5, S=6 (пороги gp: 0/100/300/700/
## 1500/3000/4500). Квест = сданный story_XX (StoryQuests.is_completed).
## Предмет = наличие в сумке (Inventory.get_count > 0), не расходуется.

const RANKS: Array[String] = ["F", "E", "D", "C", "B", "A", "S"]

## Реестр каталога — для слота предмета при проверке надетой экипировки
## (аудит 3.1: ворота должны засчитывать и надетый предмет, а не только сумку).
const CatalogCore := preload("res://scripts/item_catalog_core.gd")

## GATE_RULES[зона назначения] = {min_rank, quest, item, from, hint}.
## quest/item "" — требование отсутствует. hint — подсказка игроку при отказе.
const GATE_RULES := {
	"ash_approach": {
		"min_rank": 0, "quest": "", "item": "", "from": "hound_forest",
		"hint": "",
	},
	"ash_wastes": {
		"min_rank": 1, "quest": "story_01", "item": "torch_resin", "from": "ash_approach",
		"hint": "В Пепельные пустоши нужен свет: купи факел (смолу) у Тома. Нужны ранг E и сданное задание старосты.",
	},
	"gloam_approach": {
		"min_rank": 1, "quest": "story_01", "item": "", "from": "ash_wastes",
		"hint": "Дальше — Сумеречная роща: нужны ранг E и сданное задание старосты.",
	},
	"gloam_grove": {
		"min_rank": 2, "quest": "story_02", "item": "lantern_miner", "from": "gloam_approach",
		"hint": "В Сумеречную рощу нужен шахтёрский фонарь: купи его у Тома (ранг D) или скрафти на верстаке. Нужны ранг D и сданное задание Эдварда.",
	},
	"abyss_approach": {
		"min_rank": 2, "quest": "story_02", "item": "", "from": "gloam_grove",
		"hint": "Дальше — Разлом Бездны: нужны ранг D и сданное задание Эдварда.",
	},
	"abyss_rift": {
		"min_rank": 3, "quest": "story_03", "item": "", "from": "abyss_approach",
		"hint": "В Разлом Бездны пускают с ранга C и после задания Марты (победа над ползунами).",
	},
	"mine_depths": {
		"min_rank": 1, "quest": "story_01", "item": "pickaxe_wood", "from": "mine",
		"hint": "Спуск в Глубины шахты: нужны ранг E, сданное задание старосты и деревянная кирка (продаётся у Тома).",
	},
	"mine_depth_3": {
		"min_rank": 2, "quest": "story_05", "item": "pickaxe_iron", "from": "mine_depths",
		"hint": "Заброшенные штреки: нужны ранг D, сданное задание Олега и железная кирка (продаётся у Тома).",
	},
	"mine_depth_4": {
		"min_rank": 3, "quest": "story_06", "item": "pickaxe_iron", "from": "mine_depth_3",
		"hint": "Базальтовые разломы: нужны ранг C, сданное задание Тома и железная кирка.",
	},
	"mine_depth_5": {
		"min_rank": 4, "quest": "story_07", "item": "pickaxe_steel", "from": "mine_depth_4",
		"hint": "Золотое дно: нужны ранг B, сданное задание Анны и стальная кирка (продаётся у Тома).",
	},
	"east_ashlands": {
		"min_rank": 6, "quest": "story_10", "item": "", "from": "abyss_rift",
		"hint": "Восточный тракт за Разломом перекрыт Бездной: сначала закрой Разлом (задание «Якорь Печати», ранг S).",
	},
}


## Правило для зоны назначения (пустой словарь — ворота отсутствуют).
static func rule_for(zone_id: String) -> Dictionary:
	return (GATE_RULES.get(zone_id, {}) as Dictionary).duplicate()


static func is_gated(zone_id: String) -> bool:
	return GATE_RULES.has(zone_id)


## Предмет засчитывается, если он в сумке ИЛИ надет в соответствующий слот.
## Надетая вещь уходит из сумки (Inventory.get_count считает только сумку),
## поэтому ворота не должны требовать снимать экипировку (кирку/фонарь).
## Слот берём из реестра каталога; если предмета в реестре нет (базовые
## кирки) — проверяем все слоты. Ресурсы без слота (torch_resin) — только сумка.
static func _has_required_item(item_id: String) -> bool:
	var inv: Node = Engine.get_main_loop().root.get_node_or_null("/root/Inventory") if Engine.get_main_loop() else null
	if inv == null or not inv.has_method("get_count") or not inv.has_method("get_equipped"):
		return false
	if int(inv.get_count(item_id)) > 0:
		return true
	var slot := String(CatalogCore.get_item_meta(item_id).get("slot", ""))
	if slot != "":
		return String(inv.get_equipped(slot)) == item_id
	for s: String in CatalogCore.VALID_SLOTS:
		if String(inv.get_equipped(s)) == item_id:
			return true
	return false


## Человеческое имя предмета для hint (сырые id игроку не показываем).
static func item_display_name(item_id: String) -> String:
	var inv: Node = Engine.get_main_loop().root.get_node_or_null("/root/Inventory") if Engine.get_main_loop() else null
	if inv != null and inv.has_method("get_item_info"):
		return String((inv.get_item_info(item_id) as Dictionary).get("name", item_id))
	return item_id


## Человеческое название сюжетного задания для hint (не сырой id).
static func quest_display_name(quest_id: String) -> String:
	var sq: Node = Engine.get_main_loop().root.get_node_or_null("/root/StoryQuests") if Engine.get_main_loop() else null
	if sq != null and sq.has_method("get_quest"):
		var q: Dictionary = sq.get_quest(quest_id)
		if not q.is_empty():
			return String(q.get("title", quest_id))
	return quest_id


## Чистая проверка входа: ничего не эмитит, ничего не меняет.
## rank_index — индекс ранга гильдии (F=0..S=6); completed — Array[String]
## сданных story_XX; has_item — Callable(item_id) -> bool.
## Возврат: {ok, reason (&"" / &"rank" / &"quest" / &"item"), hint, missing}.
static func check(to_zone: String, from_zone: String, rank_index: int, completed: Array, has_item: Callable) -> Dictionary:
	var rule := rule_for(to_zone)
	if rule.is_empty():
		return {"ok": true, "reason": &"", "hint": "", "missing": []}
	# Ворота стоят только на входе с внешней стороны: обратный путь открыт.
	if String(rule.get("from", "")) != "" and from_zone != String(rule.get("from", "")):
		return {"ok": true, "reason": &"", "hint": "", "missing": []}
	var missing: Array[String] = []
	if rank_index < int(rule.get("min_rank", 0)):
		missing.append("rank")
	if String(rule.get("quest", "")) != "" and not completed.has(String(rule.get("quest", ""))):
		missing.append("quest")
	var item := String(rule.get("item", ""))
	if item != "" and not bool(has_item.call(item)):
		missing.append("item")
	if missing.is_empty():
		return {"ok": true, "reason": &"", "hint": "", "missing": []}
	return {"ok": false, "reason": StringName(missing[0]), "hint": hint_for(rule, missing), "missing": missing}


## Подсказка игроку: базовый hint правила + что именно не хватает.
static func hint_for(rule: Dictionary, missing: Array) -> String:
	var parts: Array[String] = []
	if missing.has("rank"):
		parts.append("нужен ранг %s" % RANKS[clampi(int(rule.get("min_rank", 0)), 0, RANKS.size() - 1)])
	if missing.has("quest"):
		parts.append("сдай задание «%s»" % quest_display_name(String(rule.get("quest", ""))))
	if missing.has("item"):
		parts.append("нужен предмет: %s" % item_display_name(String(rule.get("item", ""))))
	var base := String(rule.get("hint", ""))
	if parts.is_empty():
		return base
	var detail := "Не хватает: " + ", ".join(parts) + "."
	return detail if base == "" else base + " " + detail


## Живой снимок сданных сюжетных заданий (autoload StoryQuests).
static func completed_stories() -> Array:
	var sq: Node = Engine.get_main_loop().root.get_node_or_null("/root/StoryQuests") if Engine.get_main_loop() else null
	if sq != null and sq.has_method("get_completed_ids"):
		return sq.get_completed_ids()
	return []


## Проверка с эмитами на пульт Events: requested → approved/blocked.
## Возврат: true — переход разрешён, false — заблокирован (hint — для show_message).
func request_transition(from_zone: String, to_zone: String, rank_index: int, completed: Array, has_item: Callable) -> bool:
	Events.zone_transition_requested.emit(from_zone, to_zone)
	var res := check(to_zone, from_zone, rank_index, completed, has_item)
	if bool(res.get("ok", false)):
		Events.zone_transition_approved.emit(from_zone, to_zone)
		return true
	Events.zone_transition_blocked.emit(from_zone, to_zone, StringName(res.get("reason", &"")), String(res.get("hint", "")))
	return false
