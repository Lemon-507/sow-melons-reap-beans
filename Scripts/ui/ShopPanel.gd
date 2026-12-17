class_name ShopPanel
extends CanvasLayer
## 自动售货机商店（layer 20，ALWAYS）：9 项商品、锁定态、购买与 ESC 关闭。

const HINT_TEXT := "暂停中 · 点击购买 · 灰显商品需先解锁 · ESC 关闭"
const SUCCESS_TEXT := "已购买：%s"
const LOCKED_MODULATE := Color(0.62, 0.64, 0.70, 1.0)

var _buttons: Dictionary = {}
var _button_order: Array[String] = []
var _gold_label: Label
var _message_label: Label
var _open_state: bool = false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("shop_panel")
	visible = false
	_build_ui()
	_refresh()


func _build_ui() -> void:
	var root := UiKit.make_fullscreen_root("Root")
	add_child(root)
	root.add_child(UiKit.make_dim(Color(0.0, 0.0, 0.0, 0.55)))
	var center := UiKit.make_center_container()
	root.add_child(center)
	var card := UiKit.make_card(1040.0, 24.0, 20.0)
	center.add_child(card)
	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)
	var title := UiKit.make_label("自动售货机", 26, UiKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	title.name = "TitleLabel"
	vbox.add_child(title)
	_gold_label = UiKit.make_label("金币：0", 18, UiKit.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_gold_label.name = "GoldLabel"
	vbox.add_child(_gold_label)
	for item_id in RunState.SHOP_ORDER:
		var button := Button.new()
		button.name = "BuyButton%d" % _button_order.size()
		button.focus_mode = Control.FOCUS_NONE
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiKit.style_button(button, 15)
		button.pressed.connect(_on_buy_pressed.bind(item_id))
		vbox.add_child(button)
		_buttons[item_id] = button
		_button_order.append(item_id)
	_message_label = UiKit.make_label("", 15, Color(1.0, 0.85, 0.4, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_message_label.name = "Message"
	_message_label.visible = true
	vbox.add_child(_message_label)
	var hint := UiKit.make_label(HINT_TEXT, 13, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	hint.name = "HintLabel"
	vbox.add_child(hint)
	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.text = "关闭（ESC）"
	close_button.custom_minimum_size = Vector2(220.0, 40.0)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiKit.style_button(close_button, 18, 40.0, 220.0)
	close_button.pressed.connect(close)
	vbox.add_child(close_button)


func _refresh() -> void:
	if _gold_label != null:
		_gold_label.text = "金币：%d" % RunState.gold
	for item_id in _button_order:
		var button: Button = _buttons[item_id]
		var locked := RunState.is_item_locked(item_id)
		button.text = RunState.get_shop_button_text(item_id)
		button.disabled = locked
		button.modulate = LOCKED_MODULATE if locked else Color(1, 1, 1, 1)
		button.tooltip_text = RunState.get_shop_lock_hint(item_id) if locked else ""


func open() -> bool:
	if visible:
		return true
	if get_tree() == null or get_tree().paused:
		return false
	if _other_blocking_panel_visible():
		return false
	visible = true
	_open_state = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_message_label.text = ""
	_refresh()
	if get_tree() != null:
		get_tree().call_group("guide_npc", "on_blocking_ui_opened")
	return true


func close() -> void:
	if not visible:
		return
	visible = false
	_open_state = false
	_restore_gameplay_input()


func close_for_load() -> void:
	visible = false
	_open_state = false


func is_open() -> bool:
	return visible


func _restore_gameplay_input() -> void:
	if get_tree() == null:
		return
	if _other_blocking_panel_visible():
		return
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _other_blocking_panel_visible() -> bool:
	if get_tree() == null:
		return false
	for group_name in ["pause_menu", "result_panel", "save_panel"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node is CanvasLayer and (node as CanvasLayer).visible:
				return true
	return false


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		if get_tree() != null and get_tree().get_first_node_in_group("save_panel") != null:
			var save_panel := get_tree().get_first_node_in_group("save_panel")
			if save_panel is CanvasLayer and (save_panel as CanvasLayer).visible:
				return
		close()
		get_viewport().set_input_as_handled()


func _on_buy_pressed(item_id: String) -> void:
	if not visible:
		return
	var result := RunState.buy_item(item_id)
	if result.is_empty():
		_message_label.text = SUCCESS_TEXT % RunState.get_item_name(item_id)
		Sfx.play_recycle()
	else:
		_message_label.text = result
	_refresh()


func get_message_text() -> String:
	return _message_label.text if _message_label != null else ""


func get_buy_button(item_id: String) -> Button:
	return _buttons.get(item_id) as Button
