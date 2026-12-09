class_name SocialVillageLife
extends Node

## Социальная система (дружба 0..100, подарки, слухи, дружеская помощь)
## + контроллер живого движения жителей по дорогам Осколья с облачками разговоров.
##
## Интеграция с ResidentLife (часть 3, 2026-12-07): жителей НЕ спавним заново —
## водим те же узлы из main._life_actors. Тик водит ТОЛЬКО актёров, чей
## reply.activity — post/patrol (уличный план) и кто не прерван диалогом;
## для каждого ведомого ставит actor["social_driving"] = true, для остальных —
## false; main._process_life_actors пропускает ведомых. Ночью, вне деревни,
## при открытом окне, при go_home/go_out/sleep и при прерывании разговором
## тик никого не водит — всё ведёт ResidentLife.
##
## Маршруты — живые MapLayout.get_npc_routes("village") (post + waypoints +
## wait_sec); ResidentLife кормит теми же данными свой _street_stop, поэтому
## цель соц-тика и цель расписания — точки одного маршрута. Если житель
## простоит без прогресса к цели расписания ~12 с (приветствие, ожидание),
## ResidentLife сам пропускает свою точку (_on_stuck) — без телепорта
## (телепорт только для не-уличных планов).

const MAX_TRUST: int = 100
const WALK_SPEED: float = 52.0 # как у _process_life_actors в main.gd
const GREET_RADIUS: float = 78.0
const NEIGHBOR_CHAT_RADIUS: float = 98.0

const TRUST_TIERS: Array[Dictionary] = [
	{"min": 0, "title": "Незнакомец"},
	{"min": 20, "title": "Знакомый"},
	{"min": 45, "title": "Свой человек"},
	{"min": 75, "title": "Друг"},
	{"min": 95, "title": "Близкий соратник"},
]

## Профили всех 7 NPC: подарки, ежедневная помощь с 45+ дружбы и реплики.
## Все id подарков и помощи — живые предметы (проверено по scripts/data.gd).
const PROFILES: Dictionary = {
	"marta": {
		"gifts": ["berry", "crystal", "herb"],
		"favor_title": "Походный свёрток Марты",
		"favor_item": "berry", "favor_count": 3, "favor_heal": 0, "favor_gp": 0,
		"work_lines": ["Свежие припасы — налетай!", "Надо сверить учётную книгу...", "Сегодня хороший день для торга."],
		"greetings": ["Привет, Антонио! Заглядывай к прилавку.", "Рада тебя видеть, Антонио!"],
	},
	"tom": {
		"gifts": ["wood", "stone", "leather"],
		"favor_title": "Запасной факел от Тома",
		"favor_item": "torch_resin", "favor_count": 2, "favor_heal": 0, "favor_gp": 0,
		"work_lines": ["Где ж мой рубанок...", "Сосна из восточного леса — крепкая!", "Поправлю крыльцо к вечеру."],
		"greetings": ["Здорово, Антонио! Топор держит заточку?", "Эй, сосед! Заходи в мастерскую."],
	},
	"anna": {
		"gifts": ["herb", "berry", "crawler_gland"],
		"favor_title": "Травяной отвар Анны",
		"favor_item": "herb", "favor_count": 1, "favor_heal": 45, "favor_gp": 0,
		"work_lines": ["Отвар почти закипел...", "Свежий лист мяты и лесная ягода.", "Надо собрать травы до заката."],
		"greetings": ["Береги себя, Антонио.", "Как твои раны? Загляни, если устал."],
	},
	"oleg": {
		"gifts": ["ore", "crystal", "golem_core"],
		"favor_title": "Слиток руды из кузни Олега",
		"favor_item": "ore", "favor_count": 2, "favor_heal": 0, "favor_gp": 0,
		"work_lines": ["Горн хорошо разгорается!", "Сталь любит терпение и молот.", "Эх, бывало, руда с третьего яруса шла — лучшая..."],
		"greetings": ["Крепкой руки, Антонио!", "Клинок не затупился? Неси — подправлю."],
	},
	"boris": {
		"gifts": ["leather", "hound_fang", "hound_meat"],
		"favor_title": "Запасная кожа от Бориса",
		"favor_item": "leather", "favor_count": 1, "favor_heal": 0, "favor_gp": 0,
		"work_lines": ["На северном тракте тихо.", "Обход по периметру — дело святое.", "Гончие сегодня не подходили."],
		"greetings": ["Здравия, Антонио! Дорога чиста.", "Приятно видеть надёжного бойца."],
	},
	"edward": {
		"gifts": ["gold_ore", "stalker_claw", "miner_lamp"],
		"favor_title": "Рекомендация главы гильдии",
		"favor_item": "", "favor_count": 0, "favor_heal": 0, "favor_gp": 15,
		"work_lines": ["Контракты ждут своего героя."],
		"greetings": ["Добро пожаловать в зал гильдии, Антонио."],
	},
	"elder": {
		"gifts": ["berry", "stew_hunter", "herb"],
		"favor_title": "Благословение старосты Фёдора",
		"favor_item": "herb", "favor_count": 2, "favor_heal": 25, "favor_gp": 0,
		"work_lines": ["Спокойно нынче в Осколье...", "Фонтан журчит — сердце радуется.", "Надо проведать кузницу и площадь."],
		"greetings": ["Здравствуй, Антонио, сынок!", "Рад тебя видеть на улицах деревни."],
	},
}

## Мини-диалоги соседей, когда два жителя случайно встречаются на улице.
const NEIGHBOR_BANTER: Array[Dictionary] = [
	{"a": "oleg", "b": "marta", "line_a": "Марта, руда ещё не кончилась?", "line_b": "Для тебя всегда придержу, Олег!"},
	{"a": "boris", "b": "elder", "line_a": "Староста, на северном посту всё спокойно.", "line_b": "Спасибо за службу, Борис!"},
	{"a": "anna", "b": "tom", "line_a": "Том, не надрывай спину с брёвнами!", "line_b": "Да я аккуратно, Анна, честное слово!"},
	{"a": "marta", "b": "anna", "line_a": "Анна, твои зелья сегодня нарасхват.", "line_b": "Значит, ребята смелее ходят в лес!"},
	{"a": "boris", "b": "oleg", "line_a": "Олег, поправишь мне обод щита к вечеру?", "line_b": "Заноси в кузню, сделаю как новый!"},
	{"a": "elder", "b": "marta", "line_a": "Как торговля на площади, Марта?", "line_b": "Живее, чем когда-либо, Фёдор!"},
]

# Состояние социальной системы (сохраняется через Events)
var _trust: Dictionary = {}           # npc_id -> int (0..100)
var _gifted_day: Dictionary = {}      # npc_id -> int
var _favor_day: Dictionary = {}       # npc_id -> int
var _trade_gain_day: Dictionary = {}  # "npc:day" -> int (дневной кап +10 от торговли)

# Состояние живого движения по деревне
var _stroll_state: Dictionary = {}    # npc_id -> {idx, wait, dir, bubble_cd, greeted_cd}
var _banter_cd: float = 4.0
var _rng := RandomNumberGenerator.new()
var _events: Node = null
var _event_conns: Array = []  # [signal_name, Callable] — для чистой отписки в _exit_tree
var _routes: Dictionary = {} # живые маршруты MapLayout NPC_ROUTES["village"]


func _ready() -> void:
	_rng.randomize()
	_routes = MapLayout.get_npc_routes("village")
	_connect_events()


# ---------------------------------------------------------------- Социальный API
func get_trust(npc_id: String) -> int:
	return clampi(int(_trust.get(npc_id, 0)), 0, MAX_TRUST)


func get_tier_title(npc_id: String) -> String:
	var val: int = get_trust(npc_id)
	var title: String = "Незнакомец"
	for t: Dictionary in TRUST_TIERS:
		if val >= int(t["min"]):
			title = String(t["title"])
	return title


func add_trust(npc_id: String, delta: int) -> int:
	if not PROFILES.has(npc_id) or delta == 0:
		return get_trust(npc_id)
	var prev: int = get_trust(npc_id)
	var next_v: int = clampi(prev + delta, 0, MAX_TRUST)
	_trust[npc_id] = next_v
	if next_v != prev and _events != null and _events.has_signal(&"trust_changed"):
		_events.emit_signal(&"trust_changed", npc_id, next_v)
	return next_v


## Возвращает готовые социальные кнопки для вставки в main._resident_actions(npc_id).
## Работает в любой зоне (Эдвард — в guild_interior): зоне не зависит.
func build_social_actions(game: Node, npc_id: String) -> Array:
	if not PROFILES.has(npc_id):
		return []
	var out: Array = []
	var cfg: Dictionary = PROFILES[npc_id]
	var day: int = TimeSystem.get_day()
	var trust: int = get_trust(npc_id)

	# 1) Любимый подарок из сумки (1 раз в день, +15 дружбы)
	var gifted_today: bool = int(_gifted_day.get(npc_id, -1)) == day
	var best_gift: String = ""
	for g_var: Variant in cfg["gifts"]:
		var gid: String = String(g_var)
		if Inventory.get_count(gid) >= 1:
			best_gift = gid
			break
	if best_gift != "":
		var gname: String = String(Inventory.get_item_info(best_gift).get("name", best_gift))
		out.append({
			"label": "Подарить: %s — %s" % [gname, "подарок уже был сегодня" if gifted_today else "+15 к доверию"],
			"disabled": gifted_today or trust >= MAX_TRUST,
			"action": func() -> void:
				if Inventory.remove_item(best_gift, 1):
					_gifted_day[npc_id] = day
					add_trust(npc_id, 15)
					if game.has_method("show_message"):
						game.show_message("%s с радостью принял(а) %s! Доверие: %d/100 (%s)." % [
							NpcIdentity.get_display_name(npc_id), gname, get_trust(npc_id), get_tier_title(npc_id)]),
		})
	else:
		var fav_names: Array[String] = []
		for g_var: Variant in cfg["gifts"]:
			fav_names.append(String(Inventory.get_item_info(String(g_var)).get("name", String(g_var))))
		out.append({
			"label": "Подарок жителю — любит: %s" % ", ".join(fav_names),
			"disabled": true,
			"action": func() -> void: pass,
		})

	# 2) Дружеская помощь (открывается с ранга «Свой человек», 45+ дружбы, 1 раз в день)
	var favor_today: bool = int(_favor_day.get(npc_id, -1)) == day
	var unlocked: bool = trust >= 45
	out.append({
		"label": "%s — %s" % [
			String(cfg["favor_title"]),
			"нужно доверие 45+ (Свой человек)" if not unlocked else (
				"уже получено сегодня" if favor_today else "бесплатная помощь друга (1 раз/день)"),
		],
		"disabled": (not unlocked) or favor_today,
		"action": func() -> void:
			_favor_day[npc_id] = day
			var f_item: String = String(cfg["favor_item"])
			var f_cnt: int = int(cfg["favor_count"])
			if f_item != "" and f_cnt > 0:
				Inventory.add_item(f_item, f_cnt)
			var f_heal: int = int(cfg["favor_heal"])
			if f_heal > 0 and game.has_method("set_player_hp"):
				game.set_player_hp(int(game.get("player_hp")) + f_heal)
			var f_gp: int = int(cfg["favor_gp"])
			if f_gp > 0 and game.has_method("add_guild_points"):
				game.add_guild_points(f_gp)
			if game.has_method("show_message"):
				game.show_message("%s помог(ла) по-дружески: %s!" % [
					NpcIdentity.get_display_name(npc_id), String(cfg["favor_title"])]),
	})

	return out


# ---------------------------------------------------------------- Живое движение жителей в деревне
## Вызывать в main._process(delta) ДО _process_life_actors. Водит только
## актёров с reply.activity post/patrol; ведомым ставит
## actor["social_driving"] = true, остальным — false. Ночью, вне деревни,
## при открытом окне или выключенной ходьбе снимает все флаги и ничего не водит.
## Возвращает true, если тик активен (день в деревне, окна закрыты).
func tick_village_actors(game: Node, delta: float) -> bool:
	if game == null:
		return false
	var actors_var: Variant = game.get("_life_actors")
	if not (actors_var is Dictionary):
		return false
	var actors: Dictionary = actors_var
	if String(game.get("current_zone")) != "village":
		_clear_driving(actors)
		return false
	if bool(game.get("ui_open")) or not bool(game.get("npc_walk_enabled")):
		_clear_driving(actors)
		return false
	# Ночью оставляем управление ResidentLife (он уводит жителей по домам спать с Zzz).
	if TimeSystem.get_phase_name() == &"night":
		_clear_driving(actors)
		return false

	var focus_npc: String = String(game.get("_life_focus"))
	var player := game.get("player") as Node2D

	_banter_cd = maxf(0.0, _banter_cd - delta)

	for npc_var: Variant in actors.keys():
		var npc_id: String = String(npc_var)
		var actor: Dictionary = actors[npc_var]
		var node := actor.get("node") as Node2D
		if node == null or not is_instance_valid(node):
			actor["social_driving"] = false
			continue
		var zzz := actor.get("zzz") as Label
		# Ведём только уличный план; go_home/go_out/sleep/interrupted и
		# прерванный разговором житель остаются за _process_life_actors.
		var reply: Dictionary = actor.get("reply", {})
		var activity: String = String(reply.get("activity", ""))
		if activity != "post" and activity != "patrol":
			actor["social_driving"] = false
			continue
		if npc_id == focus_npc and game.has_method("_any_window_open") and bool(game._any_window_open()):
			actor["social_driving"] = false
			continue
		actor["social_driving"] = true
		if zzz != null:
			zzz.visible = false

		var route: Dictionary = _routes.get(npc_id, {})
		var waypoints: Array = route.get("waypoints", [])
		if waypoints.size() < 2:
			_play_npc_anim(node, String(actor.get("face", "down")), false)
			continue
		var wait_sec: float = float(route.get("wait_sec", 4.0))

		var st: Dictionary = _ensure_stroll_state(npc_id, node, waypoints)
		st["bubble_cd"] = maxf(0.0, float(st["bubble_cd"]) - delta)
		st["greeted_cd"] = maxf(0.0, float(st["greeted_cd"]) - delta)

		# Игрок подошёл вплотную — житель останавливается и смотрит на Антонио
		if player != null and node.global_position.distance_to(player.global_position) <= GREET_RADIUS:
			var face_p: String = _vec_to_face(player.global_position - node.global_position)
			actor["face"] = face_p
			_play_npc_anim(node, face_p, false)
			if float(st["greeted_cd"]) <= 0.0 and float(st["bubble_cd"]) <= 0.0:
				st["greeted_cd"] = 24.0
				st["bubble_cd"] = 7.0
				var greets: Array = PROFILES.get(npc_id, {}).get("greetings", [])
				if not greets.is_empty():
					_spawn_speech_bubble(node, String(greets[_rng.randi() % greets.size()]))
			continue

		if float(st["wait"]) > 0.0:
			st["wait"] = float(st["wait"]) - delta
			_play_npc_anim(node, String(actor.get("face", "down")), false)
			if float(st["bubble_cd"]) <= 0.0 and _rng.randf() < 0.015:
				st["bubble_cd"] = _rng.randf_range(16.0, 28.0)
				var wlines: Array = PROFILES.get(npc_id, {}).get("work_lines", [])
				if not wlines.is_empty():
					_spawn_speech_bubble(node, String(wlines[_rng.randi() % wlines.size()]))
			continue

		var target_cell: Vector2i = waypoints[int(st["idx"]) % waypoints.size()]
		var target_pos: Vector2 = game.cell_center(target_cell) if game.has_method("cell_center") else Vector2(target_cell.x * 32 + 16, target_cell.y * 32 + 16)

		if node.global_position.distance_to(target_pos) <= 8.0:
			st["idx"] = (int(st["idx"]) + 1) % waypoints.size()
			st["wait"] = wait_sec * _rng.randf_range(0.8, 1.4)
			_play_npc_anim(node, String(actor.get("face", "down")), false)
			continue

		var steering: Steering = actor["steering"]
		var my_cell: Vector2i = Steering.world_to_cell(node.global_position)
		var dir: Vector2 = steering.next_dir(my_cell, target_cell, Vector2(st["dir"]), node.global_position)
		if dir.length_squared() < 0.01:
			dir = (target_pos - node.global_position).normalized()
		st["dir"] = dir
		node.global_position += dir * WALK_SPEED * delta
		steering.report_motion(node.global_position, delta, WALK_SPEED)
		var face: String = _vec_to_face(dir)
		actor["face"] = face
		_play_npc_anim(node, face, true)

	# Случайные мини-диалоги между двумя встретившимися жителями
	if _banter_cd <= 0.0:
		_try_neighbor_banter(actors)

	return true


func _clear_driving(actors: Dictionary) -> void:
	for npc_var: Variant in actors.keys():
		var actor: Dictionary = actors[npc_var]
		actor["social_driving"] = false


func _try_neighbor_banter(actors: Dictionary) -> void:
	for pair: Dictionary in NEIGHBOR_BANTER:
		var a_id: String = String(pair["a"])
		var b_id: String = String(pair["b"])
		if not actors.has(a_id) or not actors.has(b_id):
			continue
		var na := actors[a_id].get("node") as Node2D
		var nb := actors[b_id].get("node") as Node2D
		if na == null or nb == null or not is_instance_valid(na) or not is_instance_valid(nb):
			continue
		if na.global_position.distance_to(nb.global_position) <= NEIGHBOR_CHAT_RADIUS:
			_banter_cd = 26.0
			_spawn_speech_bubble(na, String(pair["line_a"]), 3.2)
			var tw := create_tween()
			tw.tween_interval(1.6)
			tw.tween_callback(func() -> void:
				if is_instance_valid(nb):
					_spawn_speech_bubble(nb, String(pair["line_b"]), 3.2))
			return


func _spawn_speech_bubble(target_node: Node2D, text: String, duration: float = 3.2) -> void:
	var old := target_node.get_node_or_null("SpeechBubble")
	if old != null:
		# free() сразу, а не queue_free(): старый bubble висит ребёнком
		# до конца кадра, и add_child переименовал бы новый bubble
		# (SpeechBubble@2) — тогда get_node("SpeechBubble") его не находит.
		# Вызов идёт из тика, не из сигнала самого bubble — безопасно.
		old.free()

	var bubble := PanelContainer.new()
	bubble.name = "SpeechBubble"
	bubble.z_index = 45
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.98, 1.0, 0.94)
	sb.border_color = Color(0.22, 0.62, 0.95, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	bubble.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.08, 0.12, 0.22))
	bubble.add_child(lbl)

	target_node.add_child(bubble)
	bubble.resized.connect(func() -> void:
		if is_instance_valid(bubble):
			bubble.position = Vector2(-bubble.size.x * 0.5, -118.0))
	bubble.position = Vector2(-70.0, -118.0)

	bubble.modulate.a = 0.0
	var tw := bubble.create_tween()
	tw.tween_property(bubble, "modulate:a", 1.0, 0.18)
	tw.tween_interval(duration)
	tw.tween_property(bubble, "modulate:a", 0.0, 0.30)
	tw.tween_callback(bubble.queue_free)


func _ensure_stroll_state(npc_id: String, node: Node2D, waypoints: Array) -> Dictionary:
	if not _stroll_state.has(npc_id):
		# Старт — с ближайшей точки маршрута, чтобы житель не шёл через всю деревню.
		var best_idx := 0
		var best_d := INF
		for i in waypoints.size():
			var wp := Vector2(Vector2i(waypoints[i]).x * 32 + 16, Vector2i(waypoints[i]).y * 32 + 16)
			var d := node.global_position.distance_to(wp)
			if d < best_d:
				best_d = d
				best_idx = i
		_stroll_state[npc_id] = {
			"idx": best_idx,
			"wait": _rng.randf_range(0.5, 2.2),
			"dir": Vector2.DOWN,
			"bubble_cd": _rng.randf_range(4.0, 11.0),
			"greeted_cd": 0.0,
		}
	return _stroll_state[npc_id]


func _vec_to_face(v: Vector2) -> String:
	if absf(v.x) > absf(v.y):
		return "right" if v.x > 0.0 else "left"
	return "down" if v.y >= 0.0 else "up"


func _play_npc_anim(node: Node2D, face: String, walking: bool) -> void:
	var spr := node.get("anim_sprite") as AnimatedSprite2D
	if spr == null or spr.sprite_frames == null:
		return
	var anim: String = ("walk_" if walking else "idle_") + face
	if spr.sprite_frames.has_animation(anim) and spr.animation != anim:
		spr.play(anim)


# ---------------------------------------------------------------- Подписки пульта Events и сейв
func _exit_tree() -> void:
	if _events == null or not is_instance_valid(_events):
		return
	for pair: Array in _event_conns:
		if _events.is_connected(pair[0], pair[1]):
			_events.disconnect(pair[0], pair[1])
	_event_conns.clear()


func _safe_connect(sig: StringName, cb: Callable) -> void:
	if _events != null and _events.has_signal(sig) and not _events.is_connected(sig, cb):
		_events.connect(sig, cb)
		_event_conns.append([sig, cb])


func _connect_events() -> void:
	_events = get_node_or_null("/root/Events")
	if _events == null:
		return
	_safe_connect(&"item_bought", _on_item_bought)
	_safe_connect(&"item_sold", _on_item_sold)
	_safe_connect(&"craft_completed", _on_craft_completed)
	_safe_connect(&"quest_completed", _on_quest_completed)
	_safe_connect(&"story_quest_completed", _on_story_quest_completed)
	_safe_connect(&"save_collect", _on_save_collect)
	_safe_connect(&"load_apply", _on_load_apply)


func _on_item_bought(mid: String, _item: String, _p: int) -> void:
	_add_trade_trust(mid, 2)


func _on_item_sold(mid: String, _item: String, _p: int) -> void:
	_add_trade_trust(mid, 1)


func _on_quest_completed(_qid: String, _rew: Dictionary) -> void:
	add_trust("edward", 4)


func _on_story_quest_completed(qid: String, _rew: Dictionary) -> void:
	# Сценарий, части 1–3: +8 всем жителям — только за СЮЖЕТНЫЕ квесты.
	# main зеркалит сюда завершение ЛЮБОГО задания StoryQuests, а побочных
	# (job/leg/sq) 44 шт.: без фильтра они мгновенно прокачали бы всех до 100.
	# У story_01..10 ключа "category" нет — по умолчанию "story".
	if String(StoryQuests.get_quest(qid).get("category", "story")) != "story":
		return
	for nid: String in PROFILES.keys():
		add_trust(nid, 8)


func _on_save_collect(bucket: Dictionary) -> void:
	bucket["social_village"] = save_data()


func _on_load_apply(bucket: Dictionary) -> void:
	if bucket.has("social_village"):
		load_data(Dictionary(bucket["social_village"]))


func _on_craft_completed(_recipe_id: String, station: StringName, _result: Dictionary) -> void:
	match String(station):
		"workbench":
			add_trust("tom", 2)
		"alchemy":
			add_trust("anna", 2)
		"forge":
			add_trust("oleg", 2)


func _add_trade_trust(npc_id: String, amount: int) -> void:
	var key := "%s:%d" % [npc_id, TimeSystem.get_day()]
	var used: int = int(_trade_gain_day.get(key, 0))
	if used >= 10:
		return
	var grant: int = mini(amount, 10 - used)
	_trade_gain_day[key] = used + grant
	add_trust(npc_id, grant)


func save_data() -> Dictionary:
	return {
		"trust": _trust.duplicate(),
		"gifted_day": _gifted_day.duplicate(),
		"favor_day": _favor_day.duplicate(),
		# Сценарий, части 1–3: доверие 0..5 новых NPC (NpcSocialData) едет
		# в той же секции "social_village" — main.gd не правится.
		"npc_social": NpcSocialData.save_data(),
	}


func load_data(data: Dictionary) -> void:
	_trust = Dictionary(data.get("trust", {})).duplicate()
	_gifted_day = Dictionary(data.get("gifted_day", {})).duplicate()
	_favor_day = Dictionary(data.get("favor_day", {})).duplicate()
	_trade_gain_day.clear()
	if data.has("npc_social"):
		NpcSocialData.load_data(Dictionary(data["npc_social"]))
	else:
		NpcSocialData.reset()
