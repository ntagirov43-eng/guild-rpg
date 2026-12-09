extends Node
## Кадры части 1 «Сон + предметы + графика карты» (2026-12-07):
## 177 — кат-сцена сна, закат; 178 — ночь; 179 — рассвет;
## 180 — экран инвентаря: трава выбрана, кнопка «Использовать».
## Запуск: timeout 240 xvfb-run -a godot --path . res://tools/sleep_shots.tscn

const SHOTS := {
	177: "177_sleep_dusk.png",
	178: "178_sleep_night.png",
	179: "179_sleep_dawn.png",
	180: "180_herb_use.png",
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("SLEEP SHOTS DONE")
	get_tree().quit()


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(n: int) -> void:
	await _wait(2)
	var img := get_viewport().get_texture().get_image()
	var path: String = "res://screenshots/" + str(SHOTS[n])
	img.save_png(path)
	print("SHOT: ", path, " (", img.get_width(), ", ", img.get_height(), ")")


func _run() -> void:
	TimeSystem.frozen = true
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait(5)
	main.start_new_game()
	await _wait(3)
	main.load_zone("village", Vector2i(48, 36))
	await _wait(3)

	# --- 180: инвентарь, трава с кнопкой «Использовать» ---
	Inventory.add_item("herb", 3)
	Inventory.add_item("berry", 2)
	Inventory.add_item("health_potion", 1)
	main.open_inventory_screen()
	await _wait(3)
	main._inv_screen._select("herb")
	await _wait(2)
	await _shot(180)
	main._inv_screen.close()
	await _wait(2)

	# --- 177-179: кат-сцена сна ---
	TimeSystem.load_data({"day": 1, "hour": 21, "minute": 30})
	main.load_zone("house_interior", Vector2i(5, 7))
	await _wait(3)
	main.set_player_hp(main.player_max_hp)
	main._rest_at_bed()
	await _wait_sec(0.5)
	await _shot(177) # закат (t ~ 0.15)
	await _wait_sec(1.3)
	await _shot(178) # ночь (t ~ 0.53, сразу после midpoint)
	await _wait_sec(1.3)
	await _shot(179) # рассвет (t ~ 0.91)
	await _wait_sec(1.0)
