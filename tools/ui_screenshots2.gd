extends Node
## Пересъёмка только раздела «Навыки» меню: заклинания открываются и
## ставятся в слоты штатным путём через шину Events (а не load_data),
## чтобы main прислал в меню свежий снимок слотов.
## timeout 240 xvfb-run -a godot --path . res://tools/ui_screenshots2.tscn

var _main: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("UI SHOT 122 DONE")
	get_tree().quit(0)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _run() -> void:
	if FileAccess.file_exists("user://permadeath.lock"):
		DirAccess.remove_absolute("user://permadeath.lock")
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _wait(1.2)
	_main.start_new_game()
	await _wait(0.6)
	Events.spell_unlock_requested.emit("spark_bolt")
	Events.spell_unlock_requested.emit("seal_light")
	Events.spell_unlock_requested.emit("flame_arc")
	await _wait(0.3)
	Events.spell_equip_requested.emit(0, "spark_bolt")
	Events.spell_equip_requested.emit(1, "seal_light")
	await _wait(0.5)
	Events.menu_toggle_requested.emit()
	await _wait(0.9)
	var menu = _main.get("_rpg_menu")
	menu.open_menu(&"skills")
	await _wait(0.8)
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/122_ui_menu_skills.png")
	print("SHOT: 122 ", img.get_size())
