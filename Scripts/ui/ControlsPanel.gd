extends Control
## D-029 M5 游戏外壳：操作说明面板（MainMenu/PauseMenu 共用实例）。
##
## 只展示 D-029 约定的 12 行操作说明；不暂停/恢复游戏、不改鼠标、不处理 ESC。

signal opened
signal closed

const CONTROLS_TEXT := """移动：WASD
视角：鼠标
冲刺：Shift
跳跃：Space
交互 / 拾取 / 收获：E
使用选中物品：鼠标左键
选择物品栏：1-5
丢弃选中物品：Q
交付选中物品：F（靠近阿豆）
暂停 / 关闭面板：ESC
重开整局（失败 / 通关后）：R
调试信息：F3"""

@onready var _controls_text: Label = $Center/Card/Margin/VBox/ControlsText
@onready var _back_button: Button = $Center/Card/Margin/VBox/Buttons/BackButton


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_controls_text.text = CONTROLS_TEXT
	_back_button.pressed.connect(close)


func open() -> void:
	if visible:
		return
	visible = true
	opened.emit()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible
