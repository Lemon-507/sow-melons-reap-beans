extends Node
## M4-S3 通关结算回归测试
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m4_result_test.tscn -Frames 300 -NoImport
##
## 覆盖：评级阈值（S≤6:00 / A≤8:00 / B≤12:00 / C）、结算面板打开（暂停/停表/文案）、关闭恢复。

const RESULT_PANEL := preload("res://Scenes/UI/ResultPanel.tscn")

var _failed: bool = false


func _ready() -> void:
	_test_rating()
	_test_panel()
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


func _test_panel() -> void:
	var panel := RESULT_PANEL.instantiate()
	add_child(panel)
	RunState.run_time = 123.0
	RunState.run_active = true
	panel.call("open")
	_expect_bool("panel visible", bool(panel.visible), true)
	_expect_bool("tree paused", bool(get_tree().paused), true)
	_expect_bool("run timer stopped", RunState.run_active, false)

	var title: String = str(panel.get_node("Root/Center/Panel/Margin/VBox/Title").text)
	var time_label: String = str(panel.get_node("Root/Center/Panel/Margin/VBox/TimeLabel").text)
	var rating_label: String = str(panel.get_node("Root/Center/Panel/Margin/VBox/RatingLabel").text)
	_expect_contains("title", title, "通关")
	_expect_contains("time text", time_label, "02:03")
	_expect_contains("rating text", rating_label, "S")

	panel.call("close")
	_expect_bool("unpaused after close", bool(get_tree().paused), false)
	_expect_bool("panel hidden after close", bool(panel.visible), false)


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m4_result_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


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
