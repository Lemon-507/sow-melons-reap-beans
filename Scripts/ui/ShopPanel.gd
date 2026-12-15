extends CanvasLayer
## 自动售货机面板（M3-S2；D-023 术语统一 + 种子解锁；D-025 适配 9 项商品、删除与旧面板的互斥）
##
## 打开时暂停游戏、鼠标可见；ESC 或关闭按钮退出。
## 商品与购买逻辑在 RunState.SHOP_ITEMS（9 项，顺序固定）/ RunState.buy_item（便于 headless 测试）；面板按
## RunState.SHOP_ITEMS.keys() 动态构建按钮，不硬编码商品列表；9 项在 1152×648 逻辑画布内完整显示（实测面板高 541，无需滚动）。
## 锁定的商品（南瓜种子←首次获得基础核心；霸主种子←首次获得强化核心）在面板内灰显/禁用，
## 并在按钮上显示解锁条件（RunState.get_shop_item_lock_hint）；open() / refresh() 按最新状态重渲染，
## 解锁后按钮恢复可买；锁定时购买会被 RunState.buy_item 拒绝且不扣钱。
## 购买成功后立即 refresh()；HUD 自己订阅 RunState.inventory_changed，暂停中也会即时刷新物品栏/金币。
## 面板节点 process_mode = ALWAYS，暂停时仍可操作。

@onready var _items: VBoxContainer = $Root/Center/Panel/Margin/VBox/Items
@onready var _gold_label: Label = $Root/Center/Panel/Margin/VBox/GoldLabel
@onready var _message: Label = $Root/Center/Panel/Margin/VBox/Message
@onready var _close_button: Button = $Root/Center/Panel/Margin/VBox/CloseButton

## 锁定商品灰显（按钮整体压暗 + 禁用字体颜色变灰）
const LOCKED_MODULATE := Color(0.62, 0.64, 0.70, 1.0)
const LOCKED_FONT_COLOR := Color(0.64, 0.66, 0.70, 0.95)

## item_id → Button（顺序同 RunState.SHOP_ITEMS.keys()）
var _item_buttons: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("shop_panel")
	visible = false
	_close_button.pressed.connect(close)
	_build_items()


func _build_items() -> void:
	_item_buttons.clear()
	for item_id in RunState.SHOP_ITEMS.keys():
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		# D-019：商品描述变长，面板加宽到 1040，按钮字号略降，保证 1280 宽不溢出
		button.add_theme_font_size_override("font_size", 15)
		button.add_theme_color_override("font_disabled_color", LOCKED_FONT_COLOR)
		# 锁定提示追加在描述后，长文案自动换行，避免横向溢出
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.set_meta("item_id", item_id)
		button.pressed.connect(_on_buy.bind(item_id))
		_items.add_child(button)
		_item_buttons[item_id] = button
	refresh()


# ================================================================ 只读状态 API（测试 / 自动化共用）

func get_item_button(item_id: String) -> Button:
	return _item_buttons.get(item_id) as Button


func get_item_buttons() -> Dictionary:
	return _item_buttons.duplicate()


func is_item_locked(item_id: String) -> bool:
	return not RunState.is_shop_item_unlocked(item_id)


## 未解锁商品返回条件提示原文；已解锁返回 ""
func get_item_lock_hint(item_id: String) -> String:
	if not is_item_locked(item_id):
		return ""
	return str(RunState.SHOP_ITEMS.get(item_id, {}).get("lock_hint", ""))


func get_item_text(item_id: String) -> String:
	var button := get_item_button(item_id)
	return button.text if button != null else ""


## 某商品当下面板状态（解锁/提示 + 按钮实际 disabled/text，便于断言 UI 与 RunState 一致）
func get_item_state(item_id: String) -> Dictionary:
	var button := get_item_button(item_id)
	var item: Dictionary = RunState.SHOP_ITEMS.get(item_id, {})
	var unlocked := RunState.is_shop_item_unlocked(item_id)
	return {
		"item_id": item_id,
		"name": str(item.get("name", "")),
		"price": int(item.get("price", 0)),
		"unlocked": unlocked,
		"locked": not unlocked,
		"disabled": button != null and button.disabled,
		"text": button.text if button != null else "",
		"lock_hint": get_item_lock_hint(item_id),
	}


func _item_text(item_id: String, item: Dictionary) -> String:
	# D-031：可选 price_text 覆盖默认价格展示；实际价格/购买规则仍由 RunState.buy_item 处理
	var price_text := str(item.get("price_text", ""))
	var price_display := price_text if not price_text.is_empty() else "%d 金" % int(item["price"])
	var text := "%s    %s    —  %s" % [item["name"], price_display, item["desc"]]
	var hint := get_item_lock_hint(item_id)
	if not hint.is_empty():
		text += "    · %s" % hint
	return text


## 按 RunState 当前解锁 / 金币状态重渲染（open() 与每次购买后调用；测试可直接调用）
func refresh() -> void:
	if _gold_label == null:
		return
	_gold_label.text = "金币：%d" % RunState.gold
	for item_id in _item_buttons.keys():
		var button := _item_buttons[item_id] as Button
		if button == null:
			continue
		var item: Dictionary = RunState.SHOP_ITEMS.get(item_id, {})
		var locked := is_item_locked(item_id)
		button.text = _item_text(item_id, item)
		button.disabled = locked
		button.tooltip_text = get_item_lock_hint(item_id)
		button.modulate = LOCKED_MODULATE if locked else Color(1, 1, 1, 1)


func open() -> void:
	# D-025：仅在已打开或树已暂停（结算等暂停面板）时拒绝，不再有旧面板互斥
	if visible or get_tree().paused:
		return
	visible = true
	_message.text = ""
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# D-023：每次打开都按最新解锁状态刷新（期间可能获得基础/强化核心）
	refresh()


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
	# D-023：锁定商品按钮已禁用；若被直接调用（测试/自动化）也只提示解锁条件，不扣钱
	if is_item_locked(item_id):
		_message.text = get_item_lock_hint(item_id)
		refresh()
		return
	var error := RunState.buy_item(item_id)
	if error.is_empty():
		_message.text = "已购买：%s" % RunState.SHOP_ITEMS[item_id]["name"]
		Sfx.play_recycle()
	else:
		_message.text = error
	refresh()
