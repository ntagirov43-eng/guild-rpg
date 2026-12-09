extends Node
## Скриншоты части 2 (ворота, большие дома, перевалы), нумерация от 154.
## Запуск: timeout 600 xvfb-run -a godot --path . res://tools/gates_screenshots.tscn
## Живой код игры не трогает: только вызывает публичные методы и ставит
## тестовое состояние через штатные API.

var _main: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("GATES SCREENSHOTS DONE")
	get_tree().quit(0)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/%s.png" % name)
	print("SHOT: ", name, " ", img.get_size())


func _heal() -> void:
	if _main and _main.get("player") != null:
		_main.set_player_hp(_main.player_max_hp)


func _run() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _wait(1.2)
	_main.start_new_game()
	await _wait(0.6)

	# 154 — большой интерьер дома Антонио 18×14 со звёздным небом.
	_main.load_zone("house_interior", Vector2i(8, 11))
	await _wait(2.5)
	_heal()
	await _shot("154_gates_hero_house")

	# 155 — гильдия 24×18: доска, стол, стулья.
	_main.load_zone("guild_interior", Vector2i(11, 15))
	await _wait(2.5)
	_heal()
	await _shot("155_gates_guild_hall")

	# 156 — перевал между боевыми биомами (без монстров).
	_main.load_zone("ash_approach", Vector2i(47, 35))
	await _wait(2.5)
	_heal()
	await _shot("156_gates_pass")

	# 157 — заблокированный переход с hint: без ранга/квеста/факела.
	StoryQuests.load_data({})
	_main.guild_system.current_rank = GuildSystem.Rank.F
	_main.load_zone("ash_approach", Vector2i(90, 35))
	await _wait(2.0)
	_heal()
	_main.request_zone_change("ash_wastes", Vector2i(2, 35))
	await _wait(0.8)
	await _shot("157_gates_blocked_hint")
