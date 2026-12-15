extends CanvasLayer
## D-029 M5 游戏外壳：主菜单。
##
## 正常启动作为 project.godot 主场景；鼠标可见。开始游戏：RunState.reset_run() →
## 取消暂停 → change_scene_to_file(Level01)。开始后由 PlayerController._ready() 捕获鼠标。
## --shot 旁路：仅当 current_scene == self 且 DevTools.should_skip_menu() 时自动进入 Level01；
## current_scene 守卫保证探针/测试中实例化本菜单截图时不会被自动跳过。
## ESC 只关闭已打开的子面板；根菜单不处理 ESC。子面板不暂停游戏、不改鼠标。

const GAME_SCENE := "res://Scenes/World/Level01.tscn"
const MAIN_MENU_LAYER := 40

@onready var _buttons: VBoxContainer = $Root/Buttons
@onready var _title: Label = $Root/Title
@onready var _start_button: Button = $Root/Buttons/StartButton
@onready var _settings_button: Button = $Root/Buttons/SettingsButton
@onready var _controls_button: Button = $Root/Buttons/ControlsButton
@onready var _credits_button: Button = $Root/Buttons/CreditsButton
@onready var _quit_button: Button = $Root/Buttons/QuitButton
@onready var _settings_panel: Variant = $Root/SettingsPanel
@onready var _controls_panel: Variant = $Root/ControlsPanel
@onready var _credits_panel: Variant = $Root/CreditsPanel


func _ready() -> void:
	layer = MAIN_MENU_LAYER
	add_to_group("main_menu")
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_start_button.pressed.connect(start_game)
	_settings_button.pressed.connect(open_settings)
	_controls_button.pressed.connect(open_controls)
	_credits_button.pressed.connect(open_credits)
	_quit_button.pressed.connect(quit_game)
	for panel in [_settings_panel, _controls_panel, _credits_panel]:
		if not panel.opened.is_connected(_on_subpanel_visibility_changed):
			panel.opened.connect(_on_subpanel_visibility_changed)
		if not panel.closed.is_connected(_on_subpanel_visibility_changed):
			panel.closed.connect(_on_subpanel_visibility_changed)
	close_subpanels()
	# D-029：--shot 自动旁路；仅当前场景就是本菜单时生效（测试/探针实例化时保护）
	var devtools := get_node_or_null("/root/DevTools")
	if get_tree().current_scene == self and devtools != null and devtools.has_method("should_skip_menu") and bool(devtools.call("should_skip_menu")):
		# 不为被跳过的菜单渲染一帧，也不让开发覆盖在 MainMenu 上应用（DevTools 会等待 Level01）
		visible = false
		# _ready 期间父节点正忙于挂接场景，直接换场景会触发 remove_child busy 错误；延后到本帧末
		get_tree().call_deferred("change_scene_to_file", GAME_SCENE)
		return


func start_game() -> void:
	close_subpanels()
	RunState.reset_run()
	get_tree().paused = false
	get_tree().change_scene_to_file(GAME_SCENE)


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


func quit_game() -> void:
	get_tree().quit()


func _on_subpanel_visibility_changed() -> void:
	_sync_buttons_visibility()


func _sync_buttons_visibility() -> void:
	if _buttons != null:
		_buttons.visible = not is_subpanel_open()
	if _title != null:
		_title.visible = not is_subpanel_open()


func _handle_escape_pressed() -> bool:
	if not is_subpanel_open():
		return false
	close_subpanels()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _handle_escape_pressed():
		get_viewport().set_input_as_handled()
