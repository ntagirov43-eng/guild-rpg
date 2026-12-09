extends Node
## Скриншоты проходки «playtest rejection #3»: интерьеры Марты и Бориса после
## сдвига полок на y=3, окно диалога (портрет-плейсхолдер с буквой), окно
## торговли (статы словами) и панель подтверждения «Продать всё лишнее».
## xvfb-run -a godot --path . res://tools/screenshot13.tscn

var _main: Node


func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(1.0).timeout
	_main.start_new_game()
	await get_tree().create_timer(0.4).timeout

	_main.load_zone("marta_house", Vector2i(5, 7))
	await get_tree().create_timer(4.5).timeout
	await _snap("82_interior_marta_shelf")

	_main.load_zone("boris_house", Vector2i(5, 7))
	await get_tree().create_timer(4.5).timeout
	await _snap("83_interior_boris_shelf")

	_main.load_zone("village", Vector2i(20, 16))
	await get_tree().create_timer(0.8).timeout
	_main.hud.show_story_dialogue([
		{"speaker": "marta", "text": "Добро пожаловать в Осколье, путник. Товар свежий, цены честные."},
	], Callable())
	await get_tree().create_timer(1.6).timeout
	await _snap("84_dialog_window")
	_main.hud._dlg2.close()
	await get_tree().create_timer(0.3).timeout

	_main.open_trade_window()
	await get_tree().create_timer(0.8).timeout
	await _snap("85_trade_window")

	Inventory.add_item("wood", 5)
	Inventory.add_item("stone", 3)
	_main._trade_refresh()
	_main._trade_window._select_tab(1)
	await get_tree().create_timer(0.4).timeout
	_main._trade_window._on_sell_all_pressed()
	await get_tree().create_timer(0.4).timeout
	await _snap("86_trade_confirm_panel")

	print("screenshots13 done")
	get_tree().quit(0)


func _snap(snap_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/%s.png" % snap_name)
	print("saved ", snap_name)
