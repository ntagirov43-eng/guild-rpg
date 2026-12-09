class_name NpcIdentity
extends RefCounted
## NpcIdentity — «Профессия Имя» вместо «Житель Имя» (Gemini, часть 1).
## Единая точка правды для подписей NPC: подписи над головой (Interactable),
## шапка диалога (main.open_resident_panel) и списки берут имя отсюда.
## Живой код раньше писал «Житель Том» / «Жительница Анна» в двух таблицах
## main.gd (NPC_TITLES, NPC_LABELS) — обе приведены к этим же значениям.
## Часть 3 сценария (2026-12-08): +7 новых NPC (Стоунфорд и Восток) и RACES.

const DISPLAY_NAMES := {
	"marta": "Торговка Марта",
	"tom": "Плотник Том",
	"anna": "Травница Анна",
	"oleg": "Кузнец Олег",
	"boris": "Сторож Борис",
	"edward": "Глава гильдии Эдвард",
	"elder": "Староста Фёдор",
	"mira": "Трактирщица Мира",
	"torin": "Кузнец Торин",
	"elara": "Травница Элара",
	"kain": "Авантюрист Каин",
	"garrick": "Разведчик Гаррик",
	"lyra": "Кристалломант Лира",
	"veyra": "Архивариус Вейра",
}

const PROFESSIONS := {
	"marta": "Торговка",
	"tom": "Плотник",
	"anna": "Травница",
	"oleg": "Кузнец",
	"boris": "Сторож",
	"edward": "Глава гильдии",
	"elder": "Староста",
	"mira": "Трактирщица",
	"torin": "Кузнец-гном",
	"elara": "Травница",
	"kain": "Авантюрист",
	"garrick": "Разведчик",
	"lyra": "Кристалломант",
	"veyra": "Архивариус",
}

## Расы NPC (сценарий Gemini, часть 3): жители Осколья — люди.
const RACES := {
	"marta": "Человек",
	"tom": "Человек",
	"anna": "Человек",
	"oleg": "Человек",
	"boris": "Человек",
	"edward": "Человек",
	"elder": "Человек",
	"mira": "Зверолюд (кицунэ)",
	"torin": "Каменнород",
	"elara": "Лесной народ",
	"kain": "Человек",
	"garrick": "Зверолюд (медведь)",
	"lyra": "Сумеречный народ",
	"veyra": "Чешуйчатая",
}

## Акцент профессии для бейджа-плашки (цвет рамки/текста).
const ACCENTS := {
	"marta": Color(0.95, 0.78, 0.35),
	"tom": Color(0.85, 0.60, 0.30),
	"anna": Color(0.45, 0.85, 0.45),
	"oleg": Color(0.95, 0.55, 0.25),
	"boris": Color(0.55, 0.70, 0.95),
	"edward": Color(1.00, 0.85, 0.40),
	"elder": Color(0.75, 0.60, 0.95),
	"mira": Color(0.95, 0.58, 0.28),
	"torin": Color(0.85, 0.45, 0.25),
	"elara": Color(0.50, 0.90, 0.55),
	"kain": Color(0.55, 0.78, 0.98),
	"garrick": Color(0.82, 0.56, 0.35),
	"lyra": Color(0.62, 0.85, 1.00),
	"veyra": Color(0.95, 0.82, 0.42),
}

## Старые префиксы, которые могли осесть в сейвах/строках.
const LEGACY_PREFIXES: Array[String] = ["Жительница ", "Житель ", "Торговец ", "Торговка "]


## Полное имя для показа игроку: «Профессия Имя».
static func get_display_name(npc_id: String) -> String:
	return String(DISPLAY_NAMES.get(npc_id, npc_id))


static func get_profession(npc_id: String) -> String:
	return String(PROFESSIONS.get(npc_id, ""))


## Раса NPC (по умолчанию — Человек).
static func get_race(npc_id: String) -> String:
	return String(RACES.get(npc_id, "Человек"))


static func get_accent(npc_id: String) -> Color:
	return ACCENTS.get(npc_id, Color(0.85, 0.68, 0.32))


## Снять старый префикс «Житель …» / «Жительница …» / «Торговец …»:
## «Житель Том» -> «Плотник Том», «Торговец Марта» -> «Торговка Марта».
## Неизвестное имя возвращается как есть, без префикса.
static func strip_legacy_prefix(text: String) -> String:
	var t := text.strip_edges()
	for prefix in LEGACY_PREFIXES:
		if t.begins_with(prefix):
			t = t.trim_prefix(prefix).strip_edges()
			break
	for npc_id in DISPLAY_NAMES.keys():
		var full: String = DISPLAY_NAMES[npc_id]
		if t == full:
			return full
		# Осталось одно имя («Том», «Марта») — развернуть в полное.
		var first_name := full.substr(full.rfind(" ") + 1)
		if t == first_name:
			return full
	return t


## Бейдж-плашка профессии над головой: тёмная плашка с цветной рамкой
## и текстом профессии. Возвращает PanelContainer (позицию ставит вызывающий).
static func create_badge(npc_id: String) -> PanelContainer:
	var badge := PanelContainer.new()
	badge.name = "NpcBadge"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var accent := get_accent(npc_id)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.08, 0.88)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.95)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 1.0
	badge.add_theme_stylebox_override("panel", sb)
	var label := Label.new()
	label.text = get_profession(npc_id)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", accent)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(label)
	return badge


## Прикрепить бейдж профессии к узлу NPC (над подписью с именем).
## Позиция: по центру над подписью Interactable (label_y = -86).
static func attach_badge(node: Node, npc_id: String) -> PanelContainer:
	var badge := create_badge(npc_id)
	badge.position = Vector2(-45, -110)
	badge.size = Vector2(90, 20)
	node.add_child(badge)
	return badge
