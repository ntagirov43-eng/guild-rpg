class_name MonsterVisual
extends Node2D
## Визуал и наземное перемещение монстра.
## Ставится дочерним узлом в CharacterBody2D. Начало координат тела = точка ног.
##
## Анимации SpriteFrames (используются имеющиеся):
##   walk_down, walk_up, walk_side (или walk_left / walk_right), walk
##   idle*, attack*, death* — по той же схеме
##
## Вызов из скрипта монстра:
##   visual.setup(frames, shadow_tex)
##   visual.death_finished.connect(queue_free)
##   # в _physics_process, каждый кадр:
##   var r: Dictionary = ai.update(delta, global_position, hp_fraction, target_pos, target_alive)
##   velocity = visual.apply_move(r.move_dir, r.speed_mult, base_speed, delta)
##   move_and_slide()
##   if r.want_attack:
##       visual.play_attack(target_pos - global_position)

signal death_finished

## Этап 2: золотая аура элитки — рисованный эллипс, а НЕ тонированная
## тень: текстура тени почти чёрная, и modulate золотым её не золотит
## (чёрный × золото = чёрный). Поэтому свой Node2D с _draw.
class _AuraDraw:
	extends Node2D

	var fill_color := Color(0.98, 0.74, 0.22, 0.30)
	var edge_color := Color(0.98, 0.74, 0.22, 0.80)
	var radii := Vector2(48, 22)

	func _draw() -> void:
		var pts := PackedVector2Array()
		var n := 28
		for i in n:
			var a := TAU * float(i) / float(n)
			pts.append(Vector2(cos(a) * radii.x, sin(a) * radii.y))
		draw_colored_polygon(pts, fill_color)
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, edge_color, 2.0, true)


## Этап 2 — рисовальщик телеграфа спец-атаки: линия/конус/круг/круг в точку.
## Живёт дочерним узлом MonsterVisual (начало координат — ноги монстра),
## цель для target_circle — локальное смещение (мировая цель минус позиция монстра).
class _TelegraphDraw:
	extends Node2D

	var skill: Dictionary = {}
	var dir: Vector2 = Vector2.DOWN
	var target_local: Vector2 = Vector2.ZERO

	func show_skill(p_skill: Dictionary, p_dir: Vector2, p_target_local: Vector2) -> void:
		skill = p_skill.duplicate(true)
		dir = p_dir.normalized() if p_dir.length_squared() > 0.001 else Vector2.DOWN
		target_local = p_target_local
		visible = true
		queue_redraw()

	func hide_skill() -> void:
		skill = {}
		visible = false
		queue_redraw()

	func _draw() -> void:
		if skill.is_empty() or not visible:
			return
		var color: Color = skill.get("color", Color(1, 0.3, 0.3, 0.85))
		var fill := Color(color.r, color.g, color.b, 0.22)
		var edge := Color(color.r, color.g, color.b, 0.90)
		var shape := StringName(skill.get("shape", &"circle"))
		var radius := float(skill.get("radius_px", 40.0))
		var range_px := float(skill.get("range_px", 0.0))
		match shape:
			&"line":
				var perp := Vector2(-dir.y, dir.x) * radius
				var a := dir * range_px
				draw_colored_polygon(PackedVector2Array([perp, a + perp, a - perp, -perp]), fill)
				draw_line(perp, a + perp, edge, 2.0)
				draw_line(-perp, a - perp, edge, 2.0)
				draw_arc(Vector2.ZERO, radius, dir.angle() - PI * 0.5, dir.angle() + PI * 0.5, 12, edge, 2.0)
			&"cone":
				var half := deg_to_rad(float(skill.get("cone_deg", 60.0)) * 0.5)
				var base := dir.angle()
				var pts := PackedVector2Array([Vector2.ZERO])
				var steps := 14
				for i in steps + 1:
					var ang := base - half + 2.0 * half * float(i) / float(steps)
					pts.append(Vector2(cos(ang), sin(ang)) * range_px)
				draw_colored_polygon(pts, fill)
				draw_line(Vector2.ZERO, Vector2(cos(base - half), sin(base - half)) * range_px, edge, 2.0)
				draw_line(Vector2.ZERO, Vector2(cos(base + half), sin(base + half)) * range_px, edge, 2.0)
				draw_arc(Vector2.ZERO, range_px, base - half, base + half, 16, edge, 2.0)
			&"target_circle":
				draw_circle(target_local, radius, fill)
				draw_arc(target_local, radius, 0.0, TAU, 32, edge, 2.0)
				draw_line(target_local + Vector2(-8, 0), target_local + Vector2(8, 0), edge, 2.0)
				draw_line(target_local + Vector2(0, -8), target_local + Vector2(0, 8), edge, 2.0)
			_:
				draw_circle(Vector2.ZERO, radius, fill)
				draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, edge, 2.0)


enum Facing { DOWN, UP, LEFT, RIGHT }

const _AXIS_HYSTERESIS := 1.2
const _STUCK_TIME := 0.12
const _LUNGE_OUT := 0.07
const _LUNGE_BACK := 0.11
const _FLASH_TIME := 0.15
const _FLASH_CODE := """
shader_type canvas_item;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), flash);
}
"""

## Путь (px) за один цикл ходьбы.
## Ноги не успевают за телом — уменьшить; семенят на месте — увеличить.
@export var stride_px: float = 32.0
## Дальность рывка при атаке, px.
@export_range(6.0, 8.0, 0.5) var lunge_px: float = 7.0
## Поправка по вертикали, px: плюс опускает спрайт, минус поднимает.
@export var feet_nudge_px: float = 0.0
## Пиксели с альфой не выше порога не считаются телом (отсекает тень в кадре).
@export_range(0.0, 1.0) var alpha_threshold: float = 0.5
## true, если кадры *_side нарисованы лицом вправо.
@export var side_faces_right: bool = true
@export var shadow_scale: Vector2 = Vector2.ONE

static var _feet_cache: Dictionary = {}
static var _flash_shader: Shader

var _pivot: Node2D
var _shadow: Sprite2D
var _sprite: AnimatedSprite2D
var _flash_material: ShaderMaterial
var _attack_tween: Tween
var _flash_tween: Tween
var _feet: Dictionary = {}
var _facing: Facing = Facing.DOWN
var _look_left: bool = false
var _walk_phase: float = 0.0
var _stuck_time: float = 0.0
var _attacking: bool = false
var _dead: bool = false

# Этап 2: телеграф спец-атаки, тинт элитки/замаха/панциря.
var _telegraph: _TelegraphDraw
var _elite_aura: Node2D # _AuraDraw (золотой эллипс, Этап 2)
var _is_elite: bool = false
var _state_tint: Color = Color.WHITE


## Этап 2 — показать телеграф спец-атаки. target_local — смещение цели
## в локальных координатах MonsterVisual (мировая цель минус позиция монстра).
func show_telegraph(skill: Dictionary, dir: Vector2, target_local: Vector2) -> void:
	if _telegraph == null:
		return
	_telegraph.show_skill(skill, dir, target_local)


func hide_telegraph() -> void:
	if _telegraph != null:
		_telegraph.hide_skill()


func is_telegraph_visible() -> bool:
	return _telegraph != null and _telegraph.visible and not _telegraph.skill.is_empty()


## Этап 2 — внешний вид элитки: золотая аура + тёплый тинт спрайта.
func set_elite_visual(enabled: bool) -> void:
	_is_elite = enabled
	if enabled and _sprite != null:
		if _elite_aura == null:
			_elite_aura = _AuraDraw.new()
			_elite_aura.name = "EliteAura"
			_elite_aura.position = Vector2(0, 2)
			# z 0 и первым ребёнком: под спрайтом, но НАД землёй
			# (отрицательный z прятал ауру под непрозрачные тайлы).
			_elite_aura.z_index = 0
			add_child(_elite_aura)
			move_child(_elite_aura, 0)
		if _elite_aura != null:
			_elite_aura.visible = true
	elif _elite_aura != null:
		_elite_aura.visible = false
	_apply_tint()


## Этап 2 — тинт состояния (замах — красноватый, панцирь ползуна — серо-синий).
## Color.WHITE — сброс к обычному виду (элитка возвращается к золотому тинту).
func set_state_tint(color: Color) -> void:
	_state_tint = color
	_apply_tint()


func _apply_tint() -> void:
	if _sprite == null:
		return
	if _state_tint != Color.WHITE:
		_sprite.modulate = _state_tint
	elif _is_elite:
		_sprite.modulate = Color(1.18, 0.94, 0.72, 1.0)
	else:
		_sprite.modulate = Color.WHITE


func setup(sprite_frames: SpriteFrames, shadow_texture: Texture2D) -> void:
	_build_nodes()
	_kill_tween(_attack_tween)
	_kill_tween(_flash_tween)
	_attacking = false
	_dead = false
	_walk_phase = 0.0
	_stuck_time = 0.0
	position = Vector2.ZERO
	_pivot.position = Vector2.ZERO
	_pivot.modulate = Color.WHITE
	_sprite.scale = Vector2.ONE
	_sprite.material = null
	_sprite.sprite_frames = sprite_frames
	_shadow.texture = shadow_texture
	_shadow.scale = shadow_scale

	var key := "%d:%.2f" % [sprite_frames.get_instance_id(), alpha_threshold]
	if not _feet_cache.has(key):
		_feet_cache[key] = _measure_feet(sprite_frames, alpha_threshold)
	_feet = _feet_cache[key]

	if not _show_idle():
		push_warning("MonsterVisual: в SpriteFrames нет анимаций idle*/walk*")


## Вызывать каждый физический кадр. Возвращает velocity (px/s) для move_and_slide().
## Во время атаки и после смерти возвращает Vector2.ZERO.
func apply_move(move_dir: Vector2, speed_mult: float, base_speed: float, delta: float) -> Vector2:
	if _sprite == null or _dead or _attacking:
		return Vector2.ZERO
	var dir := move_dir.limit_length(1.0)
	var velocity := dir * base_speed * maxf(speed_mult, 0.0)
	if velocity.length() < 1.0:
		_stuck_time = 0.0
		_show_idle()
		return Vector2.ZERO
	_update_facing(dir)

	# Фактический путь за прошлый физический кадр: у стены ноги не перебирают.
	var intended := velocity.length() * delta
	var step := intended
	var body := get_parent() as CharacterBody2D
	if body != null:
		step = minf(body.get_position_delta().length(), intended * 1.5)

	if step < intended * 0.1:
		_stuck_time += delta
		if _stuck_time >= _STUCK_TIME:
			_show_idle()
			return velocity
	else:
		_stuck_time = 0.0

	# Кадр ходьбы зависит от пройденного расстояния, а не от времени.
	_walk_phase = fposmod(_walk_phase + step / maxf(stride_px, 1.0), 1.0)
	_show_walk()
	return velocity


## dir — вектор от монстра к цели. Тело и тень делают рывок вместе и возвращаются.
func play_attack(dir: Vector2) -> void:
	if _sprite == null or _dead or _attacking:
		return
	_attacking = true
	_update_facing(dir)
	var length := 0.0
	if _select("attack"):
		_sprite.stop()
		_sprite.play()
		length = _animation_length(_sprite.animation)
	else:
		_show_idle()
	_attack_tween = create_tween()
	_attack_tween.tween_property(_pivot, "position", dir.normalized() * lunge_px, _LUNGE_OUT)
	_attack_tween.tween_property(_pivot, "position", Vector2.ZERO, _LUNGE_BACK)
	if length > _LUNGE_OUT + _LUNGE_BACK:
		_attack_tween.tween_interval(length - _LUNGE_OUT - _LUNGE_BACK)
	_attack_tween.tween_callback(_end_attack)


func play_hurt() -> void:
	if _sprite == null or _dead:
		return
	if _flash_material == null:
		if _flash_shader == null:
			_flash_shader = Shader.new()
			_flash_shader.code = _FLASH_CODE
		_flash_material = ShaderMaterial.new()
		_flash_material.shader = _flash_shader
	_kill_tween(_flash_tween)
	_flash_material.set_shader_parameter("flash", 1.0)
	_sprite.material = _flash_material
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash_material, "shader_parameter/flash", 0.0, _FLASH_TIME)
	_flash_tween.tween_callback(_clear_flash)


func play_death() -> void:
	if _sprite == null or _dead:
		return
	_dead = true
	_attacking = false
	hide_telegraph()
	_state_tint = Color.WHITE
	_is_elite = false
	if _elite_aura != null:
		_elite_aura.visible = false
	_sprite.modulate = Color.WHITE
	_kill_tween(_attack_tween)
	_kill_tween(_flash_tween)
	_clear_flash()
	_pivot.position = Vector2.ZERO
	var tween := create_tween()
	if _select("death"):
		_sprite.stop()
		_sprite.play()
		tween.tween_interval(maxf(_animation_length(_sprite.animation), 0.05))
		tween.tween_callback(_freeze_last_frame)
	else:
		# Нет кадров смерти: спрайт оседает к земле от точки ног.
		_show_idle()
		_sprite.pause()
		tween.tween_property(_sprite, "scale", Vector2(1.2, 0.2), 0.25)
	tween.tween_property(_pivot, "modulate:a", 0.0, 0.4).set_delay(0.3)
	tween.tween_callback(_finish_death)


func _build_nodes() -> void:
	if _pivot != null:
		return
	_pivot = Node2D.new()
	_shadow = Sprite2D.new()
	_shadow.position = Vector2(0, 2) # тень — под ногами (линия y=0 — ноги)
	_sprite = AnimatedSprite2D.new()
	_sprite.centered = false
	add_child(_pivot)
	_pivot.add_child(_shadow)  # добавлена первой, поэтому рисуется под телом
	_pivot.add_child(_sprite)
	# Этап 2: телеграф рисуется ПОВЕРХ спрайта (z 0, позже в дереве):
	# отрицательный z_index прятал бы его ПОД непрозрачную землю
	# (земля — отдельный узел с z 0, рисуется раньше мира).
	_telegraph = _TelegraphDraw.new()
	_telegraph.name = "Telegraph"
	_telegraph.z_index = 0
	_telegraph.visible = false
	add_child(_telegraph)


func _show_walk() -> void:
	if not _select("walk"):
		return
	_sprite.pause()
	var count := _sprite.sprite_frames.get_frame_count(_sprite.animation)
	_sprite.frame = mini(int(_walk_phase * count), count - 1)
	# Якорь — по ЭТОМУ кадру: ноги в разных кадрах на разной высоте,
	# общий якорь по самому низкому кадру подвешивал остальные в воздухе.
	_apply_anchor(_sprite.animation, _sprite.frame)


func _show_idle() -> bool:
	if _select("idle"):
		if not _sprite.is_playing():
			_sprite.play()
		return true
	if _select("walk"):
		_sprite.pause()
		_sprite.frame = 0
		_apply_anchor(_sprite.animation, 0)
		return true
	return false


## Выбирает анимацию под текущую сторону, ставит зеркало и якорь.
func _select(action: String) -> bool:
	var side_flip: bool = _look_left == side_faces_right
	var near: String = "_left" if _look_left else "_right"
	var far: String = "_right" if _look_left else "_left"
	var options: Array = []
	if _facing == Facing.DOWN:
		options.append(["_down", false])
	elif _facing == Facing.UP:
		options.append(["_up", false])
	options.append_array([[near, false], ["_side", side_flip], [far, true], ["", side_flip]])
	if action != "idle":
		options.append(["_down", false])

	var frames: SpriteFrames = _sprite.sprite_frames
	for option: Array in options:
		var suffix: String = option[0]
		var anim := StringName(action + suffix)
		if frames.has_animation(anim) and frames.get_frame_count(anim) > 0:
			if _sprite.animation != anim:
				_sprite.animation = anim
			_sprite.flip_h = option[1]
			_apply_anchor(anim, _sprite.frame)
			return true
	return false


## Начало координат узла = середина кадра по X и линия ног по Y.
## Якорь покадровый: _feet[anim] — массив низов по кадрам (см. _measure_feet);
## кадр с поднятыми ногами ставится своим низом на землю, а не висит на
## якоре самого низкого кадра анимации. Bob'а в коде нет и не вводится:
## шаг идёт только сменой кадров по пройденному пути (apply_move).
func _apply_anchor(anim: StringName, frame_idx := 0) -> void:
	var tex: Texture2D = _sprite.sprite_frames.get_frame_texture(anim, 0)
	if tex == null:
		return
	var frame_size: Vector2 = tex.get_size()
	var feet_y := frame_size.y
	var bottoms: Array = _feet.get(anim, [])
	if frame_idx >= 0 and frame_idx < bottoms.size():
		feet_y = float(bottoms[frame_idx])
	elif not bottoms.is_empty():
		feet_y = float(bottoms[0])
	_sprite.offset = Vector2(-floorf(frame_size.x * 0.5), -feet_y + feet_nudge_px)


func _update_facing(dir: Vector2) -> void:
	if dir.length_squared() < 0.0001:
		return
	var ax := absf(dir.x)
	var ay := absf(dir.y)
	var horizontal: bool = _facing == Facing.LEFT or _facing == Facing.RIGHT
	# Гистерезис: при движении по диагонали сторона не мигает.
	if horizontal and ay > ax * _AXIS_HYSTERESIS:
		horizontal = false
	elif not horizontal and ax > ay * _AXIS_HYSTERESIS:
		horizontal = true
	if ax > 0.01:
		_look_left = dir.x < 0.0
	if horizontal:
		_facing = Facing.LEFT if dir.x < 0.0 else Facing.RIGHT
	else:
		_facing = Facing.UP if dir.y < 0.0 else Facing.DOWN


func _animation_length(anim: StringName) -> float:
	var frames: SpriteFrames = _sprite.sprite_frames
	var fps: float = frames.get_animation_speed(anim)
	if fps <= 0.0:
		return 0.0
	var total := 0.0
	for i in frames.get_frame_count(anim):
		total += frames.get_frame_duration(anim, i)
	return total / fps


func _end_attack() -> void:
	_attacking = false
	_pivot.position = Vector2.ZERO
	_show_idle()


func _clear_flash() -> void:
	_sprite.material = null


func _freeze_last_frame() -> void:
	_sprite.pause()
	_sprite.frame = _sprite.sprite_frames.get_frame_count(_sprite.animation) - 1


func _finish_death() -> void:
	death_finished.emit()


func _kill_tween(tween: Tween) -> void:
	if tween != null:
		tween.kill()


## Линия ног анимации: массив низов непрозрачных пикселей ПО КАДРАМ
## (px от верха кадра). walk*/idle* — по всем кадрам, остальные — по первому
## (замах не сдвигает якорь). Раньше брался один максимум по анимации —
## кадры с поднятыми ногами висели в воздухе (сталкер до 14 px, голем до 8).
static func _measure_feet(frames: SpriteFrames, threshold: float) -> Dictionary:
	var result: Dictionary = {}
	var images: Dictionary = {}  # каждый лист читается из текстуры один раз
	for anim_name: String in frames.get_animation_names():
		var anim := StringName(anim_name)
		var count: int = frames.get_frame_count(anim)
		if not (anim_name.begins_with("walk") or anim_name.begins_with("idle")):
			count = mini(count, 1)
		var bottoms: Array[float] = []
		for i in count:
			var tex: Texture2D = frames.get_frame_texture(anim, i)
			bottoms.append(float(maxi(_frame_bottom(tex, threshold, images), 0)))
		result[anim] = bottoms
	return result


## Низ непрозрачной части кадра, -1 если прочитать пиксели нельзя.
static func _frame_bottom(tex: Texture2D, threshold: float, images: Dictionary) -> int:
	if tex == null:
		return -1
	var source: Texture2D = tex
	var region := Rect2i(Vector2i.ZERO, Vector2i(tex.get_size()))
	var margin_top := 0
	if tex is AtlasTexture:
		var atlas_tex := tex as AtlasTexture
		source = atlas_tex.atlas
		region = Rect2i(atlas_tex.region)
		margin_top = int(atlas_tex.margin.position.y)
	if source == null:
		return -1
	if not images.has(source):
		var loaded: Image = source.get_image()
		if loaded != null and loaded.is_compressed():
			loaded.decompress()
		images[source] = loaded
	var img: Image = images[source]
	if img == null:
		return -1
	region = region.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	for y in range(region.end.y - 1, region.position.y - 1, -1):
		for x in range(region.position.x, region.end.x):
			if img.get_pixel(x, y).a > threshold:
				return y - region.position.y + 1 + margin_top
	return -1
