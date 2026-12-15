extends Node
## M4-S3 通关结算回归测试（D-023/D-026：open() 置 boss_result_shown；ESC 后可重复 open；失败不置；reset 清标记）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m4_result_test.tscn -Frames 300 -NoImport
##
## 覆盖：评级阈值（S≤6:00 / A≤8:00 / B≤12:00 / C）、通关面板打开（暂停/停表/文案/置 boss_result_shown/
## 阶段 4「!」熄灭）、ESC 关闭后再次 open() 仍可用（可重复结算）、open_failure() 不置 boss_result_shown 且
## 不可 ESC 关闭、reset_run 清 boss_* 标记并保留 guide_met/guide_auto_shown、关闭恢复。
## D-026：正常通关由 GuideNPC 在 F 交付霸主核心后立即调用 open()（本测试仍直接验证 open() 语义/可重复）；
## reset_run 清 boss_core 等全部单局数据。
## D-025：reset_run 还会清空 5 格物品栏/选中槽/金币/HP/计时并恢复 run_active；面板打开/关闭不改动物品栏
## （武器就是物品栏里的选中物品，通关流程不再有 owned_tools 等旧字段）。

const RESULT_PANEL := preload("res://Scenes/UI/ResultPanel.tscn")

var _failed: bool = false
var _panel: Node = null


func _ready() -> void:
	_panel = RESULT_PANEL.instantiate()
	add_child(_panel)
	_test_rating()
	_test_panel_open_sets_flag()
	_test_esc_close_and_reopen()
	_test_failure_does_not_set_flag()
	_test_reset_clears_flag()
	# 清理：恢复暂停/鼠标并移除结算面板
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _panel != null and is_instance_valid(_panel):
		_panel.queue_free()
	print("[m4_result_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


func _test_rating() -> void:
	RunState.run_time = 120.0
	_expect_str("rating 2:00 -> S", RunState.compute_rating(), "S")
	RunState.run_time = 400.0
	_expect_str("rating 6:40 -> A", RunState.compute_rating(), "A")
	RunState.run_time = 600.0
	_expect_str("rating 10:00 -> B", RunState.compute_rating(), "B")
	RunState.run_time = 900.0
	_expect_str("rating 15:00 -> C", RunState.compute_rating(), "C")


## D-023/D-026：open() 由阿豆处 F 交付霸主核心（或调试路径）调用；成功打开即置 boss_result_shown（「!」熄灭）
func _test_panel_open_sets_flag() -> void:
	RunState.reset_run()
	RunState.guide_met = true
	RunState.guide_group_seen = 4
	RunState.boss_defeated = true
	RunState.run_time = 123.0
	RunState.run_active = true
	# D-025：武器来自物品栏（选中的手枪）；打开/关闭结算不应改动物品栏
	_expect_int("pistol placed in slot 0", RunState.add_item("pistol"), 0)
	RunState.select_slot(0)
	_expect_bool("before open: boss_result_shown false", RunState.boss_result_shown, false)
	_expect_bool("before open: phase4 unread (!) on", RunState.has_unread_guide_content(), true)

	_panel.call("open")
	_expect_bool("panel visible", bool(_panel.visible), true)
	_expect_bool("tree paused", bool(get_tree().paused), true)
	_expect_bool("run timer stopped", RunState.run_active, false)
	_expect_bool("open() sets boss_result_shown", RunState.boss_result_shown, true)
	_expect_bool("open() clears phase4 unread (!)", RunState.has_unread_guide_content(), false)
	_expect_int("open() keeps pistol in inventory", RunState.get_item_count("pistol"), 1)
	_expect_int("open() keeps selected slot", RunState.get_selected_slot(), 0)

	var title: String = str(_panel.get_node("Root/Center/Panel/Margin/VBox/Title").text)
	var time_label: String = str(_panel.get_node("Root/Center/Panel/Margin/VBox/TimeLabel").text)
	var rating_label: String = str(_panel.get_node("Root/Center/Panel/Margin/VBox/RatingLabel").text)
	var hint: String = str(_panel.get_node("Root/Center/Panel/Margin/VBox/Hint").text)
	_expect_contains("title", title, "通关")
	_expect_contains("time text", time_label, "02:03")
	_expect_contains("rating text", rating_label, "S")
	_expect_contains("hint has R restart", hint, "按 R 重开")
	_expect_contains("hint has ESC close", hint, "ESC")


## ESC 关闭通关面板后可继续走；再次 open() 仍可用（「!」已熄灭且不重复打开失败）
func _test_esc_close_and_reopen() -> void:
	# 承接上一个子测试：面板已打开且 boss_result_shown=true
	_expect_bool("precondition: panel visible", bool(_panel.visible), true)
	_panel.call("_unhandled_input", _action_event("ui_cancel"))
	_expect_bool("ESC closes pass panel", bool(_panel.visible), false)
	_expect_bool("ESC unpauses tree", bool(get_tree().paused), false)
	_expect_bool("ESC keeps boss_result_shown", RunState.boss_result_shown, true)
	_expect_bool("ESC keeps boss_defeated", RunState.boss_defeated, true)

	RunState.run_active = true
	RunState.run_time = 130.0
	_panel.call("open")
	_expect_bool("reopen after ESC: visible", bool(_panel.visible), true)
	_expect_bool("reopen after ESC: paused", bool(get_tree().paused), true)
	_expect_bool("reopen after ESC: timer stopped", RunState.run_active, false)
	_expect_bool("reopen after ESC: boss_result_shown true", RunState.boss_result_shown, true)
	var time_label: String = str(_panel.get_node("Root/Center/Panel/Margin/VBox/TimeLabel").text)
	var rating_label: String = str(_panel.get_node("Root/Center/Panel/Margin/VBox/RatingLabel").text)
	_expect_contains("reopen time refreshed", time_label, "02:10")
	_expect_contains("reopen rating refreshed", rating_label, "S")

	# 第二次 ESC 仍可关闭；再 open 后旧 close() API 也可恢复
	_panel.call("_unhandled_input", _action_event("ui_cancel"))
	_expect_bool("second ESC closes panel", bool(_panel.visible), false)
	_expect_bool("second ESC unpauses tree", bool(get_tree().paused), false)
	_panel.call("open")
	_panel.call("close")
	_expect_bool("panel hidden after close()", bool(_panel.visible), false)
	_expect_bool("unpaused after close()", bool(get_tree().paused), false)


## 失败结算不置 boss_result_shown；失败面板仍不可 ESC 关闭（必须 R 重开，旧规则不变）
func _test_failure_does_not_set_flag() -> void:
	RunState.reset_run()
	# 即便已击败霸主，失败结算也不是通关结算：不得置 boss_result_shown
	RunState.boss_defeated = true
	RunState.guide_met = true
	RunState.guide_group_seen = 4
	RunState.run_time = 300.0
	RunState.run_active = true
	_panel.call("open_failure")
	_expect_bool("failure panel visible", bool(_panel.visible), true)
	_expect_bool("failure pauses tree", bool(get_tree().paused), true)
	_expect_bool("failure stops timer", RunState.run_active, false)
	_expect_bool("open_failure does NOT set boss_result_shown", RunState.boss_result_shown, false)
	_expect_bool("open_failure keeps phase4 unread (!)", RunState.has_unread_guide_content(), true)

	_panel.call("_unhandled_input", _action_event("ui_cancel"))
	_expect_bool("failure panel ignores ESC", bool(_panel.visible), true)
	_expect_bool("failure keeps tree paused", bool(get_tree().paused), true)
	var title: String = str(_panel.get_node("Root/Center/Panel/Margin/VBox/Title").text)
	var hint: String = str(_panel.get_node("Root/Center/Panel/Margin/VBox/Hint").text)
	_expect_contains("failure title", title, "失败")
	_expect_contains("failure hint has R", hint, "R 重开")

	_panel.call("close")
	_expect_bool("unpaused after failure close", bool(get_tree().paused), false)
	_expect_bool("failure close keeps boss_result_shown false", RunState.boss_result_shown, false)


## D-023：reset_run 清 boss_defeated/boss_result_shown 等新标记，保留 guide_met/guide_auto_shown
## D-025：reset_run 同时清空 5 格物品栏/选中槽/金币/HP/计时并恢复 run_active
func _test_reset_clears_flag() -> void:
	RunState.reset_run()
	# 构造“本局进行中”的状态：非 0 金币/HP/计时、满 3 件物品并选第 3 格、所有阶段/通关标记为真
	RunState.gold = 77
	RunState.hp = 9
	RunState.run_time = 42.0
	RunState.run_active = false
	RunState.add_item("pistol")
	RunState.add_item("carrot_seed")
	RunState.add_item("fertilizer")
	RunState.add_item("boss_core")
	RunState.select_slot(2)
	RunState.guide_met = true
	RunState.guide_auto_shown = true
	RunState.guide_group_seen = 4
	RunState.guide_mushroom_delivered = true
	RunState.guide_base_core_obtained = true
	RunState.guide_elite_core_obtained = true
	RunState.boss_defeated = true
	RunState.boss_result_shown = true
	_expect_bool("pre-reset: boss_result_shown true", RunState.boss_result_shown, true)
	_expect_bool("pre-reset: phase4 unread off (result shown)", RunState.has_unread_guide_content(), false)
	_expect_int("pre-reset: selected slot 2", RunState.get_selected_slot(), 2)
	_expect_bool("pre-reset: inventory not empty", RunState.has_free_slot(), true)
	_expect_int("pre-reset: boss_core held", RunState.get_item_count("boss_core"), 1)

	RunState.reset_run()
	_expect_bool("reset clears boss_defeated", RunState.boss_defeated, false)
	_expect_bool("reset clears boss_result_shown", RunState.boss_result_shown, false)
	_expect_int("reset guide group back to 0", RunState.get_guide_group(), 0)
	_expect_bool("reset keeps guide_met", RunState.guide_met, true)
	_expect_bool("reset keeps guide_auto_shown", RunState.guide_auto_shown, true)
	_expect_bool("reset: unread (!) off after met + group 0", RunState.has_unread_guide_content(), false)
	# D-025：单局字段与物品栏
	_expect_int("reset gold 0", RunState.gold, 0)
	_expect_int("reset hp MAX_HP", RunState.hp, RunState.MAX_HP)
	_expect_bool("reset run_time 0", absf(RunState.run_time) < 0.001, true)
	_expect_bool("reset run_active true", RunState.run_active, true)
	_expect_bool("reset: 5 slots empty", _all_slots_empty(), true)
	_expect_int("reset selected slot 0", RunState.get_selected_slot(), 0)
	_expect_bool("reset selected item empty", RunState.get_selected_item().is_empty(), true)
	_expect_bool("reset: has free slot", RunState.has_free_slot(), true)
	_expect_int("reset clears pistol", RunState.get_item_count("pistol"), 0)
	_expect_int("reset clears carrot_seed", RunState.get_item_count("carrot_seed"), 0)
	_expect_int("reset clears fertilizer", RunState.get_item_count("fertilizer"), 0)
	_expect_int("reset clears boss_core", RunState.get_item_count("boss_core"), 0)


func _all_slots_empty() -> bool:
	for index in range(RunState.INVENTORY_SIZE):
		if not RunState.get_slot(index).is_empty():
			return false
	return true


func _action_event(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m4_result_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m4_result_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m4_result_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m4_result_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])
