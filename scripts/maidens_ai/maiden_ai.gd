class_name MaidenAI
extends RefCounted

## Офлайн-интеллект взаимодействия лесных дев (Этап А):
## - маршруты 3–4 свободные точки рядом с домашней клеткой через Steering.snap_free;
## - паузы, оглядка по сторонам, остановка и разворот к игроку (зону не покидают);
## - бой Луны ТОЛЬКО с shadow_hound (Сильвия и Аурелия не дерутся; мирных и игрока не трогают);
## - выбор первой реплики по последнему факту MaidenMemory + реакции на HP/ранг/сюжет/молитву;
## - исполнение белого списка action для Этапа Б: stay, walk_to, follow_player, attack_wolf, bless.

const Data := preload("res://scripts/forest_maidens_data.gd")

const WALK_SPEED: float = 46.0
const LOOK_AT_PLAYER_RADIUS: float = 84.0
const FOLLOW_STOP_RADIUS: float = 58.0
const FOLLOW_MAX_FROM_HOME_PX: float = 280.0
const FOLLOW_DURATION_SEC: float = 18.0

const LUNA_AGGRO_RADIUS: float = 190.0
const LUNA_LEASH_RADIUS: float = 280.0
const LUNA_CHASE_SPEED: float = 78.0
const LUNA_ATTACK_RANGE: float = 46.0
const LUNA_ATTACK_CD: float = 1.15
const LUNA_DAMAGE: int = 16

const ROUTE_OFFSETS: Dictionary = {
	"sylvia": [Vector2i(0, 0), Vector2i(3, 1), Vector2i(1, -3), Vector2i(-3, -1)],
	"luna": [Vector2i(0, 0), Vector2i(4, 1), Vector2i(2, 4), Vector2i(-2, 3)],
	"aurelia": [Vector2i(0, 0), Vector2i(3, 2), Vector2i(-2, 3), Vector2i(-2, -2)],
}

const ALLOWED_ACTIONS: Array[String] = ["stay", "walk_to", "follow_player", "attack_wolf", "bless"]

var _actors: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


func clear() -> void:
	_actors.clear()


func register_actor(game: Node, maiden_id: String, zone_id: String, node: Node2D, sprite: Sprite2D, is_indoor: bool = false) -> void:
	var cfg: Dictionary = Data.MAIDENS[maiden_id]
	var home_cell: Vector2i = Vector2i(cfg.get("house_cell", Vector2i(8, 5))) if is_indoor else Vector2i(cfg["cell"])
	var waypoints: Array[Vector2i] = [home_cell] if is_indoor else _build_waypoints(zone_id, maiden_id, home_cell)
	_actors[maiden_id] = {
		"id": maiden_id,
		"zone": zone_id,
		"node": node,
		"sprite": sprite,
		"steering": Steering.new(),
		"home_pos": _cell_to_world(game, home_cell),
		"waypoints": waypoints,
		"wp_idx": 0,
		"wait": _rng.randf_range(1.2, 3.0),
		"look_cd": _rng.randf_range(1.4, 2.8),
		"dir": Vector2.DOWN,
		"attack_cd": 0.0,
		"mode": "stay" if is_indoor else "patrol",
		"mode_timer": 0.0,
		"forced_wp": -1,
		"indoor": is_indoor,
	}


## Обида после удара: дева уходит к домашней клетке (waypoint 0) и перестаёт следовать за игроком.
func retreat_home(maiden_id: String) -> void:
	if not _actors.has(maiden_id):
		return
	var st: Dictionary = _actors[maiden_id]
	st["mode"] = "walk_to"
	st["forced_wp"] = 0
	st["mode_timer"] = 18.0


func get_waypoint_count(maiden_id: String) -> int:
	return Array(_actors[maiden_id]["waypoints"]).size() if _actors.has(maiden_id) else 0


func get_actor_pos(maiden_id: String) -> Vector2:
	if not _actors.has(maiden_id):
		return Vector2.ZERO
	var node := _actors[maiden_id].get("node") as Node2D
	return node.global_position if (node != null and is_instance_valid(node)) else Vector2.ZERO


func get_nearby_summary(game: Node, maiden_id: String) -> String:
	if not _actors.has(maiden_id):
		return "тихо"
	var st: Dictionary = _actors[maiden_id]
	var node := st.get("node") as Node2D
	if node == null or not is_instance_valid(node):
		return "тихо"
	var parts: Array[String] = []
	var player := game.get("player") as Node2D
	if player != null and is_instance_valid(player):
		parts.append("игрок в %d px" % int(node.global_position.distance_to(player.global_position)))
	if _find_nearest_wolf(game, node.global_position, Vector2(st["home_pos"]), LUNA_AGGRO_RADIUS + 80.0) != null:
		parts.append("рядом теневая гончая")
	return ", ".join(parts) if not parts.is_empty() else "на опушке тихо"


func tick(game: Node, delta: float) -> void:
	if game == null or bool(game.get("ui_open")):
		return
	var cur_zone: String = String(game.get("current_zone"))
	var player := game.get("player") as Node2D

	for mid_var: Variant in _actors.keys():
		var mid: String = String(mid_var)
		var st: Dictionary = _actors[mid_var]
		if String(st["zone"]) != cur_zone:
			continue
		var node := st.get("node") as Node2D
		if node == null or not is_instance_valid(node):
			continue
		var spr := st.get("sprite") as Sprite2D
		st["attack_cd"] = maxf(0.0, float(st["attack_cd"]) - delta)

		if float(st["mode_timer"]) > 0.0:
			st["mode_timer"] = maxf(0.0, float(st["mode_timer"]) - delta)
			if float(st["mode_timer"]) <= 0.0:
				st["mode"] = "patrol"
				st["forced_wp"] = -1

		# Только Луна атакует, и только shadow_hound.
		if mid == "luna":
			var wolf := _find_nearest_wolf(game, node.global_position, Vector2(st["home_pos"]), LUNA_AGGRO_RADIUS)
			if wolf != null:
				_tick_luna_combat(game, st, node, spr, wolf, delta)
				continue
			elif String(st["mode"]) == "attack_wolf":
				st["mode"] = "patrol"

		if String(st["mode"]) == "follow_player" and player != null and is_instance_valid(player):
			var dist_p: float = node.global_position.distance_to(player.global_position)
			var dist_home: float = player.global_position.distance_to(Vector2(st["home_pos"]))
			if dist_home <= FOLLOW_MAX_FROM_HOME_PX and dist_p > FOLLOW_STOP_RADIUS:
				_move_towards(game, st, node, spr, player.global_position, WALK_SPEED * 1.15, delta)
			else:
				_face_towards(spr, player.global_position - node.global_position)
			continue

		if player != null and is_instance_valid(player) and node.global_position.distance_to(player.global_position) <= LOOK_AT_PLAYER_RADIUS:
			_face_towards(spr, player.global_position - node.global_position)
			continue

		if String(st["mode"]) == "stay":
			_tick_look_around(st, spr, delta)
			continue

		var wps: Array = st["waypoints"]
		if wps.size() < 2:
			_tick_look_around(st, spr, delta)
			continue

		var target_idx: int = (int(st["forced_wp"]) if int(st["forced_wp"]) >= 0 else int(st["wp_idx"])) % wps.size()
		var target_pos: Vector2 = _cell_to_world(game, Vector2i(wps[target_idx]))

		if int(st["forced_wp"]) < 0 and float(st["wait"]) > 0.0:
			st["wait"] = float(st["wait"]) - delta
			_tick_look_around(st, spr, delta)
			continue

		if node.global_position.distance_to(target_pos) <= 8.0:
			if int(st["forced_wp"]) >= 0:
				st["forced_wp"] = -1
				st["mode"] = "stay"
				st["mode_timer"] = 5.0
			else:
				st["wp_idx"] = (int(st["wp_idx"]) + 1) % wps.size()
				st["wait"] = _rng.randf_range(2.5, 5.2)
			continue

		_move_towards(game, st, node, spr, target_pos, WALK_SPEED, delta)


func execute_action(maiden_id: String, action: String, waypoint_idx: int, game: Node) -> String:
	if not ALLOWED_ACTIONS.has(action) or not _actors.has(maiden_id):
		return "stay"
	var st: Dictionary = _actors[maiden_id]
	match action:
		"stay":
			st["mode"] = "stay"
			st["mode_timer"] = 6.0
			return "stay"
		"walk_to":
			var wps: Array = st["waypoints"]
			if waypoint_idx >= 0 and waypoint_idx < wps.size():
				st["mode"] = "walk_to"
				st["forced_wp"] = waypoint_idx
				st["mode_timer"] = 14.0
				return "walk_to"
			return "stay"
		"follow_player":
			st["mode"] = "follow_player"
			st["mode_timer"] = FOLLOW_DURATION_SEC
			return "follow_player"
		"attack_wolf":
			if maiden_id != "luna":
				return "stay"
			var node := st.get("node") as Node2D
			if node != null and is_instance_valid(node) \
					and _find_nearest_wolf(game, node.global_position, Vector2(st["home_pos"]), LUNA_AGGRO_RADIUS + 60.0) != null:
				st["mode"] = "attack_wolf"
				st["mode_timer"] = 10.0
				return "attack_wolf"
			return "stay"
		"bless":
			return "bless"
	return "stay"


func build_dialogue_lines(
	game: Node,
	maiden_id: String,
	memory: MaidenMemory,
	trust: int,
	blessed_today: bool,
	chat_idx: int
) -> Array:
	var cfg: Dictionary = Data.MAIDENS[maiden_id]
	var lines: Array = []

	var hp: int = int(game.get("player_hp")) if game != null else 100
	var max_hp: int = maxi(1, int(game.get("player_max_hp")) if game != null else 100)
	if float(hp) / float(max_hp) <= 0.45:
		lines.append(_low_hp_line(maiden_id, trust >= 1 and not blessed_today))

	var last_fact: Dictionary = memory.get_last_fact(maiden_id)
	if not last_fact.is_empty():
		lines.append(_format_fact_line(maiden_id, String(last_fact.get("text", "")), int(last_fact.get("day", 1))))

	var chats: Array = cfg["chats"]
	if not chats.is_empty():
		var pack: Array = chats[chat_idx % chats.size()]
		if lines.is_empty():
			return pack.duplicate(true)
		lines.append(Dictionary(pack[pack.size() - 1]).duplicate(true))
	return lines


func _low_hp_line(maiden_id: String, can_bless: bool) -> Dictionary:
	match maiden_id:
		"sylvia":
			return {"mood": "serious", "text": "Ох, ты весь в царапинах! Подойди ближе — я прямо сейчас дам тебе Благословение дубравы." if can_bless else "Ох, ты сильно ранен... Отдохни в тени дубравы и выпей целебное зелье."}
		"luna":
			return {"mood": "alert", "text": "Эй, ты еле на ногах держишься! Присядь к моему привалу — перевяжем раны и подкрепишься." if can_bless else "Эй, ты сильно потрёпан! Не лезь сейчас в стаю гончих, переведи дух."}
		_:
			return {"mood": "serious", "text": "Твой огонёк совсем ослаб... Позволь укрыть твои раны Светом крыльев сумерек." if can_bless else "Ты тяжело ранен... Не иди глубже в рощу, пока не залечишь раны."}


func _format_fact_line(maiden_id: String, fact_text: String, fact_day: int) -> Dictionary:
	var low: String = fact_text.to_lower()
	if low.contains("ранг") or low.contains("сюжет") or low.contains("жнец"):
		match maiden_id:
			"sylvia": return {"mood": "happy", "text": "Ветер принёс добрую весть (день %d): ты %s! Поздравляю — дубрава гордится тобой." % [fact_day, fact_text]}
			"luna": return {"mood": "happy", "text": "Слышала новости (день %d) — ты %s! Вот это хватка, поздравляю!" % [fact_day, fact_text]}
			_: return {"mood": "happy", "text": "Кристаллы рощи откликнулись на твой путь (день %d): ты %s. Поздравляю!" % [fact_day, fact_text]}
	if low.contains("молитв"):
		match maiden_id:
			"sylvia": return {"mood": "shy", "text": "Лес чувствовал, как в день %d ты %s. После такого даже корни дышат спокойнее." % [fact_day, fact_text]}
			"luna": return {"mood": "curious", "text": "Говорят, в день %d ты %s. Хорошая привычка перед вылазкой." % [fact_day, fact_text]}
			_: return {"mood": "neutral", "text": "Я ощутила тёплый отсвет, когда в день %d ты %s." % [fact_day, fact_text]}
	if low.contains("подарил"):
		match maiden_id:
			"sylvia": return {"mood": "happy", "text": "Я всё помню — в день %d ты %s. Дубрава бережёт твой дар." % [fact_day, fact_text]}
			"luna": return {"mood": "wink", "text": "Помню, как в день %d ты %s — отличный подгон! Принёс ещё что-то с охоты?" % [fact_day, fact_text]}
			_: return {"mood": "shy", "text": "Я не забыла, как в день %d ты %s. Он до сих пор лежит на моём столе." % [fact_day, fact_text]}
	if low.contains("гонч"):
		return {"mood": "wink", "text": "Помнишь, как в день %d мы %s? Хорошая была охота — держи клинок наготове!" % [fact_day, fact_text]}
	match maiden_id:
		"sylvia": return {"mood": "neutral", "text": "Дубрава помнит: в день %d ты %s. Рада снова видеть тебя." % [fact_day, fact_text]}
		"luna": return {"mood": "curious", "text": "Не забыла про день %d: ты %s. Что сегодня по планам?" % [fact_day, fact_text]}
		_: return {"mood": "neutral", "text": "Я записала в память рощи (день %d): ты %s." % [fact_day, fact_text]}


func _tick_luna_combat(game: Node, st: Dictionary, node: Node2D, spr: Sprite2D, wolf: Node2D, delta: float) -> void:
	var to_wolf: Vector2 = wolf.global_position - node.global_position
	_face_towards(spr, to_wolf)
	if to_wolf.length() > LUNA_ATTACK_RANGE:
		_move_towards(game, st, node, spr, wolf.global_position, LUNA_CHASE_SPEED, delta)
		return
	if float(st["attack_cd"]) > 0.0:
		return
	st["attack_cd"] = LUNA_ATTACK_CD
	wolf.take_damage(LUNA_DAMAGE, node.global_position)
	if spr != null and is_instance_valid(spr):
		var orig_pos: Vector2 = spr.position
		var tw := node.create_tween()
		tw.tween_property(spr, "position", orig_pos + to_wolf.normalized() * 6.0, 0.07)
		tw.tween_property(spr, "position", orig_pos, 0.11)


func _find_nearest_wolf(game: Node, from_pos: Vector2, home_pos: Vector2, radius: float) -> Node2D:
	if game == null or game.get_tree() == null:
		return null
	var best: Node2D = null
	var best_d: float = radius
	for m_var: Variant in game.get_tree().get_nodes_in_group("monsters"):
		var m := m_var as Node2D
		if m == null or not is_instance_valid(m) or bool(m.get("is_dead")):
			continue
		if String(m.get("monster_id")) != "shadow_hound":
			continue
		if m.global_position.distance_to(home_pos) > LUNA_LEASH_RADIUS:
			continue
		var d: float = from_pos.distance_to(m.global_position)
		if d <= best_d:
			best_d = d
			best = m
	return best


func _move_towards(game: Node, st: Dictionary, node: Node2D, spr: Sprite2D, target_pos: Vector2, spd: float, delta: float) -> void:
	var steering: Steering = st["steering"]
	var my_cell: Vector2i = Steering.world_to_cell(node.global_position)
	var target_cell: Vector2i = Steering.world_to_cell(target_pos)
	var dir: Vector2 = steering.next_dir(my_cell, target_cell, Vector2(st["dir"]), node.global_position)
	if dir.length_squared() < 0.01:
		dir = (target_pos - node.global_position).normalized()
	var next_pos: Vector2 = node.global_position + dir * spd * delta
	var zone_size: Vector2i = MapLayout.ZONE_SIZES.get(String(st["zone"]), Vector2i(96, 72))
	var next_cell := Vector2i(int(floor(next_pos.x / 32.0)), int(floor(next_pos.y / 32.0)))
	if next_cell.x < 2 or next_cell.y < 2 or next_cell.x >= zone_size.x - 2 or next_cell.y >= zone_size.y - 2:
		return
	var walls: Dictionary = game.get("_grid_walls") if game.get("_grid_walls") is Dictionary else {}
	if walls.has(next_cell) and next_cell != my_cell:
		st["wp_idx"] = (int(st["wp_idx"]) + 1) % maxi(1, Array(st["waypoints"]).size())
		st["wait"] = 1.0
		return
	st["dir"] = dir
	node.global_position = next_pos
	steering.report_motion(node.global_position, delta, spd)
	_face_towards(spr, dir)


func _tick_look_around(st: Dictionary, spr: Sprite2D, delta: float) -> void:
	st["look_cd"] = float(st["look_cd"]) - delta
	if float(st["look_cd"]) <= 0.0:
		st["look_cd"] = _rng.randf_range(1.8, 3.6)
		if spr != null and is_instance_valid(spr):
			spr.flip_h = not spr.flip_h


func _face_towards(spr: Sprite2D, dir: Vector2) -> void:
	if spr == null or not is_instance_valid(spr) or absf(dir.x) < 0.05:
		return
	spr.flip_h = dir.x < 0.0


func _build_waypoints(zone_id: String, maiden_id: String, home_cell: Vector2i) -> Array[Vector2i]:
	var offsets: Array = ROUTE_OFFSETS.get(maiden_id, [Vector2i(0, 0), Vector2i(2, 1), Vector2i(-2, 1)])
	var zone_size: Vector2i = MapLayout.ZONE_SIZES.get(zone_id, Vector2i(96, 72))
	var out: Array[Vector2i] = []
	for off_var: Variant in offsets:
		var cand: Vector2i = home_cell + Vector2i(off_var)
		cand.x = clampi(cand.x, 2, zone_size.x - 3)
		cand.y = clampi(cand.y, 2, zone_size.y - 3)
		var snapped: Vector2i = Steering.snap_free(cand, 4)
		if snapped == Steering.NO_CELL:
			snapped = cand
		if not out.has(snapped):
			out.append(snapped)
	if out.is_empty():
		out.append(home_cell)
	return out


func _cell_to_world(game: Node, cell: Vector2i) -> Vector2:
	return Vector2(game.cell_center(cell)) if (game != null and game.has_method("cell_center")) else Vector2(cell.x * 32 + 16, cell.y * 32 + 16)
