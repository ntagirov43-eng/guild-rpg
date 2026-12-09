# Добавить в npc.gd (CharacterBody2D). Я его не видел, поэтому имена узлов и
# движение — допущения: подставь свои. Старый пост/патруль отключается флагом life_driven.

signal door_passed(event: String, inside: bool)  # "enter" / "exit": звук двери, скрыть/показать

@export var speed := 40.0

var life_driven := false
var _life_target := Vector2.ZERO
var _pose := ""
var _zzz: Label
var _zzz_on := false
var _zzz_tween: Tween

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D  # свой узел анимации


func apply_life(r: Dictionary) -> void:
	life_driven = true
	if r.has("teleport"):  # прошёл через дверь или переставляем при snap
		global_position = r["teleport"]
		velocity = Vector2.ZERO
	_life_target = r["target"]
	_set_pose(r["anim"])
	_set_zzz(r["show_zzz"])
	if r["door_event"] != "":
		door_passed.emit(r["door_event"], r["inside"])
	# r["label"] — подпись занятия, если нужна в UI; r["activity"] — например,
	# "forge" для звука молота.


func _physics_process(_delta: float) -> void:
	if life_driven:
		_life_move()
		return
	# ... старая логика постов и патруля


func _life_move() -> void:
	var to := _life_target - global_position
	if to.length() < 3.0:
		velocity = Vector2.ZERO
	else:
		velocity = to.normalized() * speed
		if absf(velocity.x) > 0.1:
			_sprite.flip_h = velocity.x < 0.0
	move_and_slide()


func _set_pose(anim: String) -> void:
	if anim == _pose:
		return
	_pose = anim
	var frames := _sprite.sprite_frames
	_sprite.play(anim if frames.has_animation(anim) else "idle")


func _set_zzz(on: bool) -> void:
	if on == _zzz_on:
		return
	_zzz_on = on
	if _zzz_tween:
		_zzz_tween.kill()
		_zzz_tween = null
	if on and _zzz == null:
		_zzz = Label.new()
		_zzz.text = "Zzz"
		_zzz.z_index = 10
		add_child(_zzz)
	if _zzz:
		_zzz.visible = on
	if on:
		_zzz.position = Vector2(-10.0, -46.0)  # подбери над подписью «Житель Том»
		_zzz_tween = create_tween().set_loops()
		_zzz_tween.tween_property(_zzz, "position:y", -56.0, 0.9)
		_zzz_tween.tween_property(_zzz, "position:y", -46.0, 0.9)
