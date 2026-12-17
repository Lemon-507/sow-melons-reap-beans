class_name ResultPanel
extends CanvasLayer
## 结算面板（layer 30，ALWAYS）：通关/失败，R 重开、失败双按钮与读档入口。

const SAVE_PANEL_SCENE := "res://Scenes/UI/SavePanel.tscn"
const SUCCESS_HINT := "按 R 重开整局 · ESC 暂时关闭"
const FAILURE_HINT := "按 R 重开整局"

var _title_label: Label
var _time_label: Label
var _rating_label: Label
var _hint_label: Label
var _failure_buttons: HBoxContainer
var _restart_button: Button
var _load_button: Button
var _save_panel: CanvasLayer = null
var _success_mode: bool = false
var _failure_mode: bool = false


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("result_panel")
	visible = false
	_build_ui()


func _build_ui() -> void:
	var root := UiKit.make_fullscreen_root("Root")
	add_child(root)
	var dim := UiKit.make_dim(Color(0.0, 0.0, 0.0, 0.6))
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var center := UiKit.make_center_container()
	root.add_child(center)
	var card := UiKit.make_card(560.0, 32.0, 28.0)
	center.add_child(card)
	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 10)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vbox)
	_title_label = UiKit.make_label("通关！", 42, UiKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_title_label.name = "TitleLabel"
	vbox.add_child(_title_label)
	_time_label = UiKit.make_label("用时：00:00", 22, UiKit.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_time_label.name = "TimeLabel"
	vbox.add_child(_time_label)
	_rating_label = UiKit.make_label("评级：S", 22, UiKit.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_rating_label.name = "RatingLabel"
	vbox.add_child(_rating_label)
	_hint_label = UiKit.make_label(SUCCESS_HINT, 14, Color(0.8, 0.82, 0.86, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_hint_label.name = "HintLabel"
	vbox.add_child(_hint_label)
	_failure_buttons = HBoxContainer.new()
	_failure_buttons.name = "FailureButtons"
	_failure_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_failure_buttons.add_theme_constant_override("separation", 14)
	_failure_buttons.visible = false
	vbox.add_child(_failure_buttons)
	_restart_button = Button.new()
	_restart_button.name = "RestartButton"
	_restart_button.text = "重新开始"
	UiKit.style_button(_restart_button, 18, 42.0, 150.0)
	_restart_button.pressed.connect(_restart_game)
	_failure_buttons.add_child(_restart_button)
	_load_button = Button.new()
	_load_button.name = "LoadSaveButton"
	_load_button.text = "从存档开始"
	UiKit.style_button(_load_button, 18, 42.0, 160.0)
	_load_button.pressed.connect(_open_save_panel_read_only)
	_failure_buttons.add_child(_load_button)


func open() -> void:
	_success_mode = true
	_failure_mode = false
	_title_label.text = "通关！"
	_title_label.add_theme_color_override("font_color", UiKit.GOLD)
	_time_label.text = "用时：%s" % RunState.format_run_time()
	_rating_label.text = "评级：%s" % RunState.compute_rating()
	_hint_label.text = SUCCESS_HINT
	_failure_buttons.visible = false
	visible = true
	_enter_paused_state()
	RunState.run_active = false
	RunState.boss_result_shown = true
	_notify_guide_blocked()


func open_failure() -> void:
	_success_mode = false
	_failure_mode = true
	_title_label.text = "失败"
	_title_label.add_theme_color_override("font_color", UiKit.ERROR_RED)
	_time_label.text = "用时：%s" % RunState.format_run_time()
	_rating_label.text = "本局结束"
	_hint_label.text = FAILURE_HINT
	_failure_buttons.visible = true
	visible = true
	_enter_paused_state()
	RunState.run_active = false
	_notify_guide_blocked()


func _enter_paused_state() -> void:
	if get_tree() != null:
		get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	if not visible:
		return
	visible = false
	if _save_panel != null and is_instance_valid(_save_panel):
		_save_panel.call("close_for_load")
	if get_tree() == null:
		return
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func close_for_load() -> void:
	visible = false
	if _save_panel != null and is_instance_valid(_save_panel):
		_save_panel.call("close_for_load")


func is_open() -> bool:
	return visible


func is_failure() -> bool:
	return _failure_mode


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _save_panel_visible():
		return
	if event.is_action_pressed("restart"):
		_restart_game()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and _success_mode:
		close()
		get_viewport().set_input_as_handled()


func _restart_game() -> void:
	RunState.reset_run()
	visible = false
	if _save_panel != null and is_instance_valid(_save_panel):
		_save_panel.call("close_for_load")
	if get_tree() == null:
		return
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var scene := get_tree().current_scene
	if scene != null and scene.is_in_group("level"):
		get_tree().reload_current_scene()


func _notify_guide_blocked() -> void:
	if get_tree() != null:
		get_tree().call_group("guide_npc", "on_blocking_ui_opened")


func _save_panel_visible() -> bool:
	if _save_panel == null or not is_instance_valid(_save_panel):
		return false
	return _save_panel is CanvasLayer and (_save_panel as CanvasLayer).visible


func _ensure_save_panel() -> void:
	if _save_panel != null and is_instance_valid(_save_panel):
		return
	var packed := ModelUtil.load_scene(SAVE_PANEL_SCENE)
	var panel: CanvasLayer = null
	if packed != null:
		var node := packed.instantiate()
		if node is CanvasLayer:
			panel = node as CanvasLayer
		elif node != null:
			node.free()
	if panel == null:
		panel = SavePanel.new()
	panel.name = "SavePanel"
	add_child(panel)
	_save_panel = panel


func _open_save_panel_read_only() -> void:
	if not visible:
		return
	_ensure_save_panel()
	if _save_panel != null and _save_panel.has_method("open_read_only"):
		_save_panel.call("open_read_only")
