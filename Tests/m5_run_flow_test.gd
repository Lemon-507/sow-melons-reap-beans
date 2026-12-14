extends Node
## M5 单局流程回归测试：重开重置（D-023 新标记 + 自动售货机解锁重锁）、失败结算面板、玩家死亡接线
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m5_run_flow_test.tscn -Frames 300 -NoImport
##
## D-023：
## - reset_run 重置 guide_group_seen / guide_mushroom_delivered / guide_base_core_obtained /
##   guide_elite_core_obtained / boss_defeated / boss_result_shown；保留 guide_met / guide_auto_shown
##   （R 重开后不自动冒泡、初始「!」不再亮）。
## - 自动售货机解锁随阶段标记重置而重新锁定：南瓜种子←基础核心；霸主种子←强化核心；其它商品仍可买。
## - 失败结算/玩家死亡接线不变：失败不置 boss_result_shown；击败后（run_active=false）玩家不再受伤；
##   正常战斗中致死伤害仍即时打开失败面板并暂停。

const RESULT_PANEL := preload("res://Scenes/UI/ResultPanel.tscn")
const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")

var _failed: bool = false
var _panel: Node = null


func _ready() -> void:
	_panel = RESULT_PANEL.instantiate()
	add_child(_panel)
	_test_reset_run()
	_test_failure_panel()
	_test_player_death()
	print("[m5_run_flow_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


func _test_reset_run() -> void:
	RunState.gold = 5
	RunState.hp = 3
	RunState.core_values = [150]
	RunState.elite_core_values = [450]
	RunState.seed_stock = {"carrot": 2, "pumpkin": 3, "boss": 1}
	RunState.selected_seed_id = "pumpkin"
	RunState.owned_tools = ["pistol", "rifle"]
	RunState.current_tool_id = "rifle"
	RunState.fertilizer_count = 3
	RunState.add_mushroom(3)
	RunState.run_time = 99.0
	RunState.run_active = false
	# D-023：重置前应全部“已达成/已解锁”（其中 guide_met/guide_auto_shown 重置后须保留）
	RunState.guide_met = true
	RunState.guide_auto_shown = true
	RunState.guide_group_seen = 4
	RunState.guide_mushroom_delivered = true
	RunState.guide_base_core_obtained = true
	RunState.guide_elite_core_obtained = true
	RunState.boss_defeated = true
	RunState.boss_result_shown = true
	_expect_bool("before reset: pumpkin seed unlocked (base core)", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("before reset: boss seed unlocked (elite core)", RunState.is_shop_item_unlocked("boss_seed"), true)

	RunState.reset_run()
	_expect_int("reset gold (D-015: 0)", RunState.gold, 0)
	_expect_int("reset hp", RunState.hp, RunState.MAX_HP)
	_expect_int("reset base cores", RunState.core_count(), 0)
	_expect_int("reset elite cores", RunState.elite_core_count(), 0)
	_expect_int("reset carrot stock", RunState.seed_count("carrot"), 0)
	_expect_int("reset pumpkin stock", RunState.seed_count("pumpkin"), 0)
	_expect_int("reset boss stock", RunState.seed_count("boss"), 0)
	_expect_int("reset fertilizer", RunState.fertilizer_count, 0)
	_expect_int("reset mushrooms", RunState.mushroom_count, 0)
	_expect_bool("reset tools (pitchfork+watering can)", RunState.owned_tools == ["pitchfork", "watering_can"], true)
	_expect_str("reset tool (pitchfork)", RunState.current_tool_id, "pitchfork")
	_expect_str("reset seed (carrot)", RunState.selected_seed_id, "carrot")
	_expect_bool("reset timer", absf(RunState.run_time) < 0.01, true)
	_expect_bool("reset run active", RunState.run_active, true)

	# D-023：新标记重置
	_expect_int("reset guide_group_seen", RunState.guide_group_seen, 0)
	_expect_bool("reset guide_mushroom_delivered", RunState.guide_mushroom_delivered, false)
	_expect_bool("reset guide_base_core_obtained", RunState.guide_base_core_obtained, false)
	_expect_bool("reset guide_elite_core_obtained", RunState.guide_elite_core_obtained, false)
	_expect_bool("reset boss_defeated", RunState.boss_defeated, false)
	_expect_bool("reset boss_result_shown", RunState.boss_result_shown, false)
	_expect_int("reset guide group back to 0", RunState.get_guide_group(), 0)
	# D-023：guide_met / guide_auto_shown 刻意不重置（R 后不自动冒泡、初始「!」不再亮）
	_expect_bool("reset keeps guide_met (D-023)", RunState.guide_met, true)
	_expect_bool("reset keeps guide_auto_shown (D-023)", RunState.guide_auto_shown, true)
	_expect_bool("reset: unread (!) off after met + group 0", RunState.has_unread_guide_content(), false)

	# D-023：自动售货机解锁随阶段标记重置 → 南瓜/霸主种子重新锁定；其它商品始终可买
	_expect_bool("reset relocks pumpkin seed (base core)", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("reset relocks boss seed (elite core)", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_bool("reset keeps other items unlocked (carrot seed)", RunState.is_shop_item_unlocked("carrot_seed"), true)
	_expect_bool("reset keeps other items unlocked (pistol)", RunState.is_shop_item_unlocked("pistol"), true)
	_expect_str("pumpkin lock hint", RunState.get_shop_item_lock_hint("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("boss seed lock hint", RunState.get_shop_item_lock_hint("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_str("unlocked item has empty lock hint", RunState.get_shop_item_lock_hint("carrot_seed"), "")
	# 锁定商品 buy_item 拒绝并返回条件提示，不扣钱、不加库存
	RunState.gold = 500
	_expect_contains("locked pumpkin seed buy rejected with hint", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_int("locked pumpkin buy keeps gold", RunState.gold, 500)
	_expect_int("locked pumpkin buy adds no pumpkin stock", RunState.seed_count("pumpkin"), 0)
	_expect_contains("locked boss seed buy rejected with hint", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_int("locked boss seed buy keeps gold", RunState.gold, 500)
	_expect_int("locked boss seed buy adds no boss stock", RunState.seed_count("boss"), 0)
	# 未锁定商品仍可买（价格不变）
	_expect_str("unlocked carrot seed buy ok", RunState.buy_item("carrot_seed"), "")
	_expect_int("unlocked carrot seed stock +1", RunState.seed_count("carrot"), 1)
	_expect_int("carrot seed buy deducts price 20", RunState.gold, 480)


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
	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	# D-023：击败霸主后 run_active=false → 玩家不再受伤、不弹失败面板（击败后自由走动语义不变）
	RunState.boss_defeated = true
	RunState.run_active = false
	RunState.hp = 5
	player.call("take_damage", 10)
	_expect_int("hp unchanged when run inactive (post-defeat)", RunState.hp, 5)
	_expect_bool("no failure panel when run inactive (post-defeat)", bool(_panel.visible), false)
	_expect_bool("not paused when run inactive (post-defeat)", bool(get_tree().paused), false)
	_expect_bool("post-defeat hit does not set boss_result_shown", RunState.boss_result_shown, false)

	# 正常战斗（run_active=true）：致死伤害 → 失败结算面板（旧接线不变）
	RunState.reset_run()
	RunState.hp = 5
	player.call("take_damage", 10)
	_expect_int("hp after lethal hit", RunState.hp, 0)
	_expect_bool("failure panel on death", bool(_panel.visible), true)
	_expect_bool("paused on death", bool(get_tree().paused), true)
	_expect_bool("death stops timer", RunState.run_active, false)
	_expect_bool("death does not set boss_defeated", RunState.boss_defeated, false)
	_expect_bool("death does not set boss_result_shown", RunState.boss_result_shown, false)
	_panel.call("close")
	_expect_bool("unpaused after death panel close", bool(get_tree().paused), false)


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
