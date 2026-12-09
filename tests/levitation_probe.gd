extends Node2D
## Зонд левитации монстров (только диагностика, игру не меняет):
## спавнит каждого из 6 монстров настоящим scripts/monster.gd +
## MonsterVisual на плоском фоне с красной линией ровно на уровне ног
## (y=0 тела) и снимает крупный план. Печатает числа якоря из движка.
## Запуск (настоящий рендер, не headless):
##   timeout 120 xvfb-run -a ~/workspace/tools/Godot_v4.7.2-stable_linux.x86_64 --path . res://tests/levitation_probe.tscn

const MonsterScript := preload("res://scripts/monster.gd")
const MONSTER_IDS := ["shadow_hound", "ash_crawler", "gloam_stalker",
	"crystal_golem", "dread_miner", "abyss_reaver"]

var _stats: MonsterStats
var _cam: Camera2D


func _ready() -> void:
	_stats = MonsterStats.new()
	add_child(_stats)
	_cam = Camera2D.new()
	_cam.zoom = Vector2(3.0, 3.0)
	_cam.position = Vector2(0, -30)
	add_child(_cam)
	_cam.make_current()
	queue_redraw()
	await get_tree().create_timer(0.3).timeout
	for mid in MONSTER_IDS:
		await _probe_one(mid)
	for mid in MONSTER_IDS:
		await _probe_walk(mid)
	print("LEVITATION-PROBE DONE")
	get_tree().quit(0)


func _draw() -> void:
	# Небо и земля: граница между ними — ровно y=0, линия ног монстра.
	draw_rect(Rect2(-600, -400, 1200, 400), Color(0.45, 0.62, 0.85))
	draw_rect(Rect2(-600, 0, 1200, 400), Color(0.32, 0.52, 0.24))
	# Красная линия ног (3 px) + белая пунктирная шкала каждые 8 px вверх.
	draw_line(Vector2(-600, 0), Vector2(600, 0), Color(1, 0, 0), 3.0)
	for k in range(1, 5):
		var y := -8.0 * k
		draw_line(Vector2(-14, y), Vector2(14, y), Color(1, 1, 1, 0.7), 1.0)


func _probe_one(mid: String) -> void:
	var m: CharacterBody2D = MonsterScript.new()
	m.position = Vector2.ZERO
	add_child(m)
	m.setup(self, _stats.get_stats(mid), 150.0, "")
	# Убрать подпись и полосу HP — чистый вид на ноги.
	var label := m.get_node_or_null("OverheadLabel")
	if label:
		label.visible = false
	var hp := m.get_node_or_null("OverheadHp")
	if hp:
		hp.visible = false
	await get_tree().create_timer(0.6).timeout # idle осел, кадры отрисованы
	# --- Числа из движка ---
	var vis = m.get("_visual")
	var off: Vector2 = vis.get("_sprite").offset
	var feet: Dictionary = vis.get("_feet")
	var frames: SpriteFrames = vis.get("_sprite").sprite_frames
	var cur_anim: StringName = vis.get("_sprite").animation
	var cur_tex: Texture2D = frames.get_frame_texture(cur_anim, vis.get("_sprite").frame)
	var bottom := MonsterVisual._frame_bottom(cur_tex, 0.5, {})
	var rendered_bottom: float = off.y + float(bottom) # где на экране низ кадра (0 = линия ног)
	var shadow = vis.get("_shadow")
	print("PROBE %s: anim=%s frame=%d offset=%s feet=%s scale=%s rendered_bottom=%.1f shadow_pos=%s shadow_scale=%s shadow_tex=%s" % [
		mid, cur_anim, vis.get("_sprite").frame, off, feet, vis.scale,
		rendered_bottom, shadow.position, shadow.scale, shadow.texture != null])
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/87_levitation_%s.png" % mid)
	print("saved 87_levitation_%s.png" % mid)
	m.queue_free()
	await get_tree().create_timer(0.2).timeout


# Худший кадр ходьбы по всем направлениям: якорь теперь покадровый
# (MonsterVisual._apply_anchor на каждом кадре), поэтому низ каждого кадра
# должен лежать ровно на линии ног: rendered_bottom = 0.0.
# Меряем все 4 направления × 4 кадра и печатаем худшее отклонение.
func _probe_walk(mid: String) -> void:
	var m: CharacterBody2D = MonsterScript.new()
	m.position = Vector2.ZERO
	add_child(m)
	m.setup(self, _stats.get_stats(mid), 150.0, "")
	m.set_physics_process(false) # не давать ИИ вернуть idle
	var label := m.get_node_or_null("OverheadLabel")
	if label:
		label.visible = false
	var hp := m.get_node_or_null("OverheadHp")
	if hp:
		hp.visible = false
	var vis = m.get("_visual")
	var spr = vis.get("_sprite")
	var frames: SpriteFrames = spr.sprite_frames
	var worst := 0.0
	var worst_desc := ""
	var bottoms := {}
	for dir in [Vector2(0, 1), Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0)]:
		vis.call("_update_facing", dir)
		vis.call("_select", "walk")
		spr.pause()
		for f in 4:
			if f >= frames.get_frame_count(spr.animation):
				continue
			spr.frame = f
			vis.call("_apply_anchor", spr.animation, f)
			var cur_tex: Texture2D = frames.get_frame_texture(spr.animation, f)
			var bottom := MonsterVisual._frame_bottom(cur_tex, 0.5, {})
			var rendered_bottom: float = spr.offset.y + float(bottom)
			var key := "%s:%d" % [spr.animation, f]
			bottoms[key] = bottom
			if absf(rendered_bottom) > worst:
				worst = absf(rendered_bottom)
				worst_desc = key
	print("WALK-PROBE %s: worst_rendered_bottom=%.1f px at %s (0 = ноги на линии) bottoms=%s" % [
		mid, worst, worst_desc, bottoms])
	# Скриншот одного кадра ходьбы (вниз, кадр 1) для визуальной проверки.
	vis.call("_update_facing", Vector2(0, 1))
	vis.call("_select", "walk")
	spr.pause()
	spr.frame = 1
	vis.call("_apply_anchor", spr.animation, 1)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/88_walk_%s.png" % mid)
	print("saved 88_walk_%s.png" % mid)
	m.queue_free()
	await get_tree().create_timer(0.2).timeout
