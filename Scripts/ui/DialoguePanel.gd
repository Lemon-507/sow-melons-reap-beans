extends CanvasLayer
## 新手教程对话面板（D-021）
##
## 打开时：显示、暂停游戏（get_tree().paused = true）、鼠标可见；关闭时：恢复暂停、捕获鼠标、隐藏。
## 参考 ShopPanel / ResultPanel：process_mode = ALWAYS；加入 "dialogue_panel" 组；与商店/结算面板互斥。
## 文案全部来自 Scripts/systems/TutorialDialogue.gd（数据模块）；本脚本只管状态机与输入。
## 状态：开场（3 页，OPENING）→ 主题菜单（MENU）↔ 主题页（PAGE）。E/空格/回车/左键继续；数字键 1–8 选题；ESC 关闭。
## D-022：菜单新增动作项“交付物品”（第 7 项，位于“现在该做什么”与“再见”之间）：
##   有可卖物 → 关闭对话并打开 InventoryPanel 交付模式（交付关闭后恢复游戏，不自动回对话）；
##   无可卖物 → toast 提示并留在主题菜单。
## 细节：打开对话的那次 E 按键不会被当成“下一页”（首帧输入保护）；ESC 关闭时 set_input_as_handled，
## 不会被 PlayerController 再处理；对话期间计时/怪物停止（与商店一致）。

signal opened()
signal closed()

## 右键/左键继续等判定用
const PANEL_LAYER := 25

@onready var _speaker: Label = $Root/Center/Panel/Margin/VBox/Header/Speaker
@onready var _page_info: Label = $Root/Center/Panel/Margin/VBox/Header/PageInfo
@onready var _title: Label = $Root/Center/Panel/Margin/VBox/Title
@onready var _body: Label = $Root/Center/Panel/Margin/VBox/Body
@onready var _menu: VBoxContainer = $Root/Center/Panel/Margin/VBox/Menu
@onready var _suggest: Label = $Root/Center/Panel/Margin/VBox/Menu/Suggest
@onready var _items: VBoxContainer = $Root/Center/Panel/Margin/VBox/Menu/Items
@onready var _footer: Label = $Root/Center/Panel/Margin/VBox/Footer
@onready var _back_button: Button = $Root/Center/Panel/Margin/VBox/Buttons/BackButton
@onready var _close_button: Button = $Root/Center/Panel/Margin/VBox/Buttons/CloseButton

const MODE_OPENING := "opening"
const MODE_PAGE := "page"
const MODE_MENU := "menu"

var _mode: String = MODE_MENU
var _topic_id: String = ""
var _pages: Array[String] = []
var _page_index: int = 0
var _opened_frame: int = -1
## 最近一次请求的鼠标模式（open=VISIBLE / close=CAPTURED）；headless 下 Input.mouse_mode 不可观测，
## 测试用该字段断言“请求了捕获/可见”（正常游玩时 Input.mouse_mode 同步设置）。
var last_mouse_mode: int = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("dialogue_panel")
	visible = false
	layer = PANEL_LAYER
	_speaker.text = "%s · 货船「%s」" % [TutorialDialogue.GUIDE_NAME, TutorialDialogue.SHIP_NAME]
	_close_button.pressed.connect(close)
	_back_button.pressed.connect(back_to_menu)
	_build_menu()


func _build_menu() -> void:
	for child in _items.get_children():
		child.queue_free()
	var ids := TutorialDialogue.get_topic_ids()
	for index in range(ids.size()):
		var topic_id := ids[index]
		var button := Button.new()
		button.text = "%d. %s" % [index + 1, TutorialDialogue.get_topic_title(topic_id)]
		button.focus_mode = Control.FOCUS_NONE
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 17)
		button.custom_minimum_size = Vector2(0, 34)
		button.pressed.connect(_on_topic_button.bind(topic_id))
		_items.add_child(button)


# ================================================================ 公共 API（输入/测试/自动化共用）

func is_open() -> bool:
	return visible


func get_mode() -> String:
	return _mode


func get_topic_id() -> String:
	return _topic_id


func get_page_index() -> int:
	return _page_index


func get_page_count() -> int:
	return _pages.size()


## 打开对话。opening=true 显示开场 3 页（首次自动/首次 E）；opening=false 直接进主题菜单（重读）。
## 返回是否成功打开（已在显示/结算面板打开/场景缺少必要节点时为 false）。
func open(opening: bool = true) -> bool:
	if visible:
		return false
	if _result_panel_open() or _inventory_panel_open():
		return false
	_close_shop_if_open()
	_opened_frame = Engine.get_process_frames()
	RunState.guide_met = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	last_mouse_mode = Input.MOUSE_MODE_VISIBLE
	if opening:
		_mode = MODE_OPENING
		_topic_id = ""
		_pages = TutorialDialogue.get_opening_pages()
	else:
		_mode = MODE_MENU
		_topic_id = ""
		_pages = []
	_page_index = 0
	_render()
	opened.emit()
	return true


func close() -> void:
	if not visible:
		return
	visible = false
	_mode = MODE_MENU
	_topic_id = ""
	_pages = []
	_page_index = 0
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	last_mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


## 继续：开场逐页→菜单；主题页逐页→（读完）回菜单；“再见”读完关闭。菜单模式无操作。
func advance() -> void:
	if not visible:
		return
	match _mode:
		MODE_OPENING:
			_page_index += 1
			if _page_index >= _pages.size():
				_show_menu()
			else:
				_render()
		MODE_PAGE:
			_page_index += 1
			if _page_index >= _pages.size():
				if _topic_id == "bye":
					close()
				else:
					_show_menu()
			else:
				_render()
		_:
			pass


## 选中主题：文字主题 → 打开第一页；动作项“交付物品” → 关闭对话并打开交付面板（D-022）。
## 仅菜单模式下可用。无可卖物 / 缺少 InventoryPanel 时 toast 提示并留在菜单，返回 false。
func select_topic(topic_id: String) -> bool:
	if not visible or _mode != MODE_MENU:
		return false
	if topic_id == "deliver":
		return _open_delivery_from_dialogue()
	if not TutorialDialogue.has_topic(topic_id) or TutorialDialogue.is_action_topic(topic_id):
		return false
	_topic_id = topic_id
	_pages = TutorialDialogue.get_pages(topic_id)
	_page_index = 0
	_mode = MODE_PAGE
	_render()
	return true


## 从当前页/开场返回主题菜单
func back_to_menu() -> void:
	if not visible or _mode == MODE_MENU:
		return
	_show_menu()


func _show_menu() -> void:
	_mode = MODE_MENU
	_topic_id = ""
	_pages = []
	_page_index = 0
	_render()


# ================================================================ 输入

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# 首帧保护：打开对话的那次 E/左键（同一帧内继续传播到本节点）不能立刻翻页
	if Engine.get_process_frames() <= _opened_frame:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
		return
	if _mode == MODE_MENU:
		if event is InputEventKey:
			var key_event := event as InputEventKey
			if key_event.pressed and not key_event.echo:
				var index := _digit_from_event(key_event)
				var ids := TutorialDialogue.get_topic_ids()
				if index >= 1 and index <= ids.size():
					select_topic(ids[index - 1])
					get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var page_key := event as InputEventKey
		if page_key.pressed and not page_key.echo:
			if page_key.keycode == KEY_BACKSPACE or page_key.physical_keycode == KEY_BACKSPACE:
				back_to_menu()
				get_viewport().set_input_as_handled()
				return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		advance()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			advance()
			get_viewport().set_input_as_handled()


func _on_topic_button(topic_id: String) -> void:
	if not visible or _mode != MODE_MENU:
		return
	select_topic(topic_id)


# ================================================================ 渲染

func _render() -> void:
	if _mode == MODE_MENU:
		_title.text = "想聊点什么？"
		_page_info.text = "主题菜单"
		_menu.visible = true
		_body.visible = false
		_back_button.visible = false
		_suggest.text = "%s的建议：%s" % [TutorialDialogue.GUIDE_NAME, TutorialDialogue.next_step_text()]
		_footer.text = "数字键 1–%d 选话题 · 也可点击选项 · ESC 关闭" % TutorialDialogue.get_topic_ids().size()
		return
	_menu.visible = false
	_body.visible = true
	_back_button.visible = _mode == MODE_PAGE
	if _mode == MODE_OPENING:
		_title.text = "开场"
		_page_info.text = "开场 %d/%d" % [_page_index + 1, _pages.size()]
		_footer.text = "E / 空格 / 回车 / 鼠标左键 继续 · Backspace 跳过开场 · ESC 关闭"
	else:
		_title.text = TutorialDialogue.get_topic_title(_topic_id)
		_page_info.text = "%d/%d" % [_page_index + 1, _pages.size()]
		_footer.text = "E / 空格 / 回车 / 鼠标左键 继续 · Backspace 返回菜单 · ESC 关闭"
	_body.text = _pages[_page_index] if _page_index < _pages.size() else ""


# ================================================================ 内部工具

func _digit_from_event(event: InputEventKey) -> int:
	var code := event.keycode
	if code == 0:
		code = event.physical_keycode
	match code:
		KEY_1, KEY_KP_1:
			return 1
		KEY_2, KEY_KP_2:
			return 2
		KEY_3, KEY_KP_3:
			return 3
		KEY_4, KEY_KP_4:
			return 4
		KEY_5, KEY_KP_5:
			return 5
		KEY_6, KEY_KP_6:
			return 6
		KEY_7, KEY_KP_7:
			return 7
		KEY_8, KEY_KP_8:
			return 8
	return 0


## 菜单「交付物品」动作：有可卖物 → 关闭对话、打开 InventoryPanel 交付模式；否则 toast 并留在菜单。
func _open_delivery_from_dialogue() -> bool:
	var sellable := RunState.core_count() + RunState.elite_core_count() + RunState.mushroom_count
	if sellable <= 0:
		_show_toast("背包里没有核心或蘑菇（打怪掉核心 / 地上采蘑菇）")
		return false
	var inventory := get_tree().get_first_node_in_group("inventory_panel")
	if inventory == null or not inventory.has_method("open_deliver"):
		_show_toast("物品栏面板未加载（场景缺少 InventoryPanel）")
		return false
	close()
	var opened := bool(inventory.call("open_deliver"))
	if not opened:
		_show_toast("无法打开交付面板（可能有其它面板打开）")
	return opened


func _inventory_panel_open() -> bool:
	if not is_inside_tree():
		return false
	var inventory := get_tree().get_first_node_in_group("inventory_panel")
	return inventory != null and bool(inventory.get("visible"))


func _show_toast(text: String) -> void:
	if not is_inside_tree():
		return
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("show_toast"):
		hud.call("show_toast", text)


func _result_panel_open() -> bool:
	var panel := get_tree().get_first_node_in_group("result_panel") if is_inside_tree() else null
	return panel != null and bool(panel.get("visible"))


func _close_shop_if_open() -> void:
	if not is_inside_tree():
		return
	var shop := get_tree().get_first_node_in_group("shop_panel")
	if shop != null and bool(shop.get("visible")) and shop.has_method("close"):
		shop.call("close")
