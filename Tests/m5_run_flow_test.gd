extends Node
## M5 单局流程回归测试：重开重置、失败结算面板、玩家死亡接线
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m5_run_flow_test.tscn -Frames 300 -NoImport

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

	RunState.reset_run()
	_expect_int("reset gold (D-015: 0)", RunState.gold, 0)
	_expect_int("reset hp", RunState.hp, RunState.MAX_HP)
	_expect_int("reset normal cores", RunState.core_count(), 0)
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


func _test_failure_panel() -> void:
	RunState.run_time = 300.0
	RunState.run_active = true
	_panel.call("open_failure")
	_expect_bool("failure panel visible", bool(_panel.visible), true)
	_expect_bool("failure paused", bool(get_tree().paused), true)
	_expect_bool("failure stops timer", RunState.run_active, false)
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
	RunState.hp = 5
	player.call("take_damage", 10)
	_expect_int("hp after lethal hit", RunState.hp, 0)
	_expect_bool("failure panel on death", bool(_panel.visible), true)
	_expect_bool("paused on death", bool(get_tree().paused), true)
	_panel.call("close")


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
