class_name NewNpcsSystem
extends Node

## Контроллер 7 новых NPC сценария Gemini (части 1–3): Мира, Торин, Элара,
## Каин — в Стоунфорде (интерьер + уличный пост), Гаррик, Лира, Вейра —
## на востоке (только после сдачи story_10).
## По образцу ForestMaidensSystem: спавн StaticBody2D + спрайт с карты,
## интеракция по радиусу, сначала сюжет (main.talk_to_npc), потом панель
## жителя через main._open_resident_window (тот же путь, что у жителей).
## Социалка (доверие 0..5, подарки, idle-реплики) — NpcSocialData;
## кнопки едут через хвост main._resident_actions (патч-документ Фазы Б).
## Портреты в диалогах — через hud.show_story_dialogue (NpcSocialData).

const INTERACT_RADIUS_PX: float = 72.0

## Подписи на табличках над новыми NPC.
const LABELS: Dictionary = {
	"mira": ["Хозяйка таверны", "Мира"],
	"torin": ["Кузнец", "Торин"],
	"elara": ["Травница", "Элара"],
	"kain": ["Авантюрист", "Каин"],
	"garrick": ["Разведчик", "Гаррик"],
	"lyra": ["Учёная", "Лира"],
	"veyra": ["Архивариус", "Вейра"],
}

const ACCENTS: Dictionary = {
	"mira": Color(1.0, 0.62, 0.25),
	"torin": Color(0.65, 0.72, 0.85),
	"elara": Color(0.45, 0.9, 0.45),
	"kain": Color(1.0, 0.85, 0.3),
	"garrick": Color(0.9, 0.45, 0.35),
	"lyra": Color(0.4, 0.85, 0.95),
	"veyra": Color(0.75, 0.55, 1.0),
}

var _spawned_nodes: Array[Node2D] = []


## Спрайт NPC на карте (assets/sprites_new/npcs/<id>_map.png).
static func get_map_sprite(npc_id: String) -> Texture2D:
	var path := "res://assets/sprites_new/npcs/%s_map.png" % npc_id
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


## Спавнит новых NPC, закреплённых за текущей зоной (вызывать в main.gd
## внутри load_zone, рядом с forest_maidens.spawn_for_zone).
func spawn_for_zone(game: Node, zone_id: String) -> void:
	clear_spawned()
	var world_node: Node = game.get("world") as Node
	if world_node == null:
		return

	for npc_id_var: Variant in ExpandedQuestsData.NEW_NPC_SPAWNS.keys():
		var npc_id: String = String(npc_id_var)
		var cfg: Dictionary = ExpandedQuestsData.NEW_NPC_SPAWNS[npc_id]
		var cell := Vector2i(-1, -1)
		if String(cfg.get("zone", "")) == zone_id:
			cell = cfg["cell"]
		elif String(cfg.get("outdoor_zone", "")) == zone_id:
			cell = cfg["outdoor_cell"]
		elif String(cfg.get("indoor_zone", "")) == zone_id:
			cell = cfg["indoor_cell"]
		else:
			continue
		# Восток открывается только после сдачи story_10 (финал Акта I).
		var unlock_after := String(cfg.get("unlock_after", ""))
		if unlock_after != "" and not StoryQuests.is_completed(unlock_after):
			continue

		var body := StaticBody2D.new()
		body.name = "NewNpc_" + npc_id
		body.add_to_group("new_npcs")
		body.set_meta("new_npc_id", npc_id)
		body.position = game.cell_center(cell) if game.has_method("cell_center") else Vector2(cell.x * 32 + 16, cell.y * 32 + 16)
		body.z_index = 10

		var col := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 12.0
		col.shape = shape
		body.add_child(col)

		var spr := Sprite2D.new()
		spr.texture = get_map_sprite(npc_id)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if spr.texture != null:
			var h: float = maxf(1.0, float(spr.texture.get_height()))
			var target_h: float = 52.0
			var sc: float = target_h / h
			spr.scale = Vector2(sc, sc)
			spr.position = Vector2(0.0, -target_h * 0.42)
		body.add_child(spr)

		var label: Array = LABELS.get(npc_id, ["Житель", npc_id])
		body.add_child(_make_nameplate(String(label[0]), String(label[1]), Color(ACCENTS.get(npc_id, Color(0.9, 0.9, 0.9)))))

		world_node.add_child(body)
		_spawned_nodes.append(body)

		# Лёгкое «дыхание» — как у лесных дев.
		var tw := body.create_tween().set_loops()
		var base_sc: Vector2 = spr.scale
		tw.tween_property(spr, "scale", Vector2(base_sc.x * 1.03, base_sc.y * 0.97), 1.35).set_trans(Tween.TRANS_SINE)
		tw.tween_property(spr, "scale", Vector2(base_sc.x * 0.98, base_sc.y * 1.02), 1.35).set_trans(Tween.TRANS_SINE)


func clear_spawned() -> void:
	for n: Node2D in _spawned_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_spawned_nodes.clear()


## Заспавнен ли NPC в текущей зоне.
func is_spawned(npc_id: String) -> bool:
	for n: Node2D in _spawned_nodes:
		if is_instance_valid(n) and String(n.get_meta("new_npc_id", "")) == npc_id:
			return true
	return false


## Проверяет, стоит ли герой рядом с новым NPC. Возвращает true, если открыл общение.
func try_interact_near(game: Node, player_pos: Vector2) -> bool:
	var best_id: String = ""
	var best_dist: float = INTERACT_RADIUS_PX
	for n: Node2D in _spawned_nodes:
		if not is_instance_valid(n):
			continue
		var d: float = player_pos.distance_to(n.global_position)
		if d <= best_dist:
			best_dist = d
			best_id = String(n.get_meta("new_npc_id", ""))
	if best_id == "":
		return false
	interact(game, best_id)
	return true


## Точка входа общения: сначала сюжет (выдача/сдача/шаг «поговорить»),
## иначе — панель жителя (социалка + услуги через main._resident_actions).
func interact(game: Node, npc_id: String) -> void:
	if not NpcSocialData.is_new_npc(npc_id):
		return
	if game.has_method("talk_to_npc") and bool(game.talk_to_npc(npc_id)):
		return
	if game.has_method("_open_resident_window"):
		game._open_resident_window(npc_id)
	elif game.has_method("open_resident_panel"):
		game.open_resident_panel(npc_id)


func _make_nameplate(role_text: String, person_name: String, accent: Color) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.z_index = 25
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.10, 0.80)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.65)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	plate.add_theme_stylebox_override("panel", sb)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	plate.add_child(row)

	for pair: Array in [[role_text, accent], [person_name, Color(0.97, 0.96, 0.92)]]:
		var lbl := Label.new()
		lbl.text = String(pair[0])
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(pair[1]))
		lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.06, 0.95))
		lbl.add_theme_constant_override("outline_size", 3)
		row.add_child(lbl)

	plate.resized.connect(func() -> void:
		plate.position = Vector2(-plate.size.x * 0.5, -78.0))
	plate.position = Vector2(-56.0, -78.0)
	return plate
