extends Node
## Скриншоты полной встройки (этапы 1-3): буферный лес, Золотое дно
## (mine_depth_5), торговля у Олега-оружейника, дом Антонио со станциями.
## xvfb-run -a godot --path . res://tools/screenshot14.tscn

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout
	_keep_alive()

	_main.load_zone("forest_2", Vector2i(10, 35))
	await get_tree().create_timer(2.5).timeout
	await _snap("89_buffer_forest")

	_main.load_zone("mine_depth_5", Vector2i(48, 35))
	await get_tree().create_timer(2.5).timeout
	await _snap("90_mine_depth_5")

	_main.load_zone("village", Vector2i(47, 19))
	await get_tree().create_timer(1.2).timeout
	_main.open_trade_window("oleg")
	await get_tree().create_timer(0.8).timeout
	await _snap("91_trade_oleg")

	if _main._trade_window != null:
		_main._trade_window.close()
	await get_tree().create_timer(0.4).timeout
	_main.load_zone("house_interior", Vector2i(5, 7))
	await get_tree().create_timer(2.5).timeout
	await _snap("92_hero_house_stations")

	get_tree().quit()


## Герой не должен погибнуть от монстров, пока идут съёмки.
func _keep_alive() -> void:
	while is_inside_tree():
		if _main and _main.player:
			_main.set_player_hp(_main.player_max_hp)
		await get_tree().create_timer(0.25).timeout


func _snap(snap_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/%s.png" % snap_name)
	print("saved ", snap_name)
