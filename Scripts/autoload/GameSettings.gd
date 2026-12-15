extends Node
## D-029：M5 游戏外壳设置（三路音量 + 全屏偏好）。
##
## 只是玩家设置（user://settings.cfg），不是游戏存档；不涉及关卡/物品/进度。
## 默认：Master/Music/SFX = 1.0（线性）、fullscreen = false。
## API 名称固定（测试/设置面板使用）：get_volume_linear / set_volume_linear / get_fullscreen /
## set_fullscreen / reset_to_defaults / load_settings / save_settings。
## 所有音量写入立即应用到 AudioServer 并保存；0 通过 clampf(0.0001, 1.0) 避免 -inf/NaN。

const CONFIG_PATH := "user://settings.cfg"
const AUDIO_SECTION := "audio"
const DISPLAY_SECTION := "display"
const BUS_NAMES: Array[String] = ["Master", "Music", "SFX"]
const VOLUME_KEYS := {
	"Master": "master",
	"Music": "music",
	"SFX": "sfx",
}
const DEFAULT_VOLUME := 1.0
const DEFAULT_FULLSCREEN := false

var _volumes: Dictionary = {}
var _fullscreen: bool = DEFAULT_FULLSCREEN


func _ready() -> void:
	_reset_values()
	load_settings()
	_apply_all()


func _reset_values() -> void:
	_volumes = {
		"Master": DEFAULT_VOLUME,
		"Music": DEFAULT_VOLUME,
		"SFX": DEFAULT_VOLUME,
	}
	_fullscreen = DEFAULT_FULLSCREEN


## 读取 user://settings.cfg；缺失/损坏/非法值项回默认，合法数值钳制到 0..1。
func load_settings() -> void:
	_reset_values()
	if not FileAccess.file_exists(CONFIG_PATH):
		return
	var config := ConfigFile.new()
	var error := config.load(CONFIG_PATH)
	if error != OK:
		return
	for bus_name in BUS_NAMES:
		var key := str(VOLUME_KEYS[bus_name])
		var raw: Variant = config.get_value(AUDIO_SECTION, key, DEFAULT_VOLUME)
		if typeof(raw) != TYPE_FLOAT and typeof(raw) != TYPE_INT:
			continue
		var value := float(raw)
		if not is_finite(value):
			continue
		_volumes[bus_name] = clampf(value, 0.0, 1.0)
	var raw_fullscreen: Variant = config.get_value(DISPLAY_SECTION, "fullscreen", DEFAULT_FULLSCREEN)
	if typeof(raw_fullscreen) == TYPE_BOOL:
		_fullscreen = bool(raw_fullscreen)


## 写入 user://settings.cfg（audio.master/music/sfx；display.fullscreen）。
func save_settings() -> void:
	var config := ConfigFile.new()
	for bus_name in BUS_NAMES:
		config.set_value(AUDIO_SECTION, str(VOLUME_KEYS[bus_name]), float(_volumes.get(bus_name, DEFAULT_VOLUME)))
	config.set_value(DISPLAY_SECTION, "fullscreen", _fullscreen)
	var error := config.save(CONFIG_PATH)
	if error != OK:
		push_warning("[GameSettings] cannot save %s (error %d)" % [CONFIG_PATH, error])


func get_volume_linear(bus_name: String) -> float:
	if not _volumes.has(bus_name):
		return DEFAULT_VOLUME
	return float(_volumes.get(bus_name, DEFAULT_VOLUME))


func set_volume_linear(bus_name: String, linear: float) -> void:
	if not _volumes.has(bus_name):
		return
	var value := linear
	if not is_finite(value):
		value = 0.0
	_volumes[bus_name] = clampf(value, 0.0, 1.0)
	_apply_volume(bus_name)
	save_settings()


func get_fullscreen() -> bool:
	return _fullscreen


func set_fullscreen(enabled: bool) -> void:
	_fullscreen = enabled
	_apply_fullscreen()
	save_settings()


func reset_to_defaults() -> void:
	_reset_values()
	_apply_all()
	save_settings()


func _apply_all() -> void:
	for bus_name in BUS_NAMES:
		_apply_volume(bus_name)
	_apply_fullscreen()


func _apply_volume(bus_name: String) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	var value := clampf(float(_volumes.get(bus_name, DEFAULT_VOLUME)), 0.0001, 1.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(value))


func _apply_fullscreen() -> void:
	# headless（测试/CI）无法也不应切换真实窗口；只记录偏好，真实窗口再应用
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if _fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	)
