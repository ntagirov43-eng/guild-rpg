extends Node
## Проба иконок каталога (2026-12-08): все 410 id из MAPPING.txt должны
## возвращать свою иконку через GuildData.icon_for и ItemCatalogCore.get_visual,
## файлы должны существовать, заглушек gold/simple_sword/shield быть не должно.
## Запуск: godot --headless --path . res://tests/icon_probe.tscn

var _passes := 0
var _failures: Array[String] = []

func check(cond: bool, test_name: String) -> void:
	if cond:
		_passes += 1
	else:
		_failures.append(test_name)
		print("FAIL: ", test_name)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("RESULT: %d passed, %d failed" % [_passes, _failures.size()])
	if _failures.is_empty():
		print("ALL TESTS PASSED")
		get_tree().quit(0)
	else:
		print("FAILED TESTS: ", _failures)
		get_tree().quit(1)

func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var m = packed.instantiate()
	add_child(m)
	for i in 30:
		await get_tree().physics_frame
	var f := FileAccess.open("res://tests/icon_map.json", FileAccess.READ)
	check(f != null, "icon_map.json открывается")
	if f == null:
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	check(data is Dictionary, "icon_map.json — словарь")
	if not (data is Dictionary):
		return
	var stubs := ["res://assets/icons/gold.png", "res://assets/icons/simple_sword.png", "res://assets/icons/shield.png"]
	var n := 0
	for id in (data as Dictionary).keys():
		var want: String = String(data[id])
		var want_path := "res://assets/icons_new/%s.png" % want
		var got: String = GuildData.icon_for(String(id))
		check(got == want_path, "icon_for %s" % id)
		check(ResourceLoader.exists(want_path), "файл есть %s" % want_path)
		var vis: Dictionary = ItemCatalogCore.get_visual(String(id))
		check(String(vis.get("path", "")) == want_path, "get_visual %s" % id)
		check(not stubs.has(String(vis.get("path", ""))), "без заглушки %s" % id)
		n += 1
	check(n == 410, "всего проверено 410 id (факт %d)" % n)
	check(ItemCatalogCore.get_total_registered() == 410, "каталог зарегистрирован: 410")
