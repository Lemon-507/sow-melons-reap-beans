extends Control
## D-029 M5 游戏外壳：设置面板（MainMenu/PauseMenu 共用实例）。
##
## 只调用 GameSettings，不直接操作 AudioServer；不暂停/恢复游戏、不改鼠标。
## ESC 由父菜单统一处理；本面板只提供 BackButton/close()。
## 节点名固定：Title / MasterSlider / MasterValue / MusicSlider / MusicValue /
## SfxSlider / SfxValue / FullscreenToggle / ResetButton / BackButton。

signal opened
signal closed

@onready var _master_slider: HSlider = $Center/Card/Margin/VBox/MasterRow/MasterSlider
@onready var _master_value: Label = $Center/Card/Margin/VBox/MasterRow/MasterValue
@onready var _music_slider: HSlider = $Center/Card/Margin/VBox/MusicRow/MusicSlider
@onready var _music_value: Label = $Center/Card/Margin/VBox/MusicRow/MusicValue
@onready var _sfx_slider: HSlider = $Center/Card/Margin/VBox/SfxRow/SfxSlider
@onready var _sfx_value: Label = $Center/Card/Margin/VBox/SfxRow/SfxValue
@onready var _fullscreen_toggle: CheckButton = $Center/Card/Margin/VBox/FullscreenToggle
@onready var _reset_button: Button = $Center/Card/Margin/VBox/Buttons/ResetButton
@onready var _back_button: Button = $Center/Card/Margin/VBox/Buttons/BackButton

## 程序内同步滑条/开关时避免回写 GameSettings 与重复保存。
var _syncing: bool = false


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_master_slider.value_changed.connect(_on_master_changed)
	_music_slider.value_changed.connect(_on_music_changed)
	_sfx_slider.value_changed.connect(_on_sfx_changed)
	_fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	_reset_button.pressed.connect(_on_reset_pressed)
	_back_button.pressed.connect(close)
	refresh()


func open() -> void:
	var was_visible := visible
	visible = true
	refresh()
	if not was_visible:
		opened.emit()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


## 从 GameSettings 读取当前值并刷新滑条/开关/标签（不写回设置）。
func refresh() -> void:
	if _master_slider == null:
		return
	_syncing = true
	_master_slider.value = roundf(GameSettings.get_volume_linear("Master") * 100.0)
	_music_slider.value = roundf(GameSettings.get_volume_linear("Music") * 100.0)
	_sfx_slider.value = roundf(GameSettings.get_volume_linear("SFX") * 100.0)
	_fullscreen_toggle.button_pressed = GameSettings.get_fullscreen()
	_update_labels()
	_syncing = false


func _update_labels() -> void:
	_master_value.text = "主音量：%d%%" % int(roundf(_master_slider.value))
	_music_value.text = "音乐音量：%d%%" % int(roundf(_music_slider.value))
	_sfx_value.text = "音效音量：%d%%" % int(roundf(_sfx_slider.value))


func _on_master_changed(value: float) -> void:
	if _syncing:
		return
	GameSettings.set_volume_linear("Master", value / 100.0)
	_master_value.text = "主音量：%d%%" % int(roundf(value))


func _on_music_changed(value: float) -> void:
	if _syncing:
		return
	GameSettings.set_volume_linear("Music", value / 100.0)
	_music_value.text = "音乐音量：%d%%" % int(roundf(value))


func _on_sfx_changed(value: float) -> void:
	if _syncing:
		return
	GameSettings.set_volume_linear("SFX", value / 100.0)
	_sfx_value.text = "音效音量：%d%%" % int(roundf(value))


func _on_fullscreen_toggled(pressed: bool) -> void:
	if _syncing:
		return
	GameSettings.set_fullscreen(pressed)


func _on_reset_pressed() -> void:
	GameSettings.reset_to_defaults()
	refresh()
