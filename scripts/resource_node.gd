extends StaticBody2D
## Ресурсный узел: дерево, камень, руда, травы, ягоды, кристаллы, золотая руда.
## Интеграционный проход: добыча идёт через main.try_gather_node —
## GatheringRules проверяет инструмент (нет инструмента — узел не бьётся,
## игрок видит причину), выход считает yield_count, а ZoneState запоминает
## сбор по spawn_id (узел не воскресает при пересборке зоны до следующего дня).

var kind := "wood" # id ресурса в Inventory
var node_type := "wood_node" # тип узла для GatheringRules
var spawn_id := "" # стабильный id спавна для ZoneState
var yield_amount := 2 # запасной выход, если у main нет try_gather_node
var hits_left := 3
var total_hits := 3
var is_depleted := false

var _sprite: Sprite2D
var _full_scale := 1.0
var _game: Node

const KIND_NAMES := {
	"wood": "дерева", "stone": "камня", "ore": "железной руды",
	"herb": "целебной травы", "berry": "ягод", "crystal": "кристаллов",
	"gold_ore": "золотой руды",
}


func setup(game: Node, p_kind: String, tex: Texture2D, sc: float, yield_amt: int, hits: int, tint := Color.WHITE, p_node_type := "", p_spawn_id := "") -> void:
	_game = game
	kind = p_kind
	node_type = p_node_type if p_node_type != "" else (p_kind + "_node" if p_kind != "ore" else "ore_rock")
	spawn_id = p_spawn_id
	yield_amount = yield_amt
	hits_left = hits
	total_hits = hits
	_full_scale = sc
	_sprite = Sprite2D.new()
	_sprite.texture = tex
	_sprite.centered = false
	_sprite.modulate = tint
	var sz := tex.get_size()
	_sprite.offset = Vector2(-sz.x / 2.0, -sz.y)
	_sprite.scale = Vector2.ONE * sc
	add_child(_sprite)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 16.0
	shape.shape = circle
	shape.position = Vector2(0, -8)
	add_child(shape)
	add_to_group("resource_nodes")


func hit() -> void:
	if is_depleted:
		return
	if _game and _game.has_method("try_gather_node"):
		_game.try_gather_node(self)
		return
	_legacy_hit()


## Один засчитанный удар инструментом (вызывает main после проверки правил).
func apply_hit() -> void:
	if is_depleted:
		return
	hits_left -= 1
	if _game and _game.has_method("play_gather_sound"):
		_game.play_gather_sound(kind)
	if hits_left <= 0:
		is_depleted = true
		queue_free()
	else:
		var k := 0.55 + 0.45 * float(hits_left) / float(total_hits)
		_sprite.scale = Vector2.ONE * _full_scale * k


func _legacy_hit() -> void:
	hits_left -= 1
	if _game and _game.has_method("play_gather_sound"):
		_game.play_gather_sound(kind)
	if hits_left <= 0:
		is_depleted = true
		if _game:
			_game.add_resource(kind, yield_amount)
			_game.show_message("Добыто: +%d %s" % [yield_amount, KIND_NAMES.get(kind, kind)])
		queue_free()
	else:
		var k := 0.55 + 0.45 * float(hits_left) / float(total_hits)
		_sprite.scale = Vector2.ONE * _full_scale * k
