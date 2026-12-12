extends CanvasLayer
## 通关/失败结算（M5）
##
## 通关：击败 boss → 暂停 + 显示用时/评级；失败：HP 归零 → 暂停 + 显示用时。
## 两者都支持按 R 重开整局（重置 RunState 并重载关卡）；通关面板可 ESC 暂时关闭，失败面板必须重开。
## 评级按 MVP_SPEC §11：S≤6:00 / A≤8:00 / B≤12:00 / C。

@onready var _title: Label = $Root/Center/Panel/Margin/VBox/Title
@onready var _time_label: Label = $Root/Center/Panel/Margin/VBox/TimeLabel
@onready var _rating_label: Label = $Root/Center/Panel/Margin/VBox/RatingLabel
@onready var _hint: Label = $Root/Center/Panel/Margin/VBox/Hint

var _can_close: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("result_panel")
	visible = false


## 通关结算
func open() -> void:
	_open_panel(true)


## 失败结算
func open_failure() -> void:
	_open_panel(false)


func _open_panel(success: bool) -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	RunState.run_active = false
	_time_label.text = "用时：%s" % RunState.format_run_time()
	if success:
		_can_close = true
		_title.text = "通关！"
		_title.add_theme_color_override("font_color", Color(1, 0.9, 0.4, 1))
		_rating_label.text = "评级：%s" % RunState.compute_rating()
		_hint.text = "按 R 重开整局 · ESC 暂时关闭"
	else:
		_can_close = false
		_title.text = "失败"
		_title.add_theme_color_override("font_color", Color(1, 0.35, 0.35, 1))
		_rating_label.text = "本局结束"
		_hint.text = "按 R 重开整局"


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("restart"):
		_restart_run()
		get_viewport().set_input_as_handled()
	elif _can_close and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


## R 重开整局：重置单局状态并重载关卡
func _restart_run() -> void:
	RunState.reset_run()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().reload_current_scene()
