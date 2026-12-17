extends Node
## 设置（Autoload）：音频音量与全屏偏好；独立于存档写入 user://settings.cfg。

const SETTINGS_PATH := "user://settings.cfg"
const AUDIO_BUSES := {"master": "Master", "music": "Music", "sfx": "SFX"}
const DEFAULT_VOLUME := 1.0

var _volumes: Dictionary = {"master": 1.0, "music": 1.0, "sfx": 1.0}
var _fullscreen: bool = false
var _headless: bool = false


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless" or OS.has_feature("headless")
	load_settings()
	_apply_audio()
	_apply_fullscreen()


func load_settings() -> void:
	_volumes = {"master": DEFAULT_VOLUME, "music": DEFAULT_VOLUME, "sfx": DEFAULT_VOLUME}
	_fullscreen = false
	var cfg := ConfigFile.new()
	var err := cfg.load(SETTINGS_PATH)
	var changed := false
	if err != OK:
		return
	for key in AUDIO_BUSES.keys():
		var value: Variant = cfg.get_value("audio", key, null)
		var parsed := _parse_volume(value)
		if parsed < 0.0:
			changed = true
		else:
			_volumes[key] = parsed
	var fs_value: Variant = cfg.get_value("display", "fullscreen", null)
	if fs_value is bool:
		_fullscreen = bool(fs_value)
	else:
		changed = true
	if changed:
		save_settings()


func _parse_volume(value: Variant) -> float:
	if value == null:
		return -1.0
	if not (value is int or value is float):
		return -1.0
	var number := float(value)
	if not is_finite(number):
		return -1.0
	return clampf(number, 0.0, 1.0)


func save_settings() -> bool:
	var cfg := ConfigFile.new()
	for key in AUDIO_BUSES.keys():
		cfg.set_value("audio", key, float(_volumes[key]))
	cfg.set_value("display", "fullscreen", _fullscreen)
	return cfg.save(SETTINGS_PATH) == OK


func get_volume_linear(bus_key: String) -> float:
	if not AUDIO_BUSES.has(bus_key):
		return DEFAULT_VOLUME
	return float(_volumes.get(bus_key, DEFAULT_VOLUME))


func set_volume_linear(bus_key: String, value: float) -> void:
	if not AUDIO_BUSES.has(bus_key):
		return
	if not is_finite(value):
		value = DEFAULT_VOLUME
	_volumes[bus_key] = clampf(value, 0.0, 1.0)
	_apply_audio_bus(bus_key)
	save_settings()


func get_volume_percent(bus_key: String) -> int:
	return clampi(int(round(get_volume_linear(bus_key) * 100.0)), 0, 100)


func set_volume_percent(bus_key: String, percent: int) -> void:
	set_volume_linear(bus_key, clampf(float(percent) / 100.0, 0.0, 1.0))


func _apply_audio() -> void:
	for key in AUDIO_BUSES.keys():
		_apply_audio_bus(key)


func _apply_audio_bus(bus_key: String) -> void:
	var bus_name: String = AUDIO_BUSES.get(bus_key, "")
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	var linear := get_volume_linear(bus_key)
	var db := linear_to_db(maxf(linear, 0.0001))
	AudioServer.set_bus_volume_db(index, db)


func is_fullscreen() -> bool:
	return _fullscreen


func set_fullscreen(enabled: bool) -> void:
	_fullscreen = enabled
	_apply_fullscreen()
	save_settings()


func _apply_fullscreen() -> void:
	if _headless:
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if _fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func reset_to_defaults() -> void:
	_volumes = {"master": DEFAULT_VOLUME, "music": DEFAULT_VOLUME, "sfx": DEFAULT_VOLUME}
	_fullscreen = false
	_apply_audio()
	_apply_fullscreen()
	save_settings()
