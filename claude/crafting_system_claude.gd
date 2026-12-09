class_name CraftingSystem
extends Node
## Крафт расходников из ресурсов.
## Подключается как Autoload «Crafting». Единственная зависимость — Autoload «Inventory».
##
## Сохранение модулю не нужно: зелья лежат в инвентаре.
## Активный бафф не сохраняется и при загрузке сбрасывается.
## ВАЖНО: Autoload переживает смену сцен. При перезапуске приложения бафф пропадает сам,
## а при загрузке сохранения без перезапуска игра должна вызвать Crafting.reset_buff().

## Предмет создан по рецепту.
signal recipe_crafted(recipe_id: String)
## Бафф включился. При продлении повторно не посылается.
signal buff_started(item_id: String)
## Бафф закончился: по таймеру или после reset_buff().
signal buff_ended(item_id: String)

## Сколько предметов даёт один крафт.
const RESULT_COUNT: int = 1

## Рецепты. Ключ — id рецепта, он же id результата.
const RECIPES: Dictionary = {
	"health_potion": {
		"name": "Зелье лечения",
		"ingredients": {"herb": 2, "berry": 1},
		"description": "Восстанавливает 40 HP.",
	},
	"greater_potion": {
		"name": "Большое зелье",
		"ingredients": {"herb": 3, "crystal": 1},
		"description": "Восстанавливает 100 HP.",
	},
	"battle_elixir": {
		"name": "Боевой эликсир",
		"ingredients": {"berry": 3, "crystal": 1},
		"description": "+5 к урону на 60 секунд.",
	},
	# Броня уже есть в базе: новый предмет не создаётся.
	"leather_vest": {
		"name": "Кожаная куртка",
		"ingredients": {"leather": 4},
		"description": "Броня из кожи.",
	},
}

## Эффекты расходников. Предметы, которых здесь нет, применить нельзя.
const USE_EFFECTS: Dictionary = {
	"health_potion": {"heal": 40},
	"greater_potion": {"heal": 100},
	"battle_elixir": {"damage_buff": 5, "duration": 60.0},
	# Сырьё съедобно напрямую (часть 1 «Сон + предметы + графика карты»,
	# жалоба игрока «не могу использовать целебную траву»): слабый эффект,
	# зелья из них всё равно выгоднее (40 HP из 2 трав + 1 ягоды против
	# 21 HP при поедании сырком). Кнопку «Исп.» дают USABLE_IDS в
	# InventoryScreen/RpgMenu и CONSUMABLE_ORDER (HUD-инвентарь).
	"herb": {"heal": 8},
	"berry": {"heal": 5},
}

# id предмета, давшего активный бафф. Пустая строка — баффа нет.
var _buff_item_id: String = ""
# Текущий бонус к урону.
var _damage_buff: int = 0
# Таймер баффа. Наследует режим обработки узла: на паузе дерева отсчёт стоит.
var _buff_timer: Timer


## Бонус древа навыков: шанс сэкономить ингредиент при крафте (кэш по шине).
var _craft_save_chance: float = 0.0


func _ready() -> void:
	if get_node_or_null("/root/Events") != null:
		Events.skill_bonuses_changed.connect(_on_skill_bonuses_changed)
	_buff_timer = Timer.new()
	_buff_timer.one_shot = true
	_buff_timer.timeout.connect(reset_buff)
	add_child(_buff_timer)


## Список рецептов для интерфейса. Возвращаются копии: их изменение не влияет на модуль.
## can_craft считается на момент вызова, поэтому после Inventory.inventory_changed
## список нужно запросить заново.
func get_recipes() -> Array[Dictionary]:
	var recipes: Array[Dictionary] = []
	for recipe_id: String in RECIPES:
		var recipe: Dictionary = RECIPES[recipe_id]
		recipes.append({
			"id": recipe_id,
			"name": recipe["name"],
			"ingredients": recipe["ingredients"].duplicate(),
			"result_count": RESULT_COUNT,
			"description": recipe["description"],
			"can_craft": can_craft(recipe_id),
		})
	return recipes


## Хватает ли ингредиентов. Для неизвестного рецепта — false.
func can_craft(recipe_id: String) -> bool:
	if not RECIPES.has(recipe_id):
		return false
	var ingredients: Dictionary = RECIPES[recipe_id]["ingredients"]
	for item_id: String in ingredients:
		if Inventory.get_count(item_id) < ingredients[item_id]:
			return false
	return true


## Атомарный крафт: сначала проверяются все ингредиенты, потом идёт списание.
## Если списание или добавление результата не удалось, списанное возвращается в сумку.
func craft(recipe_id: String) -> bool:
	if not can_craft(recipe_id):
		return false

	var ingredients: Dictionary = RECIPES[recipe_id]["ingredients"]
	var removed: Dictionary = {}
	for item_id: String in ingredients:
		var count: int = ingredients[item_id]
		if not Inventory.remove_item(item_id, count):
			_refund(removed)
			return false
		# Древо навыков: ингредиент с шансом craft_save_chance не тратится.
		if _craft_save_chance > 0.0 and randf() < _craft_save_chance:
			Inventory.add_item(item_id, count)
		else:
			removed[item_id] = count

	if not Inventory.add_item(recipe_id, RESULT_COUNT):
		_refund(removed)
		return false

	recipe_crafted.emit(recipe_id)
	return true


func _on_skill_bonuses_changed(bonuses: Dictionary) -> void:
	_craft_save_chance = float(bonuses.get(&"craft_save_chance", 0.0))


## Применяет один расходник из сумки.
## {"ok": false} — предмета нет или это не расходник (ничего не списывается).
## Лечение применяет игра. Модуль не знает HP героя, поэтому проверку
## «здоровье уже полное» нужно делать до вызова, иначе зелье потратится впустую.
func use_item(item_id: String) -> Dictionary:
	var effect: Dictionary = get_use_effect(item_id)
	if effect.is_empty() or Inventory.get_count(item_id) < 1:
		return {"ok": false}
	if not Inventory.remove_item(item_id, 1):
		return {"ok": false}

	if effect.has("damage_buff"):
		_start_buff(item_id, effect["damage_buff"], effect["duration"])

	var result: Dictionary = {"ok": true}
	result.merge(effect)
	return result


## Описание эффекта без применения (для подсказок). Не расходник — пустой словарь.
func get_use_effect(item_id: String) -> Dictionary:
	return USE_EFFECTS.get(item_id, {}).duplicate()


## Текущий бонус к урону от эликсира. 0 — бафф не активен.
func get_damage_buff() -> int:
	return _damage_buff


## Снимает бафф. Вызывается таймером по истечении времени,
## а игрой — при загрузке сохранения. Без активного баффа ничего не делает.
func reset_buff() -> void:
	if _buff_item_id.is_empty():
		return
	var ended_id: String = _buff_item_id
	_buff_item_id = ""
	_damage_buff = 0
	_buff_timer.stop()
	buff_ended.emit(ended_id)


# Включает бафф или продлевает активный.
func _start_buff(item_id: String, bonus: int, duration: float) -> void:
	var was_active: bool = not _buff_item_id.is_empty()
	_buff_item_id = item_id
	_damage_buff = bonus  # присваивание, а не сложение: бонус не накапливается
	_buff_timer.start(duration)  # повторный start() начинает отсчёт заново
	if not was_active:
		buff_started.emit(item_id)


# Возвращает в сумку уже списанные ингредиенты.
func _refund(removed: Dictionary) -> void:
	for item_id: String in removed:
		Inventory.add_item(item_id, removed[item_id])
