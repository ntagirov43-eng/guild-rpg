class_name QuestBoard
extends Control
## Доска заданий гильдии. UI целиком из кода; данные — ЭКЗЕМПЛЯР GuildSystem
## из main.gd (setup(guild_system)), НЕ синглтон: в проекте GuildSystem —
## класс Gemini, экземпляр живёт в main.guild_system.
##
## Адаптация под реальный API (проверено по gemini/guild_system_gemini.gd):
## - сигналов quest_taken у системы НЕТ; обновление — по quest_progress_updated
##   (quest_id, current, required), quest_completed(quest_id, reward) и rank_up;
## - карточки строятся по ВСЕМ заданиям из quests_db: get_available_quests()
##   возвращает только доступные, поэтому активные берём из active_quests,
##   закрытые по рангу — сравнением required_rank с current_rank;
## - количество цели — ключ required_amount; тип — int enum GuildSystem
##   .QuestType: 0 = GATHER (Сбор), 1 = KILL (Охота), 2 = DELIVER (Доставка);
## - взятие/сдача идут НЕ напрямую в систему: окно испускает свои сигналы
##   quest_take_requested / quest_turn_in_requested, а main применяет награды,
##   списание предметов и историю (main.accept_quest / main.turn_in_quest);
## - окно в стеке GamePause по имени WINDOW_NAME (push/pop с StringName).
##
## Использование:
##   board.setup(game.guild_system, game.completed_quest_ids)
##   board.quest_take_requested.connect(game.accept_quest)
##   board.quest_turn_in_requested.connect(game.turn_in_quest)
##   board.open() / board.close()

signal closed
signal quest_take_requested(quest_id: String)
signal quest_turn_in_requested(quest_id: String)

enum State { READY, ACTIVE, AVAILABLE, LOCKED }

const WINDOW_NAME := &"quest_board"
const RANKS := ["F", "E", "D", "C", "B", "A", "S"]
const PANEL_MAX := Vector2(840, 560)
# Тип задания (int enum GuildSystem.QuestType) -> подпись и цвет плашки.
const TYPE_NAMES := {0: "Сбор", 1: "Охота", 2: "Доставка"}
const TYPE_COLORS := {
	"Сбор": Color("5cae6a"), "Охота": Color("d65c4f"), "Доставка": Color("5d9bd6"),
}

var _gs: GuildSystem = null
var _completed_ids: Array = []
var _is_open := false
var _refresh_queued := false
var _panel: GuildUI.GoldPanel
var _scroll: ScrollContainer
var _list: VBoxContainer


## Привязка к экземпляру системы гильдии main.gd. completed_ids — id уже
## выполнявшихся заданий доски (плашка «Выполнялось» на карточке).
func setup(guild_system: GuildSystem, completed_ids: Array = []) -> void:
	if _gs == guild_system:
		_completed_ids = completed_ids
		return
	if _gs != null:
		if _gs.quest_progress_updated.is_connected(_on_quests_changed):
			_gs.quest_progress_updated.disconnect(_on_quests_changed)
		if _gs.quest_completed.is_connected(_on_quests_changed):
			_gs.quest_completed.disconnect(_on_quests_changed)
		if _gs.rank_up.is_connected(_on_quests_changed):
			_gs.rank_up.disconnect(_on_quests_changed)
	_gs = guild_system
	_completed_ids = completed_ids
	if _gs != null:
		_gs.quest_progress_updated.connect(_on_quests_changed)
		_gs.quest_completed.connect(_on_quests_changed)
		_gs.rank_up.connect(_on_quests_changed)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # работает при паузе мира
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	get_viewport().size_changed.connect(_fit_panel)


# ------------------------------------------------------------ открыть/закрыть

func open() -> void:
	if _is_open:
		return
	_is_open = true
	get_parent().move_child(self, -1)  # поверх других окон
	_fit_panel()
	_scroll.scroll_vertical = 0
	_rebuild(false)
	show()
	GamePause.push_window(WINDOW_NAME, self)


func close() -> void:
	if not _is_open:
		return
	_is_open = false
	hide()
	GamePause.pop_window(WINDOW_NAME)
	closed.emit()


func is_open() -> bool:
	return _is_open


# ------------------------------------------------------------ каркас окна

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)  # тап вне окна — закрыть
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE  # тапы мимо панели доходят до dim
	add_child(center)

	_panel = GuildUI.GoldPanel.new()
	center.add_child(_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_panel.add_child(col)

	var head := HBoxContainer.new()
	var title := GuildUI.make_label("ДОСКА ЗАДАНИЙ", GuildUI.FONT_TITLE, GuildUI.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(title)
	var close_btn := GuildUI.make_button("Закрыть")
	close_btn.pressed.connect(close)
	head.add_child(close_btn)
	col.add_child(head)

	col.add_child(GuildUI.make_separator())

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	GuildUI.style_scroll(_scroll)
	col.add_child(_scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	_scroll.add_child(_list)

	var hint := GuildUI.make_label("Недоступные задания откроются с ростом ранга в гильдии.",
			GuildUI.FONT_SMALL, GuildUI.TEXT_MUTED, true)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(hint)


func _fit_panel() -> void:
	var vp := get_viewport_rect().size
	_panel.custom_minimum_size = Vector2(
		minf(PANEL_MAX.x, vp.x - 32.0),
		minf(PANEL_MAX.y, vp.y - 24.0))


func _on_dim_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton  # тач эмулируется в мышь
	if mb and not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		close()


# ------------------------------------------------------------ данные

func _on_quests_changed(_a = null, _b = null, _c = null) -> void:
	_queue_refresh()


func _queue_refresh() -> void:
	if _refresh_queued or not _is_open:
		return
	_refresh_queued = true
	call_deferred("_rebuild")


## Все карточки доски: активные сверху, затем доступные, затем закрытые.
func _collect() -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	if _gs == null:
		return items
	for qid in _gs.quests_db.keys():
		var q: Dictionary = _gs.quests_db[qid]
		var state: int
		if _gs.active_quests.has(qid):
			state = State.READY if _is_ready(qid, q) else State.ACTIVE
		elif int(_gs.current_rank) >= int(q["required_rank"]):
			state = State.AVAILABLE
		else:
			state = State.LOCKED
		items.append({"id": String(qid), "q": q, "state": state, "ord": items.size()})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["state"] != b["state"]:
			return a["state"] < b["state"]
		return a["ord"] < b["ord"])
	return items


## Готовность: KILL — по счётчику системы; Сбор/Доставка — по наличию
## целевого предмета в сумке (как main.quest_ready).
func _is_ready(qid: String, q: Dictionary) -> bool:
	if int(q["type"]) == GuildSystem.QuestType.KILL:
		return _gs.is_quest_ready(qid)
	return Inventory.get_count(String(q["target"])) >= int(q["required_amount"])


## (текущий прогресс, нужно): KILL — счётчик убийств; Сбор/Доставка — сколько
## целевого предмета сейчас в сумке.
func _progress_of(qid: String, q: Dictionary) -> Vector2i:
	var need := maxi(int(q["required_amount"]), 1)
	if int(q["type"]) == GuildSystem.QuestType.KILL:
		return Vector2i(mini(int(_gs.active_quests.get(qid, 0)), need), need)
	return Vector2i(mini(Inventory.get_count(String(q["target"])), need), need)


func _reward_of(q: Dictionary) -> String:
	var r: Dictionary = q.get("reward", {})
	var parts := PackedStringArray()
	var gold := int(r.get("gold", 0))
	var xp := int(r.get("exp", 0))
	var gp := int(r.get("guild_points", 0))
	if gold > 0:
		parts.append("%d зол." % gold)
	if xp > 0:
		parts.append("%d оп." % xp)
	if gp > 0:
		parts.append("%d очк. гильдии" % gp)
	var item_id := String(r.get("item", ""))
	if item_id != "":
		var info := Inventory.get_item_info(item_id)
		if not info.is_empty():
			parts.append("вещь: %s" % String(info["name"]))
	return " · ".join(parts) if not parts.is_empty() else "—"


# ------------------------------------------------------------ карточки

func _rebuild(keep_scroll: bool = true) -> void:
	_refresh_queued = false
	var prev := _scroll.scroll_vertical if keep_scroll else 0
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()

	var items := _collect()
	if items.is_empty():
		var empty := GuildUI.make_label("Заданий пока нет. Загляни позже.",
				GuildUI.FONT_BODY, GuildUI.TEXT_MUTED, true)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list.add_child(empty)
	else:
		for it in items:
			_list.add_child(_make_card(it))

	if keep_scroll and prev > 0:
		await get_tree().process_frame
		_scroll.scroll_vertical = prev


func _make_card(it: Dictionary) -> Control:
	var q: Dictionary = it["q"]
	var id := String(it["id"])
	var state: int = it["state"]
	var locked := state == State.LOCKED

	var card := GuildUI.GoldPanel.new(GuildUI.BG_CARD,
			GuildUI.GOLD if state == State.READY else GuildUI.GOLD_DARK, 2, false)
	card.mouse_filter = Control.MOUSE_FILTER_PASS  # чтобы драг по карточке крутил список

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)

	# --- левая часть: название, тип, цель, награда, прогресс
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 5)
	if locked:
		info.modulate = Color(0.5, 0.5, 0.55)  # затемнение
	row.add_child(info)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	info.add_child(head)
	head.add_child(GuildUI.make_label(String(q["title"]), 22, GuildUI.GOLD_LIGHT, true))
	var tname := String(TYPE_NAMES.get(int(q["type"]), ""))
	if tname != "":
		var chip := GuildUI.make_chip(tname, TYPE_COLORS.get(tname, GuildUI.TEXT_MUTED))
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(chip)
	if _completed_ids.has(id):
		var done_chip := GuildUI.make_chip("Выполнялось", GuildUI.TEXT_MUTED)
		done_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(done_chip)

	var goal := String(q.get("description", ""))
	if goal != "":
		info.add_child(GuildUI.make_label("Цель: " + goal, 18, GuildUI.TEXT, true))
	info.add_child(GuildUI.make_label("Награда: " + _reward_of(q), 18, GuildUI.GOLD, true))

	if state == State.READY or state == State.ACTIVE:
		var p := _progress_of(id, q)
		info.add_child(GuildUI.make_progress(p.x, p.y))

	# --- правая часть: ранг + действие
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(150, 0)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)

	var rank_row := HBoxContainer.new()
	rank_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rank_row.add_theme_constant_override("separation", 6)
	if locked:
		rank_row.add_child(GuildUI.LockIcon.new(26.0))  # замок не затемняем
	rank_row.add_child(GuildUI.make_label("Ранг " + String(RANKS[clampi(int(q["required_rank"]), 0, RANKS.size() - 1)]), 18,
			GuildUI.TEXT_MUTED if locked else GuildUI.TEXT))
	side.add_child(rank_row)

	match state:
		State.READY:
			var turn_in := GuildUI.make_button("Сдать", true)
			turn_in.pressed.connect(func() -> void: quest_turn_in_requested.emit(id))
			side.add_child(turn_in)
		State.AVAILABLE:
			if _completed_ids.has(id):
				side.add_child(_status_label("Выполнено"))
			else:
				var take := GuildUI.make_button("Взять")
				take.pressed.connect(func() -> void: quest_take_requested.emit(id))
				side.add_child(take)
		State.ACTIVE:
			side.add_child(_status_label("В процессе"))
		State.LOCKED:
			side.add_child(_status_label("Недоступно"))

	return card


func _status_label(text: String) -> Label:
	var l := GuildUI.make_label(text, 17, GuildUI.TEXT_MUTED)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
