class_name SleepCutscene
extends CanvasLayer

## Атмосферная анимация сна: закат с серпом -> лунная ночь со звёздами,
## отражением на воде, метеорами и Zzz -> рассвет 06:00.
## Поддерживает пользовательские PNG (опционально) и пропуск по тапу после 0.6 с.

const WINDOW_NAME: StringName = &"sleep_cutscene"
const DUSK_ART_PATH: String = "res://assets/sprites_new/ui/sleep_dusk.png"
const NIGHT_ART_PATH: String = "res://assets/sprites_new/ui/sleep_night.png"

var _playing: bool = false
var _elapsed: float = 0.0
var _duration: float = 3.4
var _midpoint_done: bool = false
var _on_midpoint: Callable = Callable()
var _on_finished: Callable = Callable()

var _start_hour: int = 20
var _start_minute: int = 0
var _target_day: int = 2
var _wake_subtext: String = "Здоровье и силы полностью восстановлены • Прогресс сохранён"

var _root: Control
var _sky_canvas: _SleepSkyCanvas
var _dusk_art: TextureRect
var _night_art: TextureRect
var _clock_lbl: Label
var _title_lbl: Label
var _sub_lbl: Label
var _skip_lbl: Label
var _zzz_labels: Array[Label] = []


class _SleepSkyCanvas extends Control:
	## 0.0..0.32 — закат, 0.32..0.76 — лунная ночь, 0.76..1.0 — золотой рассвет.
	var phase: float = 0.0
	var time_sec: float = 0.0
	var stars: Array[Dictionary] = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261207
		for _i: int in range(95):
			stars.append({
				"x": rng.randf(),
				"y": rng.randf_range(0.03, 0.62),
				"r": rng.randf_range(1.0, 2.6),
				"sp": rng.randf_range(2.0, 5.2),
				"off": rng.randf() * TAU,
			})

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 1.0 or h <= 1.0:
			return

		# Палитра неба: закат -> ночь -> рассвет
		var top_col: Color
		var mid_col: Color
		var hor_col: Color
		var night_alpha: float = 0.0

		if phase < 0.34:
			var t: float = clampf(phase / 0.34, 0.0, 1.0)
			top_col = Color(0.22, 0.14, 0.30).lerp(Color(0.05, 0.07, 0.18), t)
			mid_col = Color(0.76, 0.36, 0.24).lerp(Color(0.14, 0.14, 0.34), t)
			hor_col = Color(0.98, 0.64, 0.30).lerp(Color(0.36, 0.24, 0.44), t)
			night_alpha = smoothstep(0.15, 0.34, phase)
		elif phase < 0.76:
			var t: float = clampf((phase - 0.34) / 0.42, 0.0, 1.0)
			top_col = Color(0.05, 0.07, 0.18).lerp(Color(0.06, 0.09, 0.22), t)
			mid_col = Color(0.14, 0.14, 0.34).lerp(Color(0.22, 0.18, 0.38), t)
			hor_col = Color(0.36, 0.24, 0.44).lerp(Color(0.62, 0.38, 0.52), t)
			night_alpha = 1.0
		else:
			var t: float = clampf((phase - 0.76) / 0.24, 0.0, 1.0)
			top_col = Color(0.06, 0.09, 0.22).lerp(Color(0.26, 0.44, 0.68), t)
			mid_col = Color(0.22, 0.18, 0.38).lerp(Color(0.84, 0.54, 0.42), t)
			hor_col = Color(0.62, 0.38, 0.52).lerp(Color(1.00, 0.84, 0.52), t)
			night_alpha = 1.0 - t

		# Плавный градиент неба полосами (быстро на Android)
		var bands: int = 24
		var horizon_y: float = h * 0.72
		for i: int in range(bands):
			var f0: float = float(i) / float(bands)
			var f1: float = float(i + 1) / float(bands)
			var c: Color = top_col.lerp(mid_col, f0 * 2.0) if f0 < 0.5 else mid_col.lerp(hor_col, (f0 - 0.5) * 2.0)
			draw_rect(Rect2(0.0, horizon_y * f0, w, horizon_y * (f1 - f0) + 1.5), c)

		# Звёзды и падающие метеоры в ночной фазе
		if night_alpha > 0.02:
			for s: Dictionary in stars:
				var tw: float = 0.55 + 0.45 * sin(time_sec * float(s["sp"]) + float(s["off"]))
				var col := Color(0.95, 0.94, 1.0, night_alpha * tw)
				draw_circle(Vector2(float(s["x"]) * w, float(s["y"]) * h), float(s["r"]), col)
			# Падающая звезда
			var meteor_t: float = fposmod(time_sec * 0.75, 1.8)
			if meteor_t < 0.55:
				var mp: float = meteor_t / 0.55
				var start_p := Vector2(w * 0.78, h * 0.12)
				var head := start_p + Vector2(-180.0, 95.0) * mp
				var tail := head - Vector2(-180.0, 95.0) * 0.22
				draw_line(tail, head, Color(0.92, 0.96, 1.0, (1.0 - mp) * night_alpha * 0.9), 2.0)

		# Полная сияющая луна ночью
		if night_alpha > 0.05:
			var moon_pos := Vector2(w * 0.5, lerpf(h * 0.34, h * 0.25, clampf((phase - 0.25) / 0.5, 0.0, 1.0)))
			draw_circle(moon_pos, 72.0, Color(0.96, 0.80, 0.90, 0.10 * night_alpha))
			draw_circle(moon_pos, 52.0, Color(1.00, 0.88, 0.92, 0.22 * night_alpha))
			draw_circle(moon_pos, 38.0, Color(1.00, 0.94, 0.94, 0.96 * night_alpha))

		# Восходящее / заходящее солнце у горизонта
		if phase < 0.32:
			var sun_y: float = lerpf(horizon_y - 26.0, horizon_y + 34.0, phase / 0.32)
			draw_circle(Vector2(w * 0.22, sun_y), 30.0, Color(1.0, 0.82, 0.44, 0.9))
		elif phase > 0.76:
			var dt: float = (phase - 0.76) / 0.24
			var sun_y: float = lerpf(horizon_y + 28.0, horizon_y - 24.0, dt)
			draw_circle(Vector2(w * 0.78, sun_y), 34.0, Color(1.0, 0.90, 0.56, 0.95 * dt))

		# Силуэт далёких холмов и леса у горизонта
		var hill_col: Color = Color(0.06, 0.07, 0.14).lerp(Color(0.14, 0.11, 0.18), 1.0 - night_alpha)
		var hill_pts := PackedVector2Array([
			Vector2(0.0, horizon_y + 10.0),
			Vector2(w * 0.15, horizon_y - 22.0),
			Vector2(w * 0.34, horizon_y - 8.0),
			Vector2(w * 0.52, horizon_y - 28.0),
			Vector2(w * 0.74, horizon_y - 12.0),
			Vector2(w * 0.90, horizon_y - 24.0),
			Vector2(w, horizon_y - 6.0),
			Vector2(w, h),
			Vector2(0.0, h),
		])
		draw_colored_polygon(hill_pts, hill_col)

		# Ночное озеро внизу с отражением лунной дорожки
		var water_col: Color = Color(0.07, 0.09, 0.18).lerp(hor_col * 0.55, 0.35)
		draw_rect(Rect2(0.0, horizon_y + 20.0, w, h - horizon_y), water_col)
		if night_alpha > 0.05:
			for k: int in range(9):
				var wy: float = horizon_y + 26.0 + float(k) * 14.0
				var half_w: float = maxf(10.0, 48.0 - float(k) * 3.8 + sin(time_sec * 3.0 + float(k)) * 6.0)
				draw_line(
					Vector2(w * 0.5 - half_w, wy),
					Vector2(w * 0.5 + half_w, wy),
					Color(1.0, 0.88, 0.92, (0.34 - float(k) * 0.03) * night_alpha),
					2.5
				)


func _ready() -> void:
	layer = 160
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func is_playing() -> bool:
	return _playing


## Запускает сцену сна. on_midpoint вызывается в самой тёмной точке (перемотка
## TimeSystem, лечение, сейв), on_finished — после рассвета и снятия паузы.
func play_sleep(
	start_hour: int,
	start_minute: int,
	next_day: int,
	on_midpoint: Callable,
	on_finished: Callable = Callable()
) -> void:
	if _playing:
		return
	_playing = true
	_elapsed = 0.0
	_midpoint_done = false
	_start_hour = clampi(start_hour, 0, 23)
	_start_minute = clampi(start_minute, 0, 59)
	_target_day = maxi(1, next_day)
	_on_midpoint = on_midpoint
	_on_finished = on_finished

	visible = true
	_root.modulate.a = 0.0
	_sky_canvas.phase = 0.0
	_sky_canvas.time_sec = 0.0
	_title_lbl.text = "Антонио ложится спать..."
	_sub_lbl.text = ""
	_sub_lbl.modulate.a = 0.0
	_skip_lbl.modulate.a = 0.0
	_update_clock_display(0.0)
	GamePause.push_window(WINDOW_NAME, self)


func _input(event: InputEvent) -> void:
	if not _playing or _elapsed < 0.6:
		return
	var tapped: bool = (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) \
		or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed) \
		or event.is_action_pressed("ui_accept") \
		or event.is_action_pressed("ui_cancel")
	if tapped:
		get_viewport().set_input_as_handled()
		_finish_immediately()


func _process(delta: float) -> void:
	if not _playing:
		return
	_elapsed += delta
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	_sky_canvas.phase = t
	_sky_canvas.time_sec = _elapsed
	_sky_canvas.queue_redraw()

	# Плавное появление в начале и растворение на рассвете
	if t < 0.14:
		_root.modulate.a = t / 0.14
	elif t > 0.86:
		_root.modulate.a = (1.0 - t) / 0.14
	else:
		_root.modulate.a = 1.0

	# Плавное проявление пользовательских артов (если загружены в проект)
	if _dusk_art.texture != null:
		_dusk_art.modulate.a = clampf(1.0 - absf(t - 0.18) * 4.5, 0.0, 0.42)
	if _night_art.texture != null:
		_night_art.modulate.a = clampf(1.0 - absf(t - 0.54) * 3.8, 0.0, 0.48)

	# Прокрутка часов и смена подписей
	_update_clock_display(t)
	_animate_zzz(t)

	if _elapsed >= 0.65:
		_skip_lbl.modulate.a = minf(0.7, (_elapsed - 0.65) * 1.5)

	if not _midpoint_done and t >= 0.50:
		_run_midpoint_once()

	if t >= 0.72:
		_title_lbl.text = "Наступил день %d" % _target_day
		_sub_lbl.text = _wake_subtext
		_sub_lbl.modulate.a = clampf((t - 0.72) / 0.14, 0.0, 1.0)
	elif t >= 0.28:
		_title_lbl.text = "Ночь над Оскольем..."

	if t >= 1.0:
		_complete_cutscene()


func _run_midpoint_once() -> void:
	if _midpoint_done:
		return
	_midpoint_done = true
	if _on_midpoint.is_valid():
		_on_midpoint.call()


func _finish_immediately() -> void:
	_run_midpoint_once()
	_complete_cutscene()


func _complete_cutscene() -> void:
	if not _playing:
		return
	_playing = false
	visible = false
	GamePause.pop_window(WINDOW_NAME)
	if _on_finished.is_valid():
		_on_finished.call()


func _update_clock_display(progress: float) -> void:
	var start_min: int = _start_hour * 60 + _start_minute
	var target_min: int = 360 # 06:00
	var span: int = target_min - start_min
	if span <= 0:
		span += 1440
	var clock_t: float = smoothstep(0.18, 0.78, progress)
	var cur_min: int = (start_min + roundi(float(span) * clock_t)) % 1440
	var hh: int = int(cur_min / 60)
	var mm: int = cur_min % 60
	_clock_lbl.text = "%02d:%02d" % [hh, mm]


func _animate_zzz(progress: float) -> void:
	var night_vis: float = 0.0
	if progress > 0.22 and progress < 0.74:
		night_vis = minf((progress - 0.22) / 0.12, (0.74 - progress) / 0.12)
	var vp: Vector2 = _root.size
	for i: int in range(_zzz_labels.size()):
		var lbl: Label = _zzz_labels[i]
		var wave: float = fposmod(_elapsed * 0.85 + float(i) * 0.33, 1.0)
		lbl.modulate.a = clampf(sin(wave * PI) * night_vis, 0.0, 0.95)
		lbl.position = Vector2(
			vp.x * 0.54 + float(i) * 26.0 + sin(_elapsed * 2.5 + float(i)) * 8.0,
			vp.y * 0.48 - wave * 64.0
		)


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_sky_canvas = _SleepSkyCanvas.new()
	_sky_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_sky_canvas)

	_dusk_art = _make_optional_art(DUSK_ART_PATH)
	_root.add_child(_dusk_art)
	_night_art = _make_optional_art(NIGHT_ART_PATH)
	_root.add_child(_night_art)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	center.add_child(vbox)

	_clock_lbl = _make_outlined_label("06:00", 48, Color(1.0, 0.92, 0.70))
	_title_lbl = _make_outlined_label("Антонио ложится спать...", 26, Color(0.97, 0.95, 0.92))
	_sub_lbl = _make_outlined_label("", 17, Color(0.84, 0.92, 0.98))
	vbox.add_child(_clock_lbl)
	vbox.add_child(_title_lbl)
	vbox.add_child(_sub_lbl)

	for sz: int in [22, 28, 34]:
		var z := _make_outlined_label("Z", sz, Color(0.82, 0.90, 1.0))
		z.modulate.a = 0.0
		_root.add_child(z)
		_zzz_labels.append(z)

	_skip_lbl = _make_outlined_label("Нажмите на экран, чтобы пропустить", 14, Color(0.85, 0.85, 0.90))
	_skip_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_skip_lbl.position = Vector2(-200, -40)
	_skip_lbl.size = Vector2(400, 26)
	_root.add_child(_skip_lbl)


func _make_optional_art(path: String) -> TextureRect:
	var tr := TextureRect.new()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.modulate.a = 0.0
	if ResourceLoader.exists(path):
		var loaded := load(path)
		if loaded is Texture2D:
			tr.texture = loaded
	return tr


func _make_outlined_label(text: String, font_sz: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_sz)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.08, 0.92))
	l.add_theme_constant_override("outline_size", 4)
	return l