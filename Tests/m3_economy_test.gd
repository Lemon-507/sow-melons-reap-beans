extends Node
## M3 经济与商店回归测试（M3-S2）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m3_economy_test.tscn -Frames 300 -NoImport
##
## 覆盖：核心价值公式（品质倍率）、回收站结算、商店购买与金币扣减/初始库存为 0。

var _failed: bool = false


func _ready() -> void:
	_test_core_value()
	_test_recycle()
	_test_shop()
	print("[m3_economy_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


func _test_core_value() -> void:
	# 基础回收价 × (0.8 + care/100 × 0.7)
	_expect_int("value 100@care100", RunState.core_value(100, 100), 150)
	_expect_int("value 100@care40", RunState.core_value(100, 40), 108)
	_expect_int("value 220@care100", RunState.core_value(220, 100), 330)
	_expect_int("value 220@care40", RunState.core_value(220, 40), 238)


func _test_recycle() -> void:
	RunState.gold = 150
	RunState.core_values.clear()
	RunState.add_core(150)
	RunState.add_core(108)
	_expect_int("core count", RunState.core_count(), 2)
	_expect_int("core total", RunState.core_total_gold(), 258)
	var result := RunState.recycle_cores()
	_expect_int("recycle count", int(result["count"]), 2)
	_expect_int("recycle gold", int(result["gold"]), 258)
	_expect_int("gold after recycle", RunState.gold, 408)
	_expect_int("cores cleared", RunState.core_count(), 0)
	var empty := RunState.recycle_cores()
	_expect_int("empty recycle count", int(empty["count"]), 0)


func _test_shop() -> void:
	# 初始状态：150 金、无种子、无肥料
	RunState.gold = 150
	RunState.seed_stock = {"bean": 0, "melon": 0, "boss": 0}
	RunState.selected_seed_id = "bean"
	RunState.fertilizer_count = 0
	RunState.owned_tools = ["pistol", "watering_can", "hoe"]
	RunState.hp = 50
	_expect_int("initial bean stock", RunState.seed_count("bean"), 0)
	_expect_bool("buy bean ok", RunState.buy_item("bean_seed").is_empty(), true)
	_expect_int("gold after bean", RunState.gold, 130)
	_expect_int("bean stock after buy", RunState.seed_count("bean"), 1)
	_expect_bool("boss seed too expensive", RunState.buy_item("boss_seed").contains("金币不足"), true)

	# 给足金币继续验证各类商品
	RunState.gold = 500
	_expect_bool("buy shotgun", RunState.buy_item("shotgun").is_empty(), true)
	_expect_bool("shotgun owned", RunState.owned_tools.has("shotgun"), true)
	_expect_bool("shotgun twice rejected", RunState.buy_item("shotgun").contains("已拥有"), true)
	_expect_bool("buy fertilizer", RunState.buy_item("fertilizer").is_empty(), true)
	_expect_int("fertilizer count", RunState.fertilizer_count, 1)
	_expect_bool("buy medkit", RunState.buy_item("medkit").is_empty(), true)
	_expect_int("hp after medkit", RunState.hp, 100)
	_expect_bool("buy boss seed", RunState.buy_item("boss_seed").is_empty(), true)
	_expect_int("boss seed stock", RunState.seed_count("boss"), 1)
	_expect_int("gold after purchases", RunState.gold, 500 - 150 - 15 - 30 - 250)


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_economy_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_economy_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])
