extends CanvasLayer
## D-029 M5 游戏外壳：暂停菜单（Level01 根下 PauseMenu 实例）。
##
## open() 仅在未打开且树未暂停时生效；暂停 + 鼠标可见 + 关闭子面板。
## ESC 优先级：
##   1) 本菜单可见：子面板开着 → 关子面板，否则 close()；都标记已处理。
##   2) 本菜单不可见：树已暂停 → 不处理（ShopPanel/ResultPanel/失败面板自己处理）；
##      有可见的 shop_panel/result_panel → 不处理；否则 open() 并标记。
## 子面板 process_mode 继承本节点的 ALWAYS，暂停中仍可交互。

const PAUSE_MENU_LAYER := 40
const MAIN_MENU_SCENE := "res://Scenes/UI/MainMenu.tscn"

@onready var _buttons: VBoxContainer = $Root/Buttons
@onready var _title: Label = $Root/Title
@onready var _hint: Label = $Root/Hint
@onready var _resume_button: Button = $Root/Buttons/ResumeButton
@onready var _settings_button: Button = $Root/Buttons/SettingsButton
@onready var _controls_button: Button = $Root/Buttons/ControlsButton
@onready var _credits_button: Button = $Root/Buttons/CreditsButton
@onready var _main_menu_button: Button = $Root/Buttons/MainMenuButton
@onready var _quit_button: Button = $Root/Buttons/QuitButton
@onready var _settings_panel: Variant = $Root/SettingsPanel
@onready var _controls_panel: Variant = $Root/ControlsPanel
@onready var _credits_panel: Variant = $Root/CreditsPanel


func _ready() -> void:
	layer = PAUSE_MENU_LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("pause_menu")
	visible = false
	_resume_button.pressed.connect(close)
	_settings_button.pressed.connect(open_settings)
	_controls_button.pressed.connect(open_controls)
	_credits_button.pressed.connect(open_credits)
	_main_menu_button.pressed.connect(return_to_main_menu)
	_quit_button.pressed.connect(quit_game)
	for panel in [_settings_panel, _controls_panel, _credits_panel]:
		if not panel.opened.is_connected(_on_subpanel_visibility_changed):
			panel.opened.connect(_on_subpanel_visibility_changed)
		if not panel.closed.is_connected(_on_subpanel_visibility_changed):
			panel.closed.connect(_on_subpanel_visibility_changed)
	close_subpanels()


func open() -> void:
	if visible or get_tree().paused or _has_visible_blocking_panel():
		return
	close_subpanels()
	_buttons.visible = true
	_title.visible = true
	_hint.visible = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	close_subpanels()
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func is_open() -> bool:
	return visible


func open_settings() -> void:
	close_subpanels()
	_settings_panel.open()


func open_controls() -> void:
	close_subpanels()
	_controls_panel.open()


func open_credits() -> void:
	close_subpanels()
	_credits_panel.open()


func close_subpanels() -> void:
	for panel in [_settings_panel, _controls_panel, _credits_panel]:
		if panel != null:
			panel.close()
	_sync_buttons_visibility()


func is_subpanel_open() -> bool:
	for panel in [_settings_panel, _controls_panel, _credits_panel]:
		if panel != null and panel.is_open():
			return true
	return false


func return_to_main_menu() -> void:
	close_subpanels()
	_buttons.visible = true
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	RunState.reset_run()
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func quit_game() -> void:
	get_tree().quit()


func _on_subpanel_visibility_changed() -> void:
	_sync_buttons_visibility()


func _sync_buttons_visibility() -> void:
	var content_visible := not is_subpanel_open()
	if _buttons != null:
		_buttons.visible = content_visible
	if _title != null:
		_title.visible = content_visible
	if _hint != null:
		_hint.visible = content_visible


func _has_visible_blocking_panel() -> bool:
	for group_name in ["shop_panel", "result_panel"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node == null:
				continue
			if node is CanvasLayer and (node as CanvasLayer).visible:
				return true
			if node is Control and (node as Control).visible:
				return true
	return false


## 返回是否处理了这次 ESC（实际输入路径在 _unhandled_input 中标记 handled）。
func _handle_escape_pressed() -> bool:
	if visible:
		if is_subpanel_open():
			close_subpanels()
		else:
			close()
		return true
	if get_tree().paused:
		return false
	if _has_visible_blocking_panel():
		return false
	open()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _handle_escape_pressed():
		get_viewport().set_input_as_handled()
