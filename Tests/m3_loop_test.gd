extends Node
## M3 端到端闭环测试（D-015 改版 + D-019 改名/时间线）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m3_loop_test.tscn -Frames 300 -NoImport
##
## 覆盖新经济闭环：初始 0 金 + 草叉 → 采蘑菇出售 → 买胡萝卜种子 → 种植（10s 成熟 → 20s 萝卜怪）→
## 击杀得普通核心 → 买手枪 → 步枪（300 金 + 消耗 1 个普通核心）→ 剩余核心回收。
## 数值断言用"实际核心价值之和"，避免虫害随机影响品质倍率导致 flaky。

const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")

var _failed: bool = false
var _round_income: int = 0
var _remaining_core_value: int = 0


func _ready() -> void:
	_reset_run_state()
	_test_startup_and_mushrooms()
	_test_first_round()
	_test_upgrade_chain()
	print("[m3_loop_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


func _reset_run_state() -> void:
	RunState.reset_run()
	RunState.core_values.clear()
	RunState.elite_core_values.clear()


func _test_startup_and_mushrooms() -> void:
	_expect_int("initial gold (D-015)", RunState.gold, 0)
	_expect_int("initial carrot seeds", RunState.seed_count("carrot"), 0)
	_expect_int("initial pumpkin seeds", RunState.seed_count("pumpkin"), 0)
	_expect_bool("initial tools pitchfork+watering", RunState.owned_tools == ["pitchfork", "watering_can"], true)
	_expect_bool("rifle blocked before core", RunState.buy_item("rifle").contains("普通核心"), true)

	# 采蘑菇启动：25 朵 = 500 金
	RunState.add_mushroom(25)
	var sold := RunState.sell_mushrooms()
	_expect_int("mushroom sell count", int(sold["count"]), 25)
	_expect_int("gold after mushroom sale", RunState.gold, 500)

	_expect_bool("buy carrot seed 1", RunState.buy_item("carrot_seed").is_empty(), true)
	_expect_bool("buy carrot seed 2", RunState.buy_item("carrot_seed").is_empty(), true)
	_expect_int("gold after 2 seeds", RunState.gold, 460)
	_expect_int("carrot stock", RunState.seed_count("carrot"), 2)

	_expect_bool("pistol affordable after mushrooms", RunState.gold >= 150, true)
	_expect_bool("buy pistol before round", RunState.buy_item("pistol").is_empty(), true)
	_expect_int("gold after pistol", RunState.gold, 310)
	_expect_bool("pistol owned", RunState.owned_tools.has("pistol"), true)


func _test_first_round() -> void:
	_round_income = _run_round(2)
	_expect_bool("round income > 0", _round_income > 0, true)
	_expect_int("cores held after round", RunState.core_count(), 2)
	_expect_int("gold unchanged by round (cores not sold yet)", RunState.gold, 310)


func _test_upgrade_chain() -> void:
	# 步枪：300 金 + 必须持有 1 个普通核心（购买消耗 1 个；D-019 不变）
	_expect_bool("buy rifle with core", RunState.buy_item("rifle").is_empty(), true)
	_expect_int("gold after rifle", RunState.gold, 10)
	_expect_bool("rifle owned", RunState.owned_tools.has("rifle"), true)
	_expect_str("rifle auto selected", RunState.current_tool_id, "rifle")
	_expect_int("rifle consumed one core", RunState.core_count(), 1)

	# 剩余核心交给阿豆结算（RunState.recycle_cores 旧 API 名保留）
	_remaining_core_value = RunState.core_total_gold()
	var recycle := RunState.recycle_cores()
	_expect_int("remaining core recycle gold", int(recycle["gold"]), _remaining_core_value)
	_expect_int("gold after recycle", RunState.gold, 10 + _remaining_core_value)
	_expect_int("all cores delivered", RunState.core_count(), 0)

	# 余额仍不够霸主种子（验证节奏：需要再种/再卖）
	_expect_bool("boss seed unaffordable yet", RunState.buy_item("boss_seed").contains("金币不足"), true)

	print("[m3_loop_test] pacing: mushroom 500 - seeds 40 - pistol 150 - rifle 300 + core %d = %d 金" % [
		_remaining_core_value,
		RunState.gold,
	])


func _run_round(plant_count: int) -> int:
	var income := 0
	for index in range(plant_count):
		if not RunState.select_seed("carrot"):
			_failed = true
			print("[m3_loop_test] FAIL cannot select carrot (no stock)")
			return income
		var plot := PLOT_SCENE.instantiate()
		add_child(plot)
		plot.interact(null)
		# 不浇水直接推到怪物，走最差品质路线（也验证保底收益）
		plot.debug_advance(150.0)
		for node in get_tree().get_nodes_in_group("monsters"):
			if node.get("plot") == plot:
				node.call("take_damage", 9999)
		for core in get_tree().get_nodes_in_group("cores"):
			var core_value := int(core.get("value"))
			income += core_value
			RunState.add_core(core_value)  # 先留在背包，用于步枪核心门槛
			core.call("remove_from_group", "cores")
			core.call("queue_free")
	return income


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


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_loop_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])
