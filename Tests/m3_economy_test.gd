extends Node
## M3 经济与商店回归测试（D-015 改版）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m3_economy_test.tscn -Frames 300 -NoImport
##
## 覆盖：核心价值公式（品质倍率）、蘑菇出售（每朵 20 金）、回收站结算、
## 商店购买（初始 0 金 / 手枪 150 / 步枪 300 + 豆怪核心门槛且购买消耗 1 个核心）。

var _failed: bool = false


func _ready() -> void:
	_test_core_value()
	_test_mushrooms()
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


func _test_mushrooms() -> void:
	RunState.reset_run()
	_expect_int("initial gold (D-015)", RunState.gold, 0)
	_expect_int("initial mushrooms", RunState.mushroom_count, 0)
	RunState.add_mushroom(3)
	_expect_int("mushroom count", RunState.mushroom_count, 3)
	_expect_int("mushroom total gold", RunState.mushroom_total_gold(), 60)
	var sold := RunState.sell_mushrooms()
	_expect_int("mushroom sell count", int(sold["count"]), 3)
	_expect_int("mushroom sell gold", int(sold["gold"]), 60)
	_expect_int("gold after mushroom sale", RunState.gold, 60)
	_expect_int("mushrooms cleared", RunState.mushroom_count, 0)
	var empty := RunState.sell_mushrooms()
	_expect_int("empty mushroom sell count", int(empty["count"]), 0)
	_expect_int("empty mushroom sell gold", int(empty["gold"]), 0)


func _test_recycle() -> void:
	RunState.reset_run()
	RunState.add_core(150)
	RunState.add_core(108)
	_expect_int("core count", RunState.core_count(), 2)
	_expect_int("core total", RunState.core_total_gold(), 258)
	var result := RunState.recycle_cores()
	_expect_int("recycle count", int(result["count"]), 2)
	_expect_int("recycle gold", int(result["gold"]), 258)
	_expect_int("gold after recycle", RunState.gold, 258)
	_expect_int("cores cleared", RunState.core_count(), 0)
	var empty := RunState.recycle_cores()
	_expect_int("empty recycle count", int(empty["count"]), 0)


func _test_shop() -> void:
	RunState.reset_run()
	_expect_int("shop initial gold", RunState.gold, 0)
	_expect_int("shop initial bean stock", RunState.seed_count("bean"), 0)
	_expect_bool("initial tools pitchfork+watering", RunState.owned_tools == ["pitchfork", "watering_can"], true)
	_expect_str("initial tool pitchfork", RunState.current_tool_id, "pitchfork")
	_expect_bool("no shotgun item", not RunState.SHOP_ITEMS.has("shotgun"), true)
	_expect_bool("no melon seed item", not RunState.SHOP_ITEMS.has("melon_seed"), true)
	_expect_int("pistol price", int(RunState.SHOP_ITEMS["pistol"]["price"]), 150)
	_expect_int("rifle price", int(RunState.SHOP_ITEMS["rifle"]["price"]), 300)

	# 0 金买不了任何武器
	_expect_bool("pistol unaffordable at 0", RunState.buy_item("pistol").contains("金币不足"), true)

	# 采蘑菇换启动资金：10 朵 = 200 金
	RunState.add_mushroom(10)
	RunState.sell_mushrooms()
	_expect_int("gold after mushrooms", RunState.gold, 200)
	_expect_bool("buy bean ok", RunState.buy_item("bean_seed").is_empty(), true)
	_expect_int("gold after bean", RunState.gold, 180)
	_expect_int("bean stock after buy", RunState.seed_count("bean"), 1)

	# 步枪门槛：必须持有豆怪核心（即使金币不足也先提示核心）
	_expect_bool("rifle requires core", RunState.buy_item("rifle").contains("核心"), true)

	# 手枪购买与重复购买
	_expect_bool("buy pistol", RunState.buy_item("pistol").is_empty(), true)
	_expect_int("gold after pistol", RunState.gold, 30)
	_expect_bool("pistol owned", RunState.owned_tools.has("pistol"), true)
	_expect_str("pistol auto selected", RunState.current_tool_id, "pistol")
	_expect_bool("pistol twice rejected", RunState.buy_item("pistol").contains("已拥有"), true)

	# 步枪：加钱 + 1 个核心 → 购买成功并消耗核心
	RunState.add_gold(1000)
	_expect_bool("rifle still requires core", RunState.buy_item("rifle").contains("核心"), true)
	RunState.add_core(108)
	_expect_bool("buy rifle", RunState.buy_item("rifle").is_empty(), true)
	_expect_int("gold after rifle", RunState.gold, 730)
	_expect_bool("rifle owned", RunState.owned_tools.has("rifle"), true)
	_expect_str("rifle auto selected", RunState.current_tool_id, "rifle")
	_expect_int("rifle consumed core", RunState.core_count(), 0)
	_expect_bool("rifle twice rejected", RunState.buy_item("rifle").contains("已拥有"), true)

	# 其它商品
	RunState.hp = 50
	_expect_bool("buy medkit", RunState.buy_item("medkit").is_empty(), true)
	_expect_int("hp after medkit", RunState.hp, 100)
	_expect_int("gold after medkit", RunState.gold, 700)
	_expect_bool("buy fertilizer", RunState.buy_item("fertilizer").is_empty(), true)
	_expect_int("fertilizer count", RunState.fertilizer_count, 1)
	_expect_int("gold after fertilizer", RunState.gold, 685)
	_expect_bool("buy boss seed", RunState.buy_item("boss_seed").is_empty(), true)
	_expect_int("boss seed stock", RunState.seed_count("boss"), 1)
	_expect_int("gold after boss seed", RunState.gold, 435)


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


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_economy_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])
