extends CanvasLayer
## 商店面板（M3-S2）
##
## 打开时暂停游戏、鼠标可见；ESC 或关闭按钮退出。
## 商品与购买逻辑在 RunState.SHOP_ITEMS / RunState.buy_item（便于 headless 测试）。
## 面板节点 process_mode = ALWAYS，暂停时仍可操作。

@onready var _items: VBoxContainer = $Root/Center/Panel/Margin/VBox/Items
@onready var _gold_label: Label = $Root/Center/Panel/Margin/VBox/GoldLabel
@onready var _message: Label = $Root/Center/Panel/Margin/VBox/Message
@onready var _close_button: Button = $Root/Center/Panel/Margin/VBox/CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("shop_panel")
	visible = false
	_close_button.pressed.connect(close)
	_build_items()


func _build_items() -> void:
	for item_id in RunState.SHOP_ITEMS.keys():
		var item: Dictionary = RunState.SHOP_ITEMS[item_id]
		var button := Button.new()
		button.text = "%s    %d 金    —  %s" % [item["name"], item["price"], item["desc"]]
		button.focus_mode = Control.FOCUS_NONE
		# D-019：商品描述变长，面板加宽到 1040，按钮字号略降，保证 1280 宽不溢出
		button.add_theme_font_size_override("font_size", 15)
		button.pressed.connect(_on_buy.bind(item_id))
		_items.add_child(button)


func open() -> void:
	# D-022：互斥——物品栏打开或树已暂停（对话/结算/物品栏等）时不再叠开；正常流程树未暂停
	if visible or get_tree().paused or _inventory_panel_open():
		return
	visible = true
	_message.text = ""
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()


func _inventory_panel_open() -> bool:
	var inventory := get_tree().get_first_node_in_group("inventory_panel")
	return inventory != null and bool(inventory.get("visible"))


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _on_buy(item_id: String) -> void:
	if not visible:
		return
	var error := RunState.buy_item(item_id)
	if error.is_empty():
		_message.text = "已购买：%s" % RunState.SHOP_ITEMS[item_id]["name"]
		Sfx.play_recycle()
	else:
		_message.text = error
	_refresh()


func _refresh() -> void:
	_gold_label.text = "金币：%d" % RunState.gold
