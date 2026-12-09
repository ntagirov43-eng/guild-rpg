extends CharacterBody2D   # ← твой базовый класс героя
# Исправления для player.gd (пункт аудита 2).
#
# Допущение: main в _ready() подписан: player.died.connect(_on_player_died).
# Сигнал died эмитится РОВНО ОДИН раз за смерть и обрабатывается синхронно:
# к концу take_damage main уже отменил все отложенные переходы и взвёл _player_dead.

signal died
signal hp_changed(hp: int, max_hp: int)

var hp: int = 100
var max_hp: int = 100
var is_dead: bool = false


func take_damage(amount: int) -> void:
	if is_dead or amount <= 0:
		return   # мёртвый герой урон не получает и повторно не «умирает»
	var dmg: int = maxi(amount - Inventory.total_defense(), 1)   # ← если броня считается иначе, оставь свою формулу
	hp = maxi(hp - dmg, 0)
	hp_changed.emit(hp, max_hp)
	if hp == 0:
		is_dead = true
		died.emit()


func revive(new_hp: int) -> void:
	# Единая точка «оживления»: используют respawn_player и apply_save_data.
	is_dead = false
	hp = clampi(new_hp, 1, max_hp)
	hp_changed.emit(hp, max_hp)
