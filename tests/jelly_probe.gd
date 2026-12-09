extends Node
## Глянцевые желейные кнопки JellyUI (SDF-шейдер, 2026-12-07) + плашка
## статусов в глянцевом HUD + подпись портала поверх дома.
## Запуск: godot --headless --path . res://tests/jelly_probe.tscn

var _passes := 0
var _failures: Array[String] = []


func check(cond: bool, test_name: String) -> void:
	if cond:
		_passes += 1
		print("PASS: ", test_name)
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


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _spawn_main() -> Node:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var m = packed.instantiate()
	add_child(m)
	return m


func _buttons_under(root: Node) -> Array[Button]:
	var out: Array[Button] = []
	if root is Button:
		out.append(root as Button)
	for c in root.get_children():
		out.append_array(_buttons_under(c))
	return out


func _button_with_text(root: Node, needle: String) -> Button:
	for b in _buttons_under(root):
		if String(b.text) == needle:
			return b
	return null


func _labels_under(root: Node) -> Array[Label]:
	var out: Array[Label] = []
	if root is Label:
		out.append(root as Label)
	for c in root.get_children():
		out.append_array(_labels_under(c))
	return out


func _bg_of(btn: Button) -> ColorRect:
	return btn.get_node_or_null("JellyGlossBg") as ColorRect


func _bg_top(btn: Button) -> Color:
	var bg := _bg_of(btn)
	if bg == null or not (bg.material is ShaderMaterial):
		return Color(-1, -1, -1, -1)
	return (bg.material as ShaderMaterial).get_shader_parameter("col_top")


func _run() -> void:
	TimeSystem.frozen = true

	# ---------- Шейдер и пресеты ----------
	var sh: Shader = JellyUI._get_shader()
	check(sh != null and sh.code.contains("sd_round_box"), "shader: общий шейдер создан, код на месте")
	check(JellyUI.PRESETS.has("blue") and JellyUI.PRESETS.has("green") and JellyUI.PRESETS.has("orange") and JellyUI.PRESETS.has("red") and JellyUI.PRESETS.has("purple"), "presets: 5 палитр есть")
	check(JellyUI.PRESETS.has("indigo") and JellyUI.PRESETS.has("gold") and JellyUI.PRESETS.has("emerald") and JellyUI.PRESETS.has("hud_pill") and JellyUI.PRESETS.has("hud_action"), "presets: алиасы indigo/gold/emerald/hud_pill/hud_action есть")
	check(JellyUI.preset_for("indigo")["accent"] == Color(0.22, 0.82, 1.00), "preset_for: accent indigo = top blue")
	check(JellyUI.preset_for("нет_такого")["accent"] == Color(0.22, 0.82, 1.00), "preset_for: неизвестный пресет → indigo")

	# Дефолт — indigo (а не blue, как у Gemini): кнопка без пресета синяя-индиго.
	var b_def := Button.new()
	b_def.custom_minimum_size = Vector2(132, 46)
	add_child(b_def)
	JellyUI.attach_button(b_def)
	check(_bg_top(b_def) == Color(0.22, 0.82, 1.00), "default: attach без пресета → indigo, стало %s" % str(_bg_top(b_def)))
	check(bool(b_def.get_meta("jelly_attached", false)), "default: мета jelly_attached стоит")
	check(b_def.process_mode == Node.PROCESS_MODE_ALWAYS, "default: кнопка работает на паузе (ALWAYS)")

	# Шейдерный фон: ColorRect + ShaderMaterial, пустой стайлбокс вместо плоского.
	var bg := _bg_of(b_def)
	check(bg != null and bg.material is ShaderMaterial, "style: фон JellyGlossBg с ShaderMaterial создан")
	check(b_def.get_theme_stylebox("normal") is StyleBoxEmpty, "style: плоский стайлбокс заменён пустым")
	check(_bg_top(b_def) == Color(0.22, 0.82, 1.00), "style: col_top индиго в материале")

	# apply_style=false: физика без глянца (3-й аргумент).
	var b_nostyle := Button.new()
	add_child(b_nostyle)
	JellyUI.attach_button(b_nostyle, "red", false)
	check(_bg_of(b_nostyle) == null, "applystyle: apply_style=false → фона нет")
	check(bool(b_nostyle.get_meta("jelly_attached", false)), "applystyle: физика при этом подключена")

	# Дыхание на уже подключённой кнопке не теряется (повторный attach).
	var b_bre := Button.new()
	add_child(b_bre)
	JellyUI.attach_button(b_bre, "blue")
	JellyUI.attach_button(b_bre, "orange", true, true)
	check(bool(b_bre.get_meta("jelly_breathe_enabled", false)), "breathe: повторный attach с idle_breathe=true включает дыхание")
	check(_bg_top(b_bre) == Color(1.00, 0.72, 0.14), "breathe: стиль переприменился в orange")

	# Авто-красный в attach_recursive.
	var holder := Control.new()
	add_child(holder)
	var b_close := Button.new()
	b_close.text = "Закрыть"
	holder.add_child(b_close)
	var b_ok := Button.new()
	b_ok.text = "Сделать"
	holder.add_child(b_ok)
	JellyUI.attach_recursive(holder, "blue")
	check(_bg_top(b_close) == Color(1.00, 0.30, 0.30), "autored: «Закрыть» → красный, стало %s" % str(_bg_top(b_close)))
	check(_bg_top(b_ok) == Color(0.22, 0.82, 1.00), "autored: «Сделать» остаётся синим")

	# Detach: фон убран, scale сброшен, повторный attach не дублирует сигналы.
	var b_det := Button.new()
	b_det.text = "Тест"
	add_child(b_det)
	JellyUI.attach_button(b_det, "green")
	var conns_before: int = b_det.button_down.get_connections().size()
	JellyUI.detach_button(b_det)
	check(_bg_of(b_det) == null, "detach: фон убран")
	check(b_det.scale == Vector2.ONE, "detach: scale сброшен в 1")
	JellyUI.attach_button(b_det, "green")
	var conns_after: int = b_det.button_down.get_connections().size()
	check(conns_after == conns_before, "detach: повторный attach не дублирует сигналы (%d → %d)" % [conns_before, conns_after])
	check(_bg_of(b_det) != null, "detach: повторный attach возвращает фон")

	# GuildCardUI: живые размеры сохранены, кнопки глянцевые.
	var gold_btn := GuildCardUI.make_gold_button("Сделать")
	check(gold_btn.custom_minimum_size == Vector2(132, 46), "guildcard: золотая кнопка 132×46")
	check(_bg_of(gold_btn) != null and _bg_top(gold_btn) == Color(1.00, 0.72, 0.14), "guildcard: золотая кнопка с шейдером gold")
	var dark_btn := GuildCardUI.make_dark_button("Закрыть")
	check(dark_btn.custom_minimum_size == Vector2(108, 40), "guildcard: тёмная кнопка 108×40")
	check(_bg_of(dark_btn) != null, "guildcard: тёмная кнопка с шейдером")

	# style_progress_bar: капсула ставится.
	var bar := ProgressBar.new()
	JellyUI.style_progress_bar(bar, "green")
	check(bar.get_theme_stylebox("fill") != null and bar.get_theme_stylebox("background") != null, "bar: style_progress_bar ставит fill и background")

	# ---------- Живая игра: хук HUD ----------
	var main = await _spawn_main()
	await _wait(5)
	main.start_new_game()
	await _wait(3)
	var hud: CanvasLayer = main.hud
	var hand_btn: Button = hud.get("_btn_hand")
	check(hand_btn != null and _bg_of(hand_btn) != null, "hud: кнопка руки с шейдерным фоном")
	check(_bg_top(hand_btn) == Color(1.00, 0.72, 0.14), "hud: кнопка руки — orange")
	check(bool(hand_btn.get_meta("jelly_breathe_enabled", false)), "hud: кнопка руки дышит (idle_breathe)")
	var sw_btn: Button = hud.get("_btn_hand_switch")
	check(sw_btn != null and _bg_top(sw_btn) == Color(0.76, 0.28, 1.00), "hud: переключатель руки — purple, стало %s" % str(_bg_top(sw_btn)))
	var sp_btn: Button = hud.get("_btn_sprint")
	check(sp_btn != null and _bg_top(sp_btn) == Color(0.22, 0.82, 1.00), "hud: спринт — blue, стало %s" % str(_bg_top(sp_btn)))

	# ---------- Глянцевые кнопки сверху — шейдер, а не плоская заливка ----------
	var glossy: CanvasLayer = main.get("_glossy_hud")
	var root: Control = glossy.get("_root")
	var b_menu := _button_with_text(root, "Меню")
	check(b_menu != null and _bg_of(b_menu) != null, "top: «Меню» с шейдерным фоном")
	check(b_menu != null and b_menu.get_theme_stylebox("normal") is StyleBoxEmpty, "top: «Меню» без плоской заливки")

	# ---------- Плашка статусов ----------
	var status_pill: Control = glossy.get("_status_pill")
	var status_lbl: Label = glossy.get("_status_lbl")
	check(status_pill != null and status_lbl != null, "status: плашка и метка созданы")
	check(not status_pill.visible, "status: без статусов плашка скрыта")
	var ps: Node = main.get("poison_system")
	check(ps != null, "status: poison_system есть в main")
	ps.apply_poison_to_hero(4.0, 6.0, 1, "jelly-проба")
	await _wait_sec(0.4)
	var poison_txt: String = String(ps.get_hero_status_text())
	check(poison_txt != "", "status: текст яда непустой: %s" % poison_txt)
	check(status_pill.visible, "status: плашка видна при отравлении")
	check(String(status_lbl.text).contains(poison_txt), "status: текст плашки «%s» содержит «%s»" % [String(status_lbl.text), poison_txt])
	var story_pill: Control = glossy.get("_story_pill")
	check(story_pill.position.y == 162.0, "status: плашка сюжета съехала вниз (y=%.0f)" % story_pill.position.y)

	# ---------- Подпись портала поверх дома ----------
	var portal_label: Label = null
	for p in get_tree().get_nodes_in_group("portals"):
		for l in _labels_under(p):
			if String(l.text) == "Вход: дом Антонио":
				portal_label = l
	check(portal_label != null, "portal: подпись «Вход: дом Антонио» найдена")
	if portal_label != null:
		check(portal_label.z_index == 10, "portal: z_index подписи 10 (поверх дома), стало %d" % portal_label.z_index)
