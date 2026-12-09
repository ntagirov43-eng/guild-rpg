class_name RpgMenu
extends CanvasLayer

## Главное игровое меню в стиле RPG Maker VX Ace для «Гильдии авантюристов».
## Управляется тачем и клавиатурой, общается с остальными системами строго через Events.
##
## Входящие сигналы Events:
##   menu_toggle_requested()
##   menu_open_requested(section: StringName)
##   menu_close_requested()
##   menu_hero_state_synced(state: Dictionary)
##   inventory_synced(bag: Dictionary)
##   equipment_synced(equipped: Dictionary, catalog: Dictionary)
##   skill_tree_synced(state: Dictionary)
##   spell_slots_changed(slots: Array)
##   mana_changed(current_mp: int, max_mp: int)
##   settings_loaded(all_settings: Dictionary)
##   settings_changed(key: StringName, value: Variant, all_settings: Dictionary)
##   quests_synced(active_quests: Array)
##   skill_learn_rejected(skill_id: StringName, reason: String)
##
## Исходящие сигналы Events:
##   menu_opened()
##   menu_closed()
##   item_use_requested(item_id: StringName)
##   equip_requested(item_id: String)        [адаптация Muse к живой шине]
##   unequip_requested(slot: String)         [адаптация Muse к живой шине]
##   skill_learn_requested(skill_id: StringName)
##   skill_tree_sync_requested()
##   setting_change_requested(key: StringName, value: Variant)
##   settings_reset_requested()
##   save_requested()                        [адаптация Muse к живой шине]
##   return_to_title_requested()

const WINDOW_NAME: StringName = &"rpg_menu"
const RANK_NAMES: Array[String] = ["F", "E", "D", "C", "B", "A", "S"]
const EQUIP_SLOTS: Array[Dictionary] = [
	{"id": &"weapon", "label": "Оружие"},
	{"id": &"tool", "label": "В руке"},
	{"id": &"helmet", "label": "Шлем"},
	{"id": &"chest", "label": "Броня"},
	{"id": &"shield", "label": "Щит"},
]

## Кнопку «Исп.» получает только расходник из белого списка — как в
## InventoryScreen (USABLE_IDS): зелья/эликсиры, изделия станций, upgrade_*,
## а также съедобные трава и ягоды (часть 1 «Сон + предметы + графика
## карты»: иначе «не могу использовать целебную траву»). Остальное сырьё
## (дерево, камень, руда, кожа...) кнопку не получает: оно идёт в крафт
## и сдачу заданий.
const USABLE_IDS: Array[String] = ["health_potion", "greater_potion", "battle_elixir",
	"herb", "berry",
	"potion_hp_greater", "torch_resin", "lantern_miner", "stew_hunter", "jelly_crawler",
	"elixir_deepsight", "elixir_abyss",
	"upgrade_handle", "upgrade_blade_fang", "upgrade_armor_golem", "upgrade_blade_abyss"]

const COMMANDS: Array[Dictionary] = [
	{"id": &"overview", "label": "Обзор"},
	{"id": &"items", "label": "Предметы"},
	{"id": &"skills", "label": "Навыки"},
	{"id": &"equip", "label": "Экипировка"},
	{"id": &"status", "label": "Статус"},
	{"id": &"skill_tree", "label": "Древо навыков"},
	{"id": &"quests", "label": "Задания"},
	{"id": &"settings", "label": "Настройки"},
	{"id": &"save", "label": "Сохранить"},
	{"id": &"title", "label": "На титульный"},
	{"id": &"close", "label": "Закрыть"},
]

# Цвета классического окна RPG Maker VX Ace с тёплой золотой рамкой гильдии
const COL_BG_DIM: Color = Color(0.03, 0.04, 0.08, 0.72)
const COL_WIN_BG: Color = Color(0.08, 0.11, 0.20, 0.96)
const COL_WIN_ALT: Color = Color(0.11, 0.15, 0.27, 0.96)
const COL_BORDER: Color = Color(0.76, 0.64, 0.38, 1.0)
const COL_TEXT: Color = Color(0.95, 0.94, 0.90, 1.0)
const COL_MUTED: Color = Color(0.68, 0.72, 0.80, 1.0)
const COL_ACCENT: Color = Color(0.96, 0.82, 0.42, 1.0)
const COL_OK: Color = Color(0.45, 0.88, 0.56, 1.0)
const COL_WARN: Color = Color(0.95, 0.48, 0.44, 1.0)

var _is_open: bool = false
var _active_section: StringName = &"overview"
var _tree_branch: StringName = &"magic"
var _tree_kind_filter: StringName = &"all"
var _selected_skill_id: StringName = &""
var _item_filter: StringName = &"all"
var _tree_scroll_saved: int = 0  # позиция прокрутки списка навыков (переживает перерисовку после изучения)
var _tree_scroll_pending: int = -1  # отложенное восстановление прокрутки (ждёт, пока список получит размер)
var _tree_scroll_frames: int = 0
var _refresh_queued := false # флаг отложенного обновления (паттерн inventory_screen)

# Кэшированные снимки данных (заполняются через Events)
var _hero: Dictionary = {
	"name": "Антонио",
	"level": 1,
	"hp": 100,
	"max_hp": 100,
	"mp": 30,
	"max_mp": 30,
	"xp": 0,
	"xp_next": 100,
	"base_dmg": 10,
	"gear_dmg": 0,
	"gear_def": 0,
	"gold": 35,
	"rank_index": 0,
	"day": 1,
	"time_str": "08:00",
	"zone_title": "Осколье",
}
var _bag: Dictionary = {}
var _item_catalog: Dictionary = {}
var _equipped: Dictionary = {}
var _active_spells: Array = [&"", &"", &""]
var _skill_tree_state: Dictionary = {"available_sp": 0, "spent_sp": 0, "learned": [], "bonuses": {}}
var _settings: Dictionary = {}
var _active_quests: Array = []

var _llm_has_key: bool = false
var _llm_saved_enabled: bool = false
var _llm_key_draft: String = ""
var _llm_url_draft: String = "https://api.freepay.space/v1"
var _llm_model_draft: String = ""
var _llm_enabled_draft: bool = false
var _llm_draft_dirty: bool = false
var _llm_status_lbl: Label = null

var _root_control: Control
var _command_buttons: Dictionary = {}
var _footer_gold_lbl: Label
var _footer_rank_lbl: Label
var _footer_time_lbl: Label
var _footer_zone_lbl: Label
var _content_box: VBoxContainer
var _status_toast: Label


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_root_control.visible = false
	_connect_events()
	# Часть 1: желейная физика кнопок меню (идемпотентно; повторно — при открытии).
	JellyUI.attach_recursive(_root_control, "indigo")


func _process(_delta: float) -> void:
	if _tree_scroll_pending < 0 or not _is_open or _active_section != &"skill_tree":
		return
	_tree_scroll_frames += 1
	var scroll := _find_content_scroll()
	if scroll == null:
		return
	var bar := scroll.get_v_scroll_bar()
	if bar.max_value >= _tree_scroll_pending or _tree_scroll_frames > 30:
		scroll.scroll_vertical = _tree_scroll_pending
		_tree_scroll_pending = -1


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		close_menu()
		get_viewport().set_input_as_handled()


func open_menu(section: StringName = &"overview") -> void:
	var was_closed: bool = not _is_open
	var prev_section: StringName = _active_section
	if was_closed:
		_is_open = true
		_root_control.visible = true
		_llm_key_draft = ""
		_llm_draft_dirty = false
		_emit(&"menu_opened", [])
		_emit(&"skill_tree_sync_requested", [])
	# Кнопки могли перестроиться при обновлении разделов — подключить желе заново.
	JellyUI.attach_recursive(_root_control, "indigo")
	_active_section = section
	if _active_section == &"settings" and (was_closed or prev_section != &"settings"):
		_llm_key_draft = ""
		_llm_draft_dirty = false
		_emit(&"llm_config_requested", [])
	_refresh_all()


func close_menu() -> void:
	if not _is_open:
		return
	_is_open = false
	_root_control.visible = false
	_llm_key_draft = ""
	_llm_draft_dirty = false
	_emit(&"menu_closed", [])


func is_menu_open() -> bool:
	return _is_open


func show_toast(text: String, is_error: bool = false) -> void:
	if _status_toast == null:
		return
	_status_toast.text = text
	_status_toast.add_theme_color_override("font_color", COL_WARN if is_error else COL_ACCENT)
	_status_toast.visible = true


# --- Построение UI в стиле RPG Maker VX Ace ---

func _build_ui() -> void:
	_root_control = Control.new()
	_root_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root_control)

	var backdrop := ColorRect.new()
	backdrop.color = COL_BG_DIM
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_control.add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
	_root_control.add_child(margin)

	var main_hbox := HBoxContainer.new()
	main_hbox.add_theme_constant_override("separation", 14)
	margin.add_child(main_hbox)

	# Левая колонка: команды + инфо-подвал
	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(248, 0)
	left_col.add_theme_constant_override("separation", 12)
	main_hbox.add_child(left_col)

	var cmd_panel := _make_vx_panel()
	cmd_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.add_child(cmd_panel)

	var cmd_scroll := ScrollContainer.new()
	cmd_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	cmd_panel.add_child(cmd_scroll)

	var cmd_vbox := VBoxContainer.new()
	cmd_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cmd_vbox.add_theme_constant_override("separation", 4)
	cmd_scroll.add_child(cmd_vbox)

	for cmd: Dictionary in COMMANDS:
		var btn := _make_vx_button(String(cmd["label"]), 38)
		var cmd_id: StringName = cmd["id"]
		btn.pressed.connect(_on_command_pressed.bind(cmd_id))
		cmd_vbox.add_child(btn)
		_command_buttons[cmd_id] = btn

	var footer_panel := _make_vx_panel()
	left_col.add_child(footer_panel)

	var footer_vbox := VBoxContainer.new()
	footer_vbox.add_theme_constant_override("separation", 4)
	footer_panel.add_child(footer_vbox)

	_footer_gold_lbl = _make_label("Золото: 35 G", 16, COL_ACCENT)
	_footer_rank_lbl = _make_label("Ранг гильдии: F", 15, COL_TEXT)
	_footer_time_lbl = _make_label("День 1 • 08:00", 14, COL_MUTED)
	_footer_zone_lbl = _make_label("Осколье", 14, COL_MUTED)
	footer_vbox.add_child(_footer_gold_lbl)
	footer_vbox.add_child(_footer_rank_lbl)
	footer_vbox.add_child(_footer_time_lbl)
	footer_vbox.add_child(_footer_zone_lbl)

	# Правая область: рабочий экран + строка статуса снизу
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 10)
	main_hbox.add_child(right_col)

	var content_panel := _make_vx_panel()
	content_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_child(content_panel)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 10)
	content_panel.add_child(_content_box)

	var toast_panel := _make_vx_panel()
	right_col.add_child(toast_panel)
	_status_toast = _make_label("Меню Антонио — выберите раздел слева.", 14, COL_MUTED)
	toast_panel.add_child(_status_toast)


func _on_command_pressed(cmd_id: StringName) -> void:
	match cmd_id:
		&"close":
			close_menu()
		&"save":
			_emit(&"save_requested", [])
			show_toast("Запрос на сохранение отправлен.")
		&"title":
			close_menu()
			_emit(&"return_to_title_requested", [])
		_:
			var switched: bool = _active_section != cmd_id
			_active_section = cmd_id
			if _active_section == &"settings" and switched:
				_llm_key_draft = ""
				_llm_draft_dirty = false
				_emit(&"llm_config_requested", [])
			_refresh_all()


## Сигналы могут прийти пачкой (mana_changed + skill_tree_synced в одном кадре):
## перерисовываем один раз в конце кадра (паттерн inventory_screen).
## Аргументы сигнала не важны (до 3 штук).
func _request_refresh(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	if _refresh_queued or not _is_open:
		return
	_refresh_queued = true
	_do_refresh.call_deferred()


func _do_refresh() -> void:
	_refresh_queued = false
	if not _is_open:
		return
	_refresh_all()


func _refresh_all() -> void:
	if not _is_open:
		return
	_refresh_footer()
	_highlight_active_command()
	if _active_section == &"skill_tree":
		# Каскад обновлений в одном кадре (mana_changed + skill_tree_synced):
		# второй захват читал бы ещё не восстановленный новый список (0) и
		# затирал сохранённую позицию — пока восстановление висит, держим её.
		if _tree_scroll_pending >= 0:
			_tree_scroll_saved = _tree_scroll_pending
		else:
			var old_scroll := _find_content_scroll()
			if old_scroll != null:
				_tree_scroll_saved = old_scroll.scroll_vertical
	_clear_content()

	match _active_section:
		&"overview":
			_render_overview()
		&"items":
			_render_items()
		&"skills":
			_render_active_spells()
		&"equip":
			_render_equipment()
		&"status":
			_render_status()
		&"skill_tree":
			_render_skill_tree()
		&"quests":
			_render_quests()
		&"settings":
			_render_settings()


func _refresh_footer() -> void:
	var rank_idx := clampi(int(_hero.get("rank_index", 0)), 0, RANK_NAMES.size() - 1)
	_footer_gold_lbl.text = "Золото: %d G" % int(_hero.get("gold", 0))
	_footer_rank_lbl.text = "Ранг гильдии: %s" % RANK_NAMES[rank_idx]
	_footer_time_lbl.text = "День %d • %s" % [int(_hero.get("day", 1)), String(_hero.get("time_str", "08:00"))]
	_footer_zone_lbl.text = String(_hero.get("zone_title", "Осколье"))


func _highlight_active_command() -> void:
	for cmd_id: StringName in _command_buttons.keys():
		var btn: Button = _command_buttons[cmd_id]
		var active := (cmd_id == _active_section)
		btn.add_theme_color_override("font_color", COL_ACCENT if active else COL_TEXT)


func _clear_content() -> void:
	for child: Node in _content_box.get_children():
		_content_box.remove_child(child)
		child.queue_free()


# --- Подэкраны меню ---

func _render_overview() -> void:
	var bonuses: Dictionary = _skill_tree_state.get("bonuses", {})
	var max_hp := int(_hero.get("max_hp", 100))
	var max_mp := int(_hero.get("max_mp", 30))
	var total_dmg := int(_hero.get("base_dmg", 10)) + int(_hero.get("gear_dmg", 0)) + int(bonuses.get(&"melee_dmg", 0))
	var total_def := int(_hero.get("gear_def", 0)) + int(bonuses.get(&"def", 0))

	_content_box.add_child(_make_label("%s — Уровень %d" % [String(_hero.get("name", "Антонио")), int(_hero.get("level", 1))], 22, COL_ACCENT))
	# Титул Призвания (сценарий, части 1–3): только отображение, выводится
	# из сданных квестов — «Хранитель Нового Договора» только после story_16.
	_content_box.add_child(_make_label("Титул: %s" % GuildProfessionsData.get_primary_title(StoryQuests.get_completed_ids()), 16, COL_ACCENT))
	_content_box.add_child(_make_label("HP: %d / %d    |    MP: %d / %d    |    Опыт: %d / %d" % [
		int(_hero.get("hp", max_hp)), max_hp,
		int(_hero.get("mp", max_mp)), max_mp,
		int(_hero.get("xp", 0)), int(_hero.get("xp_next", 100)),
	], 16, COL_TEXT))
	_content_box.add_child(_make_label("Атака: %d    |    Защита: %d    |    Свободные очки навыков: %d SP" % [
		total_dmg, total_def, int(_skill_tree_state.get("available_sp", 0)),
	], 16, COL_OK))

	_content_box.add_child(HSeparator.new())
	_content_box.add_child(_make_label("Экипировка", 17, COL_ACCENT))
	for slot_info: Dictionary in EQUIP_SLOTS:
		var slot_id: StringName = slot_info["id"]
		var item_id := String(_equipped.get(String(slot_id), _equipped.get(slot_id, "")))
		var item_name := _resolve_item_name(item_id) if item_id != "" else "— пусто —"
		_content_box.add_child(_make_label("%s: %s" % [String(slot_info["label"]), item_name], 15, COL_TEXT))

	_content_box.add_child(HSeparator.new())
	_content_box.add_child(_make_label("Активные заклинания (смена дома у Книги)", 17, COL_ACCENT))
	for i: int in range(3):
		var sp_id: StringName = _active_spells[i] if i < _active_spells.size() else &""
		var sp_title := "— пусто —"
		if sp_id != &"" and Spells.SPELLS.has(String(sp_id)):
			sp_title = String(Spells.SPELLS[String(sp_id)]["title"])
		_content_box.add_child(_make_label("Слот %d: %s" % [i + 1, sp_title], 15, COL_TEXT))


func _render_items() -> void:
	_content_box.add_child(_make_label("Предметы Антонио", 20, COL_ACCENT))
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 6)
	_content_box.add_child(filter_row)
	for f: Dictionary in [
		{"id": &"all", "label": "Все"},
		{"id": &"resource", "label": "Ресурсы/Зелья"},
		{"id": &"tool", "label": "Инструменты"},
		{"id": &"weapon", "label": "Оружие"},
		{"id": &"armor", "label": "Броня"},
	]:
		var btn := _make_vx_button(String(f["label"]), 36)
		var fid: StringName = f["id"]
		btn.pressed.connect(func() -> void: _item_filter = fid; _refresh_all())
		filter_row.add_child(btn)

	var scroll := _make_scroll_box()
	var list_box: VBoxContainer = scroll.get_child(0)
	var keys: Array = _bag.keys()
	keys.sort()

	if keys.is_empty():
		list_box.add_child(_make_label("Сумка пуста.", 15, COL_MUTED))
		return

	for raw_id: Variant in keys:
		var qty := int(_bag[raw_id])
		if qty <= 0:
			continue
		var item_str := String(raw_id)
		var info: Dictionary = _item_catalog.get(item_str, {})
		var kind := String(info.get("type", "resource"))
		if _item_filter != &"all" and StringName(kind) != _item_filter:
			continue

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		list_box.add_child(row)

		var lbl := _make_label("%s ×%d" % [_resolve_item_name(item_str), qty], 15, COL_TEXT)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)

		if kind == "weapon" or kind == "armor":
			var eq_btn := _make_vx_button("Надеть", 36)
			eq_btn.pressed.connect(func() -> void: _emit(&"equip_requested", [item_str]))
			row.add_child(eq_btn)
		elif USABLE_IDS.has(item_str):
			var use_btn := _make_vx_button("Исп.", 36)
			use_btn.pressed.connect(func() -> void: _emit(&"item_use_requested", [item_str]))
			row.add_child(use_btn)


func _render_active_spells() -> void:
	_content_box.add_child(_make_label("Навыки и заклинания Антонио", 20, COL_ACCENT))
	_content_box.add_child(_make_label("Активные слоты меняются дома у Книги заклинаний.", 14, COL_MUTED))
	for i: int in range(3):
		var sp_id: StringName = _active_spells[i] if i < _active_spells.size() else &""
		if sp_id != &"" and Spells.SPELLS.has(String(sp_id)):
			var sp: Dictionary = Spells.SPELLS[String(sp_id)]
			_content_box.add_child(_make_label("Слот %d: %s — %d MP, КД %.1f с" % [
				i + 1, String(sp["title"]), int(sp["mp_cost"]), float(sp["cooldown_sec"]),
			], 16, COL_TEXT))
		else:
			_content_box.add_child(_make_label("Слот %d: — пусто —" % (i + 1), 15, COL_MUTED))


func _render_equipment() -> void:
	_content_box.add_child(_make_label("Экипировка (5 слотов; в руке — топор, кирка, нож или серп)", 19, COL_ACCENT))
	for slot_info: Dictionary in EQUIP_SLOTS:
		var slot_id: StringName = slot_info["id"]
		var item_str := String(_equipped.get(String(slot_id), _equipped.get(slot_id, "")))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_content_box.add_child(row)

		var text := "%s: %s" % [String(slot_info["label"]), _resolve_item_name(item_str) if item_str != "" else "— пусто —"]
		var lbl := _make_label(text, 15, COL_TEXT)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)

		if item_str != "":
			var btn := _make_vx_button("Снять", 36)
			btn.pressed.connect(func() -> void: _emit(&"unequip_requested", [String(slot_id)]))
			row.add_child(btn)

	_content_box.add_child(HSeparator.new())
	_content_box.add_child(_make_label("Доступно в сумке:", 16, COL_ACCENT))
	var scroll := _make_scroll_box()
	var list_box: VBoxContainer = scroll.get_child(0)
	for raw_id: Variant in _bag.keys():
		if int(_bag[raw_id]) <= 0:
			continue
		var item_str := String(raw_id)
		var info: Dictionary = _item_catalog.get(item_str, {})
		var kind := String(info.get("type", ""))
		if kind != "weapon" and kind != "armor":
			continue
		var row := HBoxContainer.new()
		list_box.add_child(row)
		var lbl := _make_label("%s (×%d)" % [_resolve_item_name(item_str), int(_bag[raw_id])], 15, COL_TEXT)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		var btn := _make_vx_button("Надеть", 36)
		btn.pressed.connect(func() -> void: _emit(&"equip_requested", [item_str]))
		row.add_child(btn)


func _render_status() -> void:
	var b: Dictionary = _skill_tree_state.get("bonuses", {})
	_content_box.add_child(_make_label("Статус Антонио", 20, COL_ACCENT))
	var lines: Array[String] = [
		"Уровень: %d (XP: %d / %d)" % [int(_hero.get("level", 1)), int(_hero.get("xp", 0)), int(_hero.get("xp_next", 100))],
		"Здоровье (бонус древа): +%d HP | Мана: +%d MP" % [int(b.get(&"max_hp", 0)), int(b.get(&"max_mp", 0))],
		"Ближний урон: база %d + снаряж. %d + древо %d" % [int(_hero.get("base_dmg", 10)), int(_hero.get("gear_dmg", 0)), int(b.get(&"melee_dmg", 0))],
		"Защита: снаряж. %d + древо %d | Крит: %.0f%% (×%.2f)" % [
			int(_hero.get("gear_def", 0)), int(b.get(&"def", 0)),
			(0.10 + float(b.get(&"crit_chance", 0.0))) * 100.0,
			1.5 + float(b.get(&"crit_mult", 0.0)),
		],
		"Магия: урон +%.0f%% | расход MP −%.0f%% | радиус света +%.1f тайл." % [
			float(b.get(&"spell_dmg_pct", 0.0)) * 100.0,
			float(b.get(&"mp_cost_reduce_pct", 0.0)) * 100.0,
			float(b.get(&"light_radius_add", 0.0)),
		],
		"Ремесло и добыча: освежевание +%.0f%% | руда +%.0f%% | выкуп +%.0f%% | скидка %.0f%%" % [
			float(b.get(&"skinning_bonus_pct", 0.0)) * 100.0,
			float(b.get(&"ore_chance_add", 0.0)) * 100.0,
			float(b.get(&"sell_bonus_pct", 0.0)) * 100.0,
			float(b.get(&"buy_discount_pct", 0.0)) * 100.0,
		],
		"Изучено навыков: %d / 108 (потрачено %d SP, свободно %d SP)" % [
			Array(_skill_tree_state.get("learned", [])).size(),
			int(_skill_tree_state.get("spent_sp", 0)),
			int(_skill_tree_state.get("available_sp", 0)),
		],
	]
	for line: String in lines:
		_content_box.add_child(_make_label(line, 15, COL_TEXT))


func _render_skill_tree() -> void:
	var header := HBoxContainer.new()
	_content_box.add_child(header)
	var title := _make_label("Древо навыков (108 навыков)", 20, COL_ACCENT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_make_label("Свободно: %d SP" % int(_skill_tree_state.get("available_sp", 0)), 17, COL_OK))

	# Вкладки веток
	var branch_row := HBoxContainer.new()
	branch_row.add_theme_constant_override("separation", 6)
	_content_box.add_child(branch_row)
	for br: StringName in [&"magic", &"holiness", &"intellect"]:
		var meta: Dictionary = SkillTreeData.BRANCH_META[br]
		var btn := _make_vx_button(String(meta["title"]), 40)
		btn.add_theme_color_override("font_color", meta["color"] if _tree_branch == br else COL_TEXT)
		btn.pressed.connect(func() -> void: _tree_branch = br; _selected_skill_id = &""; _refresh_all())
		branch_row.add_child(btn)

	# Фильтр боевые / бытовые
	var kind_row := HBoxContainer.new()
	kind_row.add_theme_constant_override("separation", 6)
	_content_box.add_child(kind_row)
	for kf: Dictionary in [
		{"id": &"all", "label": "Все (36)"},
		{"id": &"combat", "label": "Боевые (18)"},
		{"id": &"utility", "label": "Бытовые (18)"},
	]:
		var btn := _make_vx_button(String(kf["label"]), 34)
		var kid: StringName = kf["id"]
		btn.add_theme_color_override("font_color", COL_ACCENT if _tree_kind_filter == kid else COL_MUTED)
		btn.pressed.connect(func() -> void: _tree_kind_filter = kid; _refresh_all())
		kind_row.add_child(btn)

	var scroll := _make_scroll_box()
	var list_box: VBoxContainer = scroll.get_child(0)
	# Восстановить прокрутку после перерисовки: размер списка появляется не
	# сразу (контейнер пересоздан), поэтому восстановление — в _process, как
	# только полоса прокрутки позволит выставить сохранённое значение.
	_tree_scroll_pending = _tree_scroll_saved
	_tree_scroll_frames = 0
	var learned_arr: Array = _skill_tree_state.get("learned", [])
	var hero_lv := int(_hero.get("level", 1))
	var sp := int(_skill_tree_state.get("available_sp", 0))

	if SkillTreeData.ORDER.is_empty():
		list_box.add_child(_make_label("Каталог навыков не загружен.", 15, COL_WARN))
		return

	for skill_id: StringName in SkillTreeData.ORDER:
		var s: Dictionary = SkillTreeData.SKILLS[skill_id]
		if s["branch"] != _tree_branch:
			continue
		if _tree_kind_filter != &"all" and s["kind"] != _tree_kind_filter:
			continue

		var learned := learned_arr.has(String(skill_id))
		var req_lv := int(s["req_lv"])
		var cost := int(s["cost"])
		var reqs_ok := true
		for r: Variant in s.get("req", []):
			if not learned_arr.has(String(r)):
				reqs_ok = false
				break
		var available := (not learned) and hero_lv >= req_lv and reqs_ok and sp >= cost

		var kind_tag := "[Бой]" if s["kind"] == &"combat" else "[Быт]"
		var state_tag := "✓" if learned else ("●" if available else "🔒")
		var btn_text := "%s %s %s (Ур.%d • %d SP)" % [state_tag, kind_tag, String(s["name"]), req_lv, cost]
		var btn := _make_vx_button(btn_text, 40)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_color_override("font_color", COL_OK if learned else (COL_ACCENT if available else COL_MUTED))
		btn.pressed.connect(func() -> void: _selected_skill_id = skill_id; _refresh_all())
		list_box.add_child(btn)

	# Карточка выбранного навыка внизу
	if _selected_skill_id != &"" and SkillTreeData.SKILLS.has(_selected_skill_id):
		var sel: Dictionary = SkillTreeData.SKILLS[_selected_skill_id]
		_content_box.add_child(HSeparator.new())
		var det_row := HBoxContainer.new()
		det_row.add_theme_constant_override("separation", 10)
		_content_box.add_child(det_row)

		var desc_lbl := _make_label("%s — %s" % [String(sel["name"]), String(sel["desc"])], 14, COL_TEXT)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		det_row.add_child(desc_lbl)

		if not learned_arr.has(String(_selected_skill_id)):
			var learn_btn := _make_vx_button("Изучить (%d SP)" % int(sel["cost"]), 44)
			learn_btn.pressed.connect(func() -> void: _emit(&"skill_learn_requested", [_selected_skill_id]))
			det_row.add_child(learn_btn)


func _render_quests() -> void:
	_content_box.add_child(_make_label("Активные задания", 20, COL_ACCENT))
	var scroll := _make_scroll_box()
	var list_box: VBoxContainer = scroll.get_child(0)
	if _active_quests.is_empty():
		list_box.add_child(_make_label("Нет активных заданий. Загляните на доску в гильдии или к старосте Фёдору.", 15, COL_MUTED))
		return
	for q_var: Variant in _active_quests:
		var q: Dictionary = q_var
		list_box.add_child(_make_label("• %s — %s" % [String(q.get("title", "")), String(q.get("progress", ""))], 15, COL_TEXT))


func _render_settings() -> void:
	_content_box.add_child(_make_label("Настройки — Полевые привычки Антонио", 20, COL_ACCENT))
	var scroll := _make_scroll_box()
	var box: VBoxContainer = scroll.get_child(0)

	_add_setting_slider(box, &"music_volume", "Громкость музыки", 0.0, 1.0, 0.05)
	_add_setting_slider(box, &"sfx_volume", "Громкость звуков", 0.0, 1.0, 0.05)
	_add_setting_toggle(box, &"muted", "Отключить весь звук")
	_add_setting_toggle(box, &"screen_shake", "Тряска экрана")
	_add_setting_toggle(box, &"show_damage_numbers", "Числа урона в бою")
	_add_setting_slider(box, &"mine_brightness", "Яркость в шахтах", 0.8, 1.3, 0.05)
	_add_setting_slider(box, &"touch_sensitivity", "Чувствительность тач-управления", 0.5, 2.0, 0.1)
	_add_setting_toggle(box, &"left_handed_ui", "Интерфейс под левую руку")
	_add_setting_toggle(box, &"vibration_enabled", "Виброотклик")
	_add_setting_toggle(box, &"autosave_on_sleep", "Автосохранение при сне дома")
	_add_setting_toggle(box, &"show_tool_hints", "Подсказки инструментов и света")
	_add_setting_slider(box, &"dialogue_text_speed", "Скорость текста диалогов", 0.5, 2.0, 0.1)

	box.add_child(HSeparator.new())
	box.add_child(_make_label("Живой ИИ лесных дев (Этап Б)", 17, COL_ACCENT))

	_llm_status_lbl = _make_label("", 14, COL_MUTED)
	_llm_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_llm_status_lbl)
	_update_llm_status_label()

	var key_row := HBoxContainer.new()
	key_row.add_theme_constant_override("separation", 10)
	box.add_child(key_row)
	var key_lbl := _make_label("Ключ API", 15, COL_TEXT)
	key_lbl.custom_minimum_size = Vector2(210, 42)
	key_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key_row.add_child(key_lbl)
	var key_placeholder: String = "ключ уже сохранён — введите новый для замены" if _llm_has_key else "введите ключ API"
	var key_edit := _make_vx_line_edit(_llm_key_draft, key_placeholder, true)
	key_edit.text_changed.connect(func(v: String) -> void:
		_llm_key_draft = v
		_llm_draft_dirty = true)
	key_row.add_child(key_edit)

	var url_row := HBoxContainer.new()
	url_row.add_theme_constant_override("separation", 10)
	box.add_child(url_row)
	var url_lbl := _make_label("Адрес API (base_url)", 15, COL_TEXT)
	url_lbl.custom_minimum_size = Vector2(210, 42)
	url_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	url_row.add_child(url_lbl)
	var url_edit := _make_vx_line_edit(_llm_url_draft, "https://api.freepay.space/v1", false)
	url_edit.text_changed.connect(func(v: String) -> void:
		_llm_url_draft = v
		_llm_draft_dirty = true)
	url_row.add_child(url_edit)

	var model_row := HBoxContainer.new()
	model_row.add_theme_constant_override("separation", 10)
	box.add_child(model_row)
	var model_lbl := _make_label("Модель", 15, COL_TEXT)
	model_lbl.custom_minimum_size = Vector2(210, 42)
	model_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	model_row.add_child(model_lbl)
	var model_edit := _make_vx_line_edit(_llm_model_draft, "id модели из /v1/models (уточните в кабинете Freepay)", false)
	model_edit.text_changed.connect(func(v: String) -> void:
		_llm_model_draft = v
		_llm_draft_dirty = true)
	model_row.add_child(model_edit)

	var en_row := HBoxContainer.new()
	en_row.add_theme_constant_override("separation", 10)
	box.add_child(en_row)
	var en_lbl := _make_label("Включить живой ИИ", 15, COL_TEXT)
	en_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	en_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	en_row.add_child(en_lbl)
	var en_cb := CheckButton.new()
	en_cb.custom_minimum_size = Vector2(0, 42)
	en_cb.button_pressed = _llm_enabled_draft
	en_cb.toggled.connect(func(v: bool) -> void:
		_llm_enabled_draft = v
		_llm_draft_dirty = true)
	en_row.add_child(en_cb)

	var save_llm_btn := _make_vx_button("Сохранить ключ ИИ", 42)
	save_llm_btn.pressed.connect(func() -> void:
		_emit(&"llm_config_save_requested", [_llm_key_draft, _llm_url_draft, _llm_model_draft, _llm_enabled_draft]))
	box.add_child(save_llm_btn)

	box.add_child(HSeparator.new())
	var reset_btn := _make_vx_button("Сбросить настройки по умолчанию", 42)
	reset_btn.pressed.connect(func() -> void: _emit(&"settings_reset_requested", []))
	box.add_child(reset_btn)


func _add_setting_toggle(parent: VBoxContainer, key: StringName, label_text: String) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var lbl := _make_label(label_text, 15, COL_TEXT)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)
	var cb := CheckButton.new()
	cb.button_pressed = bool(_settings.get(key, true))
	cb.toggled.connect(func(v: bool) -> void: _emit(&"setting_change_requested", [String(key), v]))
	row.add_child(cb)


func _add_setting_slider(parent: VBoxContainer, key: StringName, label_text: String, min_v: float, max_v: float, step_v: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var lbl := _make_label(label_text, 15, COL_TEXT)
	lbl.custom_minimum_size = Vector2(260, 0)
	row.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.value = float(_settings.get(key, 1.0))
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(func(v: float) -> void: _emit(&"setting_change_requested", [String(key), v]))
	row.add_child(sl)


# --- Подписки шины Events ---

func _connect_events() -> void:
	var events := _get_events()
	if events == null:
		return
	_safe_connect(events, &"menu_toggle_requested", _on_menu_toggle_requested)
	_safe_connect(events, &"menu_open_requested", _on_menu_open_requested)
	_safe_connect(events, &"menu_close_requested", close_menu)
	_safe_connect(events, &"menu_hero_state_synced", _on_hero_state_synced)
	_safe_connect(events, &"inventory_synced", _on_inventory_synced)
	_safe_connect(events, &"equipment_synced", _on_equipment_synced)
	_safe_connect(events, &"skill_tree_synced", _on_skill_tree_synced)
	_safe_connect(events, &"spell_slots_changed", _on_spell_slots_changed)
	_safe_connect(events, &"mana_changed", _on_mana_changed)
	_safe_connect(events, &"settings_loaded", _on_settings_loaded)
	_safe_connect(events, &"settings_changed", _on_settings_changed)
	_safe_connect(events, &"quests_synced", _on_quests_synced)
	_safe_connect(events, &"skill_learn_rejected", _on_skill_learn_rejected)
	_safe_connect(events, &"llm_config_loaded", _on_llm_config_loaded)
	_safe_connect(events, &"llm_config_saved", _on_llm_config_saved)


func _on_menu_toggle_requested() -> void:
	if _is_open:
		close_menu()
	else:
		open_menu(&"overview")


func _on_menu_open_requested(section: StringName = &"overview") -> void:
	open_menu(section)


func _on_hero_state_synced(state: Dictionary) -> void:
	for k: Variant in state.keys():
		_hero[k] = state[k]
	_request_refresh()


func _on_inventory_synced(bag: Dictionary) -> void:
	_bag = bag.duplicate(true)
	_request_refresh()


func _on_equipment_synced(equipped: Dictionary, catalog: Dictionary) -> void:
	_equipped = equipped.duplicate(true)
	_item_catalog = catalog.duplicate(true)
	_request_refresh()


func _on_skill_tree_synced(state: Dictionary) -> void:
	_skill_tree_state = state.duplicate(true)
	_request_refresh()


func _on_spell_slots_changed(slots: Array) -> void:
	_active_spells = slots.duplicate()
	_request_refresh()


func _on_mana_changed(current_mp: int, max_mp: int) -> void:
	_hero["mp"] = current_mp
	_hero["max_mp"] = max_mp
	_request_refresh()


func _on_settings_loaded(all_settings: Dictionary) -> void:
	_settings = all_settings.duplicate(true)
	_request_refresh()


func _on_settings_changed(_key: StringName, _value: Variant, all_settings: Dictionary) -> void:
	_settings = all_settings.duplicate(true)
	if _active_section == &"settings":
		show_toast("Настройка сохранена.")


func _on_quests_synced(active_quests: Array) -> void:
	_active_quests = active_quests.duplicate(true)
	_request_refresh()


func _on_skill_learn_rejected(_skill_id: StringName, reason: String) -> void:
	show_toast(reason, true)


func _on_llm_config_loaded(config: Dictionary) -> void:
	_llm_has_key = bool(config.get("has_key", false))
	_llm_saved_enabled = bool(config.get("enabled", false))
	var cfg_url: String = String(config.get("base_url", "")).strip_edges()
	var cfg_model: String = String(config.get("model", "")).strip_edges()
	var no_config: bool = (not _llm_has_key) and (not _llm_saved_enabled) and cfg_url == "" and cfg_model == ""
	if not _llm_draft_dirty:
		_llm_key_draft = ""
		_llm_enabled_draft = _llm_saved_enabled
		_llm_url_draft = "https://api.freepay.space/v1" if no_config else cfg_url
		_llm_model_draft = "" if no_config else cfg_model
	_update_llm_status_label()
	if _is_open and _active_section == &"settings":
		_request_refresh()


func _on_llm_config_saved(ok: bool) -> void:
	if ok:
		_llm_key_draft = ""
		_llm_draft_dirty = false
		show_toast("Ключ ИИ сохранён.")
		_emit(&"llm_config_requested", [])
	else:
		show_toast("Не удалось сохранить ключ ИИ.", true)


func _update_llm_status_label() -> void:
	if _llm_status_lbl == null or not is_instance_valid(_llm_status_lbl):
		return
	if not _llm_has_key:
		_llm_status_lbl.text = "Этап Б выключен — ключ не введён. Девы отвечают из памяти (Этап А)."
		_llm_status_lbl.add_theme_color_override("font_color", COL_MUTED)
	elif not _llm_saved_enabled:
		_llm_status_lbl.text = "Этап Б выключен. Включите живой ИИ."
		_llm_status_lbl.add_theme_color_override("font_color", COL_ACCENT)
	else:
		_llm_status_lbl.text = "Этап Б включён — девы могут отвечать через ИИ."
		_llm_status_lbl.add_theme_color_override("font_color", COL_OK)


func _make_vx_line_edit(initial_text: String, placeholder: String, is_secret: bool) -> LineEdit:
	var le := LineEdit.new()
	le.custom_minimum_size = Vector2(0, 42)
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.secret = is_secret
	le.placeholder_text = placeholder
	le.text = initial_text
	le.add_theme_font_size_override("font_size", 15)
	le.add_theme_color_override("font_color", COL_TEXT)
	le.add_theme_color_override("font_placeholder_color", COL_MUTED)
	var sb_norm := StyleBoxFlat.new()
	sb_norm.bg_color = COL_WIN_ALT
	sb_norm.border_color = COL_BORDER
	sb_norm.set_border_width_all(1)
	sb_norm.set_corner_radius_all(4)
	sb_norm.content_margin_left = 10
	sb_norm.content_margin_right = 10
	sb_norm.content_margin_top = 6
	sb_norm.content_margin_bottom = 6
	var sb_focus := sb_norm.duplicate() as StyleBoxFlat
	sb_focus.border_color = COL_ACCENT
	le.add_theme_stylebox_override("normal", sb_norm)
	le.add_theme_stylebox_override("focus", sb_focus)
	return le


# --- UI-хелперы ---

func _make_vx_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_WIN_BG
	sb.border_color = COL_BORDER
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)
	return panel


func _make_vx_button(text: String, min_h: int) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, min_h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_WIN_ALT
	sb.border_color = COL_BORDER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_color_override("font_color", COL_TEXT)
	return btn


func _make_label(text: String, size_px: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _find_content_scroll() -> ScrollContainer:
	if _content_box == null:
		return null
	var stack: Array[Node] = [_content_box]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is ScrollContainer:
			return n
		for c: Node in n.get_children():
			stack.append(c)
	return null


func _make_scroll_box() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 6)
	sc.add_child(vbox)
	_content_box.add_child(sc)
	return sc


func _resolve_item_name(item_id: String) -> String:
	var info: Dictionary = _item_catalog.get(item_id, {})
	if info.has("name"):
		return String(info["name"])
	return "Предмет"


func _get_events() -> Node:
	return get_node_or_null("/root/Events")


var _connections: Array = []


func _exit_tree() -> void:
	var events := _get_events()
	if events == null:
		return
	for pair: Array in _connections:
		if events.is_connected(pair[0], pair[1]):
			events.disconnect(pair[0], pair[1])
	_connections.clear()


func _safe_connect(events: Node, sig: StringName, cb: Callable) -> void:
	if events.has_signal(sig) and not events.is_connected(sig, cb):
		events.connect(sig, cb)
		_connections.append([sig, cb])


func _emit(sig: StringName, args: Array) -> void:
	var events := _get_events()
	if events == null or not events.has_signal(sig):
		return
	events.callv(&"emit_signal", [sig] + args)