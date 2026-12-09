class_name SettingsSystem
extends Node

## Настройки игры «Гильдия авантюристов».
## Хранятся отдельно в user://settings.cfg, независимо от сохранений.
## Общение строго через шину Events.

const SETTINGS_PATH: String = "user://settings.cfg"

const DEFAULTS: Dictionary = {
	"audio": {
		"music_volume": 0.8,
		"sfx_volume": 0.9,
		"muted": false,
	},
	"video": {
		"screen_shake": true,
		"show_damage_numbers": true,
		"mine_brightness": 1.0,
	},
	"controls": {
		"touch_sensitivity": 1.0,
		"left_handed_ui": false,
		"vibration_enabled": true,
	},
	"gameplay": {
		"autosave_on_sleep": true,
		"show_tool_hints": true,
		"dialogue_text_speed": 1.0,
	},
}

var _settings: Dictionary = {}

func _ready() -> void:
	_settings = DEFAULTS.duplicate(true)
	load_settings()
	Events.setting_change_requested.connect(_on_setting_change_requested)
	Events.settings_reset_requested.connect(_on_settings_reset_requested)

func get_setting(key: String, default_value: Variant = null) -> Variant:
	for section in _settings.keys():
		if _settings[section].has(key):
			return _settings[section][key]
	return default_value

func get_all_settings() -> Dictionary:
	return _settings.duplicate(true)

func set_setting(key: String, value: Variant) -> void:
	_on_setting_change_requested(key, value)

func _on_setting_change_requested(key: String, value: Variant) -> void:
	for section in _settings.keys():
		if _settings[section].has(key):
			_settings[section][key] = value
			save_settings()
			_apply_setting(key, value)
			Events.settings_changed.emit(key, value, _settings.duplicate(true))
			return

func _on_settings_reset_requested() -> void:
	_settings = DEFAULTS.duplicate(true)
	save_settings()
	_apply_all()
	Events.settings_changed.emit("", null, _settings.duplicate(true))

func _apply_setting(key: String, value: Variant) -> void:
	match key:
		"music_volume":
			_set_bus_volume("Music", float(value))
		"sfx_volume":
			_set_bus_volume("SFX", float(value))
		"muted":
			AudioServer.set_bus_mute(0, bool(value))
		"mine_brightness":
			pass

func _apply_all() -> void:
	for section in _settings.keys():
		for key in _settings[section].keys():
			_apply_setting(key, _settings[section][key])

func _set_bus_volume(bus_name: String, volume: float) -> void:
	var bus_index: int = AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		return
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(clampf(volume, 0.0, 1.0)))

func save_settings() -> void:
	var cfg := ConfigFile.new()
	for section in _settings.keys():
		for key in _settings[section].keys():
			cfg.set_value(section, key, _settings[section][key])
	cfg.save(SETTINGS_PATH)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	var err: Error = cfg.load(SETTINGS_PATH)
	if err != OK:
		_apply_all()
		Events.settings_loaded.emit(_settings.duplicate(true))
		return
	for section in _settings.keys():
		for key in _settings[section].keys():
			_settings[section][key] = cfg.get_value(section, key, _settings[section][key])
	_apply_all()
	Events.settings_loaded.emit(_settings.duplicate(true))
