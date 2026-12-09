extends Node
## Скриншоты захода оборотня + выносливости v2 (2026-12-07): 206 —
## оборотень с багровой аурой, 207 — прыжок с телеграфом (красный круг),
## 208 — стая волков в hound_forest.
## Запуск ТОЛЬКО с настоящим рендером:
##   timeout 240 xvfb-run -a godot --path . res://tools/werewolf_screenshots.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("WEREWOLF SCREENSHOTS DONE")
	get_tree().quit(0)


func _shot(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT: ", path, " ", img.get_size())


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _protect(main: Node) -> void:
	# Герой не должен умереть между кадрами: полное HP + неуязвимость.
	main.set_player_hp(int(main.get("player_max_hp")))
	var player: Node = main.get("player") as Node
	if player != null:
		var combat: Variant = player.get("_combat")
		if combat != null and combat.has_method("grant_invuln"):
			combat.grant_invuln(120.0)


func _find_werewolf() -> Node:
	for n in get_tree().get_nodes_in_group("monsters"):
		if String(n.get("monster_name")) == "Оборотень-преследователь":
			return n
	return null


func _run() -> void:
	TimeSystem.frozen = true
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait_sec(1.0)
	main.start_new_game()
	await _wait_sec(0.5)
	TimeSystem.load_data({"day": 1, "hour": 10, "minute": 0})
	await _wait_sec(2.0)
	_protect(main)

	# 206: оборотень с багровой аурой — встаём рядом, камера досъезжает.
	main.load_zone("hound_forest", Vector2i(2, 35))
	await _wait_sec(1.0)
	_protect(main)
	var ww = _find_werewolf()
	if ww != null:
		var player = main.player
		player.global_position = (ww as Node2D).global_position + Vector2(150, 60)
		await _wait_sec(1.0)
		_protect(main)
		await _shot("res://screenshots/206_werewolf_aura.png")

	# 207: прыжок с телеграфом — держим дистанцию 150..300 px: если
	# оборотень подошёл вплотную, он переходит в ближний бой и не прыгает
	# (так и было в первой попытке — windup не пойман за 8 с).
	if ww != null and is_instance_valid(ww):
		var player2 = main.player
		player2.global_position = (ww as Node2D).global_position + Vector2(250, 0)
		_protect(main)
		var caught := false
		for i in 600:
			_protect(main)
			if not is_instance_valid(ww):
				break
			var d: float = player2.global_position.distance_to((ww as Node2D).global_position)
			if d < 150.0:
				var away: Vector2 = (player2.global_position - (ww as Node2D).global_position).normalized()
				if away.length_squared() < 0.01:
					away = Vector2.RIGHT
				player2.global_position = (ww as Node2D).global_position + away * 250.0
			var ind = ww.get("_indicator")
			if int(ww.get("_state")) == 1 or (ind != null and bool(ind.get("active"))):
				caught = true
				break
			await get_tree().physics_frame
		if caught:
			# Замах 0.42 с: чуть ждём, чтобы камера досъехала; если уже
			# в полёте — снимаем сразу (в восстановлении телеграфа нет).
			if int(ww.get("_state")) == 1:
				await _wait_sec(0.15)
			await _shot("res://screenshots/207_werewolf_leap_telegraph.png")
		else:
			print("SHOT 207 SKIPPED: windup not caught")

	# 208: стая волков — северо-западная стая (18,8)-(25,11); игрок чуть
	# южнее стаи (24,14), снимаем через 0.6 с: камера почти досъехала,
	# а гончие ещё не добежали и не закрыли героя (за 1 с они уже на нём).
	main.load_zone("hound_forest", Vector2i(2, 35))
	await _wait_sec(1.0)
	_protect(main)
	var player3 = main.player
	player3.global_position = main.cell_center(Vector2i(24, 14))
	await _wait_sec(0.6)
	_protect(main)
	await _shot("res://screenshots/208_wolf_pack.png")
