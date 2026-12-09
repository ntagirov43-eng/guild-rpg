extends CanvasLayer   # ← твой базовый класс HUD
# Исправления для scripts/hud.gd (пункт аудита 5).
#
# Допущения (сверь с реальным кодом):
#  - ноды: story_panel, story_title, story_text, story_finish_button, close_button
#  - _all_panels: Array[Control] со всеми панелями HUD
#  - story_finish_button.pressed подключена к _on_story_finish_pressed
#  - обычный крестик/Back подключены к close_panels() без аргументов
#  - main вызывает hud.close_panels(true) при смерти, загрузке и принудительной смене зоны

var _story_dialogue_active: bool = false
var _story_callback: Callable = Callable()


func show_story_dialogue(speaker: String, text: String, finish_text: String, on_finish: Callable) -> void:
	close_panels(true)
	_story_dialogue_active = true
	_story_callback = on_finish
	story_title.text = speaker
	story_text.text = text
	story_finish_button.text = finish_text
	story_panel.visible = true
	close_button.visible = false   # выйти из сюжетного диалога можно только кнопкой завершения


func _on_story_finish_pressed() -> void:
	var cb: Callable = _story_callback
	_story_callback = Callable()
	_story_dialogue_active = false
	close_panels(true)
	if cb.is_valid():
		cb.call()   # взять/сдать задание — после закрытия панели (колбэк может открыть следующий диалог)


func close_panels(force: bool = false) -> void:
	if _story_dialogue_active:
		if not force:
			return   # крестик / Back во время сюжетного диалога игнорируется
		# Принудительное закрытие (смерть/загрузка): колбэк отменяется осознанно, а не теряется.
		_story_callback = Callable()
		_story_dialogue_active = false
	close_button.visible = true
	for panel: Control in _all_panels:
		panel.visible = false
