extends StaticBody2D
## Интерактивный объект мира: NPC, доска заданий, кровать, торговец, двери.
## Игрок подходит и жмёт действие — main.gd обрабатывает по action_id.

var action_id := ""
var title := ""
var anim_sprite: AnimatedSprite2D # анимированный NPC (лист LPC 64×64), если задан

var _game: Node


func setup(game: Node, p_action_id: String, p_title: String, tex: Texture2D, sc: float, col_size: Vector2, p_shadow := false, p_label_y := -86.0, frames: SpriteFrames = null, frames_offset := Vector2(0, -30)) -> void:
	_game = game
	action_id = p_action_id
	title = p_title
	add_to_group("interactables")
	if p_shadow:
		add_child(GuildData.make_shadow(Vector2(0.52, 0.28), 3.0)) # тень под NPC
	if frames != null:
		# Анимированный персонаж: масштаб и сдвиг кадра задаёт вызывающий
		# (LPC: кадр 64×64, масштаб 1, ноги у точки тела — offset (0,-30)).
		anim_sprite = AnimatedSprite2D.new()
		anim_sprite.name = "NpcSprite"
		anim_sprite.sprite_frames = frames
		anim_sprite.centered = true
		anim_sprite.offset = frames_offset
		anim_sprite.scale = Vector2.ONE * sc
		anim_sprite.play("idle_down")
		add_child(anim_sprite)
	elif tex:
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		var sz := tex.get_size()
		s.offset = Vector2(-sz.x / 2.0, -sz.y)
		s.scale = Vector2.ONE * sc
		add_child(s)
	if col_size.length() > 0.1:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = col_size
		shape.shape = rect
		shape.position = Vector2(0, -10)
		add_child(shape)
	var label := Label.new()
	label.text = p_title
	label.position = Vector2(-90, p_label_y) # высота подписи — по размеру спрайта (main.gd)
	label.size = Vector2(180, 28)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(1, 0.95, 0.75))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(label)


func activate() -> void:
	if _game and _game.has_method("handle_interaction"):
		_game.handle_interaction(action_id)
