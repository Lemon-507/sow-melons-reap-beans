extends Node
## M5 单局流程回归测试：重开重置（D-025 物品栏 + D-023 标记 + 自动售货机解锁重锁）、失败结算面板、玩家死亡接线
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m5_run_flow_test.tscn -Frames 300 -NoImport
##
## D-025（物品栏重构）：
## - 全新进程初始：0 金、HP 100、5 格空、selected=0、无草叉/喷壶/任何武器或种子。
## - reset_run()：清空 5 格、selected=0、gold=0、hp=MAX_HP、run_time=0、run_active=true；
##   重置 guide_group_seen / guide_mushroom_delivered / guide_base_core_obtained / guide_elite_core_obtained /
##   boss_defeated / boss_result_shown；保留 guide_met / guide_auto_shown（R 重开后不自动冒泡、初始「!」不再亮）；
##   emit health_changed + inventory_changed 各一次；旧 owned_tools / seed_stock / core_values 等字段/API 已删除。
## - 自动售货机解锁随阶段标记重置而重新锁定：南瓜种子←基础核心；霸主种子←强化核心；其它 7 项始终可买；
##   买种入栏（进第一个空槽、自动选中、扣金币）；锁定商品拒绝不扣钱不入栏。
## - R 重开：ResultPanel 监听 restart → _restart_run() 先 reset_run() 再 reload_current_scene()（静态接线守卫；
##   不实际按键，避免重载测试场景本身）。
## - D-023：失败结算/玩家死亡接线不变：失败不置 boss_result_shown；击败后（run_active=false）玩家不再受伤；
##   正常战斗中致死伤害仍即时打开失败面板并暂停。

const RESULT_PANEL := preload("res://Scenes/UI/ResultPanel.tscn")
const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const MAIN_MENU_SCENE := preload("res://Scenes/UI/MainMenu.tscn")
const PAUSE_MENU_SCENE := preload("res://Scenes/UI/PauseMenu.tscn")
const SETTINGS_PANEL_SCENE := preload("res://Scenes/UI/SettingsPanel.tscn")
const SHOP_PANEL_SCENE := preload("res://Scenes/UI/ShopPanel.tscn")
const CONTROLS_TEXT := """移动：WASD
视角：鼠标
冲刺：Shift
跳跃：Space
交互 / 拾取 / 收获：E
使用选中物品：鼠标左键
选择物品栏：1-5
丢弃选中物品：Q
交付选中物品：F（靠近阿豆）
暂停 / 关闭面板：ESC
重开整局（失败 / 通关后）：R
调试信息：F3"""

var _failed: bool = false
var _panel: Node = null
var _player: CharacterBody3D = null
var _inv_events: int = 0
var _health_events: int = 0
var _last_health: Vector2i = Vector2i(-1, -1)


func _ready() -> void:
	_panel = RESULT_PANEL.instantiate()
	add_child(_panel)
	_test_initial_state()
	_test_reset_run()
	_test_failure_panel()
	_test_player_death()
	_test_restart_binding()
	_test_d029_pause_menu_flow()
	_test_d029_main_menu_flow()
	_test_d029_settings_panel()
	# 清理：恢复暂停/鼠标并移除本测试创建的节点
	RunState.reset_run()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for node in [_player, _panel]:
		if node != null and is_instance_valid(node):
			node.queue_free()
	if get_node_or_null("/root/GameSettings") != null:
		GameSettings.reset_to_defaults()
		var settings_path := ProjectSettings.globalize_path("user://settings.cfg")
		if FileAccess.file_exists("user://settings.cfg"):
			DirAccess.remove_absolute(settings_path)
	print("[m5_run_flow_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


## 全新进程初始状态（D-025）：0 金 / HP 100 / 5 空 / selected=0 / 无任何工具/种子
func _test_initial_state() -> void:
	_expect_int("initial gold (D-015/D-025: 0)", RunState.gold, 0)
	_expect_int("initial hp", RunState.hp, RunState.MAX_HP)
	_expect_int("initial selected slot 0", RunState.get_selected_slot(), 0)
	_expect_bool("initial 5 slots empty", _all_slots_empty(), true)
	_expect_bool("initial selected item empty", RunState.get_selected_item().is_empty(), true)
	_expect_bool("initial has free slot", RunState.has_free_slot(), true)
	_expect_bool("initial run active", RunState.run_active, true)
	for item_id in ["pitchfork", "watering_can", "pistol", "rifle"]:
		_expect_int("initial no " + item_id, RunState.get_item_count(item_id), 0)
	_expect_int("initial no seeds", RunState.get_item_count("carrot_seed") + RunState.get_item_count("pumpkin_seed") + RunState.get_item_count("boss_seed"), 0)
	_expect_int("initial no cores", RunState.get_item_count("base_core") + RunState.get_item_count("elite_core"), 0)
	_expect_int("initial no boss_core", RunState.get_item_count("boss_core"), 0)


func _test_reset_run() -> void:
	RunState.reset_run()
	# 构造“本局进行中”：5 格塞满（旧装备/喷壶/种子/基础核心/强化核心），选第 4 格，
	# 非 0 金币/HP/计时、停表，全部阶段/解锁/通关/聊过标记为真。
	RunState.gold = 345
	RunState.hp = 3
	RunState.run_time = 99.0
	RunState.run_active = false
	RunState.add_item("pistol")
	RunState.add_item("watering_can")
	RunState.add_item("carrot_seed")
	RunState.add_item("base_core", 150)
	RunState.add_item("elite_core", 450)
	RunState.select_slot(3)
	RunState.guide_met = true
	RunState.guide_auto_shown = true
	RunState.guide_group_seen = 4
	RunState.guide_mushroom_delivered = true
	RunState.guide_base_core_obtained = true
	RunState.guide_elite_core_obtained = true
	RunState.boss_defeated = true
	RunState.boss_result_shown = true
	_expect_int("before reset: inventory full", _empty_slot_count(), 0)
	_expect_int("before reset: selected slot 3", RunState.get_selected_slot(), 3)
	_expect_bool("before reset: pumpkin seed unlocked (base core)", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("before reset: boss seed unlocked (elite core)", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_bool("before reset: phase4 unread off (result shown)", RunState.has_unread_guide_content(), false)

	# reset_run 信号：inventory_changed + health_changed 各 emit 一次，健康参数为 (MAX_HP, MAX_HP)
	_inv_events = 0
	_health_events = 0
	_last_health = Vector2i(-1, -1)
	RunState.inventory_changed.connect(_on_inventory_changed)
	RunState.health_changed.connect(_on_health_changed)
	RunState.reset_run()
	RunState.inventory_changed.disconnect(_on_inventory_changed)
	RunState.health_changed.disconnect(_on_health_changed)
	_expect_int("reset emits inventory_changed once", _inv_events, 1)
	_expect_int("reset emits health_changed once", _health_events, 1)
	_expect_bool("reset health_changed args (MAX_HP, MAX_HP)", _last_health == Vector2i(RunState.MAX_HP, RunState.MAX_HP), true)

	# D-025 单局字段
	_expect_int("reset gold (D-015: 0)", RunState.gold, 0)
	_expect_int("reset hp", RunState.hp, RunState.MAX_HP)
	_expect_bool("reset timer", absf(RunState.run_time) < 0.01, true)
	_expect_bool("reset run active", RunState.run_active, true)
	_expect_int("reset selected slot 0", RunState.get_selected_slot(), 0)
	_expect_bool("reset 5 slots empty", _all_slots_empty(), true)
	_expect_bool("reset selected item empty", RunState.get_selected_item().is_empty(), true)
	_expect_bool("reset has free slot", RunState.has_free_slot(), true)
	for item_id in ["pistol", "watering_can", "carrot_seed", "base_core", "elite_core"]:
		_expect_int("reset clears " + item_id, RunState.get_item_count(item_id), 0)
	# 初始无装备/无种子/无核心：草叉+喷壶初始装备、单槽种子栏、核心数组全部作废
	_expect_int("reset no pitchfork (D-025)", RunState.get_item_count("pitchfork"), 0)
	_expect_int("reset no seeds", RunState.get_item_count("carrot_seed") + RunState.get_item_count("pumpkin_seed") + RunState.get_item_count("boss_seed"), 0)
	_expect_int("reset no cores", RunState.get_item_count("base_core") + RunState.get_item_count("elite_core"), 0)

	# D-023：新标记重置 + guide_met/guide_auto_shown 保留
	_expect_int("reset guide_group_seen", RunState.guide_group_seen, 0)
	_expect_bool("reset guide_mushroom_delivered", RunState.guide_mushroom_delivered, false)
	_expect_bool("reset guide_base_core_obtained", RunState.guide_base_core_obtained, false)
	_expect_bool("reset guide_elite_core_obtained", RunState.guide_elite_core_obtained, false)
	_expect_bool("reset boss_defeated", RunState.boss_defeated, false)
	_expect_bool("reset boss_result_shown", RunState.boss_result_shown, false)
	_expect_int("reset guide group back to 0", RunState.get_guide_group(), 0)
	_expect_bool("reset keeps guide_met (D-023)", RunState.guide_met, true)
	_expect_bool("reset keeps guide_auto_shown (D-023)", RunState.guide_auto_shown, true)
	_expect_bool("reset: unread (!) off after met + group 0", RunState.has_unread_guide_content(), false)

	# 旧字段/旧 API 清理（D-025 破坏性重构，无兼容层）
	_check_old_api_removed()

	# 自动售货机解锁随阶段标记重置 → 南瓜/霸主种子重新锁定；其它商品始终可买
	_expect_bool("reset relocks pumpkin seed (base core)", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("reset relocks boss seed (elite core)", RunState.is_shop_item_unlocked("boss_seed"), false)
	for item_id in ["pitchfork", "watering_can", "carrot_seed", "pistol", "rifle", "fertilizer", "medkit"]:
		_expect_bool("reset keeps unlocked: " + item_id, RunState.is_shop_item_unlocked(item_id), true)
	_expect_str("pumpkin lock hint", RunState.get_shop_item_lock_hint("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("boss seed lock hint", RunState.get_shop_item_lock_hint("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_str("unlocked item has empty lock hint", RunState.get_shop_item_lock_hint("carrot_seed"), "")

	# 锁定商品 buy_item 拒绝并返回条件提示，不扣钱、不入栏
	RunState.gold = 500
	_expect_contains("locked pumpkin seed buy rejected with hint", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_int("locked pumpkin buy keeps gold", RunState.gold, 500)
	_expect_int("locked pumpkin buy adds no pumpkin seed", RunState.get_item_count("pumpkin_seed"), 0)
	_expect_bool("locked pumpkin buy keeps inventory empty", _all_slots_empty(), true)
	_expect_contains("locked boss seed buy rejected with hint", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_int("locked boss seed buy keeps gold", RunState.gold, 500)
	_expect_int("locked boss seed buy adds no boss seed", RunState.get_item_count("boss_seed"), 0)

	# 买种入栏（D-025）：未锁定商品可买（价格不变）→ 进第一个空槽、自动选中该槽、扣 20 金
	_expect_str("unlocked carrot seed buy ok", RunState.buy_item("carrot_seed"), "")
	_expect_int("carrot seed buy deducts price 20", RunState.gold, 480)
	_expect_int("carrot seed count 1 after buy", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("carrot seed lands in slot 0", RunState.find_item_slot("carrot_seed"), 0)
	_expect_int("bought carrot seed auto-selected", RunState.get_selected_slot(), 0)
	_expect_str("bought carrot seed is selected item", RunState.get_selected_item_id(), "carrot_seed")
	_expect_int("seed slot value is -1 (not a valued item)", int(RunState.get_slot(0).get("value", 0)), -1)
	# 基础核心入栏 → 解锁南瓜种子（不自动选中）；再买南瓜种子同样入栏并自动选中
	_expect_int("base core added to slot 1", RunState.add_item("base_core", 150), 1)
	_expect_bool("base core unlocks pumpkin seed", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_int("add_item does not auto-select", RunState.get_selected_slot(), 0)
	_expect_str("pumpkin seed buy ok after unlock", RunState.buy_item("pumpkin_seed"), "")
	_expect_int("pumpkin seed buy deducts price 30", RunState.gold, 450)
	_expect_int("pumpkin seed lands in slot 2", RunState.find_item_slot("pumpkin_seed"), 2)
	_expect_int("bought pumpkin seed auto-selected", RunState.get_selected_slot(), 2)
	_expect_int("inventory keeps 2 empty slots", _empty_slot_count(), 2)

	# D-026：reset_run 清空霸主核心与阶段 4/结果标记（R 重开不会带着通关物品/标记）
	RunState.add_item("boss_core")
	_expect_int("boss_core added before reset", RunState.get_item_count("boss_core"), 1)
	RunState.boss_defeated = true
	RunState.boss_result_shown = true
	RunState.guide_group_seen = 4
	RunState.reset_run()
	_expect_int("reset clears boss_core", RunState.get_item_count("boss_core"), 0)
	_expect_bool("reset clears boss_defeated after boss_core", RunState.boss_defeated, false)
	_expect_bool("reset clears boss_result_shown after boss_core", RunState.boss_result_shown, false)
	_expect_int("reset clears guide_group_seen after boss_core", RunState.guide_group_seen, 0)
	_expect_int("reset boss_core scenario group 0", RunState.get_guide_group(), 0)


## 旧单局字段/方法/常量全部删除（D-025）；新物品栏 API 存在
func _check_old_api_removed() -> void:
	var old_props := [
		"core_values", "elite_core_values", "mushroom_count", "seed_stock", "selected_seed_id",
		"owned_tools", "current_tool_id", "fertilizer_count", "selected_crop",
	]
	var present_props: Array[String] = []
	for prop in RunState.get_property_list():
		var prop_name := str(prop.get("name", ""))
		if old_props.has(prop_name):
			present_props.append(prop_name)
	_expect_bool("reset: no old RunState fields %s" % str(present_props), present_props.is_empty(), true)

	var old_methods := [
		"core_count", "elite_core_count", "seed_count", "consume_seed", "cycle_seed", "select_seed",
		"add_mushroom", "sell_mushrooms", "mushroom_total_gold", "add_core", "add_elite_core",
		"core_total_gold", "elite_core_total_gold", "recycle_cores", "recycle_elite_cores",
		"consume_core", "consume_elite_core", "deliver_selected", "deliver_cores_and_mushrooms",
		"consume_fertilizer", "select_tool", "select_tool_by_id", "current_tool_name",
	]
	var present_methods: Array[String] = []
	for method_name in old_methods:
		if RunState.has_method(method_name):
			present_methods.append(method_name)
	_expect_bool("reset: no old RunState methods %s" % str(present_methods), present_methods.is_empty(), true)

	var constants: Dictionary = {}
	var script: Script = RunState.get_script()
	if script != null:
		constants = script.get_script_constant_map()
	var old_constants: Array[String] = []
	for const_name in ["TOOL_SLOTS", "SEED_ORDER", "TOOL_NAMES"]:
		if constants.has(const_name):
			old_constants.append(const_name)
	_expect_bool("reset: no old RunState constants %s" % str(old_constants), old_constants.is_empty(), true)

	var old_signals: Array[String] = []
	for signal_name in ["seed_changed", "tools_changed"]:
		if RunState.has_signal(signal_name):
			old_signals.append(signal_name)
	_expect_bool("reset: no old RunState signals %s" % str(old_signals), old_signals.is_empty(), true)

	for new_method in ["get_slot", "get_selected_item", "add_item", "select_slot", "reset_run", "deliver_selected_item", "buy_item"]:
		_expect_bool("new RunState method " + new_method + "() exists", RunState.has_method(new_method), true)


func _test_failure_panel() -> void:
	RunState.run_time = 300.0
	RunState.run_active = true
	_panel.call("open_failure")
	_expect_bool("failure panel visible", bool(_panel.visible), true)
	_expect_bool("failure paused", bool(get_tree().paused), true)
	_expect_bool("failure stops timer", RunState.run_active, false)
	_expect_bool("failure does NOT set boss_result_shown", RunState.boss_result_shown, false)
	var title: String = str(_panel.get_node("Root/Center/Panel/Margin/VBox/Title").text)
	var hint: String = str(_panel.get_node("Root/Center/Panel/Margin/VBox/Hint").text)
	_expect_contains("failure title", title, "失败")
	_expect_contains("failure hint has R", hint, "R 重开")
	_panel.call("close")
	_expect_bool("unpaused after close", bool(get_tree().paused), false)


func _test_player_death() -> void:
	RunState.reset_run()
	_player = PLAYER_SCENE.instantiate()
	add_child(_player)
	# D-023：击败霸主后 run_active=false → 玩家不再受伤、不弹失败面板（击败后自由走动语义不变）
	RunState.boss_defeated = true
	RunState.run_active = false
	RunState.hp = 5
	_player.call("take_damage", 10)
	_expect_int("hp unchanged when run inactive (post-defeat)", RunState.hp, 5)
	_expect_bool("no failure panel when run inactive (post-defeat)", bool(_panel.visible), false)
	_expect_bool("not paused when run inactive (post-defeat)", bool(get_tree().paused), false)
	_expect_bool("post-defeat hit does not set boss_result_shown", RunState.boss_result_shown, false)

	# 正常战斗（run_active=true）：致死伤害 → 失败结算面板（旧接线不变）
	RunState.reset_run()
	RunState.hp = 5
	# D-025：物品栏里的物品在死亡时保留（只有 R 重开/reset_run 才清空）
	_expect_int("carrot seed placed before death", RunState.add_item("carrot_seed"), 0)
	RunState.select_slot(0)
	_player.call("take_damage", 10)
	_expect_int("hp after lethal hit", RunState.hp, 0)
	_expect_bool("failure panel on death", bool(_panel.visible), true)
	_expect_bool("paused on death", bool(get_tree().paused), true)
	_expect_bool("death stops timer", RunState.run_active, false)
	_expect_bool("death does not set boss_defeated", RunState.boss_defeated, false)
	_expect_bool("death does not set boss_result_shown", RunState.boss_result_shown, false)
	_expect_int("death keeps inventory item (cleared only by R/reset)", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("death keeps selected slot", RunState.get_selected_slot(), 0)
	_panel.call("close")
	_expect_bool("unpaused after death panel close", bool(get_tree().paused), false)


## R 重开接线（静态守卫；不实际触发 restart 以免 reload 测试场景本身）：
## ResultPanel 监听 restart → _restart_run() 先 reset_run()（新字段已在上方覆盖）再重载当前场景。
## 玩家死亡即时失败面板的接线（PlayerController._on_death → open_failure）同样守卫。
func _test_restart_binding() -> void:
	var result_source := FileAccess.get_file_as_string("res://Scripts/ui/ResultPanel.gd")
	_expect_bool("ResultPanel handles restart action", result_source.contains("is_action_pressed(\"restart\")"), true)
	_expect_bool("restart resets single-run state", result_source.contains("RunState.reset_run()"), true)
	_expect_bool("restart reloads current scene", result_source.contains("reload_current_scene()"), true)
	_expect_bool("restart unpauses tree", result_source.contains("get_tree().paused = false"), true)
	var player_source := FileAccess.get_file_as_string("res://Scripts/player/PlayerController.gd")
	_expect_bool("player death opens failure panel", player_source.contains("open_failure"), true)
	_expect_bool("player death stops timer", player_source.contains("RunState.run_active = false"), true)
	_expect_bool("restart action exists in InputMap", InputMap.has_action("restart"), true)
	_expect_bool("failure hint keeps R restart", str(_panel.get_node("Root/Center/Panel/Margin/VBox/Hint").text).contains("R 重开"), true)


# ================================================================ D-029 菜单外壳 / 设置 / 音频

func _test_d029_pause_menu_flow() -> void:
	get_tree().paused = false
	var pause: Node = PAUSE_MENU_SCENE.instantiate()
	add_child(pause)
	_expect_bool("D-029 PauseMenu starts hidden", pause.visible, false)
	_expect_bool("D-029 PauseMenu is_open false", bool(pause.call("is_open")), false)
	_expect_bool("D-029 PauseMenu group pause_menu", pause.is_in_group("pause_menu"), true)
	_expect_int("D-029 PauseMenu process_mode ALWAYS", pause.process_mode, Node.PROCESS_MODE_ALWAYS)

	# open()/close() 直接契约
	pause.call("open")
	_expect_bool("D-029 PauseMenu.open shows", pause.visible, true)
	_expect_bool("D-029 PauseMenu.open pauses tree", get_tree().paused, true)
	pause.call("close")
	_expect_bool("D-029 PauseMenu.close hides", pause.visible, false)
	_expect_bool("D-029 PauseMenu.close unpauses", get_tree().paused, false)

	# ESC 打开/关闭；子面板优先
	_expect_bool("D-029 ESC opens PauseMenu", bool(pause.call("_handle_escape_pressed")), true)
	_expect_bool("D-029 ESC-opened PauseMenu visible", pause.visible, true)
	_expect_bool("D-029 ESC-opened PauseMenu paused", get_tree().paused, true)
	var settings_panel := pause.get_node_or_null("Root/SettingsPanel")
	var buttons := pause.get_node_or_null("Root/Buttons") as VBoxContainer
	pause.call("open_settings")
	_expect_bool("D-029 PauseMenu settings opens", settings_panel != null and bool(settings_panel.call("is_open")), true)
	_expect_bool("D-029 PauseMenu buttons hidden behind settings", buttons != null and not buttons.visible, true)
	_expect_bool("D-029 ESC closes PauseMenu subpanel first", bool(pause.call("_handle_escape_pressed")), true)
	_expect_bool("D-029 PauseMenu remains open after subpanel ESC", pause.visible, true)
	_expect_bool("D-029 PauseMenu settings closed by ESC", settings_panel != null and not bool(settings_panel.call("is_open")), true)
	_expect_bool("D-029 PauseMenu buttons restored after subpanel ESC", buttons != null and buttons.visible, true)
	_expect_bool("D-029 tree still paused after subpanel ESC", get_tree().paused, true)
	_expect_bool("D-029 ESC closes PauseMenu when no subpanel", bool(pause.call("_handle_escape_pressed")), true)
	_expect_bool("D-029 PauseMenu hidden after ESC", pause.visible, false)
	_expect_bool("D-029 PauseMenu close unpauses after ESC", get_tree().paused, false)

	# 已暂停时 open() 拒绝；ESC 优先级让已有暂停面板处理
	get_tree().paused = true
	pause.call("open")
	_expect_bool("D-029 PauseMenu refuses open while tree paused", pause.visible, false)
	_expect_bool("D-029 ESC does not open PauseMenu while tree paused", bool(pause.call("_handle_escape_pressed")), false)
	get_tree().paused = false

	var shop: Node = SHOP_PANEL_SCENE.instantiate()
	add_child(shop)
	shop.call("open")
	_expect_bool("D-029 ShopPanel open pauses tree", get_tree().paused, true)
	pause.call("open")
	_expect_bool("D-029 PauseMenu refuses open over ShopPanel", pause.visible, false)
	_expect_bool("D-029 ESC leaves ShopPanel to handle", bool(pause.call("_handle_escape_pressed")), false)
	_expect_bool("D-029 PauseMenu remains hidden while ShopPanel visible", pause.visible, false)
	shop.call("close")
	_expect_bool("D-029 ShopPanel close unpauses", get_tree().paused, false)

	var result_overlay: Node = RESULT_PANEL.instantiate()
	add_child(result_overlay)
	result_overlay.call("open")
	_expect_bool("D-029 ResultPanel open pauses tree", get_tree().paused, true)
	pause.call("open")
	_expect_bool("D-029 PauseMenu refuses open over ResultPanel", pause.visible, false)
	_expect_bool("D-029 ESC leaves ResultPanel to handle", bool(pause.call("_handle_escape_pressed")), false)
	_expect_bool("D-029 PauseMenu remains hidden while ResultPanel visible", pause.visible, false)
	result_overlay.call("close")
	_expect_bool("D-029 ResultPanel close unpauses", get_tree().paused, false)

	var pause_source := FileAccess.get_file_as_string("res://Scripts/ui/PauseMenu.gd")
	_expect_bool("D-029 PauseMenu return-to-main-menu resets run", pause_source.contains("RunState.reset_run()"), true)
	_expect_bool("D-029 PauseMenu return-to-main-menu targets MainMenu", pause_source.contains("res://Scenes/UI/MainMenu.tscn"), true)
	_expect_bool("D-029 PauseMenu ESC marks input handled", pause_source.contains("get_viewport().set_input_as_handled()"), true)

	remove_child(shop)
	shop.free()
	remove_child(result_overlay)
	result_overlay.free()
	remove_child(pause)
	pause.free()
	get_tree().paused = false


func _test_d029_main_menu_flow() -> void:
	get_tree().paused = false
	var menu: Node = MAIN_MENU_SCENE.instantiate()
	add_child(menu)
	_expect_bool("D-029 MainMenu visible", menu.visible, true)
	_expect_bool("D-029 MainMenu group", menu.is_in_group("main_menu"), true)
	_expect_bool("D-029 MainMenu starts with no subpanel", bool(menu.call("is_subpanel_open")), false)
	var buttons := menu.get_node_or_null("Root/Buttons") as VBoxContainer
	_expect_bool("D-029 MainMenu has start_game", menu.has_method("start_game"), true)
	_expect_bool("D-029 MainMenu has quit_game", menu.has_method("quit_game"), true)

	menu.call("open_settings")
	var settings_panel := menu.get_node_or_null("Root/SettingsPanel")
	_expect_bool("D-029 MainMenu opens settings", settings_panel != null and bool(settings_panel.call("is_open")), true)
	_expect_bool("D-029 MainMenu settings does not pause", get_tree().paused, false)
	_expect_bool("D-029 MainMenu buttons hidden behind settings", buttons != null and not buttons.visible, true)
	_expect_bool("D-029 MainMenu ESC closes settings", bool(menu.call("_handle_escape_pressed")), true)
	_expect_bool("D-029 MainMenu settings closed", settings_panel != null and not bool(settings_panel.call("is_open")), true)
	_expect_bool("D-029 MainMenu buttons restored", buttons != null and buttons.visible, true)
	_expect_bool("D-029 MainMenu ESC without subpanel does nothing", bool(menu.call("_handle_escape_pressed")), false)

	menu.call("open_controls")
	var controls_panel := menu.get_node_or_null("Root/ControlsPanel")
	var controls_text := ""
	if controls_panel != null:
		var controls_label := controls_panel.find_child("ControlsText", true, false) as Label
		if controls_label != null:
			controls_text = controls_label.text
	_expect_bool("D-029 MainMenu opens controls", controls_panel != null and bool(controls_panel.call("is_open")), true)
	_expect_str("D-029 ControlsPanel has all 12 control lines exact", controls_text, CONTROLS_TEXT)
	_expect_bool("D-029 MainMenu controls does not pause", get_tree().paused, false)
	var controls_back: Button = null
	if controls_panel != null:
		controls_back = controls_panel.find_child("BackButton", true, false) as Button
	if controls_back != null:
		controls_back.emit_signal("pressed")
	_expect_bool("D-029 ControlsPanel BackButton closes", controls_panel != null and not bool(controls_panel.call("is_open")), true)
	_expect_bool("D-029 MainMenu buttons restored after Controls Back", buttons != null and buttons.visible, true)

	menu.call("open_credits")
	var credits_panel := menu.get_node_or_null("Root/CreditsPanel")
	var credits_text := ""
	if credits_panel != null:
		var credits_label := credits_panel.find_child("CreditsText", true, false) as Label
		if credits_label != null:
			credits_text = credits_label.text
	_expect_bool("D-029 MainMenu opens credits", credits_panel != null and bool(credits_panel.call("is_open")), true)
	_expect_bool("D-029 MainMenu credits does not pause", get_tree().paused, false)
	_expect_bool("D-029 CreditsPanel shows Vending Machine attribution", credits_text.contains("Vending Machine by J-Toastie [CC-BY]"), true)
	_expect_bool("D-032 CreditsPanel header says 20 attributions", credits_text.contains("素材与致谢（Assets/Licenses/CREDITS.md · 全部 20 条必须展示署名）"), true)
	_expect_bool("D-032 CreditsPanel shows Ladybug 20th attribution verbatim", credits_text.contains("Ladybug by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/0k_YwE0g_C9)"), true)
	_expect_bool("D-032 CreditsPanel keeps Antler 19th attribution", credits_text.contains("Antler by Poly by Google [CC-BY] (https://creativecommons.org/licenses/by/3.0/) via Poly Pizza (https://poly.pizza/m/bZJwq9J1glX)"), true)
	_expect_bool("D-029 MainMenu ESC closes credits", bool(menu.call("_handle_escape_pressed")), true)
	_expect_bool("D-029 CreditsPanel closed by MainMenu ESC", credits_panel != null and not bool(credits_panel.call("is_open")), true)
	_expect_bool("D-029 MainMenu buttons restored after credits ESC", buttons != null and buttons.visible, true)

	var menu_source := FileAccess.get_file_as_string("res://Scripts/ui/MainMenu.gd")
	_expect_bool("D-029 MainMenu start calls RunState.reset_run", menu_source.contains("RunState.reset_run()"), true)
	_expect_bool("D-029 MainMenu start unpauses tree", menu_source.contains("get_tree().paused = false"), true)
	_expect_bool("D-029 MainMenu start changes to Level01", menu_source.contains("res://Scenes/World/Level01.tscn"), true)
	_expect_bool("D-029 MainMenu auto-skip guarded by current_scene==self", menu_source.contains("get_tree().current_scene == self"), true)
	_expect_bool("D-029 MainMenu auto-skip uses DevTools.should_skip_menu", menu_source.contains("should_skip_menu"), true)
	remove_child(menu)
	menu.free()


func _test_d029_settings_panel() -> void:
	get_tree().paused = false
	var game_settings := get_node_or_null("/root/GameSettings")
	_expect_bool("D-029 GameSettings available for settings panel", game_settings != null, true)
	if game_settings == null:
		return
	game_settings.call("reset_to_defaults")
	var panel: Node = SETTINGS_PANEL_SCENE.instantiate()
	add_child(panel)
	panel.call("open")
	_expect_bool("D-029 SettingsPanel open", bool(panel.call("is_open")), true)
	var master_slider := panel.find_child("MasterSlider", true, false) as HSlider
	var music_slider := panel.find_child("MusicSlider", true, false) as HSlider
	var sfx_slider := panel.find_child("SfxSlider", true, false) as HSlider
	var master_value := panel.find_child("MasterValue", true, false) as Label
	var music_value := panel.find_child("MusicValue", true, false) as Label
	var sfx_value := panel.find_child("SfxValue", true, false) as Label
	var fullscreen_toggle := panel.find_child("FullscreenToggle", true, false) as CheckButton
	var reset_button := panel.find_child("ResetButton", true, false) as Button
	var back_button := panel.find_child("BackButton", true, false) as Button
	_expect_bool("D-029 SettingsPanel slider nodes present", master_slider != null and music_slider != null and sfx_slider != null, true)
	_expect_bool("D-029 SettingsPanel label/toggle/buttons present", master_value != null and music_value != null and sfx_value != null and fullscreen_toggle != null and reset_button != null and back_button != null, true)
	if master_slider == null or music_slider == null or sfx_slider == null or master_value == null or music_value == null or sfx_value == null or fullscreen_toggle == null or reset_button == null or back_button == null:
		remove_child(panel)
		panel.free()
		return
	_expect_str("D-029 SettingsPanel default Master label", master_value.text, "主音量：100%")
	_expect_str("D-029 SettingsPanel default Music label", music_value.text, "音乐音量：100%")
	_expect_str("D-029 SettingsPanel default SFX label", sfx_value.text, "音效音量：100%")

	master_slider.value = 37.0
	_expect_float("D-029 Master slider writes GameSettings 0.37", float(game_settings.call("get_volume_linear", "Master")), 0.37, 0.0001)
	_expect_str("D-029 Master label updates", master_value.text, "主音量：37%")
	_expect_float("D-029 Master slider updates AudioServer dB", AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master")), linear_to_db(0.37), 0.001)

	music_slider.value = 0.0
	_expect_float("D-029 Music slider 0 writes 0.0", float(game_settings.call("get_volume_linear", "Music")), 0.0, 0.0001)
	_expect_str("D-029 Music label updates to 0", music_value.text, "音乐音量：0%")
	_expect_float("D-029 Music 0 uses safe dB clamp", AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), linear_to_db(0.0001), 0.001)
	_expect_bool("D-029 Music 0 dB value is finite", is_finite(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))), true)

	sfx_slider.value = 55.0
	_expect_float("D-029 SFX slider writes 0.55", float(game_settings.call("get_volume_linear", "SFX")), 0.55, 0.0001)
	_expect_str("D-029 SFX label updates", sfx_value.text, "音效音量：55%")

	fullscreen_toggle.button_pressed = true
	_expect_bool("D-029 fullscreen toggle writes preference", bool(game_settings.call("get_fullscreen")), true)

	reset_button.emit_signal("pressed")
	_expect_float("D-029 ResetButton restores Master", float(game_settings.call("get_volume_linear", "Master")), 1.0, 0.0001)
	_expect_float("D-029 ResetButton restores Music", float(game_settings.call("get_volume_linear", "Music")), 1.0, 0.0001)
	_expect_float("D-029 ResetButton restores SFX", float(game_settings.call("get_volume_linear", "SFX")), 1.0, 0.0001)
	_expect_bool("D-029 ResetButton restores fullscreen", bool(game_settings.call("get_fullscreen")), false)
	_expect_str("D-029 ResetButton refreshes Master label", master_value.text, "主音量：100%")
	_expect_str("D-029 ResetButton refreshes Music label", music_value.text, "音乐音量：100%")
	_expect_str("D-029 ResetButton refreshes SFX label", sfx_value.text, "音效音量：100%")

	game_settings.call("set_volume_linear", "Master", 0.25)
	panel.call("refresh")
	_expect_float("D-029 SettingsPanel.refresh reads GameSettings", master_slider.value, 25.0, 0.001)
	_expect_str("D-029 SettingsPanel.refresh updates label", master_value.text, "主音量：25%")
	_expect_bool("D-029 settings file saved on change", FileAccess.file_exists("user://settings.cfg"), true)

	back_button.emit_signal("pressed")
	_expect_bool("D-029 SettingsPanel BackButton closes", bool(panel.call("is_open")), false)
	remove_child(panel)
	panel.free()
	game_settings.call("reset_to_defaults")
	_remove_test_settings_file()


func _remove_test_settings_file() -> void:
	var settings_path := ProjectSettings.globalize_path("user://settings.cfg")
	if FileAccess.file_exists("user://settings.cfg"):
		DirAccess.remove_absolute(settings_path)


func _on_inventory_changed() -> void:
	_inv_events += 1


func _on_health_changed(current: int, max_hp: int) -> void:
	_health_events += 1
	_last_health = Vector2i(current, max_hp)


func _all_slots_empty() -> bool:
	for index in range(RunState.INVENTORY_SIZE):
		if not RunState.get_slot(index).is_empty():
			return false
	return true


func _empty_slot_count() -> int:
	var count := 0
	for index in range(RunState.INVENTORY_SIZE):
		if RunState.get_slot(index).is_empty():
			count += 1
	return count


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m5_run_flow_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m5_run_flow_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m5_run_flow_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m5_run_flow_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])


func _expect_float(label: String, actual: float, expected: float, tolerance: float) -> void:
	var ok := absf(actual - expected) <= tolerance
	if not ok:
		_failed = true
	print("[m5_run_flow_test] %s %s: %.5f (expected %.5f ± %.5f)" % ["OK  " if ok else "FAIL", label, actual, expected, tolerance])
