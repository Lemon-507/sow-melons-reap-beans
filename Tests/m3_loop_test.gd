extends Node
## M3 端到端闭环测试（M3-S3）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m3_loop_test.tscn -Frames 300 -NoImport
##
## 覆盖完整经济闭环：初始 150 金 → 商店买种 → 种植 → 变异 → 击杀 → 核心入包 →
## 回收站结算 → 再买种/武器/霸主种子。数值断言用"实际核心价值之和"而非写死金币，
## 避免虫害随机影响品质倍率导致 flaky。

const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")

var _failed: bool = false
var _round_income: Array[int] = []


func _ready() -> void:
	_reset_run_state()
	_test_initial_and_first_buy()
	_test_round(2)
	_test_rebuy_and_second_round(2)
	_test_buy_equipment_and_boss_seed()
	_report_pacing()
	print("[m3_loop_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


func _reset_run_state() -> void:
	RunState.gold = 150
	RunState.seed_stock = {"bean": 0, "melon": 0, "boss": 0}
	RunState.selected_seed_id = "bean"
	RunState.fertilizer_count = 0
	RunState.owned_tools = ["pistol", "watering_can", "hoe"]
	RunState.core_values.clear()
	RunState.reset_health()


func _test_initial_and_first_buy() -> void:
	_expect_int("initial gold", RunState.gold, 150)
	_expect_int("initial seeds", RunState.seed_count("bean"), 0)
	_expect_bool("buy bean 1", RunState.buy_item("bean_seed").is_empty(), true)
	_expect_bool("buy bean 2", RunState.buy_item("bean_seed").is_empty(), true)
	_expect_int("gold after 2 seeds", RunState.gold, 110)
	_expect_int("bean stock", RunState.seed_count("bean"), 2)


func _test_round(plant_count: int) -> void:
	_round_income.append(_run_round(plant_count))
	_expect_bool("round income > 0", _round_income[-1] > 0, true)


func _test_rebuy_and_second_round(plant_count: int) -> void:
	var income_before := RunState.core_total_gold()
	_expect_int("no loose cores before recycle", income_before, 0)
	_expect_bool("buy bean again 1", RunState.buy_item("bean_seed").is_empty(), true)
	_expect_bool("buy bean again 2", RunState.buy_item("bean_seed").is_empty(), true)
	_test_round(plant_count)


func _test_buy_equipment_and_boss_seed() -> void:
	var gold_after_two_rounds := RunState.gold
	_expect_bool("buy shotgun", RunState.buy_item("shotgun").is_empty(), true)
	_expect_bool("shotgun owned", RunState.owned_tools.has("shotgun"), true)
	_expect_bool("buy boss seed", RunState.buy_item("boss_seed").is_empty(), true)
	_expect_int("boss seed stock", RunState.seed_count("boss"), 1)
	_expect_bool("gold not negative", RunState.gold >= 0, true)
	print("[m3_loop_test] pacing: gold after 2 rounds = %d, final gold = %d, rounds income = %s" % [
		gold_after_two_rounds,
		RunState.gold,
		str(_round_income),
	])


func _run_round(plant_count: int) -> int:
	var income := 0
	for index in range(plant_count):
		if not RunState.select_seed("bean"):
			_failed = true
			print("[m3_loop_test] FAIL cannot select bean (no stock)")
			return income
		var plot := PLOT_SCENE.instantiate()
		add_child(plot)
		plot.interact(null)
		# 不浇水/不施肥直接推到怪物，走最差品质路线（也验证保底收益）
		plot.debug_advance(150.0)
		for node in get_tree().get_nodes_in_group("monsters"):
			if node.get("plot") == plot:
				node.call("take_damage", 9999)
		for core in get_tree().get_nodes_in_group("cores"):
			var core_value := int(core.get("value"))
			income += core_value
			RunState.add_core(core_value)
			core.call("remove_from_group", "cores")
			core.call("queue_free")
	# 回收站结算（同一次性交付）
	var recycle := RunState.recycle_cores()
	_expect_int("recycle gold matches cores", int(recycle["gold"]), income)
	return income


func _report_pacing() -> void:
	_expect_int("all cores delivered", RunState.core_count(), 0)
	var total_income := 0
	for value in _round_income:
		total_income += value
	_expect_int("final gold equals 150 - seeds + income - purchases", RunState.gold,
		150 - 80 + total_income - 150 - 250)


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_loop_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_loop_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])
