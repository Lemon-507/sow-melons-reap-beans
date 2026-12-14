extends CanvasLayer
## 物品栏 / 交付面板（D-022；修改 D-021 的“F 一键交付”；D-023 术语统一 + 清理旧入口）
##
## 查看模式（Tab）：暂停 + 鼠标可见；只读显示金币 / 种子 / 肥料 / 基础核心逐条价值 / 强化核心逐条价值 /
##   蘑菇 / 装备（已拥有/当前）/ 核心用途提示；无出售、使用、丢弃按钮；Tab 或 ESC 关闭。
## 交付模式（阿豆旁 F；F 是唯一交付入口）：暂停 + 鼠标可见；逐条勾选基础核心 / 强化核心（显示每个价值），
##   蘑菇一整行（整组卖/不卖）；默认全部不勾选；实时「已选 N 项 · 合计 X 金」；全选 / 清空 / 取消 / 确认交付；
##   确认调用 RunState.deliver_selected → 关闭 + toast 明细 + Sfx.play_recycle()；取消 / ESC / Tab 不改数据。
## 与自动售货机 / 结算 / 物品栏互斥：其它暂停面板打开或树暂停时 Tab 不生效；打开后首帧输入保护。
## 仅 UI 层（非实体，D-008 三层拆分不涉及）；不改任何逻辑数值 / 公式。

signal opened()
signal closed()

const PANEL_LAYER := 28
const MODE_VIEW := "view"
const MODE_DELIVER := "deliver"
const EMPTY_HINT := "背包里没有核心或蘑菇（打怪掉核心 / 地上采蘑菇）"
const NOTHING_SELECTED_HINT := "未选择要交付的物品（先勾选，或点取消 / ESC）"
const PANEL_MISSING_HINT := "物品栏面板未加载（场景缺少 InventoryPanel）"

@onready var _title: Label = $Root/Center/Panel/Margin/VBox/Header/Title
@onready var _mode_info: Label = $Root/Center/Panel/Margin/VBox/Header/ModeInfo
@onready var _gold_label: Label = $Root/Center/Panel/Margin/VBox/GoldLabel
@onready var _scroll: ScrollContainer = $Root/Center/Panel/Margin/VBox/Scroll
@onready var _rows: VBoxContainer = $Root/Center/Panel/Margin/VBox/Scroll/Rows
@onready var _total_label: Label = $Root/Center/Panel/Margin/VBox/TotalLabel
@onready var _select_all_button: Button = $Root/Center/Panel/Margin/VBox/Buttons/SelectAllButton
@onready var _clear_button: Button = $Root/Center/Panel/Margin/VBox/Buttons/ClearButton
@onready var _cancel_button: Button = $Root/Center/Panel/Margin/VBox/Buttons/CancelButton
@onready var _confirm_button: Button = $Root/Center/Panel/Margin/VBox/Buttons/ConfirmButton
@onready var _close_button: Button = $Root/Center/Panel/Margin/VBox/Buttons/CloseButton
@onready var _footer: Label = $Root/Center/Panel/Margin/VBox/Footer

var _mode: String = ""
var _opened_frame: int = -1
## 最近一次请求的鼠标模式（open=VISIBLE / close=CAPTURED）；headless 下 Input.mouse_mode 不可观测，
## 测试用该字段断言“请求了捕获/可见”（正常游玩时 Input.mouse_mode 同步设置）。
var last_mouse_mode: int = Input.MOUSE_MODE_VISIBLE
## 交付模式行（显示顺序）：{kind: "normal"|"elite"|"mushroom", index: 原数组索引, value: 计入合计的金币, control: CheckBox}
var _delivery_rows: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("inventory_panel")
	layer = PANEL_LAYER
	visible = false
	_select_all_button.pressed.connect(select_all)
	_clear_button.pressed.connect(clear_selection)
	_cancel_button.pressed.connect(cancel)
	_confirm_button.pressed.connect(confirm)
	_close_button.pressed.connect(cancel)


# ================================================================ 公共 API（输入 / 测试 / 自动化共用）

func is_open() -> bool:
	return visible


func get_mode() -> String:
	return _mode


## 打开只读查看模式（Tab）。成功返回 true；已有面板打开 / 树暂停（自动售货机/结算/物品栏）时返回 false。
func open_view() -> bool:
	if not _can_open():
		return false
	_begin_open(MODE_VIEW)
	return true


## 打开交付模式（阿豆旁 F）。没有可卖物时不打开，toast 提示并返回 false。
func open_deliver() -> bool:
	if not _can_open():
		return false
	if not _has_sellable():
		_show_toast(EMPTY_HINT)
		return false
	_begin_open(MODE_DELIVER)
	return true


## 关闭面板（查看/交付通用；不改变任何数据）。恢复游戏并捕获鼠标。
func close() -> void:
	if not visible:
		return
	visible = false
	_mode = ""
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	last_mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


## 取消：等同关闭，不改数据
func cancel() -> void:
	close()


## 交付模式：全选（所有核心行 + 蘑菇行）
func select_all() -> void:
	if not visible or _mode != MODE_DELIVER:
		return
	for row in _delivery_rows:
		(row["control"] as CheckBox).set_pressed_no_signal(true)
	_update_total()


## 交付模式：清空选择
func clear_selection() -> void:
	if not visible or _mode != MODE_DELIVER:
		return
	for row in _delivery_rows:
		(row["control"] as CheckBox).set_pressed_no_signal(false)
	_update_total()


## 交付模式：勾选 / 取消某一行（按显示顺序位置；测试与鼠标共用同一状态）
func set_row_selected(position: int, checked: bool) -> bool:
	if not visible or _mode != MODE_DELIVER:
		return false
	if position < 0 or position >= _delivery_rows.size():
		return false
	var control := _delivery_rows[position].get("control") as CheckBox
	if control == null:
		return false
	control.set_pressed_no_signal(checked)
	_update_total()
	return true


func is_row_selected(position: int) -> bool:
	if position < 0 or position >= _delivery_rows.size():
		return false
	var control := _delivery_rows[position].get("control") as CheckBox
	return control != null and control.button_pressed


## 显示顺序位置 → 行信息（不含控件引用）；越界返回 {}
func get_row_info(position: int) -> Dictionary:
	if position < 0 or position >= _delivery_rows.size():
		return {}
	var row: Dictionary = _delivery_rows[position]
	var control := row.get("control") as CheckBox
	return {
		"kind": str(row.get("kind", "")),
		"index": int(row.get("index", -1)),
		"value": int(row.get("value", 0)),
		"text": control.text if control != null else "",
		"selected": control.button_pressed if control != null else false,
	}


func get_row_count() -> int:
	return _delivery_rows.size()


## 当前勾选：原数组索引（升序）+ 蘑菇是否整组出售
func get_selection() -> Dictionary:
	var normal: Array[int] = []
	var elite: Array[int] = []
	var mushrooms := false
	for row in _delivery_rows:
		var control := row.get("control") as CheckBox
		if control == null or not control.button_pressed:
			continue
		match str(row.get("kind", "")):
			"normal":
				normal.append(int(row.get("index", -1)))
			"elite":
				elite.append(int(row.get("index", -1)))
			"mushroom":
				mushrooms = true
	normal.sort()
	elite.sort()
	return {"normal": normal, "elite": elite, "mushrooms": mushrooms}


func get_selected_count() -> int:
	var count := 0
	for row in _delivery_rows:
		var control := row.get("control") as CheckBox
		if control != null and control.button_pressed:
			count += 1
	return count


func get_total_gold() -> int:
	var total := 0
	for row in _delivery_rows:
		var control := row.get("control") as CheckBox
		if control != null and control.button_pressed:
			total += int(row.get("value", 0))
	return total


## 所有行/提示的文本（含查看模式只读行；测试用）
func get_list_text() -> String:
	var parts: Array[String] = []
	for child in _rows.get_children():
		if child is Label:
			parts.append((child as Label).text)
		elif child is CheckBox:
			parts.append((child as CheckBox).text)
	return "\n".join(parts)


func get_total_label_text() -> String:
	return _total_label.text


func get_gold_label_text() -> String:
	return _gold_label.text


## 确认交付（仅交付模式）：调用 RunState.deliver_selected → 关闭 + toast 明细 + Sfx。
## 空选择：不关闭、不改数据，toast 提示。返回是否已成功交付并关闭。
func confirm() -> bool:
	if not visible or _mode != MODE_DELIVER:
		return false
	var selection := get_selection()
	var normal_indices: Array = selection["normal"]
	var elite_indices: Array = selection["elite"]
	var mushroom_selected := bool(selection["mushrooms"])
	if normal_indices.is_empty() and elite_indices.is_empty() and not mushroom_selected:
		_show_toast(NOTHING_SELECTED_HINT)
		return false
	var result := RunState.deliver_selected(normal_indices, elite_indices, mushroom_selected)
	var toast_text := "交付 基础核心 %d（+%d 金）、强化核心 %d（+%d 金）、蘑菇 %d（+%d 金）：共 +%d 金（当前金币 %d）" % [
		int(result.get("normal_count", 0)),
		int(result.get("normal_gold", 0)),
		int(result.get("elite_count", 0)),
		int(result.get("elite_gold", 0)),
		int(result.get("mushroom_count", 0)),
		int(result.get("mushroom_gold", 0)),
		int(result.get("gold", 0)),
		int(result.get("gold_after", RunState.gold)),
	]
	close()
	Sfx.play_recycle()
	_show_toast(toast_text)
	return true


# ================================================================ 输入（Tab / ESC / Enter）

## 统一输入处理：可见时处理 ESC / Tab / Enter；不可见时仅处理 Tab 打开查看（其它暂停面板打开时不响应）。
## 返回值表示是否已消费该事件。同时挂在 _input 与 _unhandled_input 上：_input 先拿到（避免 Tab 被焦点机制吞掉），
## 真实引擎里 _input 会 set_input_as_handled；测试直接调任一入口也能工作。
func _input(event: InputEvent) -> void:
	_handle_input(event)


func _unhandled_input(event: InputEvent) -> void:
	_handle_input(event)


func _handle_input(event: InputEvent) -> void:
	if visible:
		if Engine.get_process_frames() <= _opened_frame:
			return
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("inventory"):
			close()
			get_viewport().set_input_as_handled()
			return
		if _mode == MODE_DELIVER and event.is_action_pressed("ui_accept"):
			confirm()
			get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed("inventory"):
		return
	if get_tree().paused or _blocking_panel_open():
		return
	if open_view():
		get_viewport().set_input_as_handled()


# ================================================================ 打开 / 关闭内部

func _has_sellable() -> bool:
	return RunState.core_count() > 0 or RunState.elite_core_count() > 0 or RunState.mushroom_count > 0


func _can_open() -> bool:
	if visible:
		return false
	if get_tree().paused:
		return false
	if _blocking_panel_open():
		return false
	return true


func _blocking_panel_open() -> bool:
	for group_name in ["shop_panel", "result_panel"]:
		var panel := get_tree().get_first_node_in_group(group_name)
		if panel != null and bool(panel.get("visible")):
			return true
	return false


func _begin_open(mode: String) -> void:
	_opened_frame = Engine.get_process_frames()
	_mode = mode
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	last_mouse_mode = Input.MOUSE_MODE_VISIBLE
	_gold_label.text = "金币：%d" % RunState.gold
	if mode == MODE_VIEW:
		_build_view_rows()
		_title.text = "物品栏"
		_mode_info.text = "只读查看 · Tab / ESC 关闭"
		_select_all_button.visible = false
		_clear_button.visible = false
		_cancel_button.visible = false
		_confirm_button.visible = false
		_close_button.visible = true
		_total_label.text = "可卖合计：%d 金（基础核心 %d 个 / 强化核心 %d 个 / 蘑菇 %d 朵）" % [
			RunState.core_total_gold() + RunState.elite_core_total_gold() + RunState.mushroom_total_gold(),
			RunState.core_count(),
			RunState.elite_core_count(),
			RunState.mushroom_count,
		]
		_footer.text = "只读：不会出售或使用任何物品 · Tab / ESC 关闭"
	else:
		_build_deliver_rows()
		# D-023：旧菜单交付入口已删除；交付模式标题改为“交付给阿豆”（F 是唯一交付入口）
		_title.text = "交付给%s" % TutorialDialogue.GUIDE_NAME
		_mode_info.text = "勾选要卖的，默认都不勾"
		_select_all_button.visible = true
		_clear_button.visible = true
		_cancel_button.visible = true
		_confirm_button.visible = true
		_close_button.visible = false
		_update_total()
		_footer.text = "鼠标勾选 · Enter 确认交付 · ESC 取消 · Tab 关闭 · 全选 / 清空"
	_scroll.scroll_vertical = 0
	opened.emit()


# ================================================================ 构建行

func _clear_rows() -> void:
	_delivery_rows.clear()
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()


func _build_view_rows() -> void:
	_clear_rows()
	# 种子 / 肥料
	_add_view_label("— 种子与肥料 —", 15, Color(0.8, 0.9, 1.0, 1.0))
	_add_view_label(
		"胡萝卜种子 ×%d　南瓜种子 ×%d　霸主种子 ×%d　肥料 ×%d" % [
			RunState.seed_count("carrot"),
			RunState.seed_count("pumpkin"),
			RunState.seed_count("boss"),
			RunState.fertilizer_count,
		],
		17
	)
	# 基础核心逐条
	_add_view_label("— 基础核心（逐条）—", 15, Color(0.8, 0.9, 1.0, 1.0))
	if RunState.core_values.is_empty():
		_add_view_label("基础核心：无", 17)
	else:
		for index in range(RunState.core_values.size()):
			_add_view_label("基础核心 #%d · 价值 %d 金" % [index + 1, RunState.core_values[index]], 17)
	# 强化核心逐条
	_add_view_label("— 强化核心（逐条）—", 15, Color(0.8, 0.9, 1.0, 1.0))
	if RunState.elite_core_values.is_empty():
		_add_view_label("强化核心：无", 17)
	else:
		for index in range(RunState.elite_core_values.size()):
			_add_view_label("强化核心 #%d · 价值 %d 金" % [index + 1, RunState.elite_core_values[index]], 17)
	# 蘑菇 / 肥料
	_add_view_label("— 蘑菇 —", 15, Color(0.8, 0.9, 1.0, 1.0))
	if RunState.mushroom_count <= 0:
		_add_view_label("蘑菇：无", 17)
	else:
		_add_view_label("蘑菇 ×%d（每朵 %d 金，共 %d 金）" % [
			RunState.mushroom_count,
			RunState.MUSHROOM_PRICE,
			RunState.mushroom_total_gold(),
		], 17)
	# 装备
	_add_view_label("— 装备 —", 15, Color(0.8, 0.9, 1.0, 1.0))
	for tool_id in RunState.TOOL_SLOTS:
		var owned := RunState.owned_tools.has(tool_id)
		var is_current := RunState.current_tool_id == tool_id
		var state_text := "未拥有"
		if owned:
			state_text = "已拥有" + ("（当前）" if is_current else "")
		_add_view_label("%s：%s" % [str(RunState.TOOL_NAMES.get(tool_id, tool_id)), state_text], 17)
	# 用途提示
	_add_view_label("— 核心用途 —", 15, Color(0.8, 0.9, 1.0, 1.0))
	_add_view_label("基础核心：步枪门槛需 1 个（购买消耗）/ 可交给阿豆出售", 16, Color(1.0, 0.9, 0.55, 1.0))
	_add_view_label("强化核心：霸主南瓜仪式需 1 个 / 可交给阿豆出售", 16, Color(1.0, 0.9, 0.55, 1.0))
	_add_view_label("可卖：基础核心、强化核心、蘑菇；种子 / 肥料 / 霸主种子不回收。", 14, Color(0.8, 0.82, 0.85, 0.95))


func _build_deliver_rows() -> void:
	_clear_rows()
	# 显示顺序：价值降序（同值按原索引升序）；但每行保留原数组索引，确认时按原索引删除，绝不删错。
	for index in _sorted_indices_desc(RunState.core_values):
		_add_deliver_row("normal", index, RunState.core_values[index], "基础核心 · 价值 %d 金" % RunState.core_values[index])
	for index in _sorted_indices_desc(RunState.elite_core_values):
		_add_deliver_row("elite", index, RunState.elite_core_values[index], "强化核心 · 价值 %d 金" % RunState.elite_core_values[index])
	if RunState.mushroom_count > 0:
		var total := RunState.mushroom_count * RunState.MUSHROOM_PRICE
		_add_deliver_row("mushroom", -1, total, "蘑菇 ×%d · 每朵 %d 金（共 %d 金）" % [
			RunState.mushroom_count,
			RunState.MUSHROOM_PRICE,
			total,
		])
	_add_deliver_row_hint("可卖：基础核心、强化核心、蘑菇；种子 / 肥料 / 霸主种子不回收。")


func _add_view_label(text: String, font_size: int = 17, color: Color = Color(1, 1, 1, 1)) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_rows.add_child(label)


func _add_deliver_row_hint(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color(0.78, 0.8, 0.84, 0.9))
	_rows.add_child(label)


func _add_deliver_row(kind: String, index: int, value: int, text: String) -> void:
	var check := CheckBox.new()
	check.text = text
	check.focus_mode = Control.FOCUS_NONE
	check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	check.add_theme_font_size_override("font_size", 17)
	check.button_pressed = false
	check.toggled.connect(_on_row_toggled)
	_rows.add_child(check)
	_delivery_rows.append({"kind": kind, "index": index, "value": value, "control": check})


func _on_row_toggled(_pressed: bool) -> void:
	_update_total()


func _update_total() -> void:
	var count := 0
	var total := 0
	for row in _delivery_rows:
		var control := row.get("control") as CheckBox
		if control != null and control.button_pressed:
			count += 1
			total += int(row.get("value", 0))
	_total_label.text = "已选：%d 项 · 合计：%d 金" % [count, total]


# ================================================================ 内部工具

## 价值降序（同值按原索引升序）的原数组索引
func _sorted_indices_desc(values: Array[int]) -> Array[int]:
	var indices: Array[int] = []
	for index in range(values.size()):
		indices.append(index)
	indices.sort_custom(func(a: int, b: int) -> bool:
		if values[a] != values[b]:
			return values[a] > values[b]
		return a < b
	)
	return indices


func _show_toast(text: String) -> void:
	if not is_inside_tree():
		return
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("show_toast"):
		hud.call("show_toast", text)
