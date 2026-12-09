class_name GuildUI
extends RefCounted
## Общий стиль окон «Гильдии авантюристов»: тёмные панели с золотой рамкой.
## Всё строится кодом, ассеты не нужны.

const GOLD := Color("d9b04a")
const GOLD_LIGHT := Color("f3d98a")
const GOLD_DARK := Color("7a5d22")
const BG := Color(0.075, 0.065, 0.085, 0.97)
const BG_CARD := Color(0.125, 0.105, 0.135, 1.0)
const TEXT := Color("e9e2cf")
const TEXT_MUTED := Color("9a937f")
const GREEN := Color("55b04f")

const FONT_TITLE := 28
const FONT_BODY := 19
const FONT_SMALL := 16
const TOUCH_MIN := 52  # минимальная высота кнопки под палец, px


static func box(bg: Color, border: Color, border_w: int = 2, radius: int = 6, margin: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	return sb


static func make_label(text: String, font_size: int = FONT_BODY, color: Color = TEXT, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func make_separator() -> ColorRect:
	var r := ColorRect.new()
	r.color = GOLD_DARK
	r.custom_minimum_size = Vector2(0, 2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func make_button(text: String, accent: bool = false, min_size: Vector2 = Vector2(132, TOUCH_MIN)) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", 20)

	var fill: Color = Color(0.72, 0.54, 0.17) if accent else Color(0.17, 0.14, 0.11)
	var border: Color = GOLD_LIGHT if accent else GOLD
	var normal := box(fill, border, 2, 6, 10)
	var hover := box(fill.lightened(0.15), border, 2, 6, 10)
	var pressed := box(fill.darkened(0.3), border, 2, 6, 10)
	var disabled := box(Color(0.11, 0.10, 0.10), Color(0.28, 0.25, 0.20), 2, 6, 10)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	var fc: Color = Color(0.10, 0.07, 0.02) if accent else TEXT
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, fc)
	b.add_theme_color_override("font_disabled_color", TEXT_MUTED)
	return b


static func make_chip(text: String, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := box(color.darkened(0.6), color, 1, 10, 0)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(make_label(text, FONT_SMALL, color.lightened(0.35)))
	return p


static func make_progress(cur: int, need: int) -> ProgressBar:
	var total := maxi(need, 1)
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = total
	bar.value = clampi(cur, 0, total)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 26)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", box(Color(0.04, 0.04, 0.05), GOLD_DARK, 2, 4, 0))
	bar.add_theme_stylebox_override("fill", box(GREEN.darkened(0.25), Color(0, 0, 0, 0), 0, 3, 0))
	var lbl := make_label("%d / %d" % [clampi(cur, 0, total), total], FONT_SMALL, TEXT)
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(lbl)
	return bar


## Тонкий золотой скроллбар (тач-прокрутка перетаскиванием работает сама).
static func style_scroll(sc: ScrollContainer) -> void:
	var bar := sc.get_v_scroll_bar()
	bar.custom_minimum_size = Vector2(10, 0)
	bar.add_theme_stylebox_override("scroll", box(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 0, 4, 0))
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(k, box(GOLD_DARK, Color(0, 0, 0, 0), 0, 4, 0))


# ---------------------------------------------------------------- классы

## Тёмная панель с золотой рамкой и тонкой внутренней линией (двойная рамка).
class GoldPanel extends PanelContainer:
	func _init(bg: Color = GuildUI.BG, border: Color = GuildUI.GOLD, width: int = 3, inner_line: bool = true) -> void:
		var margin := 16 if inner_line else 12
		add_theme_stylebox_override("panel", GuildUI.box(bg, border, width, 6, margin))
		if inner_line:
			# Оверлей-ребёнок: _draw() самой PanelContainer рисуется ПОД её стилем.
			add_child(GuildUI.InnerFrame.new(margin - 6))


class InnerFrame extends Control:
	var _pad := 10

	func _init(pad: int = 10) -> void:
		_pad = pad
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var p := float(_pad)
		draw_rect(Rect2(Vector2(-p, -p), size + Vector2(p, p) * 2.0), GuildUI.GOLD_DARK, false, 1.0)


## Замок, нарисованный примитивами (не зависит от шрифта/эмодзи).
class LockIcon extends Control:
	var color := Color("c9a24a")

	func _init(icon_size: float = 26.0) -> void:
		custom_minimum_size = Vector2(icon_size, icon_size)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_arc(Vector2(w * 0.5, h * 0.42), w * 0.22, PI, TAU, 16, color, 3.0)
		draw_line(Vector2(w * 0.28, h * 0.42), Vector2(w * 0.28, h * 0.50), color, 3.0)
		draw_line(Vector2(w * 0.72, h * 0.42), Vector2(w * 0.72, h * 0.50), color, 3.0)
		draw_rect(Rect2(w * 0.15, h * 0.45, w * 0.7, h * 0.5), color)
		draw_circle(Vector2(w * 0.5, h * 0.65), w * 0.07, GuildUI.BG)
		draw_rect(Rect2(w * 0.5 - 1.5, h * 0.65, 3.0, h * 0.14), GuildUI.BG)
