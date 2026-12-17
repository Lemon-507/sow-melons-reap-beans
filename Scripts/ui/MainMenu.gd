class_name MainMenu
extends CanvasLayer
## 主菜单（layer 40）：6 个按钮、共享子面板、读取存档与 DevTools 截图旁路。

signal scene_change_requested(scene_path: String)

const SAVE_PANEL_SCENE := "res://Scenes/UI/SavePanel.tscn"
const LEVEL_SCENE := "res://Scenes/World/Level01.tscn"
const BUTTON_LABELS := ["开始游戏", "读取存档", "设置", "操作说明", "制作名单", "退出游戏"]

var _root: Control
var _menu_content: VBoxContainer
var _button_box: VBoxContainer
var _buttons: Array[Button] = []
var _settings_panel: SettingsPanel
var _controls_panel: ControlsPanel
var _credits_panel: CreditsPanel
var _save_panel: CanvasLayer = null
var _skipping_by_shot: bool = false


func _ready() -> void:
	layer = 40
	add_to_group("main_menu")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_ui()
	_ensure_shared_panels()
	if DevTools.should_skip_menu() and get_tree().current_scene == self:
		_skipping_by_shot = true
		visible = false
		call_deferred("_skip_menu_to_level")


func _build_ui() -> void:
	_root = UiKit.make_fullscreen_root("Root")
	add_child(_root)
	_root.add_child(UiKit.make_dim(Color(0.015, 0.025, 0.04, 0.84)))
	var center := UiKit.make_center_container()
	_root.add_child(center)
	_menu_content = VBoxContainer.new()
	_menu_content.name = "MenuContent"
	_menu_content.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu_content.add_theme_constant_override("separation", 24)
	center.add_child(_menu_content)
	var title := UiKit.make_label("Sow Melons, Reap Beans!", 62, UiKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	title.name = "TitleLabel"
	_menu_content.add_child(title)
	_button_box = VBoxContainer.new()
	_button_box.name = "ButtonBox"
	_button_box.add_theme_constant_override("separation", 14)
	_menu_content.add_child(_button_box)
	for index in range(BUTTON_LABELS.size()):
		var button := Button.new()
		button.name = "MainButton%d" % index
		button.text = str(BUTTON_LABELS[index])
		UiKit.style_button(button, 24, 56.0, 700.0)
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
			_start_game()
		1:
			open_save_panel()
		2:
			open_settings()
		3:
			open_controls()
		4:
			open_credits()
		5:
			get_tree().quit()


func _skip_menu_to_level() -> void:
	if get_tree() == null:
		return
	get_tree().change_scene_to_file(LEVEL_SCENE)


func _start_game(perform_scene_change: bool = true) -> void:
	_hide_overlays()
	RunState.reset_run()
	if get_tree() != null:
		get_tree().paused = false
	if perform_scene_change:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	scene_change_requested.emit(LEVEL_SCENE)
	if perform_scene_change and get_tree() != null:
		get_tree().change_scene_to_file(LEVEL_SCENE)


func open_save_panel() -> void:
	_ensure_save_panel()
	if _save_panel != null and _save_panel.has_method("open_read_only"):
		_save_panel.call("open_read_only")


func open_settings() -> void:
	_ensure_shared_panels()
	_settings_panel.open()


func open_controls() -> void:
	_ensure_shared_panels()
	_controls_panel.open()


func open_credits() -> void:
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
	if not _any_subpanel_open() and _menu_content != null:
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


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _save_panel != null and is_instance_valid(_save_panel) and _save_panel is CanvasLayer and (_save_panel as CanvasLayer).visible:
		return
	if _settings_panel != null and _settings_panel.is_open():
		_settings_panel.close()
		get_viewport().set_input_as_handled()
	elif _controls_panel != null and _controls_panel.is_open():
		_controls_panel.close()
		get_viewport().set_input_as_handled()
	elif _credits_panel != null and _credits_panel.is_open():
		_credits_panel.close()
		get_viewport().set_input_as_handled()


func _get_button_texts() -> Array[String]:
	var result: Array[String] = []
	for button in _buttons:
		result.append(button.text)
	return result
