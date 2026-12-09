extends Control
## Простой виртуальный джойстик: работает мышью и тачем,
## пишет вектор направления в output (экранные координаты).

var output := Vector2.ZERO

# Deadzone стика (доля радиуса): внутри неё движения нет — дрожание пальца
# не крутит героя и не дёргает facing.
const DEADZONE := 0.25

var _knob := Vector2.ZERO
var _pointer_id := -2 # -2 — свободно, -1 — мышь, >=0 — id тача


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group("joystick")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _pointer_id == -2:
			_pointer_id = event.index
			_update_knob(event.position)
		elif not event.pressed and event.index == _pointer_id:
			_pointer_id = -2
			_reset()
	elif event is InputEventScreenDrag and event.index == _pointer_id:
		_update_knob(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _pointer_id == -2:
			_pointer_id = -1
			_update_knob(event.position)
		elif not event.pressed and _pointer_id == -1:
			_pointer_id = -2
			_reset()
	elif event is InputEventMouseMotion and _pointer_id == -1:
		_update_knob(event.position)


func _update_knob(p: Vector2) -> void:
	var center := size / 2.0
	var max_r := size.x / 2.0 - 12.0
	var d := p - center
	if d.length() > max_r:
		d = d.normalized() * max_r
	_knob = d
	var norm := d / max_r
	# Внутри deadzone выхода нет (ручка визуально следует за пальцем).
	output = Vector2.ZERO if norm.length() < DEADZONE else norm
	queue_redraw()


func _reset() -> void:
	_knob = Vector2.ZERO
	output = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	var center := size / 2.0
	draw_circle(center, size.x / 2.0 - 4.0, Color(0, 0, 0, 0.25))
	draw_arc(center, size.x / 2.0 - 4.0, 0.0, TAU, 48, Color(1, 1, 1, 0.55), 3.0)
	draw_circle(center + _knob, 30.0, Color(1, 1, 1, 0.45))
