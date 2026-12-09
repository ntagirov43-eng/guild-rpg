## РЕФЕРЕНС Gemini (глянцевые кнопки): class_name снят 2026-12-07 — дубль
## class_name JellyUI ломал проект (кэш глобальных классов брал этот файл
## вместо живого scripts/jelly_ui.gd, и пропадали detach_button и др.).
extends RefCounted

## Глянцевые желейные кнопки, полосы прогресса и ползунки (Godot 4.7.2).
## GPU-шейдер рисует полупрозрачный объём, верхний стеклянный купол, белые
## капли-блики (левый верх / правый низ) и мягкую тень позади текста и иконки.

const META_ATTACHED: StringName = &"jelly_attached"
const META_TWEEN: StringName = &"jelly_tween"
const META_IDLE_TWEEN: StringName = &"jelly_idle_tween"
const META_BREATHE: StringName = &"jelly_breathe_enabled"
const META_BG_NAME: StringName = &"JellyGlossBg"

const JELLY_SHADER_CODE: String = """
shader_type canvas_item;

uniform vec2 box_size = vec2(160.0, 48.0);
uniform float corner_radius = 24.0;
uniform vec4 col_top : source_color = vec4(0.18, 0.80, 1.00, 1.0);
uniform vec4 col_bottom : source_color = vec4(0.04, 0.50, 0.94, 1.0);
uniform vec4 col_core : source_color = vec4(0.62, 0.95, 1.00, 1.0);
uniform vec4 col_rim : source_color = vec4(0.02, 0.30, 0.68, 1.0);
uniform float hover_amt = 0.0;
uniform float press_amt = 0.0;
uniform float disabled_amt = 0.0;
uniform float sparkle_amt = 0.25;

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 sz = max(box_size, vec2(16.0));
	vec2 p = (UV - vec2(0.5)) * sz;
	p.y -= press_amt * 1.6;

	vec2 half_sz = sz * 0.5 - vec2(2.5, 3.2);
	float min_h = max(4.0, min(half_sz.x, half_sz.y));
	float r = clamp(corner_radius, 4.0, min_h);

	float d = sd_round_box(p, half_sz, r);
	float d_sh = sd_round_box(p - vec2(0.0, 2.8 - press_amt * 1.6), half_sz, r);

	float body_a = smoothstep(0.9, -0.9, d);
	float shadow_a = smoothstep(3.8, -1.2, d_sh) * 0.42 * (1.0 - disabled_amt * 0.5);

	// 1. Базовый градиент + светящееся «леденцовое» ядро в центре
	vec3 col = mix(col_top.rgb, col_bottom.rgb, clamp(UV.y, 0.0, 1.0));
	vec2 c_uv = (UV - vec2(0.5, 0.48)) * vec2(1.35, 1.60);
	float core = exp(-dot(c_uv, c_uv) * 2.1);
	col = mix(col, col_core.rgb, core * 0.46);

	// 2. Нижний внутренний рефлекс (эффект просвечивающего желе)
	float bottom_bounce = smoothstep(0.56, 0.95, UV.y) * smoothstep(-0.8, -6.0, d);
	col = mix(col, col_core.rgb * 1.12, bottom_bounce * 0.40);

	// 3. Верхний глянцевый купол
	float dome_y = UV.y + pow(UV.x - 0.5, 2.0) * 0.24;
	float dome = smoothstep(0.47, 0.05, dome_y) * smoothstep(-1.2, -4.2, d);
	col = mix(col, vec3(1.0), dome * (0.30 + hover_amt * 0.12));

	// 4. Мелкие искорки-пузырьки внутри геля
	if (sparkle_amt > 0.01) {
		vec2 cell = floor((p + half_sz) / 14.0);
		vec2 f = fract((p + half_sz) / 14.0) - vec2(0.5);
		float h = hash21(cell);
		if (h > 0.72) {
			float sp = smoothstep(0.22, 0.05, length(f)) * smoothstep(-2.0, -5.0, d);
			col = mix(col, vec3(1.0), sp * sparkle_amt * 0.35);
		}
	}

	// 5. Белые капли-блики (левый верх + правый низ, пропорционально радиусу угла)
	float inset = clamp(r * 0.30, 3.5, 9.5);
	float hl_sc = clamp(r / 20.0, 0.55, 1.35);
	vec2 tl_center = -half_sz + vec2(r, r);
	vec2 tl_spot1 = tl_center + vec2(-0.67, -0.67) * (r - inset);
	vec2 d1 = p - tl_spot1;
	vec2 q1 = vec2((d1.x - d1.y) * 0.7071, (d1.x + d1.y) * 0.7071);
	float glint1 = smoothstep(1.0, 0.45, length(q1 / (vec2(6.8, 2.5) * hl_sc)));

	vec2 tl_spot2 = tl_center + vec2(-0.88, -0.32) * (r - inset * 0.95);
	float glint2 = smoothstep(2.4 * hl_sc, 1.0 * hl_sc, length(p - tl_spot2));

	vec2 br_center = half_sz - vec2(r, r);
	vec2 br_spot = br_center + vec2(0.66, 0.66) * (r - inset * 0.9);
	vec2 d3 = p - br_spot;
	vec2 q3 = vec2((d3.x - d3.y) * 0.7071, (d3.x + d3.y) * 0.7071);
	float glint3 = smoothstep(1.0, 0.45, length(q3 / (vec2(5.2, 1.9) * hl_sc)));

	float spec = clamp(glint1 * 0.92 + glint2 * 0.85 + glint3 * 0.72, 0.0, 1.0) * smoothstep(-0.6, -2.2, d);
	col = mix(col, vec3(1.0), spec);

	// 6. Глянцевый кант и тонкая верхняя кромка света
	float rim_w = clamp(min_h * 0.14, 2.2, 4.2);
	float rim_mask = smoothstep(-rim_w, -0.6, d) * body_a;
	col = mix(col, col_rim.rgb, rim_mask * 0.75);

	float top_arc = smoothstep(-rim_w - 2.0, -rim_w * 0.6, d) * smoothstep(-0.4, -rim_w * 0.7, d) * smoothstep(0.45, 0.0, UV.y);
	col = mix(col, vec3(1.0), top_arc * 0.50);

	// 7. Состояния наведения, нажатия и блокировки
	col *= (1.0 + hover_amt * 0.13 - press_amt * 0.08);
	if (disabled_amt > 0.01) {
		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(col, vec3(luma * 0.72), disabled_amt * 0.82);
	}

	float final_a = body_a * (1.0 - disabled_amt * 0.30);
	vec4 shadow_col = vec4(0.02, 0.03, 0.08, shadow_a);
	vec4 body_col = vec4(clamp(col, 0.0, 1.0), final_a);
	COLOR = mix(shadow_col, body_col, body_a);
}
"""

static var _shared_shader: Shader = null

## Палитры глянцевого желе (плюс алиасы для обратной совместимости с проектом).
const PRESETS: Dictionary = {
	&"blue": {
		"top": Color(0.22, 0.82, 1.00), "bottom": Color(0.05, 0.54, 0.95),
		"core": Color(0.68, 0.96, 1.00), "rim": Color(0.02, 0.32, 0.72),
		"radius": 999.0, "sparkle": 0.45,
	},
	&"green": {
		"top": Color(0.26, 0.92, 0.24), "bottom": Color(0.04, 0.68, 0.12),
		"core": Color(0.64, 1.00, 0.54), "rim": Color(0.02, 0.42, 0.06),
		"radius": 14.0, "sparkle": 0.20,
	},
	&"orange": {
		"top": Color(1.00, 0.72, 0.14), "bottom": Color(0.95, 0.44, 0.03),
		"core": Color(1.00, 0.92, 0.46), "rim": Color(0.68, 0.24, 0.02),
		"radius": 999.0, "sparkle": 0.22,
	},
	&"red": {
		"top": Color(1.00, 0.30, 0.30), "bottom": Color(0.84, 0.08, 0.12),
		"core": Color(1.00, 0.68, 0.68), "rim": Color(0.54, 0.04, 0.06),
		"radius": 14.0, "sparkle": 0.18,
	},
	&"purple": {
		"top": Color(0.76, 0.28, 1.00), "bottom": Color(0.48, 0.08, 0.86),
		"core": Color(0.92, 0.66, 1.00), "rim": Color(0.30, 0.04, 0.58),
		"radius": 999.0, "sparkle": 0.32,
	},
	# Алиасы прежних имён пресетов, чтобы старые вызовы сразу обновились:
	&"gold": {
		"top": Color(1.00, 0.72, 0.14), "bottom": Color(0.95, 0.44, 0.03),
		"core": Color(1.00, 0.92, 0.46), "rim": Color(0.68, 0.24, 0.02),
		"radius": 999.0, "sparkle": 0.22,
	},
	&"indigo": {
		"top": Color(0.22, 0.82, 1.00), "bottom": Color(0.05, 0.54, 0.95),
		"core": Color(0.68, 0.96, 1.00), "rim": Color(0.02, 0.32, 0.72),
		"radius": 14.0, "sparkle": 0.38,
	},
	&"emerald": {
		"top": Color(0.26, 0.92, 0.24), "bottom": Color(0.04, 0.68, 0.12),
		"core": Color(0.64, 1.00, 0.54), "rim": Color(0.02, 0.42, 0.06),
		"radius": 14.0, "sparkle": 0.20,
	},
	&"hud_pill": {
		"top": Color(0.22, 0.82, 1.00), "bottom": Color(0.05, 0.54, 0.95),
		"core": Color(0.68, 0.96, 1.00), "rim": Color(0.02, 0.32, 0.72),
		"radius": 999.0, "sparkle": 0.40,
	},
	&"hud_action": {
		"top": Color(1.00, 0.72, 0.14), "bottom": Color(0.95, 0.44, 0.03),
		"core": Color(1.00, 0.92, 0.46), "rim": Color(0.68, 0.24, 0.02),
		"radius": 999.0, "sparkle": 0.28,
	},
}


static func _get_shader() -> Shader:
	if _shared_shader == null:
		_shared_shader = Shader.new()
		_shared_shader.code = JELLY_SHADER_CODE
	return _shared_shader


static func _resolve_preset(preset: Variant, fallback: StringName = &"blue") -> Dictionary:
	var key := StringName(str(preset))
	if PRESETS.has(key):
		return PRESETS[key]
	return PRESETS[fallback]


## Применяет глянцевое желе и пружинную физику ко всем Button внутри дерева узла.
static func attach_recursive(root: Node, preset: Variant = &"blue", apply_style: bool = true) -> void:
	if root == null or not is_instance_valid(root):
		return
	if root is Button:
		var btn := root as Button
		var chosen: Variant = preset
		var t_low := btn.text.to_lower()
		if t_low.contains("закрыт") or t_low.contains("отмен") or t_low == "x":
			chosen = &"red"
		attach_button(btn, chosen, apply_style, false)
	for child: Node in root.get_children():
		attach_recursive(child, preset, apply_style)


## Навешивает на кнопку глянцевый желейный вид + squash & stretch физику.
static func attach_button(
	btn: Button,
	preset: Variant = &"blue",
	apply_style: bool = true,
	idle_breathe: bool = false
) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	if apply_style:
		apply_jelly_style(btn, preset)
	if btn.has_meta(META_ATTACHED):
		return
	btn.set_meta(META_ATTACHED, true)
	btn.set_meta(META_BREATHE, idle_breathe)

	var sync_all := func() -> void:
		if not is_instance_valid(btn):
			return
		btn.pivot_offset = btn.size * 0.5
		var bg := btn.get_node_or_null(NodePath(META_BG_NAME)) as ColorRect
		if bg != null and bg.material is ShaderMaterial:
			var mat := bg.material as ShaderMaterial
			mat.set_shader_parameter("box_size", btn.size)
			mat.set_shader_parameter("disabled_amt", 1.0 if btn.disabled else 0.0)

	sync_all.call()
	sync_all.call_deferred()
	btn.resized.connect(sync_all)
	btn.draw.connect(sync_all)

	btn.mouse_entered.connect(func() -> void:
		if not is_instance_valid(btn) or btn.disabled:
			return
		_kill_meta_tween(btn, META_IDLE_TWEEN)
		_set_shader_param(btn, "hover_amt", 1.0)
		_animate_scale(btn, Vector2(1.05, 1.035), 0.13, Tween.TRANS_BACK, Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func() -> void:
		if not is_instance_valid(btn) or btn.disabled:
			return
		_set_shader_param(btn, "hover_amt", 0.0)
		_set_shader_param(btn, "press_amt", 0.0)
		_animate_scale(btn, Vector2.ONE, 0.18, Tween.TRANS_ELASTIC, Tween.EASE_OUT, func() -> void:
			if is_instance_valid(btn) and bool(btn.get_meta(META_BREATHE, false)):
				start_idle_breathe(btn)
		)
	)
	btn.button_down.connect(func() -> void:
		if not is_instance_valid(btn) or btn.disabled:
			return
		sync_all.call()
		_kill_meta_tween(btn, META_IDLE_TWEEN)
		_set_shader_param(btn, "press_amt", 1.0)
		_animate_scale(btn, Vector2(1.14, 0.83), 0.06, Tween.TRANS_QUAD, Tween.EASE_OUT)
	)
	btn.button_up.connect(func() -> void:
		if not is_instance_valid(btn) or btn.disabled:
			return
		sync_all.call()
		_set_shader_param(btn, "press_amt", 0.0)
		play_jelly_bounce(btn, 1.0)
	)
	btn.pressed.connect(func() -> void:
		if OS.has_feature("mobile"):
			Input.vibrate_handheld(10)
	)
	if idle_breathe:
		start_idle_breathe(btn)


## Применяет глянцевый шейдерный фон позади текста/иконки кнопки.
static func apply_jelly_style(btn: Button, preset: Variant = &"blue") -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var cfg: Dictionary = _resolve_preset(preset)

	# Убираем плоский прямоугольник Button, оставляя только внутренние отступы
	var icon_only: bool = btn.icon != null and btn.text.strip_edges() == ""
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 14 if icon_only else 18
	empty.content_margin_right = 14 if icon_only else 18
	empty.content_margin_top = 14 if icon_only else 9
	empty.content_margin_bottom = 14 if icon_only else 10
	for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(st, empty)

	# Чёткий белый текст с аккуратной тёмной обводкой (читается на любом ярком желе)
	btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.96, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(0.95, 0.98, 1.0, 1.0))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.84, 0.86, 0.90, 0.72))
	btn.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12, 0.88))
	btn.add_theme_constant_override("outline_size", 4)

	var bg := btn.get_node_or_null(NodePath(META_BG_NAME)) as ColorRect
	if bg == null:
		bg = ColorRect.new()
		bg.name = String(META_BG_NAME)
		bg.show_behind_parent = true
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.add_child(bg)

	var mat := ShaderMaterial.new()
	mat.shader = _get_shader()
	mat.set_shader_parameter("box_size", btn.size if btn.size.length_squared() > 1.0 else btn.custom_minimum_size)
	mat.set_shader_parameter("corner_radius", float(cfg["radius"]))
	mat.set_shader_parameter("col_top", Color(cfg["top"]))
	mat.set_shader_parameter("col_bottom", Color(cfg["bottom"]))
	mat.set_shader_parameter("col_core", Color(cfg["core"]))
	mat.set_shader_parameter("col_rim", Color(cfg["rim"]))
	mat.set_shader_parameter("sparkle_amt", float(cfg["sparkle"]))
	mat.set_shader_parameter("disabled_amt", 1.0 if btn.disabled else 0.0)
	bg.material = mat


## Оформляет ProgressBar (HP / Выносливость / MP / Опыт) в глянцевую капсулу с референса.
static func style_progress_bar(bar: ProgressBar, preset: Variant = &"green") -> void:
	if bar == null or not is_instance_valid(bar):
		return
	var cfg: Dictionary = _resolve_preset(preset, &"green")
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.16, 0.36, 0.94)
	bg.border_color = Color(0.28, 0.80, 1.00, 0.95)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(9)
	bg.content_margin_left = 2
	bg.content_margin_right = 2
	bg.content_margin_top = 2
	bg.content_margin_bottom = 2

	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(cfg["top"])
	fill.border_color = Color(cfg["core"])
	fill.border_width_top = 2
	fill.border_width_bottom = 1
	fill.set_corner_radius_all(7)

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)


## Упругий желейный отскок при отпускании.
static func play_jelly_bounce(ctrl: Control, intensity: float = 1.0) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	_kill_meta_tween(ctrl, META_IDLE_TWEEN)
	_kill_meta_tween(ctrl, META_TWEEN)

	var stretch := Vector2(1.0 - 0.09 * intensity, 1.0 + 0.12 * intensity)
	var settle := Vector2(1.0 + 0.04 * intensity, 1.0 - 0.03 * intensity)

	var tw := ctrl.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	ctrl.set_meta(META_TWEEN, tw)
	tw.tween_property(ctrl, "scale", stretch, 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", settle, 0.09).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(ctrl) and bool(ctrl.get_meta(META_BREATHE, false)):
			start_idle_breathe(ctrl)
	)


static func start_idle_breathe(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	_kill_meta_tween(ctrl, META_IDLE_TWEEN)
	var tw := ctrl.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_loops()
	ctrl.set_meta(META_IDLE_TWEEN, tw)
	tw.tween_property(ctrl, "scale", Vector2(1.028, 0.980), 1.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(ctrl, "scale", Vector2(0.985, 1.028), 1.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


static func _set_shader_param(btn: Button, param: String, value: Variant) -> void:
	var bg := btn.get_node_or_null(NodePath(META_BG_NAME)) as ColorRect
	if bg != null and bg.material is ShaderMaterial:
		(bg.material as ShaderMaterial).set_shader_parameter(param, value)


static func _animate_scale(
	ctrl: Control, target: Vector2, duration: float,
	trans: Tween.TransitionType, ease_type: Tween.EaseType,
	on_done: Callable = Callable()
) -> void:
	_kill_meta_tween(ctrl, META_TWEEN)
	var tw := ctrl.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	ctrl.set_meta(META_TWEEN, tw)
	tw.tween_property(ctrl, "scale", target, duration).set_trans(trans).set_ease(ease_type)
	if on_done.is_valid():
		tw.tween_callback(on_done)


static func _kill_meta_tween(ctrl: Control, meta_key: StringName) -> void:
	if ctrl.has_meta(meta_key):
		var old_tw: Variant = ctrl.get_meta(meta_key)
		if old_tw is Tween and (old_tw as Tween).is_valid():
			(old_tw as Tween).kill()
