extends Node
## D-022 物品栏与选择性交付 专项回归测试（新增第 14 个测试）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m5_inventory_test.tscn -Frames 900 -NoImport
##
## 覆盖：
## 1) RunState.deliver_selected：部分普通核心 / 部分强化核心 / 蘑菇卖或不卖 / 返回明细 / 原索引映射 /
##    越界重复非数字索引安全 / 空选择 / 旧 API（recycle_cores、recycle_elite_cores、sell_mushrooms、
##    deliver_cores_and_mushrooms）仍可用。
## 2) 最低价值消耗：consume_core / consume_elite_core 移除价值最低者；买步枪与仪式路径验证（保留高价值核心）。
## 3) InventoryPanel 查看模式（Tab）：可见/暂停/鼠标；只读内容（金币/种子/肥料/核心逐条/蘑菇/装备/用途提示/空状态）；
##    无出售/使用/丢弃按钮；Tab/ESC/按钮关闭；暂停计时。
## 4) 交付模式（F/对话）：逐条核心+价值、蘑菇整组一行、默认全不选、合计实时、全选/清空、鼠标勾选、
##    部分/全部确认、取消/空确认、Enter 确认、Tab/ESC 关闭不改数据、无货不打开、行数多时滚动容器。
## 5) 互斥：对话/商店/结算/物品栏任一暂停面板打开时 Tab 不叠开；物品栏打开时对话/商店不叠开；首帧保护。
## 6) 阿豆/对话联动：F 打开交付模式而非直接卖光；无货 toast；对话「交付物品」→ 关闭对话打开交付面板，
##    交付后不自动回对话；无可卖物留在菜单并 toast；数字键 7 触发。
## 7) F 优先级/Interaction：阿豆旁 F 打开面板不施肥；无货弹 toast 不开面板；地块旁 F 仍施肥；
##    prompt 含按 E/按 F；try_secondary_interact 目标判断。
## 8) HUD 提示「[Tab] 物品栏」与 InputMap 的 inventory=Tab；1–4 等快捷键不受影响。
## 随机性控制：核心价值用固定数值；合计/金币按实际值断言。

const INVENTORY_SCENE := preload("res://Scenes/UI/InventoryPanel.tscn")
const DIALOGUE_SCENE := preload("res://Scenes/UI/DialoguePanel.tscn")
const GUIDE_SCENE := preload("res://Scenes/Props/GuideNPC.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
const SHOP_SCENE := preload("res://Scenes/UI/ShopPanel.tscn")
const RESULT_SCENE := preload("res://Scenes/UI/ResultPanel.tscn")
const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")
const BOSS_PLOT_SCENE := preload("res://Scenes/Props/BossPlot.tscn")
const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const INTERACTION_SCRIPT := preload("res://Scripts/player/InteractionComponent.gd")

const ROW_BASE := "Root/Center/Panel/Margin/VBox/Scroll/Rows"
const BUTTON_BASE := "Root/Center/Panel/Margin/VBox/Buttons"

var _failed: bool = false
var _hud: Node = null
var _inventory: Node = null


func _ready() -> void:
	_hud = HUD_SCENE.instantiate()
	add_child(_hud)
	_inventory = INVENTORY_SCENE.instantiate()
	add_child(_inventory)

	_test_deliver_selected()
	_test_deliver_selected_index_mapping()
	_test_lowest_value_consume()
	await _test_ritual_consumes_lowest_elite()
	await _test_old_apis_and_hud_input()
	await _test_view_mode()
	await _test_deliver_mode_rows_and_confirm()
	await _test_deliver_mode_cancel_empty_and_keys()
	await _test_many_rows_scroll()
	await _test_mutex()
	await _test_dialogue_deliver_action()
	await _test_guide_f_and_f_priority()

	print("[m5_inventory_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


# ================================================================ 1) deliver_selected

func _test_deliver_selected() -> void:
	RunState.reset_run()
	_expect_bool("deliver_selected exists", RunState.has_method("deliver_selected"), true)

	# 空选择：全 0、不改数据、不报错
	var empty: Dictionary = RunState.deliver_selected([], [], false)
	_expect_int("empty normal_count", int(empty.get("normal_count", -1)), 0)
	_expect_int("empty normal_gold", int(empty.get("normal_gold", -1)), 0)
	_expect_int("empty elite_count", int(empty.get("elite_count", -1)), 0)
	_expect_int("empty elite_gold", int(empty.get("elite_gold", -1)), 0)
	_expect_int("empty mushroom_count", int(empty.get("mushroom_count", -1)), 0)
	_expect_int("empty mushroom_gold", int(empty.get("mushroom_gold", -1)), 0)
	_expect_int("empty gold", int(empty.get("gold", -1)), 0)
	_expect_int("empty gold_after", int(empty.get("gold_after", -1)), 0)
	_expect_int("empty keeps gold", RunState.gold, 0)

	RunState.add_core(150)
	RunState.add_core(108)
	RunState.add_core(132)
	RunState.add_elite_core(450)
	RunState.add_elite_core(324)
	RunState.add_mushroom(3)

	# 越界 / 负数 / 非数字索引全部忽略
	var invalid: Dictionary = RunState.deliver_selected([99, -1, 5, "x", null], [2, -2, "y"], false)
	_expect_int("invalid selection normal_count", int(invalid.get("normal_count", -1)), 0)
	_expect_int("invalid selection elite_count", int(invalid.get("elite_count", -1)), 0)
	_expect_int("invalid selection gold", int(invalid.get("gold", -1)), 0)
	_expect_int("invalid selection keeps normal cores", RunState.core_count(), 3)
	_expect_int("invalid selection keeps elite cores", RunState.elite_core_count(), 2)
	_expect_int("invalid selection keeps mushrooms", RunState.mushroom_count, 3)
	_expect_int("invalid selection keeps gold", RunState.gold, 0)

	# 部分普通核心（索引 2 = 132）+ 部分强化核心（索引 1 = 324），蘑菇不卖
	var r1: Dictionary = RunState.deliver_selected([2], [1], false)
	_expect_int("partial normal_count", int(r1.get("normal_count", -1)), 1)
	_expect_int("partial normal_gold", int(r1.get("normal_gold", -1)), 132)
	_expect_int("partial elite_count", int(r1.get("elite_count", -1)), 1)
	_expect_int("partial elite_gold", int(r1.get("elite_gold", -1)), 324)
	_expect_int("partial mushroom_count", int(r1.get("mushroom_count", -1)), 0)
	_expect_int("partial mushroom_gold", int(r1.get("mushroom_gold", -1)), 0)
	_expect_int("partial gold", int(r1.get("gold", -1)), 132 + 324)
	_expect_int("partial gold_after", int(r1.get("gold_after", -1)), 456)
	_expect_int("partial RunState gold", RunState.gold, 456)
	_expect_bool("partial keeps normal [150,108]", RunState.core_values.size() == 2 and RunState.core_values[0] == 150 and RunState.core_values[1] == 108, true)
	_expect_bool("partial keeps elite [450]", RunState.elite_core_values.size() == 1 and RunState.elite_core_values[0] == 450, true)
	_expect_int("partial keeps mushrooms", RunState.mushroom_count, 3)

	# 重复 + 越界：只卖一次；蘑菇整组卖
	var r2: Dictionary = RunState.deliver_selected([0, 0, 5, -1, 99], [], true)
	_expect_int("dup normal_count", int(r2.get("normal_count", -1)), 1)
	_expect_int("dup normal_gold", int(r2.get("normal_gold", -1)), 150)
	_expect_int("dup elite_count", int(r2.get("elite_count", -1)), 0)
	_expect_int("dup mushroom_count", int(r2.get("mushroom_count", -1)), 3)
	_expect_int("dup mushroom_gold", int(r2.get("mushroom_gold", -1)), 60)
	_expect_int("dup gold", int(r2.get("gold", -1)), 150 + 60)
	_expect_int("dup gold_after", int(r2.get("gold_after", -1)), 456 + 210)
	_expect_bool("dup keeps normal [108]", RunState.core_values.size() == 1 and RunState.core_values[0] == 108, true)
	_expect_int("dup keeps elite", RunState.elite_core_count(), 1)
	_expect_int("dup clears mushrooms", RunState.mushroom_count, 0)
	_expect_int("dup RunState gold", RunState.gold, 666)

	# 全不选且不卖蘑菇：不改数据
	var none: Dictionary = RunState.deliver_selected([], [], false)
	_expect_int("none gold 0", int(none.get("gold", -1)), 0)
	_expect_int("none gold_after current", int(none.get("gold_after", -1)), 666)
	_expect_int("none keeps normal", RunState.core_count(), 1)
	_expect_int("none keeps elite", RunState.elite_core_count(), 1)


## 按“原数组索引”交付（显示顺序会按价值降序重排，但确认时必须按原索引删除，不能删错）
func _test_deliver_selected_index_mapping() -> void:
	RunState.reset_run()
	RunState.add_core(150)   # 索引 0
	RunState.add_core(108)   # 索引 1
	RunState.add_core(132)   # 索引 2
	RunState.add_elite_core(450)  # 索引 0
	RunState.add_elite_core(324)  # 索引 1
	RunState.add_mushroom(1)
	var result: Dictionary = RunState.deliver_selected([0], [0], true)
	_expect_int("index mapping normal_gold (idx0=150)", int(result.get("normal_gold", -1)), 150)
	_expect_int("index mapping elite_gold (idx0=450)", int(result.get("elite_gold", -1)), 450)
	_expect_int("index mapping mushroom_gold", int(result.get("mushroom_gold", -1)), 20)
	_expect_int("index mapping total", int(result.get("gold", -1)), 620)
	_expect_bool("index mapping keeps normal [108,132]", RunState.core_values.size() == 2 and RunState.core_values[0] == 108 and RunState.core_values[1] == 132, true)
	_expect_bool("index mapping keeps elite [324]", RunState.elite_core_values.size() == 1 and RunState.elite_core_values[0] == 324, true)


# ================================================================ 2) 最低价值消耗

func _test_lowest_value_consume() -> void:
	# consume_core：移除价值最低者（150,108,132 → 移除 108）
	RunState.reset_run()
	RunState.add_core(150)
	RunState.add_core(108)
	RunState.add_core(132)
	_expect_bool("consume_core returns true", RunState.consume_core(), true)
	_expect_int("consume_core count 2", RunState.core_count(), 2)
	_expect_bool("consume_core removed lowest 108", not RunState.core_values.has(108), true)
	_expect_bool("consume_core kept 150", RunState.core_values.has(150), true)
	_expect_bool("consume_core kept 132", RunState.core_values.has(132), true)
	_expect_int("consume_core remaining total 282", RunState.core_total_gold(), 282)
	_expect_bool("consume_core second ok", RunState.consume_core(), true)
	_expect_bool("consume_core third ok", RunState.consume_core(), true)
	_expect_bool("consume_core on empty false", RunState.consume_core(), false)

	# 同值任取：两个 150，消耗后剩 1 个 150
	RunState.reset_run()
	RunState.add_core(150)
	RunState.add_core(150)
	_expect_bool("consume_core equal values", RunState.consume_core(), true)
	_expect_bool("consume_core equal leaves one 150", RunState.core_count() == 1 and RunState.core_values[0] == 150, true)

	# 买步枪（300 金 + 1 普通核心）：消耗最低价值核心 108，保留 150 与 132；金币不足时不动核心
	RunState.reset_run()
	RunState.add_core(150)
	RunState.add_core(108)
	RunState.add_core(132)
	RunState.add_gold(299)
	_expect_contains("rifle unaffordable at 299", RunState.buy_item("rifle"), "金币不足")
	_expect_bool("rifle unaffordable keeps cores", RunState.core_values.size() == 3, true)
	RunState.add_gold(1)
	_expect_bool("rifle buys with 300 gold + core", RunState.buy_item("rifle").is_empty(), true)
	_expect_bool("rifle owned", RunState.owned_tools.has("rifle"), true)
	_expect_int("rifle leaves 0 gold", RunState.gold, 0)
	_expect_bool("rifle consumed lowest 108", not RunState.core_values.has(108), true)
	_expect_bool("rifle kept 150 and 132", RunState.core_values.has(150) and RunState.core_values.has(132), true)
	_expect_int("rifle remaining cores 2", RunState.core_count(), 2)
	_expect_int("rifle remaining core total 282", RunState.core_total_gold(), 282)

	# consume_elite_core：移除价值最低者（450,324,378 → 移除 324）
	RunState.reset_run()
	RunState.add_elite_core(450)
	RunState.add_elite_core(324)
	RunState.add_elite_core(378)
	_expect_bool("consume_elite_core returns true", RunState.consume_elite_core(), true)
	_expect_int("consume_elite_core count 2", RunState.elite_core_count(), 2)
	_expect_bool("consume_elite_core removed lowest 324", not RunState.elite_core_values.has(324), true)
	_expect_bool("consume_elite_core kept 450 and 378", RunState.elite_core_values.has(450) and RunState.elite_core_values.has(378), true)
	_expect_int("consume_elite_core remaining total 828", RunState.elite_core_total_gold(), 828)
	_expect_bool("consume_elite_core second ok", RunState.consume_elite_core(), true)
	_expect_bool("consume_elite_core third ok", RunState.consume_elite_core(), true)
	_expect_bool("consume_elite_core on empty false", RunState.consume_elite_core(), false)


## 仪式路径：持有 [450, 324] 强化核心 → 投喂必须消耗最低的 324，保留 450
func _test_ritual_consumes_lowest_elite() -> void:
	RunState.reset_run()
	RunState.seed_stock["boss"] = 1
	RunState.add_elite_core(450)
	RunState.add_elite_core(324)
	RunState.add_core(150)
	var plot := BOSS_PLOT_SCENE.instantiate()
	add_child(plot)
	plot.call("interact", null)
	plot.call("water_crop")
	plot.call("fertilize_crop")
	plot.call("interact", null)
	_expect_int("ritual consumes one elite core", RunState.elite_core_count(), 1)
	_expect_bool("ritual consumed lowest elite 324", not RunState.elite_core_values.has(324), true)
	_expect_bool("ritual kept highest elite 450", RunState.elite_core_values.has(450), true)
	_expect_int("ritual keeps normal core", RunState.core_count(), 1)
	_expect_contains("ritual feed success toast", _toast_text(), "投喂")
	plot.call("debug_advance_ritual", 5.1)
	_expect_int("ritual spawns boss", get_tree().get_nodes_in_group("boss").size(), 1)
	for boss in get_tree().get_nodes_in_group("boss"):
		boss.queue_free()
	plot.queue_free()
	await get_tree().process_frame


# ================================================================ 3) 旧 API / HUD / 输入映射

func _test_old_apis_and_hud_input() -> void:
	# 旧 API 仍可用
	RunState.reset_run()
	RunState.add_mushroom(3)
	var sold: Dictionary = RunState.sell_mushrooms()
	_expect_int("old sell_mushrooms count", int(sold.get("count", -1)), 3)
	_expect_int("old sell_mushrooms gold", int(sold.get("gold", -1)), 60)
	RunState.add_core(150)
	RunState.add_core(108)
	var cores: Dictionary = RunState.recycle_cores()
	_expect_int("old recycle_cores count", int(cores.get("count", -1)), 2)
	_expect_int("old recycle_cores gold", int(cores.get("gold", -1)), 258)
	RunState.add_elite_core(450)
	RunState.add_elite_core(324)
	var elites: Dictionary = RunState.recycle_elite_cores()
	_expect_int("old recycle_elite_cores count", int(elites.get("count", -1)), 2)
	_expect_int("old recycle_elite_cores gold", int(elites.get("gold", -1)), 774)
	RunState.reset_run()
	RunState.add_core(108)
	RunState.add_elite_core(324)
	RunState.add_mushroom(2)
	var all_sold: Dictionary = RunState.deliver_cores_and_mushrooms()
	_expect_int("old deliver all normal_count", int(all_sold.get("normal_count", -1)), 1)
	_expect_int("old deliver all normal_gold", int(all_sold.get("normal_gold", -1)), 108)
	_expect_int("old deliver all elite_count", int(all_sold.get("elite_count", -1)), 1)
	_expect_int("old deliver all elite_gold", int(all_sold.get("elite_gold", -1)), 324)
	_expect_int("old deliver all mushroom_count", int(all_sold.get("mushroom_count", -1)), 2)
	_expect_int("old deliver all mushroom_gold", int(all_sold.get("mushroom_gold", -1)), 40)
	_expect_int("old deliver all gold", int(all_sold.get("gold", -1)), 472)
	_expect_int("old deliver all gold_after", int(all_sold.get("gold_after", -1)), 472)
	_expect_int("old deliver all clears cores", RunState.core_count(), 0)
	_expect_int("old deliver all clears elites", RunState.elite_core_count(), 0)
	_expect_int("old deliver all clears mushrooms", RunState.mushroom_count, 0)

	# HUD 提示 + InputMap
	_expect_contains("seed info has Tab inventory hint", RunState.get_seed_info_text(), "[Tab] 物品栏")
	_expect_bool("InputMap has inventory", InputMap.has_action("inventory"), true)
	var tab_events: Array = InputMap.action_get_events("inventory") if InputMap.has_action("inventory") else []
	_expect_bool("inventory action has Tab key", _action_has_key(tab_events, KEY_TAB), true)
	_expect_bool("hotbar_1..4 still exist", InputMap.has_action("hotbar_1") and InputMap.has_action("hotbar_2") and InputMap.has_action("hotbar_3") and InputMap.has_action("hotbar_4"), true)
	_expect_bool("hotbar_4 still key 4", _action_has_key(InputMap.action_get_events("hotbar_4"), KEY_4), true)
	_expect_bool("fertilize still F", _action_has_key(InputMap.action_get_events("fertilize"), KEY_F), true)
	_expect_bool("interact still E", _action_has_key(InputMap.action_get_events("interact"), KEY_E), true)
	await get_tree().process_frame
	_expect_contains("HUD SeedInfo label shows Tab hint", str(_hud.get_node("Root/SeedInfo").text), "[Tab] 物品栏")


# ================================================================ 4) 查看模式（Tab）

func _test_view_mode() -> void:
	RunState.guide_met = true
	_state(0, 0, 0, 0)
	_expect_bool("inventory starts hidden", bool(_inventory.get("visible")), false)
	_expect_bool("inventory in group", _inventory.is_in_group("inventory_panel"), true)
	_expect_bool("inventory is CanvasLayer", _inventory is CanvasLayer, true)
	_expect_int("inventory process_mode ALWAYS", _inventory.process_mode, Node.PROCESS_MODE_ALWAYS)

	# Tab（inventory 动作）打开查看
	_inventory.call("_input", _action_event("inventory"))
	_expect_bool("Tab opens inventory view", bool(_inventory.get("visible")), true)
	_expect_str("Tab opens view mode", str(_inventory.call("get_mode")), "view")
	_expect_bool("view pauses tree", get_tree().paused, true)
	_expect_mouse_mode("view open mouse", _inventory, Input.MOUSE_MODE_VISIBLE)
	_expect_bool("inventory is_open", bool(_inventory.call("is_open")), true)
	_expect_int("view has no delivery rows", int(_inventory.call("get_row_count")), 0)
	_expect_contains("view title", str((_inventory.get_node("Root/Center/Panel/Margin/VBox/Header/Title") as Label).text), "物品栏")

	# 空状态只读内容
	var list_text: String = str(_inventory.call("get_list_text"))
	for expected in [
		"胡萝卜种子 ×0", "南瓜种子 ×0", "霸主种子 ×0", "肥料 ×0",
		"普通核心：无", "强化核心：无", "蘑菇：无",
		"草叉：已拥有（当前）", "喷壶：已拥有", "手枪：未拥有", "步枪：未拥有",
		"步枪门槛需 1 个（购买消耗）", "霸主南瓜仪式需 1 个", "可卖：普通核心、强化核心、蘑菇",
		"种子 / 肥料 / 霸主种子不回收",
	]:
		_expect_contains("empty view contains " + expected, list_text, expected)
	_expect_contains("view gold label", str(_inventory.call("get_gold_label_text")), "金币：0")
	_expect_bool("view no use/discard/sell action buttons", not _has_visible_button_text(["使用", "丢弃", "出售"]), true)
	var visible_buttons := _visible_button_texts()
	_expect_int("view visible button count", visible_buttons.size(), 1)
	_expect_contains("view only close button", visible_buttons[0] if visible_buttons.size() > 0 else "", "关闭")
	_expect_bool("readonly buttons hidden", not _is_button_visible("SelectAllButton") and not _is_button_visible("ClearButton") and not _is_button_visible("CancelButton") and not _is_button_visible("ConfirmButton"), true)

	# 首帧保护：打开当帧的 Tab 不会再关掉
	_inventory.call("_input", _action_event("inventory"))
	_expect_bool("same-frame Tab ignored (input guard)", bool(_inventory.get("visible")), true)

	# 暂停计时
	RunState.run_time = 7.0
	RunState.run_active = true
	await get_tree().create_timer(0.15).timeout
	_expect("inventory pauses run timer", RunState.run_time, 7.0, 0.001)

	# Tab 关闭
	await get_tree().process_frame
	_inventory.call("_input", _action_event("inventory"))
	_expect_bool("Tab closes view", bool(_inventory.get("visible")), false)
	_expect_bool("view close unpauses", get_tree().paused, false)
	_expect_mouse_mode("view close mouse", _inventory, Input.MOUSE_MODE_CAPTURED)

	# 真实 Tab 键事件（physical_keycode=KEY_TAB）也能匹配 inventory 动作
	var tab_key := InputEventKey.new()
	tab_key.keycode = KEY_TAB
	tab_key.physical_keycode = KEY_TAB
	tab_key.pressed = true
	_inventory.call("_input", tab_key)
	_expect_bool("real Tab key event opens view", bool(_inventory.get("visible")), true)
	await get_tree().process_frame
	_inventory.call("_input", tab_key)
	_expect_bool("real Tab key event closes view", bool(_inventory.get("visible")), false)
	_expect_bool("real Tab close unpauses", get_tree().paused, false)

	# 有物品时只读内容 + ESC 关闭
	_state(120, 2, 1, 1)
	RunState.add_core(150)
	RunState.add_core(108)
	RunState.add_elite_core(378)
	RunState.add_mushroom(2)
	RunState.fertilizer_count = 4
	RunState.owned_tools.append("pistol")
	_expect_bool("open_view direct", bool(_inventory.call("open_view")), true)
	_expect_contains("view gold label with gold", str(_inventory.call("get_gold_label_text")), "金币：120")
	list_text = str(_inventory.call("get_list_text"))
	for expected in [
		"胡萝卜种子 ×2", "南瓜种子 ×1", "霸主种子 ×1", "肥料 ×4",
		"普通核心 #1 · 价值 150 金", "普通核心 #2 · 价值 108 金", "强化核心 #1 · 价值 378 金",
		"蘑菇 ×2（每朵 20 金，共 40 金）",
		"草叉：已拥有（当前）", "喷壶：已拥有", "手枪：已拥有", "步枪：未拥有",
	]:
		_expect_contains("view list contains " + expected, list_text, expected)
	_expect_int("view with items still no checkboxes", int(_inventory.call("get_row_count")), 0)
	_expect_contains("view mode info mentions Tab", str((_inventory.get_node("Root/Center/Panel/Margin/VBox/Header/ModeInfo") as Label).text), "Tab")
	_expect_contains("view footer is read-only", str((_inventory.get_node("Root/Center/Panel/Margin/VBox/Footer") as Label).text), "不会出售或使用任何物品")
	# 只读：没有可执行的使用/丢弃/出售按钮（仅关闭按钮可见）
	_expect_bool("view still only close button", _visible_button_texts().size() == 1, true)
	await get_tree().process_frame
	_inventory.call("_input", _action_event("ui_cancel"))
	_expect_bool("ESC closes view", bool(_inventory.get("visible")), false)
	_expect_bool("view ESC close unpauses", get_tree().paused, false)

	# 关闭按钮可点击
	_expect_bool("open_view for close button", bool(_inventory.call("open_view")), true)
	(_inventory.get_node(BUTTON_BASE + "/CloseButton") as Button).emit_signal("pressed")
	_expect_bool("view close button closes", bool(_inventory.get("visible")), false)
	_expect_bool("view close button unpauses", get_tree().paused, false)


# ================================================================ 5) 交付模式：行/映射/合计/部分确认

func _test_deliver_mode_rows_and_confirm() -> void:
	RunState.guide_met = true
	_state(0, 0, 0, 0)
	RunState.add_core(150)   # 索引 0
	RunState.add_core(108)   # 索引 1
	RunState.add_core(132)   # 索引 2
	RunState.add_elite_core(378)  # 索引 0
	RunState.add_elite_core(450)  # 索引 1
	RunState.add_mushroom(3)
	_expect_bool("open_deliver direct", bool(_inventory.call("open_deliver")), true)
	_expect_str("deliver mode", str(_inventory.call("get_mode")), "deliver")
	_expect_bool("deliver pauses", get_tree().paused, true)
	_expect_mouse_mode("deliver open mouse", _inventory, Input.MOUSE_MODE_VISIBLE)
	_expect_int("deliver default selected count", int(_inventory.call("get_selected_count")), 0)
	_expect_int("deliver default total", int(_inventory.call("get_total_gold")), 0)
	_expect_contains("deliver default total label count", str(_inventory.call("get_total_label_text")), "已选：0 项")
	_expect_contains("deliver default total label gold", str(_inventory.call("get_total_label_text")), "合计：0 金")
	_expect_bool("deliver buttons visible", _is_button_visible("SelectAllButton") and _is_button_visible("ClearButton") and _is_button_visible("CancelButton") and _is_button_visible("ConfirmButton"), true)
	_expect_bool("deliver close button hidden", not _is_button_visible("CloseButton"), true)
	_expect_bool("deliver buttons focus_mode NONE", _button_focus_modes_none(), true)

	# 行顺序：普通核心价值降序（保留原索引）→ 强化核心价值降序 → 蘑菇整组
	_expect_int("deliver row count 6", int(_inventory.call("get_row_count")), 6)
	var expected_rows := [
		["normal", 0, 150], ["normal", 2, 132], ["normal", 1, 108],
		["elite", 1, 450], ["elite", 0, 378], ["mushroom", -1, 60],
	]
	for index in range(expected_rows.size()):
		var info: Dictionary = _inventory.call("get_row_info", index)
		_expect_str("row %d kind" % index, str(info.get("kind", "")), str(expected_rows[index][0]))
		_expect_int("row %d original index" % index, int(info.get("index", -999)), int(expected_rows[index][1]))
		_expect_int("row %d value" % index, int(info.get("value", -1)), int(expected_rows[index][2]))
		_expect_bool("row %d default unchecked" % index, bool(info.get("selected", true)), false)
	_expect_contains("row0 text normal value", str((_inventory.call("get_row_info", 0) as Dictionary).get("text", "")), "普通核心 · 价值 150 金")
	_expect_contains("row1 text normal value", str((_inventory.call("get_row_info", 1) as Dictionary).get("text", "")), "普通核心 · 价值 132 金")
	_expect_contains("row3 text elite value", str((_inventory.call("get_row_info", 3) as Dictionary).get("text", "")), "强化核心 · 价值 450 金")
	var mushroom_text := str((_inventory.call("get_row_info", 5) as Dictionary).get("text", ""))
	_expect_contains("row5 mushroom count", mushroom_text, "蘑菇 ×3")
	_expect_contains("row5 mushroom unit price", mushroom_text, "每朵 20 金")
	_expect_contains("row5 mushroom total", mushroom_text, "共 60 金")
	_expect_bool("row child 0 is CheckBox", _row_control(0) is CheckBox, true)
	_expect_int("checkboxes focus_mode NONE", int((_row_control(0) as CheckBox).focus_mode), Control.FOCUS_NONE)

	# 鼠标点击 CheckBox（改 button_pressed）→ 合计实时更新
	var check := _row_control(1) as CheckBox
	check.button_pressed = true
	_expect_int("mouse/checkbox toggle updates total to 132", int(_inventory.call("get_total_gold")), 132)
	_expect_int("mouse/checkbox toggle selected count 1", int(_inventory.call("get_selected_count")), 1)
	_expect_contains("total label after toggle", str(_inventory.call("get_total_label_text")), "合计：132 金")
	var selection: Dictionary = _inventory.call("get_selection")
	_expect_bool("toggle row1 maps to normal idx 2", (selection.get("normal", []) as Array) == [2], true)
	check.button_pressed = false
	_expect_int("untoggle total 0", int(_inventory.call("get_total_gold")), 0)

	# 逐条 + 蘑菇整组：row1(normal idx2=132) + row5(mushroom=60) = 192
	_expect_bool("set row1", bool(_inventory.call("set_row_selected", 1, true)), true)
	_expect_bool("set row5", bool(_inventory.call("set_row_selected", 5, true)), true)
	_expect_int("partial total 192", int(_inventory.call("get_total_gold")), 192)
	selection = _inventory.call("get_selection")
	_expect_bool("partial normal [2]", (selection.get("normal", []) as Array) == [2], true)
	_expect_bool("partial elite []", (selection.get("elite", []) as Array).is_empty(), true)
	_expect_bool("partial mushrooms true", bool(selection.get("mushrooms", false)), true)
	_expect_int("partial selected count 2", int(_inventory.call("get_selected_count")), 2)
	_expect_bool("set out-of-range row returns false", bool(_inventory.call("set_row_selected", 99, true)), false)

	# 全选 / 清空
	_inventory.call("select_all")
	_expect_int("select all count", int(_inventory.call("get_selected_count")), 6)
	_expect_int("select all total", int(_inventory.call("get_total_gold")), 150 + 132 + 108 + 450 + 378 + 60)
	selection = _inventory.call("get_selection")
	_expect_bool("select all normal [0,1,2]", (selection.get("normal", []) as Array) == [0, 1, 2], true)
	_expect_bool("select all elite [0,1]", (selection.get("elite", []) as Array) == [0, 1], true)
	_expect_bool("select all mushrooms", bool(selection.get("mushrooms", false)), true)
	_inventory.call("clear_selection")
	_expect_int("clear selection count 0", int(_inventory.call("get_selected_count")), 0)
	_expect_int("clear selection total 0", int(_inventory.call("get_total_gold")), 0)

	# 部分确认：普通 idx2(132) + 强化 idx1(450) + 蘑菇 3(60) = 642；不能删错核心
	_inventory.call("set_row_selected", 1, true)
	_inventory.call("set_row_selected", 3, true)
	_inventory.call("set_row_selected", 5, true)
	_expect_int("partial confirm total 642", int(_inventory.call("get_total_gold")), 642)
	_expect_bool("partial confirm returns true", bool(_inventory.call("confirm")), true)
	_expect_bool("partial confirm closes panel", bool(_inventory.get("visible")), false)
	_expect_bool("partial confirm unpauses", get_tree().paused, false)
	_expect_mouse_mode("partial confirm mouse", _inventory, Input.MOUSE_MODE_CAPTURED)
	_expect_int("partial confirm gold 642", RunState.gold, 642)
	_expect_bool("partial confirm kept normal [150,108]", RunState.core_values.size() == 2 and RunState.core_values[0] == 150 and RunState.core_values[1] == 108, true)
	_expect_bool("partial confirm kept elite [378]", RunState.elite_core_values.size() == 1 and RunState.elite_core_values[0] == 378, true)
	_expect_int("partial confirm clears sold mushrooms", RunState.mushroom_count, 0)
	var toast := _toast_text()
	_expect_contains("partial toast normal detail", toast, "普通核心 1（+132 金）")
	_expect_contains("partial toast elite detail", toast, "强化核心 1（+450 金）")
	_expect_contains("partial toast mushroom detail", toast, "蘑菇 3（+60 金）")
	_expect_contains("partial toast total", toast, "共 +642 金")
	_expect_contains("partial toast current gold", toast, "当前金币 642")


# ================================================================ 6) 取消 / 空确认 / Enter / Tab / ESC / 无货

func _test_deliver_mode_cancel_empty_and_keys() -> void:
	_state(100, 0, 0, 0)
	RunState.add_core(150)
	RunState.add_core(108)
	RunState.add_elite_core(324)
	RunState.add_mushroom(2)

	# 空确认：不关闭、不改数据、toast 提示
	_expect_bool("open deliver for empty confirm", bool(_inventory.call("open_deliver")), true)
	_expect_bool("confirm with no selection returns false", bool(_inventory.call("confirm")), false)
	_expect_bool("empty confirm keeps panel open", bool(_inventory.get("visible")), true)
	_expect_bool("empty confirm keeps pause", get_tree().paused, true)
	_expect_int("empty confirm keeps gold", RunState.gold, 100)
	_expect_int("empty confirm keeps normal cores", RunState.core_count(), 2)
	_expect_int("empty confirm keeps elite cores", RunState.elite_core_count(), 1)
	_expect_int("empty confirm keeps mushrooms", RunState.mushroom_count, 2)
	_expect_contains("empty confirm toast", _toast_text(), "未选择要交付的物品")

	# 取消按钮：不改数据
	(_inventory.get_node(BUTTON_BASE + "/CancelButton") as Button).emit_signal("pressed")
	_expect_bool("cancel button closes", bool(_inventory.get("visible")), false)
	_expect_bool("cancel button unpauses", get_tree().paused, false)
	_expect_int("cancel keeps gold", RunState.gold, 100)
	_expect_int("cancel keeps items", RunState.core_count() + RunState.elite_core_count() + RunState.mushroom_count, 5)

	# 全选/清空按钮（真实按钮 pressed 信号）+ ESC 取消
	_expect_bool("open deliver for button test", bool(_inventory.call("open_deliver")), true)
	await get_tree().process_frame
	(_inventory.get_node(BUTTON_BASE + "/SelectAllButton") as Button).emit_signal("pressed")
	_expect_int("select all button count", int(_inventory.call("get_selected_count")), 4)
	_expect_int("select all button total", int(_inventory.call("get_total_gold")), 150 + 108 + 324 + 40)
	(_inventory.get_node(BUTTON_BASE + "/ClearButton") as Button).emit_signal("pressed")
	_expect_int("clear button count 0", int(_inventory.call("get_selected_count")), 0)
	_expect_int("clear button total 0", int(_inventory.call("get_total_gold")), 0)
	(_inventory.get_node(BUTTON_BASE + "/SelectAllButton") as Button).emit_signal("pressed")
	_expect_int("select all button again total", int(_inventory.call("get_total_gold")), 622)
	_inventory.call("_input", _action_event("ui_cancel"))
	_expect_bool("ESC cancels delivery", bool(_inventory.get("visible")), false)
	_expect_bool("ESC cancel unpauses", get_tree().paused, false)
	_expect_int("ESC cancel keeps gold", RunState.gold, 100)
	_expect_int("ESC cancel keeps items", RunState.core_count() + RunState.elite_core_count() + RunState.mushroom_count, 5)

	# Tab 在交付模式关闭（取消）且不改数据
	_expect_bool("open deliver for Tab test", bool(_inventory.call("open_deliver")), true)
	await get_tree().process_frame
	_inventory.call("_input", _action_event("inventory"))
	_expect_bool("Tab cancels delivery", bool(_inventory.get("visible")), false)
	_expect_int("Tab cancel keeps gold", RunState.gold, 100)
	_expect_int("Tab cancel keeps items", RunState.core_count() + RunState.elite_core_count() + RunState.mushroom_count, 5)

	# Enter（ui_accept）确认已勾选项
	_expect_bool("open deliver for Enter test", bool(_inventory.call("open_deliver")), true)
	await get_tree().process_frame
	(_inventory.get_node(BUTTON_BASE + "/SelectAllButton") as Button).emit_signal("pressed")
	_expect_int("enter test select all total", int(_inventory.call("get_total_gold")), 622)
	_inventory.call("_input", _action_event("ui_accept"))
	_expect_bool("Enter confirms delivery", bool(_inventory.get("visible")), false)
	_expect_int("Enter confirm gold", RunState.gold, 100 + 622)
	_expect_int("Enter confirm clears cores", RunState.core_count() + RunState.elite_core_count() + RunState.mushroom_count, 0)
	_expect_contains("Enter confirm toast", _toast_text(), "共 +622 金")

	# 无可卖物：open_deliver 不打开、不暂停、toast 提示
	_state(0, 0, 0, 0)
	_expect_bool("open_deliver false with nothing sellable", bool(_inventory.call("open_deliver")), false)
	_expect_bool("nothing sellable keeps panel hidden", bool(_inventory.get("visible")), false)
	_expect_bool("nothing sellable keeps unpaused", get_tree().paused, false)
	_expect_contains("nothing sellable toast", _toast_text(), "没有核心或蘑菇")


# ================================================================ 7) 多行滚动

func _test_many_rows_scroll() -> void:
	_state(0, 0, 0, 0)
	var core_added: Array[int] = [108, 120, 132, 144, 150, 108, 150, 132, 120, 108, 144, 150]
	for value in core_added:
		RunState.add_core(value)
	var elite_added: Array[int] = [324, 330, 360, 390, 420, 450, 324, 360]
	for value in elite_added:
		RunState.add_elite_core(value)
	RunState.add_mushroom(4)
	var expected_total := 0
	for value in core_added:
		expected_total += value
	for value in elite_added:
		expected_total += value
	expected_total += 4 * RunState.MUSHROOM_PRICE

	_expect_bool("open deliver with many rows", bool(_inventory.call("open_deliver")), true)
	_expect_int("many rows count 21", int(_inventory.call("get_row_count")), 21)
	var scroll := _inventory.get_node("Root/Center/Panel/Margin/VBox/Scroll") as ScrollContainer
	_expect_bool("scroll container exists with height limit", scroll != null and scroll.custom_minimum_size.y > 0, true)
	var rows := _inventory.get_node(ROW_BASE) as VBoxContainer
	_expect_int("rows children 21 + hint", rows.get_child_count(), 22)
	_expect_str("last row is mushroom", str((_inventory.call("get_row_info", 20) as Dictionary).get("kind", "")), "mushroom")
	_inventory.call("select_all")
	_expect_int("many rows select all total", int(_inventory.call("get_total_gold")), expected_total)
	_expect_int("many rows select all count", int(_inventory.call("get_selected_count")), 21)
	_inventory.call("cancel")
	_expect_bool("many rows cancel closes", bool(_inventory.get("visible")), false)
	_expect_int("many rows cancel keeps cores", RunState.core_count(), 12)
	_expect_int("many rows cancel keeps elites", RunState.elite_core_count(), 8)


# ================================================================ 8) 面板互斥

func _test_mutex() -> void:
	RunState.guide_met = true
	RunState.run_active = true
	_state(0, 0, 0, 0)
	RunState.add_core(108)
	var dialogue := _new_dialogue()
	var shop := SHOP_SCENE.instantiate()
	add_child(shop)
	var result := RESULT_SCENE.instantiate()
	add_child(result)

	# 对话打开：Tab 不叠开物品栏
	dialogue.call("open", false)
	_expect_bool("dialogue opens for mutex", dialogue.visible, true)
	_expect_bool("dialogue pauses", get_tree().paused, true)
	_inventory.call("_input", _action_event("inventory"))
	_expect_bool("Tab ignored while dialogue open", bool(_inventory.get("visible")), false)
	_expect_bool("open_view refused while dialogue open", bool(_inventory.call("open_view")), false)
	_expect_bool("open_deliver refused while dialogue open", bool(_inventory.call("open_deliver")), false)
	dialogue.call("close")
	_expect_bool("dialogue closed unpauses", get_tree().paused, false)

	# 商店打开：Tab 不叠开物品栏
	shop.call("open")
	_expect_bool("shop opens for mutex", shop.visible, true)
	_expect_bool("shop pauses", get_tree().paused, true)
	_inventory.call("_input", _action_event("inventory"))
	_expect_bool("Tab ignored while shop open", bool(_inventory.get("visible")), false)
	_expect_bool("open_view refused while shop open", bool(_inventory.call("open_view")), false)
	shop.call("close")
	_expect_bool("shop closed unpauses", get_tree().paused, false)

	# 结算面板打开：Tab 不叠开物品栏
	result.call("open")
	_expect_bool("result opens for mutex", get_tree().paused, true)
	_inventory.call("_input", _action_event("inventory"))
	_expect_bool("Tab ignored while result open", bool(_inventory.get("visible")), false)
	_expect_bool("open_view refused while result open", bool(_inventory.call("open_view")), false)
	result.call("close")
	RunState.run_active = true
	_expect_bool("result closed unpauses", get_tree().paused, false)

	# 物品栏查看打开：对话/商店不叠开
	_expect_bool("inventory view opens for mutex", bool(_inventory.call("open_view")), true)
	_expect_bool("dialogue refuses while inventory view open", bool(dialogue.call("open", false)), false)
	shop.call("open")
	_expect_bool("shop refuses while inventory view open", shop.visible, false)
	_expect_bool("inventory stays paused", get_tree().paused, true)
	_inventory.call("close")
	_expect_bool("inventory closed unpauses", get_tree().paused, false)

	# 物品栏交付打开：对话/商店不叠开
	_expect_bool("inventory deliver opens for mutex", bool(_inventory.call("open_deliver")), true)
	_expect_bool("dialogue refuses while inventory deliver open", bool(dialogue.call("open", false)), false)
	shop.call("open")
	_expect_bool("shop refuses while inventory deliver open", shop.visible, false)
	_inventory.call("cancel")
	_expect_bool("inventory deliver cancel unpauses", get_tree().paused, false)

	dialogue.queue_free()
	shop.queue_free()
	result.queue_free()
	await get_tree().process_frame


# ================================================================ 9) 对话「交付物品」动作

func _test_dialogue_deliver_action() -> void:
	RunState.guide_met = true
	_state(0, 0, 0, 0)
	RunState.add_core(150)
	RunState.add_core(108)
	RunState.add_elite_core(450)
	RunState.add_mushroom(2)
	var dialogue := _new_dialogue()

	# 有可卖物：关闭对话 → 打开交付面板 → 确认后不自动回对话
	_expect_bool("dialogue opens menu for deliver", bool(dialogue.call("open", false)), true)
	_expect_bool("select deliver action returns true", bool(dialogue.call("select_topic", "deliver")), true)
	_expect_bool("dialogue closed after deliver selection", dialogue.visible, false)
	_expect_bool("inventory delivery opened from dialogue", bool(_inventory.get("visible")), true)
	_expect_str("inventory mode deliver from dialogue", str(_inventory.call("get_mode")), "deliver")
	_expect_bool("paused after dialogue to inventory", get_tree().paused, true)
	_expect_int("dialogue deliver doesn't sell before confirm", RunState.gold, 0)
	_inventory.call("select_all")
	_expect_bool("confirm delivery from dialogue", bool(_inventory.call("confirm")), true)
	_expect_int("delivery from dialogue total gold", RunState.gold, 150 + 108 + 450 + 40)
	_expect_bool("dialogue stays closed after delivery", dialogue.visible, false)
	_expect_bool("unpaused after dialogue delivery", get_tree().paused, false)
	_expect_contains("delivery from dialogue toast", _toast_text(), "共 +%d 金" % (150 + 108 + 450 + 40))
	_expect_int("delivery from dialogue clears items", RunState.core_count() + RunState.elite_core_count() + RunState.mushroom_count, 0)

	# 无可卖物：留在菜单、toast、不打开面板
	_state(0, 0, 0, 0)
	_expect_bool("dialogue reopens menu", bool(dialogue.call("open", false)), true)
	_expect_bool("select deliver with no sellable returns false", bool(dialogue.call("select_topic", "deliver")), false)
	_expect_bool("dialogue stays visible", dialogue.visible, true)
	_expect_str("dialogue stays menu", str(dialogue.call("get_mode")), "menu")
	_expect_bool("inventory hidden after empty deliver action", bool(_inventory.get("visible")), false)
	_expect_bool("tree still paused by dialogue", get_tree().paused, true)
	_expect_contains("empty dialogue deliver toast", _toast_text(), "没有核心或蘑菇")
	dialogue.call("close")

	# 数字键 7 → 交付物品（有货）
	_state(0, 0, 0, 0)
	RunState.add_core(108)
	_expect_bool("dialogue opens menu for digit 7", bool(dialogue.call("open", false)), true)
	await get_tree().process_frame
	dialogue.call("_unhandled_input", _key_event(KEY_7))
	_expect_bool("digit 7 opens delivery with goods", bool(_inventory.get("visible")), true)
	_expect_bool("digit 7 closes dialogue", dialogue.visible, false)
	_expect_str("digit 7 delivery mode", str(_inventory.call("get_mode")), "deliver")
	_inventory.call("cancel")
	_expect_bool("cancel after digit 7 unpauses", get_tree().paused, false)

	dialogue.queue_free()
	await get_tree().process_frame


# ================================================================ 10) 阿豆 F / 交互 / F 优先级

func _test_guide_f_and_f_priority() -> void:
	RunState.guide_met = true
	_state(0, 0, 0, 0)
	_set_fertilizer(3)
	RunState.add_core(136)
	RunState.add_elite_core(450)
	var npc := _new_npc()
	npc.position = Vector3(0, 0, 1.0)
	_expect_contains("guide prompt has E", str(npc.call("get_prompt", null)), "按 E")
	_expect_contains("guide prompt has F", str(npc.call("get_prompt", null)), "按 F")
	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector3(0, 0, 0)
	var tool := player.get_node("PlayerTool")
	await get_tree().physics_frame

	# 阿豆旁 F：打开交付面板，不直接卖、不施肥
	tool.call("_unhandled_input", _action_event("fertilize"))
	_expect_bool("F at guide opens delivery panel", bool(_inventory.get("visible")), true)
	_expect_str("F at guide opens deliver mode", str(_inventory.call("get_mode")), "deliver")
	_expect_bool("F at guide pauses", get_tree().paused, true)
	_expect_int("F at guide does not sell", RunState.gold, 0)
	_expect_int("F at guide keeps cores", RunState.core_count(), 1)
	_expect_int("F at guide keeps elite", RunState.elite_core_count(), 1)
	_expect_int("F at guide keeps fertilizer", RunState.fertilizer_count, 3)
	_expect_bool("F at guide no fertilize error", not _toast_text().contains("才能施肥"), true)

	# 在面板里只勾普通核心（136）→ 确认：保留强化核心 450
	_expect_bool("select normal row", bool(_inventory.call("set_row_selected", 0, true)), true)
	_expect_int("selected only normal total", int(_inventory.call("get_total_gold")), 136)
	_expect_bool("confirm normal-only delivery", bool(_inventory.call("confirm")), true)
	_expect_int("normal-only gold", RunState.gold, 136)
	_expect_int("normal-only clears normal core", RunState.core_count(), 0)
	_expect_int("normal-only keeps elite core", RunState.elite_core_count(), 1)
	_expect_bool("normal-only keeps elite value 450", RunState.elite_core_values.has(450), true)
	_expect_bool("normal-only closes panel", bool(_inventory.get("visible")), false)

	# 无货：F 不打开面板、不施肥，toast
	_state(0, 0, 0, 0)
	_set_fertilizer(2)
	tool.call("_unhandled_input", _action_event("fertilize"))
	_expect_bool("F no goods opens no panel", bool(_inventory.get("visible")), false)
	_expect_bool("F no goods not paused", get_tree().paused, false)
	_expect_contains("F no goods toast", _toast_text(), "没有核心或蘑菇")
	_expect_int("F no goods keeps fertilizer", RunState.fertilizer_count, 2)

	# 地块旁 F 仍施肥（不打开物品栏）
	_state(3, 1, 0, 0)
	_set_fertilizer(3)
	var plot := PLOT_SCENE.instantiate()
	add_child(plot)
	plot.position = Vector3(10, 0, 0.6)
	plot.call("interact", null)
	player.global_position = Vector3(10, 0, 0)
	await get_tree().physics_frame
	tool.call("_unhandled_input", _action_event("fertilize"))
	_expect_bool("F at plot opens no panel", bool(_inventory.get("visible")), false)
	_expect_int("F at plot consumes fertilizer", RunState.fertilizer_count, 2)
	_expect_contains("F at plot toast", _toast_text(), "施肥")
	_expect_bool("F at plot no near-crop error", not _toast_text().contains("靠近作物"), true)
	_expect_int("F at plot does not sell", RunState.gold, 3)

	# InteractionComponent：阿豆旁次级交互返回 true 并打开展示/交付面板；地块旁 false
	_state(0, 0, 0, 0)
	RunState.add_core(108)
	player.global_position = Vector3(0, 0, 0)
	await get_tree().physics_frame
	var interaction := player.get_node("Interaction")
	_expect_bool("try_secondary_interact at guide handled", bool(interaction.call("try_secondary_interact")), true)
	_expect_bool("try_secondary_interact opens inventory", bool(_inventory.get("visible")), true)
	_expect_str("try_secondary_interact opens deliver mode", str(_inventory.call("get_mode")), "deliver")
	_expect_bool("try_secondary_interact does not sell immediately", RunState.gold == 0 and RunState.core_count() == 1, true)
	_inventory.call("cancel")
	_state(0, 0, 0, 0)
	player.global_position = Vector3(10, 0, 0)
	await get_tree().physics_frame
	_expect_bool("try_secondary_interact at plot returns false", bool(interaction.call("try_secondary_interact")), false)

	player.queue_free()
	npc.queue_free()
	plot.queue_free()
	await get_tree().process_frame


# ================================================================ 工具

func _state(gold: int = 0, carrot_seeds: int = 0, pumpkin_seeds: int = 0, boss_seeds: int = 0) -> void:
	RunState.reset_run()
	RunState.gold = gold
	RunState.seed_stock["carrot"] = carrot_seeds
	RunState.seed_stock["pumpkin"] = pumpkin_seeds
	RunState.seed_stock["boss"] = boss_seeds


func _set_fertilizer(count: int) -> void:
	RunState.fertilizer_count = count


func _new_dialogue() -> Node:
	var panel := DIALOGUE_SCENE.instantiate()
	add_child(panel)
	return panel


func _new_npc() -> Node:
	var npc := GUIDE_SCENE.instantiate()
	add_child(npc)
	return npc


func _toast_text() -> String:
	return str(_hud.get_node("Root/Toast").text)


func _row_control(position: int) -> Node:
	var rows := _inventory.get_node(ROW_BASE)
	if position < 0 or position >= rows.get_child_count():
		return null
	return rows.get_child(position)


func _is_button_visible(button_name: String) -> bool:
	var button := _inventory.get_node_or_null(BUTTON_BASE + "/" + button_name) as Button
	return button != null and button.visible


func _visible_button_texts() -> Array[String]:
	var texts: Array[String] = []
	for child in _inventory.get_node(BUTTON_BASE).get_children():
		if child is Button and (child as Button).visible:
			texts.append((child as Button).text)
	return texts


func _has_visible_button_text(parts: Array) -> bool:
	for text in _visible_button_texts():
		for part in parts:
			if text.contains(str(part)):
				return true
	return false


func _button_focus_modes_none() -> bool:
	for child in _inventory.get_node(BUTTON_BASE).get_children():
		if child is Button and (child as Button).focus_mode != Control.FOCUS_NONE:
			return false
	return true


func _action_has_key(events: Array, key: Key) -> bool:
	for ev in events:
		if ev is InputEventKey and ((ev as InputEventKey).physical_keycode == key or (ev as InputEventKey).keycode == key):
			return true
	return false


func _action_event(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _key_event(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event


func _expect_mouse_mode(label: String, panel: Node, expected: int) -> void:
	_expect_int(label + " (requested)", int(panel.get("last_mouse_mode")), expected)
	if DisplayServer.get_name() != "headless":
		_expect_int(label + " (Input.mouse_mode)", Input.mouse_mode, expected)


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m5_inventory_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m5_inventory_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m5_inventory_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m5_inventory_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])


func _expect(label: String, actual: float, expected: float, tolerance: float) -> void:
	var ok := absf(actual - expected) <= tolerance
	if not ok:
		_failed = true
	print("[m5_inventory_test] %s %s: %.3f (expected %.3f +- %.3f)" % ["OK  " if ok else "FAIL", label, actual, expected, tolerance])
