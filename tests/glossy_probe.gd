extends Node
## Глянцевый HUD вместо тёмного (вариант А, 2026-12-07): GlossyHudTheme
## поверх живого HUD, значения — из живых источников.
## Запуск: godot --headless --path . res://tests/glossy_probe.tscn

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


func _label_with_text(root: Node, needle: String) -> Label:
	for l in _labels_under(root):
		if String(l.text).contains(needle):
			return l
	return null


func _run() -> void:
	TimeSystem.frozen = true

	# ---------- JellyUI: новые пресеты и style_progress_bar ----------
	check(JellyUI.PRESETS.has("blue") and JellyUI.PRESETS.has("green") and JellyUI.PRESETS.has("orange") and JellyUI.PRESETS.has("red") and JellyUI.PRESETS.has("purple"), "jelly: пресеты blue/green/orange/red/purple есть")
	check(JellyUI.preset_for("blue")["accent"] == Color(0.22, 0.82, 1.00), "jelly: акцент blue как в gloss-референсе")
	check(JellyUI.preset_for("green")["accent"] == Color(0.26, 0.92, 0.24), "jelly: акцент green как в gloss-референсе")
	check(JellyUI.preset_for("orange")["accent"] == Color(1.00, 0.72, 0.14), "jelly: акцент orange как в gloss-референсе")
	check(JellyUI.preset_for("red")["accent"] == Color(1.00, 0.30, 0.30), "jelly: акцент red как в gloss-референсе")
	check(JellyUI.preset_for("purple")["accent"] == Color(0.76, 0.28, 1.00), "jelly: акцент purple как в gloss-референсе")
	check(JellyUI.PRESETS.has("indigo") and JellyUI.PRESETS.has("gold") and JellyUI.PRESETS.has("emerald"), "jelly: старые пресеты indigo/gold/emerald на месте")
	var test_bar := ProgressBar.new()
	JellyUI.style_progress_bar(test_bar, "green")
	check(test_bar.get_theme_stylebox("fill") != null and test_bar.get_theme_stylebox("background") != null, "jelly: style_progress_bar ставит fill и background")
	var test_btn := Button.new()
	JellyUI.attach_button(test_btn, "blue")
	check(bool(test_btn.get_meta("jelly_attached", false)), "jelly: attach_button с 2 аргументами работает")

	# ---------- Живая игра ----------
	var main = await _spawn_main()
	await _wait(5)
	main.start_new_game()
	await _wait(3)
	var hud: CanvasLayer = main.hud
	check(hud != null, "boot: hud создан")
	var glossy: CanvasLayer = main.get("_glossy_hud")
	check(glossy != null, "boot: glossy_hud создан в main")
	check(glossy.layer == 18, "boot: слой глянца 18 (выше HUD 1 и StationWindow 10), стало %d" % glossy.layer)
	check(glossy.process_mode == Node.PROCESS_MODE_ALWAYS, "boot: глянец работает на паузе")
	var root: Control = glossy.get("_root")
	check(root != null and root.visible, "boot: корень глянца виден в деревне")
	check(root.mouse_filter == Control.MOUSE_FILTER_IGNORE, "boot: корень не перехватывает клики (IGNORE)")
	check(glossy.get("_hud") == hud, "boot: глянец привязан к живому hud")

	# ---------- Живые значения ----------
	await _wait_sec(0.3)
	check(_label_with_text(root, String(main.get("current_zone_title"))) != null, "values: зона «%s» на глянце" % String(main.get("current_zone_title")))
	check(_label_with_text(root, "Ур.%d • %s" % [int(main.get("player_level")), String(main.get("guild_rank_name"))]) != null, "values: уровень и ранг живые")
	check(_label_with_text(root, "%d з." % int(main.get("gold"))) != null, "values: золото «%d з.»" % int(main.get("gold")))
	check(_label_with_text(root, "%d / %d" % [int(main.get("player_hp")), int(main.get("player_max_hp"))]) != null, "values: HP «%d / %d»" % [int(main.get("player_hp")), int(main.get("player_max_hp"))])
	check(_label_with_text(root, "День %d" % TimeSystem.get_day()) != null, "values: день %d в часах" % TimeSystem.get_day())
	check(_label_with_text(root, TimeSystem.format_time()) != null, "values: время %s в часах" % TimeSystem.format_time())
	var hp_bar: ProgressBar = glossy.get("_hp_bar")
	check(hp_bar != null and hp_bar.max_value == int(main.get("player_max_hp")) and hp_bar.value == int(main.get("player_hp")), "values: полоса HP равна живым значениям")
	var st_bar: ProgressBar = glossy.get("_stamina_bar")
	check(st_bar != null and st_bar.value > 0.0, "values: полоса выносливости заполнена (%.0f)" % st_bar.value)
	# Нет квадратов: в золоте — «з.», а не «●».
	var gold_lbl := _label_with_text(root, "з.")
	check(gold_lbl != null and not String(gold_lbl.text).contains("●"), "values: в золоте нет символа ●")

	# ---------- Живое обновление по сигналам и сеттеру ----------
	Events.hero_hp_changed.emit(40, 100)
	await _wait(2)
	check(String((glossy.get("_hp_val_lbl") as Label).text) == "40 / 100", "live: hero_hp_changed → «40 / 100», стало «%s»" % String((glossy.get("_hp_val_lbl") as Label).text))
	check(hp_bar.value == 40, "live: полоса HP 40 после сигнала")
	main.set("gold", 777)
	await _wait_sec(0.3)
	check(_label_with_text(root, "777 з.") != null, "live: золото 777 дошло до глянца")
	Events.stamina_changed.emit(55.0, 100.0)
	await _wait(2)
	check(st_bar.value == 55.0, "live: stamina_changed → полоса 55, стало %.1f" % st_bar.value)
	var player = main.player
	player.set_stamina(30.0)
	await _wait(3)
	check(st_bar.value >= 30.0 and st_bar.value <= 40.0, "live: set_stamina(30) дошёл до глянца (стало %.1f)" % st_bar.value)
	check(main.get_player_stamina() >= 30.0 and main.get_player_stamina() <= 40.0, "live: main.get_player_stamina() читает игрока (%.1f)" % main.get_player_stamina())
	# День/уровень обновляются каждый кадр, а не один раз.
	TimeSystem.advance(60 * 10)
	await _wait_sec(0.3)
	check(_label_with_text(root, TimeSystem.format_time()) != null, "live: время %s обновилось в часах" % TimeSystem.format_time())

	# ---------- Старый HUD спрятан, управление цело ----------
	var info: Control = hud.get("_info_panel")
	check(info != null and not info.visible, "legacy: _info_panel скрыта")
	check(not (hud.get("_clock_label") as Label).visible, "legacy: старая метка часов скрыта")
	var clock_panel_hidden := true
	for c in hud.get_children():
		if c is PanelContainer and (c as PanelContainer).offset_left == -132 and (c as PanelContainer).offset_top == 8:
			clock_panel_hidden = not c.visible
	check(clock_panel_hidden, "legacy: подложка часов скрыта")
	check(not (hud.get("_btn_profile") as Button).visible, "legacy: старая кнопка «Профиль» скрыта")
	check(not (hud.get("_btn_inv") as Button).visible, "legacy: старая кнопка «Инвентарь» скрыта")
	var old_menu := _button_with_text(hud, "Меню")
	check(old_menu == null or not old_menu.visible, "legacy: старая кнопка «Меню» скрыта")
	check((hud.get("_btn_hand") as Button).visible, "controls: круглая кнопка руки видима")
	check((hud.get("_btn_sprint") as Button).visible, "controls: кнопка спринта видима")
	check((hud.get("_joy") as Control).visible, "controls: джойстик видим")
	# Баннер зоны и тост не прячутся глянцем.
	hud.show_zone_banner("Тестовая зона", "проверка баннера")
	await _wait(2)
	check((hud.get("_banner_panel") as PanelContainer).visible, "banner: баннер зоны показывается поверх глянца")

	# ---------- Глянцевые кнопки ----------
	var b_menu := _button_with_text(root, "Меню")
	var b_prof := _button_with_text(root, "Профиль")
	var b_bag := _button_with_text(root, "Сумка")
	check(b_menu != null and b_prof != null and b_bag != null, "buttons: Меню/Профиль/Сумка на глянце")
	check(bool(b_menu.get_meta("jelly_attached", false)) and bool(b_prof.get_meta("jelly_attached", false)) and bool(b_bag.get_meta("jelly_attached", false)), "buttons: глянцевые кнопки с желейной физикой")

	b_prof.pressed.emit()
	await _wait(2)
	check(hud.is_panel_open() and hud.get("_mode") == "profile", "buttons: «Профиль» открывает профиль")
	# _update_visibility тикает раз в 0.12 с — ждём тик, а не 2 кадра.
	await _wait_sec(0.3)
	check(not root.visible, "buttons: глянец прячется при открытой панели")
	hud.close_panels()
	await _wait_sec(0.3)
	check(root.visible, "buttons: глянец вернулся после закрытия панели")

	b_bag.pressed.emit()
	await _wait(3)
	var scr: Node = main.get("_inv_screen")
	check(scr != null and scr.visible, "buttons: «Сумка» открывает экран инвентаря")
	scr.close()
	await _wait_sec(0.3)
	check(root.visible, "buttons: глянец вернулся после закрытия инвентаря")

	b_menu.pressed.emit()
	await _wait(2)
	check((main.get("_rpg_menu") as Node).is_menu_open(), "buttons: «Меню» открывает меню (пауза)")
	b_menu.pressed.emit()
	await _wait(2)
	check(not (main.get("_rpg_menu") as Node).is_menu_open(), "buttons: «Меню» повторно закрывает меню")

	# ---------- Авто-скин не ломает чужое ----------
	var overhead := ProgressBar.new()
	overhead.name = "OverheadHp"
	add_child(overhead)
	await _wait(3)
	check(not overhead.has_meta("glossy_theme_applied"), "skin: OverheadHp над монстром не перескинивается")
	overhead.queue_free()
	var plain_btn := Button.new()
	plain_btn.text = "Тестовая"
	add_child(plain_btn)
	await _wait(3)
	check(bool(plain_btn.get_meta("jelly_attached", false)), "skin: новая кнопка в дереве получает желейную физику")
	plain_btn.queue_free()
