class_name MaidenChatWindow
extends CanvasLayer

## Окно свободного чата с лесной девой (Этап Б + советы Задачи 5).
## Работает поверх мира с паузой GamePause; фокус LineEdit сохраняется,
## при недоступности или ошибке ИИ показывает честную причину внутри окна.

const Data := preload("res://scripts/forest_maidens_data.gd")
const GuildCardUI := preload("res://scripts/guild_card_ui.gd")

const WINDOW_ID: StringName = &"maiden_chat"
const LAYER: int = 62
const MAX_PLAYER_MSG_LEN: int = 200

var _is_open: bool = false
var _pause_active: bool = false
var _sending: bool = false
var _can_send: bool = false
var _maiden_id: String = ""
var _game_ref: WeakRef = null
var _on_send: Callable = Callable()
var _on_closed: Callable = Callable()
var _active_suggestion: Dictionary = {}

var _root: Control
var _portrait_rect: TextureRect
var _title_lbl: Label
var _status_lbl: Label
var _scroll: ScrollContainer
var _history_box: VBoxContainer
var _sugg_panel: PanelContainer
var _sugg_lbl: Label
var _input_edit: LineEdit
var _send_btn: Button
var _close_btn: Button


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	GamePause.window_close_requested.connect(_on_pause_close_requested)
	visible = false


func _exit_tree() -> void:
	if GamePause.window_close_requested.is_connected(_on_pause_close_requested):
		GamePause.window_close_requested.disconnect(_on_pause_close_requested)
	_pause_pop()


func _input(event: InputEvent) -> void:
	if not _is_open or not visible:
		return
	var top: StringName = GamePause.top_window()
	if top != WINDOW_ID and top != &"":
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _is_open:
		var top: StringName = GamePause.top_window()
		if top == WINDOW_ID or top == &"":
			close()


func open(
	game: Node,
	maiden_id: String,
	history: Array,
	mood: String,
	llm_ready: bool,
	unavailable_text: String,
	pending_suggestion: Dictionary,
	on_send: Callable,
	on_closed: Callable
) -> void:
	if not Data.MAIDENS.has(maiden_id):
		return
	_game_ref = weakref(game)
	_maiden_id = maiden_id
	_on_send = on_send
	_on_closed = on_closed
	_sending = false
	_can_send = llm_ready
	_is_open = true
	visible = true

	var cfg: Dictionary = Data.MAIDENS[maiden_id]
	_title_lbl.text = "Чат: %s" % String(cfg["full_label"])
	set_portrait_mood(mood)
	_rebuild_history(history, String(cfg["name"]))

	if llm_ready:
		_set_status("Напишите сообщение (до %d симв.)." % MAX_PLAYER_MSG_LEN, GuildCardUI.COL_MUTED)
	else:
		_set_status("ИИ недоступен: %s." % unavailable_text, GuildCardUI.COL_WARN)

	show_suggestion(pending_suggestion)
	_input_edit.text = ""
	_input_edit.editable = llm_ready
	_update_send_state()

	if game != null and game.has_method("set_ui_open"):
		game.set_ui_open(true)
	_pause_push()
	# Локальный фикс фазы 5 (чек-лист Neon, п.4): при открытии окна фокус
	# должен быть в поле ввода — в ответе Neon grab_focus() не вызывался.
	_input_edit.grab_focus()


func close() -> void:
	if not _is_open:
		return
	_is_open = false
	_sending = false
	visible = false
	_pause_pop()
	var g: Node = _game_ref.get_ref() as Node if _game_ref != null else null
	if g != null and is_instance_valid(g) and g.has_method("set_ui_open"):
		g.set_ui_open(false)
	var cb: Callable = _on_closed
	_on_closed = Callable()
	if cb.is_valid():
		cb.call()


func is_chat_open() -> bool:
	return _is_open


func set_portrait_mood(mood: String) -> void:
	if _maiden_id == "":
		return
	_portrait_rect.texture = Data.get_portrait(_maiden_id, mood)


func append_message(role: String, text: String, mood: String = "neutral") -> void:
	if not _is_open:
		return
	var speaker: String = "Антонио" if role == "player" else String(Data.MAIDENS[_maiden_id]["name"])
	if role != "player":
		set_portrait_mood(mood)
	_add_history_bubble(role, speaker, text)
	_scroll_to_bottom.call_deferred()


func show_error(error_text: String) -> void:
	_sending = false
	_set_status("ИИ не ответил: %s." % error_text, GuildCardUI.COL_WARN)
	_update_send_state()


func finish_waiting() -> void:
	_sending = false
	if _can_send:
		_set_status("Напишите сообщение (до %d симв.)." % MAX_PLAYER_MSG_LEN, GuildCardUI.COL_MUTED)
	_update_send_state()


func show_suggestion(suggestion: Dictionary) -> void:
	_active_suggestion = suggestion.duplicate(true)
	var stext: String = String(_active_suggestion.get("text", "")).strip_edges()
	var skind: String = String(_active_suggestion.get("kind", "")).strip_edges()
	if skind == "" or stext == "":
		_sugg_panel.visible = false
		return
	_sugg_lbl.text = "Совет: %s" % stext
	_sugg_panel.visible = true


func _submit_input() -> void:
	if not _is_open or _sending or not _can_send:
		return
	var text: String = _input_edit.text.strip_edges()
	if text == "":
		return
	if text.length() > MAX_PLAYER_MSG_LEN:
		text = text.left(MAX_PLAYER_MSG_LEN)
	_input_edit.text = ""
	_sending = true
	_set_status("Дева обдумывает ответ...", GuildCardUI.COL_GOLD)
	_update_send_state()
	if _on_send.is_valid():
		_on_send.call(text)


func _on_accept_suggestion() -> void:
	if _active_suggestion.is_empty():
		return
	var kind: String = String(_active_suggestion.get("kind", ""))
	var text: String = String(_active_suggestion.get("text", ""))
	_active_suggestion.clear()
	_sugg_panel.visible = false
	var events := get_node_or_null("/root/Events")
	if events != null and events.has_signal(&"maiden_suggestion_accepted"):
		events.emit_signal(&"maiden_suggestion_accepted", _maiden_id, kind, text)
	_set_status("Совет принят: %s" % text, GuildCardUI.COL_STAT)


func _on_decline_suggestion() -> void:
	if _active_suggestion.is_empty():
		return
	var kind: String = String(_active_suggestion.get("kind", ""))
	_active_suggestion.clear()
	_sugg_panel.visible = false
	var events := get_node_or_null("/root/Events")
	if events != null and events.has_signal(&"maiden_suggestion_declined"):
		events.emit_signal(&"maiden_suggestion_declined", _maiden_id, kind)
	_set_status("Совет отложен.", GuildCardUI.COL_MUTED)


func _update_send_state() -> void:
	var has_text: bool = _input_edit.text.strip_edges() != ""
	_send_btn.disabled = (not _can_send) or _sending or (not has_text)


func _set_status(text: String, col: Color) -> void:
	_status_lbl.text = text
	_status_lbl.add_theme_color_override("font_color", col)


func _rebuild_history(history: Array, maiden_name: String) -> void:
	for c in _history_box.get_children():
		_history_box.remove_child(c)
		c.queue_free()
	if history.is_empty():
		_history_box.add_child(GuildCardUI.make_label("Начните беседу — сообщения сохраняются в памяти девы.", 14, GuildCardUI.COL_MUTED, true))
		return
	for entry_var: Variant in history:
		if not (entry_var is Dictionary):
			continue
		var entry: Dictionary = entry_var
		var role: String = String(entry.get("role", "maiden"))
		var speaker: String = "Антонио" if role == "player" else maiden_name
		_add_history_bubble(role, speaker, String(entry.get("text", "")))
	_scroll_to_bottom.call_deferred()


func _add_history_bubble(role: String, speaker: String, text: String) -> void:
	var card := PanelContainer.new()
	var is_player: bool = (role == "player")
	var bg: Color = Color("1f2633") if is_player else GuildCardUI.COL_CARD_BG
	var border: Color = GuildCardUI.COL_BORDER_SOFT if is_player else GuildCardUI.COL_BORDER_GOLD
	card.add_theme_stylebox_override("panel", GuildCardUI.make_panel_style(bg, border, 1, 8, 12, 8))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	card.add_child(vb)
	vb.add_child(GuildCardUI.make_label(speaker, 13, GuildCardUI.COL_GOLD if not is_player else GuildCardUI.COL_MUTED))
	vb.add_child(GuildCardUI.make_label(text, 15, GuildCardUI.COL_TEXT, true))
	_history_box.add_child(card)


func _scroll_to_bottom() -> void:
	if _scroll == null or not is_instance_valid(_scroll):
		return
	var bar := _scroll.get_v_scroll_bar()
	if bar != null:
		_scroll.scroll_vertical = int(bar.max_value)


func _pause_push() -> void:
	if _pause_active:
		return
	_pause_active = true
	GamePause.push_window(WINDOW_ID, self)


func _pause_pop() -> void:
	if not _pause_active:
		return
	_pause_active = false
	GamePause.pop_window(WINDOW_ID)


func _on_pause_close_requested(window_name: StringName) -> void:
	if window_name == WINDOW_ID:
		close()


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = GuildCardUI.COL_DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var win := GuildCardUI.make_window_panel()
	win.anchor_left = 0.06
	win.anchor_right = 0.94
	win.anchor_top = 0.06
	win.anchor_bottom = 0.94
	_root.add_child(win)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	win.add_child(vbox)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	vbox.add_child(head)

	var pf := PanelContainer.new()
	pf.custom_minimum_size = Vector2(72, 72)
	pf.add_theme_stylebox_override("panel", GuildCardUI.make_panel_style(GuildCardUI.COL_ICON_BG, GuildCardUI.COL_BORDER_GOLD, 2, 8, 4, 4))
	head.add_child(pf)
	_portrait_rect = TextureRect.new()
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pf.add_child(_portrait_rect)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_col.add_theme_constant_override("separation", 4)
	head.add_child(title_col)

	_title_lbl = GuildCardUI.make_label("Чат", 20, GuildCardUI.COL_GOLD, true)
	title_col.add_child(_title_lbl)
	_status_lbl = GuildCardUI.make_label("", 14, GuildCardUI.COL_MUTED, true)
	title_col.add_child(_status_lbl)

	_close_btn = GuildCardUI.make_dark_button("Закрыть", Vector2(114, 44), 15)
	_close_btn.pressed.connect(close)
	head.add_child(_close_btn)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(_scroll)

	_history_box = VBoxContainer.new()
	_history_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_box.add_theme_constant_override("separation", 8)
	_scroll.add_child(_history_box)

	_sugg_panel = GuildCardUI.make_card_panel(true)
	_sugg_panel.visible = false
	vbox.add_child(_sugg_panel)
	var sugg_row := HBoxContainer.new()
	sugg_row.add_theme_constant_override("separation", 8)
	_sugg_panel.add_child(sugg_row)
	_sugg_lbl = GuildCardUI.make_label("", 14, GuildCardUI.COL_GOLD, true)
	_sugg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sugg_row.add_child(_sugg_lbl)
	var btn_acc := GuildCardUI.make_gold_button("Принять", Vector2(108, 42), 14)
	btn_acc.pressed.connect(_on_accept_suggestion)
	sugg_row.add_child(btn_acc)
	var btn_dec := GuildCardUI.make_dark_button("Не сейчас", Vector2(108, 42), 14)
	btn_dec.pressed.connect(_on_decline_suggestion)
	sugg_row.add_child(btn_dec)

	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 8)
	vbox.add_child(input_row)

	_input_edit = LineEdit.new()
	_input_edit.custom_minimum_size = Vector2(0, 44)
	_input_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input_edit.max_length = MAX_PLAYER_MSG_LEN
	_input_edit.placeholder_text = "Напиши сообщение (до %d симв.)..." % MAX_PLAYER_MSG_LEN
	_input_edit.add_theme_font_size_override("font_size", 15)
	_input_edit.add_theme_color_override("font_color", GuildCardUI.COL_TEXT)
	_input_edit.add_theme_color_override("font_placeholder_color", GuildCardUI.COL_MUTED)
	_input_edit.add_theme_stylebox_override("normal", GuildCardUI.make_panel_style(GuildCardUI.COL_CARD_BG, GuildCardUI.COL_BORDER_SOFT, 1, 8, 12, 6))
	_input_edit.add_theme_stylebox_override("focus", GuildCardUI.make_panel_style(GuildCardUI.COL_CARD_BG, GuildCardUI.COL_BORDER_GOLD, 2, 8, 12, 6))
	_input_edit.text_changed.connect(func(_v: String) -> void: _update_send_state())
	_input_edit.text_submitted.connect(func(_v: String) -> void: _submit_input())
	input_row.add_child(_input_edit)

	_send_btn = GuildCardUI.make_gold_button("Отправить", Vector2(126, 44), 15)
	_send_btn.pressed.connect(_submit_input)
	input_row.add_child(_send_btn)
