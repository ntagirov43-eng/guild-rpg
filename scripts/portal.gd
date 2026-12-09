extends Area2D
## Переход между зонами: игрок наступает на клетку перехода — main.gd меняет зону.

var target_zone := ""
var target_cell := Vector2i.ZERO

var _game: Node


func setup(game: Node, p_target_zone: String, p_target_cell: Vector2i, label_text: String) -> void:
	_game = game
	target_zone = p_target_zone
	target_cell = p_target_cell
	add_to_group("portals")
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 30.0
	shape.shape = circle
	add_child(shape)
	var label := Label.new()
	label.text = label_text
	label.position = Vector2(-110, -52)
	label.size = Vector2(220, 30)
	# Подпись — поверх спрайтов домов: мир на y-sort, дом (низ спрайта
	# ниже подписи) рисовался поверх середины подписи, и от
	# «Вход: дом Антонио» оставались только «В» и «о» по краям
	# (скриншоты 185/196). z 10 — выше домов и героя.
	label.z_index = 10
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color(1, 0.9, 0.55))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(label)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and _game and _game.has_method("request_zone_change"):
		_game.request_zone_change(target_zone, target_cell)
