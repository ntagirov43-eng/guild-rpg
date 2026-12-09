extends Node
## Скриншот диалога story_01 с портретом Фёдора (староста).
## talk_to_npc("elder") открывает интро-диалог story_01 через
## hud.show_story_dialogue — портрет берётся из NpcSocialData (hud.gd:838).
## Запуск ТОЛЬКО с настоящим рендером:
##   timeout 120 xvfb-run -a godot --path . res://tests/story_dialogue_shot.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("SCREENSHOTS DONE")
	get_tree().quit(0)


func _shot(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT: ", path, " ", img.get_size())


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main = packed.instantiate()
	add_child(main)
	await _wait_sec(1.0)
	main.start_new_game()
	await _wait_sec(0.6)
	var ok: bool = main.talk_to_npc("elder")
	print("ELDER talk_to_npc: ", ok)
	await _wait_sec(1.0)
	await _shot("res://screenshots/222_elder_story_dialogue.png")
	main.queue_free()
