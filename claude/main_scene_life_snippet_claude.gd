extends Node2D
## Фрагмент главной сцены: создаёт ResidentLife на каждого жителя и раз в 0.25 с
## применяет ответ к npc.gd.
## Допущения (подстрой под свою сцену):
##  - TimeSystem — автозагрузка с now() и get_phase();
##  - у каждого дома есть Marker2D: DoorOut (обязательно), DoorIn / Bed / Work /
##    Table / Seat (необязательные, кроме Bed и Work); посты жителей — отдельные маркеры.

const LIFE_TICK := 0.25

var _life: Dictionary = {}  # id -> {"npc": npc.gd, "life": ResidentLife}


func _ready() -> void:
	# id совпадает с ключом профиля: tom, anna, oleg, marta; остальные — «по умолчанию».
	_add_resident("tom", $NPCs/Tom, $Houses/TomHouse, $Posts/Tom)
	_add_resident("anna", $NPCs/Anna, $Houses/AnnaHouse, $Posts/Anna)
	_add_resident("oleg", $NPCs/Oleg, $Houses/OlegHouse, $Posts/Oleg)
	_add_resident("marta", $NPCs/Marta, $Houses/MartaHouse, $Posts/Marta)
	_add_resident("boris", $NPCs/Boris, $Houses/BorisHouse, $Posts/Boris)

	var timer := Timer.new()
	timer.wait_time = LIFE_TICK
	timer.timeout.connect(_on_life_tick)
	add_child(timer)  # на паузе дерева таймер тоже стоит
	timer.start()

	snap_all()  # сразу расставить по расписанию, а не ждать первого тика


func _add_resident(id: String, npc: Node2D, house: Node2D, post: Node2D) -> void:
	var door_out := _pos(house, "DoorOut", Vector2.ZERO)
	var door := {"out": door_out, "in": _pos(house, "DoorIn", door_out)}
	var bed := _pos(house, "Bed", door_out)
	var life := ResidentLife.new(id)
	life.setup([door], bed, post.global_position, _pos(house, "Work", bed),
			{"table": _pos(house, "Table", bed), "seat": _pos(house, "Seat", bed)})
	# life.set_route(npc.patrol_points)  # ваши текущие точки уличного маршрута
	_life[id] = {"npc": npc, "life": life}


func _pos(house: Node, node_name: String, fallback: Vector2) -> Vector2:
	var n := house.get_node_or_null(node_name) as Node2D
	return n.global_position if n else fallback


func _on_life_tick() -> void:
	for id in _life:
		var entry: Dictionary = _life[id]
		var npc: Node2D = entry["npc"]
		var life: ResidentLife = entry["life"]
		npc.apply_life(life.update(TimeSystem, npc.global_position))


## После загрузки, возвращения на карту или пропуска времени (сон, ожидание).
func snap_all() -> void:
	for id in _life:
		var entry: Dictionary = _life[id]
		var npc: Node2D = entry["npc"]
		var life: ResidentLife = entry["life"]
		npc.apply_life(life.snap(TimeSystem))


# --- прерывания: диалог и сюжет ----------------------------------------------

func on_dialog_opened(npc_id: String) -> void:  # открыли окно «Разговор»
	if _life.has(npc_id):
		(_life[npc_id]["life"] as ResidentLife).interrupt(&"dialog")


func on_dialog_closed(npc_id: String) -> void:  # нажали «Закрыть»
	if _life.has(npc_id):
		(_life[npc_id]["life"] as ResidentLife).resume(&"dialog")


func hold_for_story(npc_id: String, on: bool) -> void:  # квест держит жителя на месте
	if not _life.has(npc_id):
		return
	var life: ResidentLife = _life[npc_id]["life"]
	if on:
		life.interrupt(&"story")
	else:
		life.resume(&"story")
