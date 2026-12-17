class_name PauseMenu
extends CanvasLayer
## 暂停菜单（layer 40，ALWAYS）：7 个按钮、共享子面板、存档入口与 ESC 优先处理。

signal scene_change_requested(scene_path: String)
signal opened
signal closed

const SAVE_PANEL_SCENE := "res://Scenes/UI/SavePanel.tscn"
const MAIN_SCENE := "res://Scenes/UI/MainMenu.tscn"
const BUTTON_LABELS := ["继续游戏", "存档", "设置", "操作说明", "制作名单", "返回主菜单", "退出游戏"]

var _root: Control
var _menu_content: VBoxContainer
var _button_box: VBoxContainer
var _buttons: Array[Button] = []
var _settings_panel: SettingsPanel
var _controls_panel: ControlsPanel
var _credits_panel: CreditsPanel
var _save_panel: CanvasLayer = null


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("pause_menu")
	visible = false
	_build_ui()
	_ensure_shared_panels()


func _build_ui() -> void:
	_root = UiKit.make_fullscreen_root("Root")
	add_child(_root)
	_root.add_child(UiKit.make_dim(Color(0.01, 0.02, 0.035, 0.76)))
	var center := UiKit.make_center_container()
	_root.add_child(center)
	_menu_content = VBoxContainer.new()
	_menu_content.name = "MenuContent"
	_menu_content.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu_content.add_theme_constant_override("separation", 12)
	center.add_child(_menu_content)
	var title := UiKit.make_label("已暂停", 56, UiKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	title.name = "TitleLabel"
	_menu_content.add_child(title)
	var hint := UiKit.make_label("按 ESC 继续", 18, Color(0.9, 0.92, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	hint.name = "PauseHint"
	_menu_content.add_child(hint)
	_button_box = VBoxContainer.new()
	_button_box.name = "ButtonBox"
	_button_box.add_theme_constant_override("separation", 12)
	_menu_content.add_child(_button_box)
	for index in range(BUTTON_LABELS.size()):
		var button := Button.new()
		button.name = "PauseButton%d" % index
		button.text = str(BUTTON_LABELS[index])
		UiKit.style_button(button, 22, 52.0, 440.0)
		button.pressed.connect(_on_button_pressed.bind(index))
		_button_box.add_child(button)
		_buttons.append(button)


func _ensure_shared_panels() -> void:
	if _settings_panel == null:
		_settings_panel = SettingsPanel.new()
		_settings_panel.name = "SettingsPanel"
		_root.add_child(_settings_panel)
		_connect_subpanel(_settings_panel)
	if _controls_panel == null:
		_controls_panel = ControlsPanel.new()
		_controls_panel.name = "ControlsPanel"
		_root.add_child(_controls_panel)
		_connect_subpanel(_controls_panel)
	if _credits_panel == null:
		_credits_panel = CreditsPanel.new()
		_credits_panel.name = "CreditsPanel"
		_root.add_child(_credits_panel)
		_connect_subpanel(_credits_panel)


func _connect_subpanel(panel: Control) -> void:
	panel.opened.connect(_on_subpanel_opened)
	panel.closed.connect(_on_subpanel_closed)


func _on_button_pressed(index: int) -> void:
	match index:
		0:
			close()
		1:
			open_save_panel()
		2:
			open_settings()
		3:
			open_controls()
		4:
			open_credits()
		5:
			_return_to_main_menu()
		6:
			get_tree().quit()


func open() -> bool:
	if visible or get_tree() == null:
		return false
	if get_tree().paused:
		return false
	if _blocking_other_panels_visible():
		return false
	visible = true
	_menu_content.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().call_group("guide_npc", "on_blocking_ui_opened")
	opened.emit()
	return true


func close() -> void:
	if not visible:
		return
	_hide_overlays()
	visible = false
	if get_tree() != null:
		get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


func close_for_load() -> void:
	visible = false
	_hide_overlays_silent()


func is_open() -> bool:
	return visible


func open_save_panel() -> void:
	if not visible:
		return
	_ensure_save_panel()
	if _save_panel != null and _save_panel.has_method("open"):
		_save_panel.call("open", true)


func open_settings() -> void:
	if not visible:
		return
	_ensure_shared_panels()
	_settings_panel.open()


func open_controls() -> void:
	if not visible:
		return
	_ensure_shared_panels()
	_controls_panel.open()


func open_credits() -> void:
	if not visible:
		return
	_ensure_shared_panels()
	_credits_panel.open()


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
	if _save_panel.has_signal("opened"):
		_save_panel.connect("opened", _on_subpanel_opened)
	if _save_panel.has_signal("closed"):
		_save_panel.connect("closed", _on_subpanel_closed)


func _on_subpanel_opened() -> void:
	if _menu_content != null:
		_menu_content.visible = false


func _on_subpanel_closed() -> void:
	if visible and not _any_subpanel_open():
		_menu_content.visible = true


func _any_subpanel_open() -> bool:
	if _settings_panel != null and _settings_panel.is_open():
		return true
	if _controls_panel != null and _controls_panel.is_open():
		return true
	if _credits_panel != null and _credits_panel.is_open():
		return true
	if _save_panel != null and is_instance_valid(_save_panel) and _save_panel is CanvasLayer and (_save_panel as CanvasLayer).visible:
		return true
	return false


func _hide_overlays_silent() -> void:
	if _settings_panel != null and _settings_panel.is_open():
		_settings_panel.visible = false
	if _controls_panel != null and _controls_panel.is_open():
		_controls_panel.visible = false
	if _credits_panel != null and _credits_panel.is_open():
		_credits_panel.visible = false
	if _save_panel != null and is_instance_valid(_save_panel):
		_save_panel.call("close_for_load")
	if _menu_content != null:
		_menu_content.visible = true


func _hide_overlays() -> void:
	if _settings_panel != null and _settings_panel.is_open():
		_settings_panel.close()
	if _controls_panel != null and _controls_panel.is_open():
		_controls_panel.close()
	if _credits_panel != null and _credits_panel.is_open():
		_credits_panel.close()
	if _save_panel != null and is_instance_valid(_save_panel):
		_save_panel.call("close_for_load")
	if _menu_content != null:
		_menu_content.visible = true


func _blocking_other_panels_visible() -> bool:
	if get_tree() == null:
		return true
	for group_name in ["shop_panel", "result_panel", "save_panel"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node is CanvasLayer and (node as CanvasLayer).visible:
				return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _save_panel != null and is_instance_valid(_save_panel) and _save_panel is CanvasLayer and (_save_panel as CanvasLayer).visible:
		return
	if not visible:
		if get_tree().paused or _blocking_other_panels_visible():
			return
		if open():
			get_viewport().set_input_as_handled()
		return
	if _any_subpanel_open():
		if _settings_panel != null and _settings_panel.is_open():
			_settings_panel.close()
		elif _controls_panel != null and _controls_panel.is_open():
			_controls_panel.close()
		elif _credits_panel != null and _credits_panel.is_open():
			_credits_panel.close()
		elif _save_panel != null and _save_panel is CanvasLayer and (_save_panel as CanvasLayer).visible:
			_save_panel.call("close")
		get_viewport().set_input_as_handled()
		return
	close()
	get_viewport().set_input_as_handled()


func _return_to_main_menu(perform_scene_change: bool = true) -> void:
	_hide_overlays()
	if _save_panel != null and is_instance_valid(_save_panel):
		_save_panel.call("close_for_load")
	RunState.reset_run()
	if get_tree() != null:
		get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = false
	if _menu_content != null:
		_menu_content.visible = true
	scene_change_requested.emit(MAIN_SCENE)
	if perform_scene_change and get_tree() != null:
		get_tree().change_scene_to_file(MAIN_SCENE)


func _get_button_texts() -> Array[String]:
	var result: Array[String] = []
	for button in _buttons:
		result.append(button.text)
	return result
