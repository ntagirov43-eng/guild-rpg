extends CharacterBody2D
## Игрок: свободное 8-направленное движение (вид top-down 3/4), добыча,
## взаимодействия, атака. Визуал — слои Universal LPC Spritesheet Generator:
## тело + сменные слои экипировки (торс, шлем, щит, оружие спереди/сзади),
## которые переключаются по Inventory.get_equipped — броня и оружие ВИДНЫ.
## Раскладка листов LPC (классическая, 64×64 кадр, 13 колонок × 21 ряд):
## ряды внутри блока: 0 — вверх, 1 — влево, 2 — вниз, 3 — вправо;
## блоки: thrust 4–7, walk 8–11, slash 12–15, shoot 16–19.
## Статы (уровень, урон, защита, HP) принадлежат состоянию в main.gd.

const LPC := "res://assets/characters/lpc/"
const TEX_BODY := preload("res://assets/characters/lpc/hero_body.png")
# Новый арт героя (комплект Gemini, лист 8): тело — цельный лист 4×4 без
# слоёв экипировки LPC; слои брони/оружия и моргание под него не ложатся,
# поэтому при USE_NEW_BODY они скрыты (см. refresh_equipment/_update_blink).
const TEX_BODY_NEW := preload("res://assets/sprites_new/chars/antonio.png")
const USE_NEW_BODY := true
const TEX_TORSO_NONE := preload("res://assets/characters/lpc/hero_torso_none.png")
const TEX_TORSO_LEATHER := preload("res://assets/characters/lpc/hero_torso_leather.png")
const TEX_TORSO_CHAIN := preload("res://assets/characters/lpc/hero_torso_chain.png")
const TEX_TORSO_PLATE := preload("res://assets/characters/lpc/hero_torso_plate.png")
const TEX_HELM_LEATHER := preload("res://assets/characters/lpc/hero_helm_leather.png")
const TEX_HELM_IRON := preload("res://assets/characters/lpc/hero_helm_iron.png")
const TEX_HELM_STEEL := preload("res://assets/characters/lpc/hero_helm_steel.png")
const TEX_SHIELD_WOOD := preload("res://assets/characters/lpc/hero_shield_wood.png")
const TEX_SHIELD_IRON := preload("res://assets/characters/lpc/hero_shield_iron.png")
const TEX_SHIELD_TOWER := preload("res://assets/characters/lpc/hero_shield_tower.png")
const TEX_WPN_SWORD_WOOD_FG := preload("res://assets/characters/lpc/wpn_sword_wood_fg.png")
const TEX_WPN_SWORD_WOOD_BG := preload("res://assets/characters/lpc/wpn_sword_wood_bg.png")
const TEX_WPN_SWORD_WOOD_SLASH_FG := preload("res://assets/characters/lpc/wpn_sword_wood_slash_fg.png")
const TEX_WPN_SWORD_WOOD_SLASH_BG := preload("res://assets/characters/lpc/wpn_sword_wood_slash_bg.png")
const TEX_WPN_SWORD_IRON_FG := preload("res://assets/characters/lpc/wpn_sword_iron_fg.png")
const TEX_WPN_SWORD_IRON_BG := preload("res://assets/characters/lpc/wpn_sword_iron_bg.png")
const TEX_WPN_SWORD_IRON_SLASH_FG := preload("res://assets/characters/lpc/wpn_sword_iron_slash_fg.png")
const TEX_WPN_SWORD_IRON_SLASH_BG := preload("res://assets/characters/lpc/wpn_sword_iron_slash_bg.png")
const TEX_WPN_AXE := preload("res://assets/characters/lpc/wpn_axe.png")
const TEX_WPN_AXE_BG := preload("res://assets/characters/lpc/wpn_axe_bg.png")
const TEX_WPN_AXE_SLASH_FG := preload("res://assets/characters/lpc/wpn_axe_slash_fg.png")
const TEX_WPN_AXE_SLASH_BG := preload("res://assets/characters/lpc/wpn_axe_slash_bg.png")
const TEX_WPN_BOW_FG := preload("res://assets/characters/lpc/wpn_bow_fg.png")
const TEX_WPN_BOW_BG := preload("res://assets/characters/lpc/wpn_bow_bg.png")

const DIRS: Array[String] = ["up", "left", "down", "right"]
const BLOCK_ROW := {"walk": 8, "slash": 12, "shoot": 16}
const SPRITE_OFFSET := Vector2(0, -30)

var max_hp := 100
var hp := 100
var speed := 170.0
var is_dead := false
const SPRINT_MULT := 1.6 # спринт: Shift / тач-кнопка «Спринт», без выносливости
var sprint_held := false # тач-кнопка «Спринт» (ставит HUD через set())
var _sprinting := false
# Моргание: overlay цвета кожи поверх глаз (кадр idle-вниз LPC: глаза —
# белые пиксели на строках 30–31, x 26–37; полоска 13×3 цвета f9d5ba
# их закрывает с запасом 1 px). Новых спрайтов не рисуем.
const BLINK_SKIN := Color(0.976, 0.835, 0.729) # f9d5ba — кожа лица LPC-героя
const BLINK_AFTER := 3.0 # первое моргание после 3 с без движения
const BLINK_LEN := 0.15 # длительность моргания
var _blink_overlay: Sprite2D
var _idle_time := 0.0
var _next_blink_at := BLINK_AFTER
var _blink_left := 0.0

var _visual: Node2D
var _layers: Dictionary = {} # имя слоя -> AnimatedSprite2D
var _dir := "down"
var _cur_flip := false
# Порог направления (доля длины вектора): слабее — facing не меняется.
const FACING_DEADZONE := 0.25
# Гистерезис оси: на другую ось — только с явным перевесом, чтобы facing
# не мигал на диагоналях и при дрожании джойстика.
const FACING_HYSTERESIS := 0.12
var _attack_kind := "slash" # slash | shoot — по текущему оружию
var _cur_anim := ""
var _attack_cooldown := 0.0
var _action_cooldown := 0.0
var _attack_anim_left := 0.0
var _flash_left := 0.0
var _action_tween: Tween
var _game: Node
# Этап 1, боевая система: выносливость, статусы, i-frames, отбрасывание.
# HP героя живёт в Progress (зеркало — hp/max_hp здесь); _combat держит
# только боевое состояние, его HP синхронизируется перед/после тиков.
var _combat: CombatDamage
# Выносливость v2 (StaminaSystem, RefCounted) — ЗАМЕНЯЕТ stamina Этапа 1
# (CombatDamage): спринт 11/с, реген 36/22, рывок, усиленная атака ×1.15.
var _stamina: StaminaSystem
# Рывок v2: состояние переката — зеркало тика StaminaSystem
# (вектор и флаг даёт tick() каждый кадр; скорость 380, 0.22 с).
var _dodging := false
var _dodge_vel := Vector2.ZERO
var _last_stamina_int := -1
## Шанс наложить статус типа урона при ударе в ближнем бою (Этап 1).
const MELEE_STATUS_CHANCE := 0.10


func _ready() -> void:
	add_to_group("player")
	_game = get_tree().get_first_node_in_group("game")
	_init_combat()
	# Выносливость v2: система создаётся здесь (RefCounted, без узла).
	_stamina = StaminaSystem.new()
	# +25 выносливости за убийство — через пульт (см. _on_monster_killed).
	Events.monster_killed.connect(_on_monster_killed)
	add_child(GuildData.make_shadow(Vector2(0.5, 0.27), 2.0)) # мягкая овальная тень под ногами
	_visual = Node2D.new()
	_visual.name = "Visual"
	add_child(_visual)
	# Порядок слоёв — по zPos генератора LPC: оружие сзади < тело < торс < щит < шлем < оружие спереди.
	for layer_name in ["WeaponBg", "Body", "Torso", "Shield", "Helmet", "WeaponFg"]:
		var spr := AnimatedSprite2D.new()
		spr.name = layer_name + "Layer"
		spr.centered = true
		spr.offset = SPRITE_OFFSET
		_visual.add_child(spr)
		_layers[layer_name] = spr
	_layers["Body"].sprite_frames = GuildData.char_frames(TEX_BODY_NEW) \
		if USE_NEW_BODY else _sheet_frames(TEX_BODY)
	refresh_equipment()
	# Overlay моргания — поверх всех слоёв (добавлен после них).
	var blink_img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	blink_img.fill(Color.WHITE)
	_blink_overlay = Sprite2D.new()
	_blink_overlay.name = "BlinkOverlay"
	_blink_overlay.texture = ImageTexture.create_from_image(blink_img)
	_blink_overlay.modulate = BLINK_SKIN
	_blink_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Полоска 13×3 цвета кожи поверх глаз (кадр idle-вниз LPC: глаза —
	# белые пиксели на строках 30–31, x 26–37). Новых спрайтов не рисуем.
	# ВАЖНО (проверено попиксельным diff'ом в tools/blink_check.tscn):
	# Sprite2D в 4.7.2 рисует 1×1-текстуру ОТ позиции вправо-вниз —
	# centered=true на это не влияет (get_rect() тоже возвращает (0,0)).
	# Поэтому позиция — ЛЕВЫЙ ВЕРХНИЙ угол полоски: local (-6.5,-32.5)
	# даёт кадр x 25..38, y 29..32 — глаза закрыты с запасом 1 px.
	_blink_overlay.centered = false
	_blink_overlay.position = Vector2(-6.5, -32.5)
	_blink_overlay.scale = Vector2(13, 3)
	_blink_overlay.visible = false
	_visual.add_child(_blink_overlay)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 10.0
	shape.shape = circle
	shape.position = Vector2(0, -4)
	add_child(shape)
	var cam := Camera2D.new()
	cam.name = "Camera"
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	add_child(cam)
	cam.make_current()
	_play_anim("idle")


## Кадры из листа LPC 64×64: idle (кадр 0 ходьбы), walk (кадры 1–8),
## slash (6 кадров), shoot (13 кадров) — на каждое из 4 направлений.
func _sheet_frames(tex: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for d in 4:
		var dir_name: String = DIRS[d]
		_add_anim(frames, "idle_" + dir_name, tex, (BLOCK_ROW["walk"] + d) * 64, [0], 1.0, true)
		_add_anim(frames, "walk_" + dir_name, tex, (BLOCK_ROW["walk"] + d) * 64, [1, 2, 3, 4, 5, 6, 7, 8], 10.0, true)
		_add_anim(frames, "slash_" + dir_name, tex, (BLOCK_ROW["slash"] + d) * 64, [0, 1, 2, 3, 4, 5], 12.0, false)
		_add_anim(frames, "shoot_" + dir_name, tex, (BLOCK_ROW["shoot"] + d) * 64, [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12], 12.0, false)
	return frames


func _add_anim(frames: SpriteFrames, anim: String, tex: Texture2D, row_y: int, cols: Array, spd: float, loop: bool) -> void:
	frames.add_animation(anim)
	frames.set_animation_loop(anim, loop)
	frames.set_animation_speed(anim, spd)
	for c in cols:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(int(c) * 64, row_y, 64, 64)
		at.filter_clip = true
		frames.add_frame(anim, at)


## Слой оружия: idle/walk — из универсального листа 64×64; slash — из
## оверлея 128×128 (кадр оружия больше тела; при centered=true центр
## персонажа у кадра 128 — (64,64), выравнивание сохраняется).
## slash_rows — соответствие направлений [up,left,down,right] рядам оверлея.
func _weapon_frames(tex_fg: Texture2D, tex_bg: Texture2D, slash_fg: Texture2D, slash_bg: Texture2D, slash_rows: Array) -> Dictionary:
	var out := {}
	for side in ["fg", "bg"]:
		var base_tex: Texture2D = tex_fg if side == "fg" else tex_bg
		var slash_tex: Texture2D = slash_fg if side == "fg" else slash_bg
		var frames := SpriteFrames.new()
		frames.remove_animation("default")
		for d in 4:
			var dir_name: String = DIRS[d]
			_add_anim(frames, "idle_" + dir_name, base_tex, (BLOCK_ROW["walk"] + d) * 64, [0], 1.0, true)
			_add_anim(frames, "walk_" + dir_name, base_tex, (BLOCK_ROW["walk"] + d) * 64, [1, 2, 3, 4, 5, 6, 7, 8], 10.0, true)
			if slash_tex:
				var anim := "slash_" + dir_name
				frames.add_animation(anim)
				frames.set_animation_loop(anim, false)
				frames.set_animation_speed(anim, 12.0)
				for c in 6:
					var at := AtlasTexture.new()
					at.atlas = slash_tex
					at.region = Rect2(c * 128, int(slash_rows[d]) * 128, 128, 128)
					at.filter_clip = true
					frames.add_frame(anim, at)
		out[side] = frames
	return out


## Пересобрать видимую экипировку по Inventory.get_equipped (слои LPC).
func refresh_equipment() -> void:
	if _layers.is_empty():
		return
	if USE_NEW_BODY:
		# На цельном листе Антонио видимой экипировки нет: слои LPC скрыты.
		for ln in ["Torso", "Shield", "Helmet", "WeaponFg", "WeaponBg"]:
			_layers[ln].visible = false
		_cur_anim = ""
		return
	# Торс: нет брони — обычная рубаха; броня — её слой LPC.
	# Тиры B/A/S (финальный проход): отдельных LPC-листов под мифрил/обсидиан в
	# скачанных паках нет — берём ближайший по виду слой + тонировку слоя:
	# мифрил = кольчуга/сталь со светло-синим отливом, обсидиан = латы/башенный
	# щит с тёмно-фиолетовой тонировкой (отмечено в CREDITS.md).
	var torso_tex: Texture2D = TEX_TORSO_NONE
	var torso_tint := Color.WHITE
	match Inventory.get_equipped(InventorySystem.SLOT_CHEST):
		"leather_vest":
			torso_tex = TEX_TORSO_LEATHER
		"chainmail":
			torso_tex = TEX_TORSO_CHAIN
		"steel_plate":
			torso_tex = TEX_TORSO_PLATE
		"mithril_chainmail":
			torso_tex = TEX_TORSO_CHAIN
			torso_tint = Color(1.15, 1.22, 1.4)
		"obsidian_plate":
			torso_tex = TEX_TORSO_PLATE
			torso_tint = Color(0.52, 0.46, 0.66)
	_layers["Torso"].sprite_frames = _sheet_frames(torso_tex)
	_layers["Torso"].modulate = torso_tint
	# Шлем.
	var helm_tex: Texture2D = null
	var helm_tint := Color.WHITE
	match Inventory.get_equipped(InventorySystem.SLOT_HELMET):
		"leather_cap":
			helm_tex = TEX_HELM_LEATHER
		"iron_helmet":
			helm_tex = TEX_HELM_IRON
		"steel_helmet":
			helm_tex = TEX_HELM_STEEL
		"mithril_helmet":
			helm_tex = TEX_HELM_STEEL
			helm_tint = Color(1.15, 1.22, 1.4)
	_set_layer("Helmet", helm_tex, helm_tint)
	# Щит.
	var shield_tex: Texture2D = null
	var shield_tint := Color.WHITE
	match Inventory.get_equipped(InventorySystem.SLOT_SHIELD):
		"wooden_shield":
			shield_tex = TEX_SHIELD_WOOD
		"iron_shield":
			shield_tex = TEX_SHIELD_IRON
		"tower_shield":
			shield_tex = TEX_SHIELD_TOWER
		"obsidian_shield":
			shield_tex = TEX_SHIELD_TOWER
			shield_tint = Color(0.52, 0.46, 0.66)
	_set_layer("Shield", shield_tex, shield_tint)
	# Оружие: пара слоёв (сзади/спереди) + тип атаки.
	_attack_kind = "slash"
	var wpn: Dictionary = {}
	var wpn_tint := Color.WHITE
	match Inventory.get_equipped(InventorySystem.SLOT_WEAPON):
		"wooden_sword":
			wpn = _weapon_frames(TEX_WPN_SWORD_WOOD_FG, TEX_WPN_SWORD_WOOD_BG,
				TEX_WPN_SWORD_WOOD_SLASH_FG, TEX_WPN_SWORD_WOOD_SLASH_BG, [0, 1, 2, 3])
		"iron_sword":
			wpn = _weapon_frames(TEX_WPN_SWORD_IRON_FG, TEX_WPN_SWORD_IRON_BG,
				TEX_WPN_SWORD_IRON_SLASH_FG, TEX_WPN_SWORD_IRON_SLASH_BG, [0, 1, 2, 3])
		"mithril_sword":
			# Ближайший LPC-слой — железный меч, светло-синяя тонировка под мифрил.
			wpn = _weapon_frames(TEX_WPN_SWORD_IRON_FG, TEX_WPN_SWORD_IRON_BG,
				TEX_WPN_SWORD_IRON_SLASH_FG, TEX_WPN_SWORD_IRON_SLASH_BG, [0, 1, 2, 3])
			wpn_tint = Color(1.15, 1.22, 1.4)
		"obsidian_blade":
			# Ближайший LPC-слой — железный меч, тёмно-фиолетовая тонировка.
			wpn = _weapon_frames(TEX_WPN_SWORD_IRON_FG, TEX_WPN_SWORD_IRON_BG,
				TEX_WPN_SWORD_IRON_SLASH_FG, TEX_WPN_SWORD_IRON_SLASH_BG, [0, 1, 2, 3])
			wpn_tint = Color(0.48, 0.42, 0.62)
		"steel_axe":
			# У листа взмаха топора свой порядок рядов (проверено наложением):
			# вверх 0, влево 2, вниз 3, вправо 5.
			wpn = _weapon_frames(TEX_WPN_AXE, TEX_WPN_AXE_BG,
				TEX_WPN_AXE_SLASH_FG, TEX_WPN_AXE_SLASH_BG, [0, 2, 3, 5])
		"hunter_bow":
			_attack_kind = "shoot"
			wpn = {"fg": _sheet_frames(TEX_WPN_BOW_FG), "bg": _sheet_frames(TEX_WPN_BOW_BG)}
	if wpn.is_empty():
		_layers["WeaponFg"].visible = false
		_layers["WeaponBg"].visible = false
	else:
		_layers["WeaponFg"].sprite_frames = wpn["fg"]
		_layers["WeaponBg"].sprite_frames = wpn["bg"]
		_layers["WeaponFg"].modulate = wpn_tint
		_layers["WeaponBg"].modulate = wpn_tint
		_layers["WeaponFg"].visible = true
		_layers["WeaponBg"].visible = true
	_cur_anim = "" # заставить _play_anim переключить все слои синхронно


func _set_layer(layer_name: String, tex: Texture2D, tint := Color.WHITE) -> void:
	var spr: AnimatedSprite2D = _layers[layer_name]
	if tex == null:
		spr.visible = false
	else:
		spr.sprite_frames = _sheet_frames(tex)
		spr.modulate = tint
		spr.visible = true


func _physics_process(delta: float) -> void:
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_action_cooldown = maxf(0.0, _action_cooldown - delta)
	_attack_anim_left = maxf(0.0, _attack_anim_left - delta)
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0 and _visual:
			_visual.modulate = Color.WHITE
	# Этап 1: боевое состояние тикает всегда (i-frames, DoT-тики, стан).
	_init_combat()
	if _game == null:
		_game = get_tree().get_first_node_in_group("game")
	if _game and _game.has_method("get_player_stamina_max"):
		# Уровень — поле main (player_level), не игрока: читаем через _game.
		_stamina.sync_level(int(_game.get("player_level")))
	_combat.tick_invuln(delta)
	_tick_statuses(delta)
	if is_dead:
		_sprinting = false
		velocity = Vector2.ZERO
		return
	var iv := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var joy := get_tree().get_first_node_in_group("joystick")
	if joy and "output" in joy:
		iv += joy.output
	if iv.length() > 1.0:
		iv = iv.normalized()
	# Спринт — только на ходу: Shift / действие "sprint" / тач-кнопка HUD.
	# Выносливость v2: спринт 11/с; блок спринта при < 8 снимается при >= 8.
	_sprinting = (Input.is_action_pressed("sprint") or Input.is_key_pressed(KEY_SHIFT)
		or sprint_held) and iv.length() > 0.12
	if _sprinting and not _stamina.can_sprint():
		_sprinting = false
	# Тик v2: спринт/реген/рывок; словарь несёт вектор рывка и флаг HUD.
	var st_tick: Dictionary = _stamina.tick(delta, iv.length() > 0.12, _sprinting)
	_dodging = bool(st_tick.get("dodging", false))
	_dodge_vel = st_tick.get("dodge_vel", Vector2.ZERO) as Vector2
	_emit_stamina_if_changed()
	_update_blink(delta, iv)
	if _game and bool(_game.get("ui_open")):
		_sprinting = false
		velocity = Vector2.ZERO
		_play_anim("idle")
		return
	# Стан блокирует движение и атаки (DoT-тики выше уже отработали).
	# Отбрасывание — через velocity + move_and_slide, а не прямым сдвигом
	# global_position: иначе стан/удар проталкивает сквозь стены (аудит 3.2).
	if _combat.is_stunned():
		_sprinting = false
		velocity = _combat.update_knockback(delta) / delta if delta > 0.0 else Vector2.ZERO
		move_and_slide()
		if _game and _game.has_method("clamp_actor"):
			_game.clamp_actor(self)
		_play_anim("idle")
		return
	var move_mult := 1.0
	if _game and _game.has_method("get_move_speed_mult"):
		move_mult = maxf(float(_game.get_move_speed_mult()), 0.1)
	if _dodging:
		# Рывок v2: скорость — из тика StaminaSystem (380 px/s, 0.22 с).
		velocity = _dodge_vel
	else:
		velocity = iv * speed * move_mult * (SPRINT_MULT if _sprinting else 1.0)
	# Этап 1: плавное отбрасывание после удара (затухание в CombatDamage) —
	# как скорость в velocity ДО move_and_slide, чтобы стены его держали (аудит 3.2).
	if delta > 0.0:
		velocity += _combat.update_knockback(delta) / delta
	move_and_slide()
	if _game and _game.has_method("clamp_actor"):
		_game.clamp_actor(self)
	if iv.length() > 0.12:
		_update_facing(iv)
	if Input.is_action_just_pressed("gather"):
		try_action()
	if Input.is_action_just_pressed("attack"):
		try_attack()
	if Input.is_action_just_pressed("dodge"):
		try_dodge()
	_play_anim("walk" if iv.length() > 0.12 or _dodging else "idle")


func is_sprinting() -> bool:
	return _sprinting


## Моргание: стоит без движения BLINK_AFTER секунд — глаза закрываются
## на BLINK_LEN. Видно только лицом вниз без шлема: с других сторон
## и под шлемом глаз просто не видно.
func _update_blink(delta: float, iv: Vector2) -> void:
	var blocked := is_dead or (_game and bool(_game.get("ui_open")))
	if blocked or iv.length() > 0.12 or _attack_anim_left > 0.0:
		_idle_time = 0.0
		_next_blink_at = BLINK_AFTER
		_blink_left = 0.0
	else:
		_idle_time += delta
		if _blink_left > 0.0:
			_blink_left -= delta
		elif _idle_time >= _next_blink_at:
			_blink_left = BLINK_LEN
			_next_blink_at = _idle_time + randf_range(2.5, 5.0)
	if _blink_overlay == null:
		return
	var helmet_on := Inventory.get_equipped(InventorySystem.SLOT_HELMET) != ""
	_blink_overlay.visible = not USE_NEW_BODY and _blink_left > 0.0 and _dir == "down" and not helmet_on


func _update_facing(v: Vector2) -> void:
	# Deadzone: слабый вектор (дрожание стика/джойстика) facing не трогает.
	if v.length() < FACING_DEADZONE:
		return
	var ax := absf(v.x)
	var ay := absf(v.y)
	var horizontal := _dir == "left" or _dir == "right"
	if horizontal:
		# На вертикаль — только с перевесом больше гистерезиса.
		if ay > ax + FACING_HYSTERESIS:
			horizontal = false
	elif ax > ay + FACING_HYSTERESIS:
		horizontal = true
	if horizontal:
		_dir = "right" if v.x > 0.0 else "left"
	else:
		_dir = "down" if v.y > 0.0 else "up"


func get_facing_vec() -> Vector2:
	match _dir:
		"up": return Vector2.UP
		"left": return Vector2.LEFT
		"right": return Vector2.RIGHT
		_: return Vector2.DOWN


func _play_anim(state: String) -> void:
	if _attack_anim_left > 0.0:
		state = _attack_kind
	# Лист Антонио: строки left и right обе нарисованы профилем ВПРАВО —
	# вправо идём левым рядом с зеркалом, иначе герой идёт спиной вперёд.
	# (Только для цельного листа; у LPC-листов свои ряды на каждое направление.)
	var flip := USE_NEW_BODY and _dir == "right"
	var anim_dir := "left" if flip else _dir
	var anim := "%s_%s" % [state, anim_dir]
	# Спринт: ускоренная анимация шага (тот же механизм walk, speed_scale 1.6).
	# Ставится до early-return, чтобы переключение спринта на ходу сразу
	# меняло темп, даже когда анимация уже играет.
	var step_scale := SPRINT_MULT if (_sprinting and state == "walk") else 1.0
	for layer_name in _layers.keys():
		var spr0: AnimatedSprite2D = _layers[layer_name]
		spr0.speed_scale = step_scale
		spr0.flip_h = flip
	if anim == _cur_anim and flip == _cur_flip:
		return
	_cur_anim = anim
	_cur_flip = flip
	for layer_name in _layers.keys():
		var spr: AnimatedSprite2D = _layers[layer_name]
		if spr.visible and spr.sprite_frames and spr.sprite_frames.has_animation(anim):
			spr.play(anim)


func try_action() -> bool:
	if is_dead or _action_cooldown > 0.0:
		return false
	if _game and _game.has_method("try_interact") and _game.try_interact():
		_action_cooldown = 0.32
		_attack_anim_left = 0.25
		_cur_anim = "" # перезапуск анимации взмаха
		return true
	var best: Node2D = null
	var best_dist := 72.0
	for n in get_tree().get_nodes_in_group("resource_nodes"):
		if n.get("is_depleted"):
			continue
		var d := global_position.distance_to(n.global_position)
		if d < best_dist:
			best_dist = d
			best = n
	if best == null:
		# Живые деревья рубятся топором в руке (TreeChopping через main).
		if _game and _game.has_method("try_chop_nearest_tree") and _game.try_chop_nearest_tree():
			_action_cooldown = 0.32
			_attack_anim_left = 0.3
			_cur_anim = ""
			_play_swing_vfx(get_facing_vec(), false)
			return true
		return false
	_action_cooldown = 0.32
	_attack_anim_left = 0.3
	_cur_anim = ""
	_play_swing_vfx((best.global_position - global_position).normalized(), false)
	# Действие НЕ разворачивает героя к цели: нажатие сбора на ходу
	# больше не крутит его спиной вперёд (facing — только от движения).
	best.hit()
	return true


func try_attack() -> bool:
	if is_dead or _attack_cooldown > 0.0:
		return false
	# Выносливость v2: атаки НЕ блокируются. При >= 10 удар усиленный x1.15
	# и стоит 10 ед.; при < 10 — обычный удар, выносливость не тратится.
	_init_combat()
	# Кулдаун делится на множитель скорости атаки (улучшения/эффекты main.gd).
	var atk_mult := 1.0
	if _game and _game.has_method("get_attack_speed_mult"):
		atk_mult = maxf(float(_game.get_attack_speed_mult()), 0.1)
	_attack_cooldown = 0.45 / atk_mult
	_attack_anim_left = 0.35
	_cur_anim = "" # перезапуск анимации атаки даже в том же направлении
	if _game and _game.has_method("play_attack_sound"):
		_game.play_attack_sound()
	var best: Node = null
	var best_dist := 84.0
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.get("is_dead"):
			continue
		var d := global_position.distance_to(m.global_position)
		if d < best_dist:
			# Аудит: удар не проходит сквозь стены — монстр за стеной пропускается,
			# бьём ближайшего ВИДИМОГО (иначе герой бил сквозь дома и скалы).
			if _game and _game.has_method("has_wall_between") and _game.has_wall_between(global_position, m.global_position):
				continue
			best_dist = d
			best = m
	var dmg := 25
	if _game and _game.has_method("roll_player_hit_damage"):
		# Урон удара — BalanceSystem: база уровня + бонус оружия, разброс и крит;
		# цель передаётся ради бонусов древа по типу монстра.
		dmg = _game.roll_player_hit_damage(best)
	elif _game and _game.has_method("get_player_damage"):
		dmg = _game.get_player_damage()
	# Выносливость v2: усиленный удар x1.15 — на замах, до проверки цели.
	var power_mult := _stamina.consume_attack_boost()
	if power_mult > 1.0:
		dmg = maxi(1, roundi(float(dmg) * power_mult))
	_emit_stamina_if_changed()
	if best:
		# Атака НЕ разворачивает героя к цели: facing — только от движения,
		# иначе удар по монстру позади крутит героя спиной вперёд.
		# Этап 1: тип урона — по оружию в руке; статус типа — с шансом 10%.
		_play_swing_vfx((best.global_position - global_position).normalized(), true)
		var dtype := CombatStatusData.DamageType.PHYSICAL
		if _game and _game.has_method("get_player_damage_type"):
			dtype = int(_game.get_player_damage_type())
		best.take_damage(dmg, global_position, dtype, false,
			CombatStatusData.status_for_damage(dtype), MELEE_STATUS_CHANCE)
		# Вампиризм (улучшения/эликсиры): main.gd лечит долю от нанесённого урона.
		if _game and _game.has_method("apply_lifesteal"):
			_game.apply_lifesteal(dmg)
		return true
	if _try_hit_maiden():
		return true
	_play_swing_vfx(get_facing_vec(), true)
	return false


## Удар по лесной деве (Задача 8.1): вызывается только из хвоста
## try_attack(), когда рядом нет монстра. Дева — StaticBody2D в группе
## forest_maidens с метой maiden_id; удар не проходит сквозь стены.
func _try_hit_maiden() -> bool:
	var best_m: Node2D = null
	var best_d := 84.0
	for n in get_tree().get_nodes_in_group("forest_maidens"):
		var m := n as Node2D
		if m == null:
			continue
		var d := global_position.distance_to(m.global_position)
		if d < best_d:
			if _game and _game.has_method("has_wall_between") and _game.has_wall_between(global_position, m.global_position):
				continue
			best_d = d
			best_m = m
	if best_m == null:
		return false
	var mid: String = String(best_m.get_meta("maiden_id", ""))
	if mid == "":
		return false
	_play_swing_vfx((best_m.global_position - global_position).normalized(), true)
	Events.maiden_hit_requested.emit(mid, global_position)
	return true


## Рывок (dodge roll, выносливость v2): 26 ед., 0.22 с, неуязвимость 0.24 с,
## откат 0.55 с. Направление — текущее движение, иначе facing.
## Вызывается кнопкой «Рывок» в HUD и пробелом (KEY_SPACE).
func try_dodge() -> bool:
	if is_dead:
		return false
	if _game and bool(_game.get("ui_open")):
		return false
	if _combat != null and _combat.is_stunned():
		return false
	_init_stamina()
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	# Виртуальный джойстик — как в _physics_process (аудит 4.2): без него
	# рывок с тач-экрана всегда шёл по facing, а не по стику.
	var joy := get_tree().get_first_node_in_group("joystick")
	if joy and "output" in joy:
		dir += joy.output
	if dir.length() > 1.0:
		dir = dir.normalized()
	var fallback := Vector2.DOWN
	match _dir:
		"up":
			fallback = Vector2.UP
		"left":
			fallback = Vector2.LEFT
		"right":
			fallback = Vector2.RIGHT
	# Направление, таймеры и неуязвимость — внутри StaminaSystem
	# (скорость 380, 0.22 с, 0.24 с, 0.55 с); вектор рывка даёт tick().
	if not _stamina.try_dodge(dir, fallback):
		return false
	var roll_dir := dir.normalized() if dir.length() > 0.1 else fallback
	_play_dodge_vfx(roll_dir)
	_emit_stamina_if_changed()
	return true


## +25 выносливости за убийство (пульт monster_killed; подписка в _ready).
func _on_monster_killed(_monster_id: String, _zone_id: String, _world_pos: Vector2) -> void:
	if _stamina == null:
		return
	_stamina.on_monster_killed()
	_emit_stamina_if_changed()


## Входящий урон — по формуле Этапа 1 (BalanceSystem.damage_taken:
## атака x 100 / (100 + защита), минимум 25% проходит, минимум урона 1).
## Этап 1: i-frames 0.45 с (повторный удар в окне игнорируется), отбрасывание,
## статус атакующего (бросок по status_chance), сигнал hero_damaged.
## from_pos — позиция атакующего (Vector2.ZERO — без отбрасывания).
func take_damage(amount: int, from_pos: Vector2 = Vector2.ZERO,
		damage_type: int = CombatStatusData.DamageType.PHYSICAL,
		status: int = CombatStatusData.StatusEffect.NONE,
		status_chance: float = 0.0) -> void:
	if is_dead:
		return
	# Выносливость v2: рывок даёт неуязвимость 0.24 с (is_invulnerable).
	# Проверка — единственное изменение здесь; остальное — живой Этап 1.
	if _stamina != null and _stamina.is_invulnerable():
		return
	_init_combat()
	if _combat.is_invulnerable():
		return
	var defense := 0
	if _game and _game.has_method("get_player_defense"):
		defense = _game.get_player_defense()
	var effective := BalanceSystem.damage_taken(amount, defense)
	# Барьер заклинаний (Spells через main): поглощает урон до снятия HP.
	if _game and _game.has_method("absorb_spell_barrier"):
		effective = _game.absorb_spell_barrier(effective)
	hp -= effective
	if effective > 0:
		CombatDamage.spawn_damage_number(self, Vector2(-14, -72), effective, damage_type, false)
	# Молитва прерывается ударом (v2: cancel_prayer(&"hit")).
	var prayer := get_node_or_null("Prayer") as Node
	if prayer != null and prayer.has_method("cancel_prayer"):
		prayer.cancel_prayer(&"hit")
	_flash_left = 0.15
	if _visual:
		_visual.modulate = Color(1.6, 0.5, 0.5)
	_combat.grant_invuln(CombatStatusData.HERO_INVULN_SEC)
	if from_pos != Vector2.ZERO:
		_combat.apply_knockback(global_position - from_pos, CombatStatusData.KNOCKBACK_FORCE)
	if status != CombatStatusData.StatusEffect.NONE and randf() < status_chance:
		apply_status(status)
	Events.hero_damaged.emit(effective, damage_type, false)
	if _game and _game.has_method("set_player_hp"):
		_game.set_player_hp(hp)
	if hp <= 0:
		is_dead = true
		if _game and _game.has_method("on_player_death"):
			# Поражение = классический GAME OVER (решение 2026-12-07 11:55).
			# Отложенно: экран может сменить зону и освободить этот узел.
			_game.call_deferred("on_player_death")


## Этап 1 — боевое состояние героя (CombatDamage).
func _init_combat() -> void:
	if _combat != null:
		return
	var smax := CombatStatusData.STAMINA_BASE
	if _game and _game.has_method("get_player_stamina_max"):
		smax = float(_game.get_player_stamina_max())
	_combat = CombatDamage.new(maxi(max_hp, 1), 0, smax)
	_combat.set_hp(hp)
	_last_stamina_int = int(_combat.get_stamina())


func _init_stamina() -> void:
	if _stamina == null:
		_stamina = StaminaSystem.new()


func _emit_stamina_if_changed(force := false) -> void:
	if _stamina == null:
		return
	var cur := int(_stamina.stamina)
	if force or cur != _last_stamina_int:
		_last_stamina_int = cur
		Events.stamina_changed.emit(_stamina.stamina, _stamina.max_stamina)


func get_stamina() -> float:
	_init_stamina()
	return _stamina.stamina


func get_stamina_max() -> float:
	_init_stamina()
	return _stamina.max_stamina


## Прямая установка выносливости (тесты, скриншоты).
func set_stamina(value: float) -> void:
	_init_stamina()
	_stamina.stamina = clampf(value, 0.0, _stamina.max_stamina)
	_emit_stamina_if_changed(true)


## Полное восстановление выносливости (тоник следопыта, свитки).
func restore_stamina_full() -> void:
	_init_stamina()
	_stamina.restore_full()
	_emit_stamina_if_changed(true)


func get_active_status_labels() -> Array[String]:
	_init_combat()
	var out: Array[String] = _combat.get_active_status_labels()
	# Яд PoisonSystem — отдельной строкой (своя система, свои тики 0.5 с;
	# источники не пересекаются со статусом Этапа 1: газ шахты и антидоты).
	if _game != null:
		var ps: Node = _game.get("poison_system") as Node
		if ps != null and ps.has_method("get_hero_status_text"):
			var t: String = String(ps.get_hero_status_text())
			if t != "":
				out.append(t)
	return out


func has_status(status_id: int) -> bool:
	_init_combat()
	return _combat.has_status(status_id)


func is_stunned() -> bool:
	_init_combat()
	return _combat.is_stunned()


## Наложить статус на героя (урон DoT идёт через _tick_statuses).
func apply_status(status_id: int, duration: float = -1.0, dps: float = -1.0,
		source_name: String = "") -> bool:
	_init_combat()
	if not _combat.apply_status(status_id, duration, dps, source_name):
		return false
	var dur := duration
	if dur <= 0.0:
		dur = float(CombatStatusData.STATUS_META[status_id]["default_duration"])
	Events.status_applied.emit("hero", status_id, dur)
	return true


## Сброс боевого состояния (сон в кровати): статусы, i-frames, стан,
## отбрасывание сняты, выносливость полная.
func reset_combat_state() -> void:
	_init_combat()
	_combat.reset_combat_state()
	# Выносливость v2: сон восстанавливает и её (была в CombatDamage).
	if _stamina != null:
		_stamina.restore_full()
	_emit_stamina_if_changed(true)


## Тик статусов: урон DoT — в реальное HP (через set_player_hp, т.е.
## Progress: смерть от DoT — тот же классический GAME OVER).
func _tick_statuses(delta: float) -> void:
	if _combat == null or is_dead:
		return
	_combat.set_hp(hp)
	var total := _combat.tick_statuses(delta, Callable(self, "_on_status_tick"))
	if total <= 0:
		return
	hp = _combat.get_hp()
	if _game and _game.has_method("set_player_hp"):
		_game.set_player_hp(hp)
	if hp <= 0:
		is_dead = true
		if _game and _game.has_method("on_player_death"):
			_game.call_deferred("on_player_death")


## Один тик статуса: цифра урона над героем цветом статуса.
func _on_status_tick(status_id: int, tick_damage: int, _is_stun_tick: bool) -> void:
	if tick_damage <= 0:
		return
	var dtype := CombatStatusData.DamageType.PHYSICAL
	match status_id:
		CombatStatusData.StatusEffect.BURN:
			dtype = CombatStatusData.DamageType.FIRE
		CombatStatusData.StatusEffect.POISON:
			dtype = CombatStatusData.DamageType.POISON
	CombatDamage.spawn_damage_number(self, Vector2(-14, -72), tick_damage, dtype, false)


func set_hp_from_state(p_hp: int, p_max_hp: int) -> void:
	max_hp = p_max_hp
	hp = clampi(p_hp, 0, p_max_hp)
	if _combat != null:
		_combat.set_max_hp(p_max_hp)
		_combat.set_hp(hp)
	# Выносливость v2: максимум — от уровня (100 + 5*(ур.-1)); уровень —
	# поле main (player_level), читаем через _game.
	_init_stamina()
	if _game != null:
		_stamina.sync_level(int(_game.get("player_level")))


func _play_swing_vfx(dir: Vector2, is_attack: bool) -> void:
	if _visual == null:
		return
	var d := dir.normalized() if dir.length_squared() > 0.001 else get_facing_vec()
	if _action_tween != null and _action_tween.is_valid():
		_action_tween.kill()
	_visual.position = Vector2.ZERO
	_visual.scale = Vector2.ONE
	_visual.rotation = 0.0
	_action_tween = create_tween()
	_action_tween.tween_property(_visual, "position", d * (7.0 if is_attack else 4.5), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_action_tween.parallel().tween_property(_visual, "scale", Vector2(1.08, 0.94), 0.06)
	_action_tween.tween_property(_visual, "position", Vector2.ZERO, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_action_tween.parallel().tween_property(_visual, "scale", Vector2.ONE, 0.12)
	var arc := _SlashArc.new()
	arc.position = Vector2(0.0, -18.0) + d * 14.0
	arc.angle = d.angle()
	arc.radius = 28.0 if is_attack else 20.0
	arc.color = Color(1.0, 0.92, 0.65, 0.88) if is_attack else Color(0.86, 0.94, 1.0, 0.72)
	arc.z_index = 12
	add_child(arc)
	var atw := arc.create_tween()
	atw.tween_property(arc, "scale", Vector2(1.18, 1.18), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	atw.parallel().tween_property(arc, "modulate:a", 0.0, 0.14)
	atw.tween_callback(arc.queue_free)


func _play_dodge_vfx(roll_dir: Vector2) -> void:
	if _visual == null:
		return
	if _action_tween != null and _action_tween.is_valid():
		_action_tween.kill()
	_visual.position = Vector2.ZERO
	_visual.scale = Vector2.ONE
	_visual.rotation = 0.0
	var tilt := 0.24 if roll_dir.x >= 0.0 else -0.24
	_action_tween = create_tween()
	_action_tween.tween_property(_visual, "scale", Vector2(1.20, 0.80), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_action_tween.parallel().tween_property(_visual, "rotation", tilt, 0.08)
	_action_tween.tween_property(_visual, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_action_tween.parallel().tween_property(_visual, "rotation", 0.0, 0.14)


class _SlashArc extends Node2D:
	var angle := 0.0
	var radius := 26.0
	var color := Color(1.0, 0.92, 0.65, 0.88)

	func _draw() -> void:
		draw_arc(Vector2.ZERO, radius, angle - 0.85, angle + 0.85, 14, color, 4.0, true)
		draw_arc(Vector2.ZERO, radius - 4.0, angle - 0.65, angle + 0.65, 12, Color(1.0, 1.0, 1.0, color.a * 0.65), 2.0, true)
