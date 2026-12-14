extends Node
## D-022 物品栏与选择性交付 专项回归测试（D-023 适配：删 DialoguePanel/旧对话块，改“基础核心/自动售货机”术语；
## 新增解锁/引导组推进/组 0→1 自动首显/F 唯一交付入口断言；D-022 的选择性交付/最低价值消耗逻辑保持；
## D-024 适配：旧 HUD 种子信息标签 / 旧 RunState 种子信息文本 API 的断言删除，改查操作行「Tab 物品栏」与无旧种子信息节点）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m5_inventory_test.tscn -Frames 900 -NoImport
##
## 覆盖：
## 1) RunState.deliver_selected：部分基础核心 / 部分强化核心 / 蘑菇卖或不卖 / 返回明细 / 原索引映射 /
##    越界重复非数字索引安全 / 空选择 / 旧 API（recycle_cores、recycle_elite_cores、sell_mushrooms、
##    deliver_cores_and_mushrooms）仍可用。
## 2) 最低价值消耗：consume_core / consume_elite_core 移除价值最低者；买步枪与仪式路径验证（保留高价值核心）。
## 3) InventoryPanel 查看模式（Tab）：可见/暂停/鼠标；只读内容（金币/种子/肥料/核心逐条/蘑菇/装备/用途提示/空状态）；
##    无出售/使用/丢弃按钮；Tab/ESC/按钮关闭；暂停计时；玩家可见文本为“基础核心”。
## 4) 交付模式（F/Tab；无对话入口）：逐条核心+价值、蘑菇整组一行、默认全不选、合计实时、全选/清空、鼠标勾选、
##    部分/全部确认、取消/空确认、Enter 确认、Tab/ESC 关闭不改数据、无货不打开、行数多时滚动容器。
## 5) 互斥（D-023：无 dialogue_panel）：自动售货机/结算任一暂停面板打开时 Tab 不叠开；物品栏打开时自动售货机不叠开；首帧保护。
## 6) D-023 引导组推进：卖蘑菇 ≥1 朵 → 组 1；只卖核心不推进蘑菇组；获得基础/强化核心 → 组 2/3；
##    卖核心不清解锁/阶段不倒退；解锁：南瓜种子←基础核心、霸主种子←强化核心；reset 重锁。
## 7) D-023 清理与 F 唯一交付入口：DialoguePanel 场景/脚本/组已删除；阿豆 F（secondary_interact）打开交付模式；
##    无货 toast 不变；F 打开面板不直接卖、取消不改数据。
## 8) D-023 组 0→1 自动首显（与 GuideNPC/SpeechBubble 联动）：首次交付蘑菇并关闭面板后，在范围内 → 自动显示
##    组 1 第 1 句（不暂停；气泡名字/正文/提示）；不在范围 → 不显示、只亮「!」；远程获得基础核心（组 0→2）不自动显示。
## 9) 阿豆 F / F 优先级 / Interaction：阿豆旁 F 打开面板不施肥；无货弹 toast 不开面板；地块旁 F 仍施肥；
##    prompt 含按 E/按 F；try_secondary_interact 目标判断。
## 10) D-024：HUD 操作行含「Tab 物品栏」、旧种子信息标签已删除（种子栏/工具栏结构见 m5_hud_test；
##     Tab 物品栏内容由本测试 InventoryPanel 断言覆盖）；InputMap 的 inventory=Tab；1–4 等快捷键不受影响。
## 随机性控制：核心价值用固定数值；合计/金币按实际值断言。

const INVENTORY_SCENE := preload("res://Scenes/UI/InventoryPanel.tscn")
const GUIDE_SCENE := preload("res://Scenes/Props/GuideNPC.tscn")
const SPEECH_BUBBLE_SCENE := preload("res://Scenes/UI/SpeechBubble.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
const SHOP_SCENE := preload("res://Scenes/UI/ShopPanel.tscn")
const RESULT_SCENE := preload("res://Scenes/UI/ResultPanel.tscn")
const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")
const BOSS_PLOT_SCENE := preload("res://Scenes/Props/BossPlot.tscn")
const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const INTERACTION_SCRIPT := preload("res://Scripts/player/InteractionComponent.gd")

## D-023：组 1「阶段 1「落地」· 交付蘑菇后」第 1 句（用户口径逐字；组 0→1 交付后自动首显/按 E 显示）
const GROUP1_LINE1 := "好了，现在赶紧去自动售货机买点胡萝卜种子吧！"
const HINT_CONTINUE := "按 E 继续 ▸"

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
	_test_guide_group_progression()
	await _test_mutex()
	await _test_f_is_only_delivery_entry()
	await _test_group1_auto_show_after_delivery()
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
	# D-023：空选择不改阶段/蘑菇标记
	_expect_bool("empty keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("empty keeps guide group 0", RunState.get_guide_group(), 0)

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

	# 部分基础核心（索引 2 = 132）+ 部分强化核心（索引 1 = 324），蘑菇不卖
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
	# D-023：只卖核心（不卖蘑菇）不置蘑菇标记；阶段取已获得核心的最高组（基础+强化 → 3）
	_expect_bool("partial core-only sale keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("partial core-only sale group 3 (base+elite)", RunState.get_guide_group(), 3)
	# 卖核心不清解锁
	_expect_bool("partial sale keeps pumpkin seed unlocked", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("partial sale keeps boss seed unlocked", RunState.is_shop_item_unlocked("boss_seed"), true)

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
	# D-023：卖出 ≥1 朵蘑菇 → 蘑菇标记；组取最高组（强化核心 → 3），不倒退
	_expect_bool("dup sale sets mushroom delivered flag", RunState.guide_mushroom_delivered, true)
	_expect_int("dup sale group stays 3 (highest)", RunState.get_guide_group(), 3)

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

	# 买步枪（300 金 + 1 基础核心）：消耗最低价值核心 108，保留 150 与 132；金币不足时不动核心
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
	# D-023：获得/消耗基础核心不清解锁、阶段不倒退（基础核心 → 组 2、南瓜种子解锁）
	_expect_bool("rifle path keeps pumpkin seed unlocked", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_int("rifle path keeps guide group 2", RunState.get_guide_group(), 2)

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
	# D-023：旧 sell_mushrooms 同样置蘑菇标记（组 1）
	_expect_bool("old sell_mushrooms marks mushroom delivered", RunState.guide_mushroom_delivered, true)
	_expect_int("old sell_mushrooms group 1", RunState.get_guide_group(), 1)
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
	# D-023：旧一键交付同样置蘑菇标记；阶段取最高组（基础+强化核心 → 3）
	_expect_bool("old deliver all marks mushroom delivered", RunState.guide_mushroom_delivered, true)
	_expect_int("old deliver all group 3", RunState.get_guide_group(), 3)

	# HUD 操作行 + InputMap；D-024：旧 RunState 种子信息文本与 HUD 种子信息标签已删除（无残留），
	# Tab 提示改在操作行（Controls），种子栏/工具栏结构由 m5_hud_test 覆盖；Tab 物品栏内容由本测试上方断言覆盖
	_expect_bool("old seed info text API removed", RunState.has_method("get_seed_info" + "_text"), false)
	_expect_bool("InputMap has inventory", InputMap.has_action("inventory"), true)
	var tab_events: Array = InputMap.action_get_events("inventory") if InputMap.has_action("inventory") else []
	_expect_bool("inventory action has Tab key", _action_has_key(tab_events, KEY_TAB), true)
	_expect_bool("hotbar_1..4 still exist", InputMap.has_action("hotbar_1") and InputMap.has_action("hotbar_2") and InputMap.has_action("hotbar_3") and InputMap.has_action("hotbar_4"), true)
	_expect_bool("hotbar_4 still key 4", _action_has_key(InputMap.action_get_events("hotbar_4"), KEY_4), true)
	_expect_bool("fertilize still F", _action_has_key(InputMap.action_get_events("fertilize"), KEY_F), true)
	_expect_bool("interact still E", _action_has_key(InputMap.action_get_events("interact"), KEY_E), true)
	await get_tree().process_frame
	_expect_bool("HUD has no old seed info label", _hud.get_node_or_null("Root/" + "Seed" + "Info") == null, true)
	_expect_contains("HUD controls keep Tab inventory hint", str(_hud.get_node("Root/Controls").text), "Tab 物品栏")
	_expect_bool("HUD controls drop old core term", not str(_hud.get_node("Root/Controls").text).contains("普通核心"), true)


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
		"基础核心：无", "强化核心：无", "蘑菇：无",
		"草叉：已拥有（当前）", "喷壶：已拥有", "手枪：未拥有", "步枪：未拥有",
		"步枪门槛需 1 个（购买消耗）", "霸主南瓜仪式需 1 个", "可卖：基础核心、强化核心、蘑菇",
		"种子 / 肥料 / 霸主种子不回收",
	]:
		_expect_contains("empty view contains " + expected, list_text, expected)
	_expect_bool("empty view drops old normal-core term", not list_text.contains("普通核心"), true)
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
		"基础核心 #1 · 价值 150 金", "基础核心 #2 · 价值 108 金", "强化核心 #1 · 价值 378 金",
		"蘑菇 ×2（每朵 20 金，共 40 金）",
		"草叉：已拥有（当前）", "喷壶：已拥有", "手枪：已拥有", "步枪：未拥有",
	]:
		_expect_contains("view list contains " + expected, list_text, expected)
	_expect_bool("view with items drops old normal-core term", not list_text.contains("普通核心"), true)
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

	# 行顺序：基础核心价值降序（保留原索引）→ 强化核心价值降序 → 蘑菇整组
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
	_expect_contains("row0 text base core value", str((_inventory.call("get_row_info", 0) as Dictionary).get("text", "")), "基础核心 · 价值 150 金")
	_expect_contains("row1 text base core value", str((_inventory.call("get_row_info", 1) as Dictionary).get("text", "")), "基础核心 · 价值 132 金")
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
	_expect_contains("partial toast base core detail", toast, "基础核心 1（+132 金）")
	_expect_contains("partial toast elite detail", toast, "强化核心 1（+450 金）")
	_expect_contains("partial toast mushroom detail", toast, "蘑菇 3（+60 金）")
	_expect_contains("partial toast total", toast, "共 +642 金")
	_expect_contains("partial toast current gold", toast, "当前金币 642")
	_expect_bool("partial toast drops old normal-core term", not toast.contains("普通核心"), true)
	# D-023：确认交付卖出蘑菇 → 蘑菇标记；组取最高组（已获得基础+强化核心 → 3），卖核心/蘑菇不清解锁
	_expect_bool("partial confirm marks mushroom delivered", RunState.guide_mushroom_delivered, true)
	_expect_int("partial confirm group stays 3 (highest)", RunState.get_guide_group(), 3)
	_expect_bool("partial confirm keeps pumpkin seed unlocked", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("partial confirm keeps boss seed unlocked", RunState.is_shop_item_unlocked("boss_seed"), true)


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
	# D-023：空确认不改任何状态（蘑菇标记保持 false、组保持已获得核心的 3）
	_expect_bool("empty confirm keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("empty confirm keeps guide group 3 (base+elite)", RunState.get_guide_group(), 3)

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
	# D-023：Enter 确认（含蘑菇）→ 蘑菇标记；已获得基础+强化核心 → 组 3
	_expect_bool("Enter confirm marks mushroom delivered", RunState.guide_mushroom_delivered, true)
	_expect_int("Enter confirm group 3 (highest)", RunState.get_guide_group(), 3)

	# 无可卖物：open_deliver 不打开、不暂停、toast 提示（D-022/D-023 不变）
	_state(0, 0, 0, 0)
	_expect_bool("open_deliver false with nothing sellable", bool(_inventory.call("open_deliver")), false)
	_expect_bool("nothing sellable keeps panel hidden", bool(_inventory.get("visible")), false)
	_expect_bool("nothing sellable keeps unpaused", get_tree().paused, false)
	_expect_contains("nothing sellable toast", _toast_text(), "没有核心或蘑菇")
	_expect_bool("nothing sellable keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("nothing sellable keeps guide group 0", RunState.get_guide_group(), 0)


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
	# D-023：DialoguePanel 已删除 → 互斥只看 自动售货机 / 结算 / 物品栏自身；树暂停时不叠开
	RunState.guide_met = true
	RunState.run_active = true
	_state(0, 0, 0, 0)
	RunState.add_core(108)
	var shop := SHOP_SCENE.instantiate()
	add_child(shop)
	var result := RESULT_SCENE.instantiate()
	add_child(result)

	# 自动售货机打开：Tab 不叠开物品栏
	shop.call("open")
	_expect_bool("shop opens for mutex", shop.visible, true)
	_expect_bool("shop pauses", get_tree().paused, true)
	_inventory.call("_input", _action_event("inventory"))
	_expect_bool("Tab ignored while shop open", bool(_inventory.get("visible")), false)
	_expect_bool("open_view refused while shop open", bool(_inventory.call("open_view")), false)
	_expect_bool("open_deliver refused while shop open", bool(_inventory.call("open_deliver")), false)
	shop.call("close")
	_expect_bool("shop closed unpauses", get_tree().paused, false)

	# 结算面板打开：Tab 不叠开物品栏
	result.call("open")
	_expect_bool("result opens for mutex", get_tree().paused, true)
	_inventory.call("_input", _action_event("inventory"))
	_expect_bool("Tab ignored while result open", bool(_inventory.get("visible")), false)
	_expect_bool("open_view refused while result open", bool(_inventory.call("open_view")), false)
	_expect_bool("open_deliver refused while result open", bool(_inventory.call("open_deliver")), false)
	result.call("close")
	RunState.run_active = true
	_expect_bool("result closed unpauses", get_tree().paused, false)

	# 物品栏查看打开：自动售货机不叠开
	_expect_bool("inventory view opens for mutex", bool(_inventory.call("open_view")), true)
	shop.call("open")
	_expect_bool("shop refuses while inventory view open", shop.visible, false)
	_expect_bool("inventory stays paused", get_tree().paused, true)
	_inventory.call("close")
	_expect_bool("inventory closed unpauses", get_tree().paused, false)

	# 物品栏交付打开：自动售货机不叠开
	_expect_bool("inventory deliver opens for mutex", bool(_inventory.call("open_deliver")), true)
	shop.call("open")
	_expect_bool("shop refuses while inventory deliver open", shop.visible, false)
	_inventory.call("cancel")
	_expect_bool("inventory deliver cancel unpauses", get_tree().paused, false)

	shop.queue_free()
	result.queue_free()
	await get_tree().process_frame


# ================================================================ 9) D-023 引导组推进 / 解锁 / F 唯一交付入口

## D-023：卖蘑菇推进（组 0→1）、只卖核心不推进蘑菇组/阶段不倒退、获得核心推进组 2/3、
## 解锁（南瓜←基础核心、霸主←强化核心）与 reset 重锁。
func _test_guide_group_progression() -> void:
	RunState.reset_run()
	_expect_int("progression start group 0", RunState.get_guide_group(), 0)
	_expect_bool("progression start mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_bool("progression start pumpkin locked", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("progression start boss locked", RunState.is_shop_item_unlocked("boss_seed"), false)

	# 1) 只卖 1 朵蘑菇（无核心）：组 0 → 1；种子仍锁定（解锁只看核心）
	RunState.add_mushroom(1)
	var one_mushroom: Dictionary = RunState.deliver_selected([], [], true)
	_expect_int("one mushroom sold", int(one_mushroom.get("mushroom_count", -1)), 1)
	_expect_int("one mushroom gold", int(one_mushroom.get("gold", -1)), 20)
	_expect_bool("selling >=1 mushroom marks delivered", RunState.guide_mushroom_delivered, true)
	_expect_int("selling mushroom advances group to 1", RunState.get_guide_group(), 1)
	_expect_bool("mushroom sale does not unlock pumpkin seed", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("mushroom sale does not unlock boss seed", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_str("pumpkin seed still locked at group 1", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")

	# 2) 只卖核心（不卖蘑菇）：不置蘑菇标记；已获得基础核心 → 组 2，不误升到蘑菇组；解锁南瓜种子
	RunState.reset_run()
	RunState.add_core(108)
	_expect_bool("base core unlocks pumpkin seed", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("base core does not unlock boss seed", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_int("group 2 after base core", RunState.get_guide_group(), 2)
	_expect_bool("mushroom flag false with only base core", RunState.guide_mushroom_delivered, false)
	var core_only: Dictionary = RunState.deliver_selected([0], [], false)
	_expect_int("core-only sale sells one base core", int(core_only.get("normal_count", -1)), 1)
	_expect_int("core-only sale gold", int(core_only.get("gold", -1)), 108)
	_expect_bool("core-only sale does not mark mushroom delivered", RunState.guide_mushroom_delivered, false)
	_expect_int("core-only sale keeps group 2", RunState.get_guide_group(), 2)
	_expect_bool("core-only sale keeps base core flag", RunState.guide_base_core_obtained, true)
	_expect_bool("core-only sale keeps pumpkin seed unlocked", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_str("boss seed still locked after core-only sale", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")

	# 3) 再卖 1 朵蘑菇：置蘑菇标记；组取最高组 2（不倒退，也不越过基础核心组）
	RunState.add_mushroom(1)
	var mushroom_after_core: Dictionary = RunState.deliver_selected([], [], true)
	_expect_int("mushroom sold after core", int(mushroom_after_core.get("mushroom_count", -1)), 1)
	_expect_bool("mushroom sale after core marks delivered", RunState.guide_mushroom_delivered, true)
	_expect_int("group stays highest 2 after mushroom sale", RunState.get_guide_group(), 2)

	# 4) 获得强化核心：组 2 → 3，解锁霸主种子；只卖强化核心后仍解锁、组不回退
	RunState.add_elite_core(450)
	_expect_bool("elite core unlocks boss seed", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("group 3 after elite core", RunState.get_guide_group(), 3)
	var elite_only: Dictionary = RunState.deliver_selected([], [0], false)
	_expect_int("elite-only sale sells one elite", int(elite_only.get("elite_count", -1)), 1)
	_expect_int("elite-only sale gold", int(elite_only.get("gold", -1)), 450)
	_expect_bool("elite-only sale keeps boss seed unlocked", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_bool("elite-only sale keeps elite core flag", RunState.guide_elite_core_obtained, true)
	_expect_int("group stays 3 after selling elite core", RunState.get_guide_group(), 3)

	# 5) 空选择不改任何标记/阶段
	RunState.reset_run()
	RunState.add_mushroom(2)
	var none: Dictionary = RunState.deliver_selected([], [], false)
	_expect_int("empty selection gold 0", int(none.get("gold", -1)), 0)
	_expect_bool("empty selection keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("empty selection keeps group 0", RunState.get_guide_group(), 0)

	# 6) reset_run 重锁（R 重开需重新获得核心解锁；卖核心不清解锁已在上面验证）
	RunState.reset_run()
	_expect_bool("reset relocks pumpkin seed", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("reset relocks boss seed", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_int("reset clears group to 0", RunState.get_guide_group(), 0)


## D-023：旧 DialoguePanel / 对话「交付物品」动作已删除；F 是唯一交付入口（打开交付面板，不直接卖）
func _test_f_is_only_delivery_entry() -> void:
	_state(0, 0, 0, 0)
	_expect_bool("DialoguePanel scene removed", ResourceLoader.exists("res://Scenes/UI/DialoguePanel.tscn"), false)
	_expect_bool("DialoguePanel script removed", ResourceLoader.exists("res://Scripts/ui/DialoguePanel.gd"), false)
	_expect_bool("no dialogue_panel group node", get_tree().get_first_node_in_group("dialogue_panel") == null, true)
	_expect_bool("no DialoguePanel child in test tree", get_tree().current_scene == null or get_tree().current_scene.get_node_or_null("DialoguePanel") == null, true)
	var npc := _new_npc()
	npc.position = Vector3(0.0, 0.0, 1.0)
	RunState.add_mushroom(1)
	# F（secondary_interact）→ 打开交付面板（deliver 模式），不直接卖；取消不改数据
	_expect_bool("F opens delivery entry at guide", bool(npc.call("secondary_interact", null)), true)
	_expect_bool("F delivery panel visible", bool(_inventory.get("visible")), true)
	_expect_str("F delivery mode", str(_inventory.call("get_mode")), "deliver")
	_expect_bool("F delivery pauses", get_tree().paused, true)
	_expect_int("F does not sell before confirm", RunState.gold, 0)
	_expect_int("F keeps mushrooms before confirm", RunState.mushroom_count, 1)
	_inventory.call("cancel")
	_expect_bool("cancel closes delivery", bool(_inventory.get("visible")), false)
	_expect_bool("cancel unpauses", get_tree().paused, false)
	_expect_int("cancel keeps gold", RunState.gold, 0)
	_expect_int("cancel keeps mushrooms", RunState.mushroom_count, 1)
	_expect_bool("cancel does not mark mushroom delivered", RunState.guide_mushroom_delivered, false)
	_expect_int("cancel keeps group 0", RunState.get_guide_group(), 0)
	_expect_str("closed panel has no mode", str(_inventory.call("get_mode")), "")
	# 旧对话菜单 API 不存在（GuideNPC 不再 open/select_topic；旧动作“交付物品”随 DialoguePanel 删除）
	_expect_bool("guide has no dialogue menu open", npc.has_method("open"), false)
	_expect_bool("guide has no dialogue select_topic", npc.has_method("select_topic"), false)
	npc.queue_free()
	await get_tree().process_frame
	RunState.reset_run()


# ================================================================ 10) D-023 组 0→1 自动首显（GuideNPC + InventoryPanel + SpeechBubble）

## Q7：首次交付蘑菇并关闭面板后，仍在阿豆范围内且无面板遮挡 → 自动显示组 1 第 1 句；
## 不在范围 → 不显示、只亮「!」；远程获得基础核心（组 0→2）不自动显示。
func _test_group1_auto_show_after_delivery() -> void:
	_state(0, 0, 0, 0)
	RunState.guide_met = true
	# 轻量 stub player（只用于 GuideNPC 距离判断）：NPC 在 (0,0,1)，stub 在 (0,0,0) → 1.0m ≤ 3.6m
	var stub_player := Node3D.new()
	add_child(stub_player)
	stub_player.add_to_group("player")
	stub_player.global_position = Vector3(0.0, 0.0, 0.0)
	var npc := _new_npc()
	npc.position = Vector3(0.0, 0.0, 1.0)
	var bubble := SPEECH_BUBBLE_SCENE.instantiate()
	add_child(bubble)
	RunState.add_mushroom(2)
	await get_tree().process_frame
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_int("auto-show npc starts at group 0", int(npc.call("get_current_group")), 0)
	_expect_bool("auto-show bubble hidden before delivery", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("auto-show bubble node closed before delivery", bool(bubble.call("is_open")), false)
	_expect_bool("auto-show stub player in range", bool(npc.call("is_player_in_bubble_range")), true)

	# 1) 组 0 下 F 打开交付 → 只勾蘑菇 → 确认 → 关闭面板 → 自动显示组 1 第 1 句
	_expect_bool("F opens delivery at group 0", bool(npc.call("secondary_interact", null)), true)
	_expect_bool("delivery panel visible before confirm", bool(_inventory.get("visible")), true)
	_expect_str("delivery mode before confirm", str(_inventory.call("get_mode")), "deliver")
	_expect_int("rows: only mushroom", int(_inventory.call("get_row_count")), 1)
	_expect_str("mushroom row kind", str((_inventory.call("get_row_info", 0) as Dictionary).get("kind", "")), "mushroom")
	_expect_bool("select mushroom row", bool(_inventory.call("set_row_selected", 0, true)), true)
	_expect_int("mushroom total gold", int(_inventory.call("get_total_gold")), 40)
	_expect_bool("confirm mushroom delivery", bool(_inventory.call("confirm")), true)
	_expect_bool("panel closed after confirm", bool(_inventory.get("visible")), false)
	_expect_bool("unpaused after confirm", get_tree().paused, false)
	_expect_int("gold after first mushroom delivery", RunState.gold, 40)
	_expect_bool("mushroom flag set by first delivery", RunState.guide_mushroom_delivered, true)
	_expect_int("group advanced to 1", RunState.get_guide_group(), 1)
	_expect_bool("mushroom-only sale does not unlock pumpkin seed", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	# 自动首显（同步发生在 InventoryPanel.close → closed 信号 → GuideNPC._on_inventory_closed）
	_expect_bool("group 1 auto bubble active after close", bool(npc.call("is_bubble_visible")), true)
	_expect_int("npc current group 1", int(npc.call("get_current_group")), 1)
	_expect_int("npc sentence index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("npc current sentence is group 1 line 1", str(npc.call("get_current_sentence")), GROUP1_LINE1)
	_expect_str("npc bubble hint continue", str(npc.call("get_bubble_hint")), HINT_CONTINUE)
	_expect_bool("bubble node open after close", bool(bubble.call("is_open")), true)
	_expect_str("bubble speaker is guide", str(bubble.call("get_speaker_text")), "阿豆")
	_expect_str("bubble body is group 1 line 1", str(bubble.call("get_body_text")), GROUP1_LINE1)
	_expect_str("bubble hint continue", str(bubble.call("get_hint_text")), HINT_CONTINUE)
	_expect_int("guide group seen marks 1", RunState.guide_group_seen, 1)
	_expect_bool("marker hidden while auto bubble active", bool(npc.call("is_marker_visible")), false)
	# 自动首显不是“聊过”：guide_met 保持 true（本用例预置）；E 继续翻页行为由 m5_tutorial 覆盖
	_expect_bool("auto show does not pause tree", get_tree().paused, false)

	# 2) 不在范围：交付后不自动显示，只亮「!」；进度保留（句 0、seen 0），回来后按 E 才显示
	_state(0, 0, 0, 0)
	stub_player.global_position = Vector3(0.0, 0.0, 20.0)
	npc.call("refresh_state")
	_expect_bool("stub player far out of range", bool(npc.call("is_player_in_bubble_range")), false)
	_expect_bool("bubble hidden when out of range", bool(npc.call("is_bubble_visible")), false)
	RunState.add_mushroom(1)
	_expect_bool("F still opens delivery out of range", bool(npc.call("secondary_interact", null)), true)
	_expect_bool("select mushroom row out of range", bool(_inventory.call("set_row_selected", 0, true)), true)
	_expect_bool("confirm out-of-range delivery", bool(_inventory.call("confirm")), true)
	_expect_bool("no auto bubble when out of range", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("bubble node closed when out of range", bool(bubble.call("is_open")), false)
	_expect_int("npc synced to group 1 out of range", int(npc.call("get_current_group")), 1)
	_expect_int("group seen stays 0 when not shown", RunState.guide_group_seen, 0)
	_expect_bool("marker lights after out-of-range delivery", bool(npc.call("is_marker_visible")), true)
	_expect_bool("unread content true after out-of-range delivery", bool(npc.call("has_unread_guide_content")), true)
	# 回到范围：不自动恢复，按 E 才显示组 1 第 1 句
	stub_player.global_position = Vector3(0.0, 0.0, 0.0)
	npc.call("refresh_state")
	_expect_bool("returning in range does not auto show", bool(npc.call("is_bubble_visible")), false)
	npc.call("interact", stub_player)
	_expect_bool("E shows stored group 1 sentence", bool(npc.call("is_bubble_visible")), true)
	_expect_str("E shows group 1 line 1 after return", str(npc.call("get_current_sentence")), GROUP1_LINE1)
	_expect_int("group seen marks 1 after E", RunState.guide_group_seen, 1)
	_expect_bool("marker hidden while bubble active", bool(npc.call("is_marker_visible")), false)

	# 3) 回到范围；远程获得基础核心（组 0→2）：不自动显示，只亮「!」；按 E 才显示组 2 第 1 句
	_state(0, 0, 0, 0)
	stub_player.global_position = Vector3(0.0, 0.0, 0.0)
	npc.call("refresh_state")
	_expect_bool("bubble hidden after reset", bool(npc.call("is_bubble_visible")), false)
	RunState.add_core(108)
	npc.call("refresh_state")
	_expect_int("npc synced to group 2", int(npc.call("get_current_group")), 2)
	_expect_bool("remote base core does not auto show", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("bubble stays closed on remote group change", bool(bubble.call("is_open")), false)
	_expect_bool("marker lights on remote base core", bool(npc.call("is_marker_visible")), true)
	_expect_bool("pumpkin seed unlocked by remote base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	npc.call("interact", stub_player)
	_expect_bool("E shows current sentence after remote change", bool(npc.call("is_bubble_visible")), true)
	_expect_int("E shows group 2 at sentence 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("E shows group 2 line 1", str(npc.call("get_current_sentence")), TutorialDialogue.get_sentence(2, 0))
	_expect_int("group seen marks 2 after E", RunState.guide_group_seen, 2)
	_expect_bool("marker hidden while bubble active after E", bool(npc.call("is_marker_visible")), false)

	npc.queue_free()
	bubble.queue_free()
	stub_player.queue_free()
	await get_tree().process_frame
	RunState.reset_run()


# ================================================================ 11) 阿豆 F / 交互 / F 优先级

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

	# 在面板里只勾基础核心（136）→ 确认：保留强化核心 450
	_expect_bool("select normal row", bool(_inventory.call("set_row_selected", 0, true)), true)
	_expect_int("selected only normal total", int(_inventory.call("get_total_gold")), 136)
	_expect_bool("confirm normal-only delivery", bool(_inventory.call("confirm")), true)
	_expect_int("normal-only gold", RunState.gold, 136)
	_expect_int("normal-only clears normal core", RunState.core_count(), 0)
	_expect_int("normal-only keeps elite core", RunState.elite_core_count(), 1)
	_expect_bool("normal-only keeps elite value 450", RunState.elite_core_values.has(450), true)
	_expect_bool("normal-only closes panel", bool(_inventory.get("visible")), false)
	# D-023：只交付基础核心（不卖蘑菇）→ 不置蘑菇标记；组取最高组（基础+强化 → 3）；解锁保持
	_expect_bool("normal-only sale keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("normal-only sale group stays 3", RunState.get_guide_group(), 3)
	_expect_bool("normal-only sale keeps pumpkin seed unlocked", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("normal-only sale keeps boss seed unlocked", RunState.is_shop_item_unlocked("boss_seed"), true)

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
