extends Node
## M3 端到端闭环测试（D-015 改版 + D-019 改名/时间线 + D-023 解锁/术语）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m3_loop_test.tscn -Frames 300 -NoImport
##
## 覆盖新经济闭环：初始 0 金 + 草叉 → 采蘑菇出售（首次卖出 → 引导组 1）→ 买胡萝卜种子 → 种植（10s 成熟 → 20s 萝卜怪）→
## 击杀得基础核心（首次获得 → 引导组 2、解锁南瓜种子）→ 买手枪 → 步枪（300 金 + 消耗 1 个基础核心）→ 剩余核心回收；
## D-023：南瓜种子←首次获得基础核心解锁、霸主种子←首次获得强化核心解锁；锁定拒绝不扣钱；术语“基础核心 / 自动售货机”。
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
	_test_shop_unlock_flow()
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
	_expect_bool("initial guide group 0", RunState.get_guide_group(), 0)
	# D-023：步枪门槛提示改“基础核心”（术语统一；仍要求持有 1 个基础核心）
	_expect_bool("rifle blocked before core", RunState.buy_item("rifle").contains("基础核心"), true)
	_expect_bool("rifle rejection drops old term", not RunState.buy_item("rifle").contains("普通核心"), true)

	# 采蘑菇启动：25 朵 = 500 金；首次卖出 ≥1 朵 → 引导组 1
	RunState.add_mushroom(25)
	var sold := RunState.sell_mushrooms()
	_expect_int("mushroom sell count", int(sold["count"]), 25)
	_expect_int("gold after mushroom sale", RunState.gold, 500)
	_expect_bool("mushroom sale marks delivered (D-023)", RunState.guide_mushroom_delivered, true)
	_expect_int("group 1 after first mushroom sale", RunState.get_guide_group(), 1)

	_expect_bool("buy carrot seed 1", RunState.buy_item("carrot_seed").is_empty(), true)
	_expect_bool("buy carrot seed 2", RunState.buy_item("carrot_seed").is_empty(), true)
	_expect_int("gold after 2 seeds", RunState.gold, 460)
	_expect_int("carrot stock", RunState.seed_count("carrot"), 2)
	# D-023：尚无基础核心 → 南瓜种子锁定（即使金币足够也拒绝、不扣钱）
	_expect_bool("pumpkin seed locked before base core", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_str("pumpkin seed rejected with lock hint", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_int("gold unchanged by locked pumpkin", RunState.gold, 460)
	_expect_int("pumpkin stock unchanged by locked buy", RunState.seed_count("pumpkin"), 0)

	_expect_bool("pistol affordable after mushrooms", RunState.gold >= 150, true)
	_expect_bool("buy pistol before round", RunState.buy_item("pistol").is_empty(), true)
	_expect_int("gold after pistol", RunState.gold, 310)
	_expect_bool("pistol owned", RunState.owned_tools.has("pistol"), true)


func _test_first_round() -> void:
	_round_income = _run_round(2)
	_expect_bool("round income > 0", _round_income > 0, true)
	_expect_int("cores held after round", RunState.core_count(), 2)
	_expect_int("gold unchanged by round (cores not sold yet)", RunState.gold, 310)
	# D-023：首次获得基础核心（入包）→ 引导组 2、解锁南瓜种子；霸主种子仍锁定（需强化核心）
	_expect_bool("base core flag set after round", RunState.guide_base_core_obtained, true)
	_expect_int("group 2 after base core drop", RunState.get_guide_group(), 2)
	_expect_bool("pumpkin seed unlocked by base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss seed still locked before elite core", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_str("boss seed rejected with lock hint", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_int("gold unchanged by locked boss seed", RunState.gold, 310)


func _test_upgrade_chain() -> void:
	# 步枪：300 金 + 必须持有 1 个基础核心（购买消耗 1 个；D-019/D-023 不变）
	_expect_bool("buy rifle with core", RunState.buy_item("rifle").is_empty(), true)
	_expect_int("gold after rifle", RunState.gold, 10)
	_expect_bool("rifle owned", RunState.owned_tools.has("rifle"), true)
	_expect_str("rifle auto selected", RunState.current_tool_id, "rifle")
	_expect_int("rifle consumed one core", RunState.core_count(), 1)
	# 消耗基础核心不清解锁（曾获得过即可）
	_expect_bool("pumpkin seed stays unlocked after rifle consumes core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_int("group stays 2 after rifle consumes core", RunState.get_guide_group(), 2)

	# 剩余核心交给阿豆结算（RunState.recycle_cores 旧 API 名保留）
	_remaining_core_value = RunState.core_total_gold()
	var recycle := RunState.recycle_cores()
	_expect_int("remaining core recycle gold", int(recycle["gold"]), _remaining_core_value)
	_expect_int("gold after recycle", RunState.gold, 10 + _remaining_core_value)
	_expect_int("all cores delivered", RunState.core_count(), 0)
	_expect_bool("selling base core keeps pumpkin seed unlocked", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_int("group stays 2 after selling base core", RunState.get_guide_group(), 2)

	# 余额仍不够霸主种子；且此时尚未获得强化核心 → 霸主种子仍锁定（先于“金币不足”判断）
	_expect_str("boss seed still locked at end of loop", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_bool("boss seed locked at end of loop", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_int("gold unchanged by locked boss seed at end", RunState.gold, 10 + _remaining_core_value)

	print("[m3_loop_test] pacing: mushroom 500 - seeds 40 - pistol 150 - rifle 300 + core %d = %d 金" % [
		_remaining_core_value,
		RunState.gold,
	])


## D-023：自动售货机解锁前置（南瓜种子←基础核心；霸主种子←强化核心）与购买闭环
func _test_shop_unlock_flow() -> void:
	_reset_run_state()
	RunState.add_gold(1000)
	# 尚未获得任何核心：两种种子锁定，锁定购买不扣钱、不发种子
	_expect_bool("pumpkin locked at fresh run", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("boss locked at fresh run", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_str("fresh run pumpkin buy rejected", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("fresh run boss buy rejected", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_int("locked buys keep gold", RunState.gold, 1000)
	_expect_int("locked buys keep pumpkin stock", RunState.seed_count("pumpkin"), 0)
	_expect_int("locked buys keep boss stock", RunState.seed_count("boss"), 0)
	_expect_int("locked buys keep group 0", RunState.get_guide_group(), 0)

	# 获得基础核心 → 南瓜种子解锁可买；霸主种子仍锁定
	RunState.add_core(108)
	_expect_bool("pumpkin unlocked by base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("buy pumpkin after unlock", RunState.buy_item("pumpkin_seed").is_empty(), true)
	_expect_int("gold after pumpkin seed", RunState.gold, 970)
	_expect_int("pumpkin stock after buy", RunState.seed_count("pumpkin"), 1)
	_expect_str("boss still locked with base core only", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_int("gold unchanged by boss while locked", RunState.gold, 970)

	# 获得强化核心 → 霸主种子解锁可买
	RunState.add_elite_core(450)
	_expect_bool("boss unlocked by elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_bool("buy boss after unlock", RunState.buy_item("boss_seed").is_empty(), true)
	_expect_int("gold after boss seed", RunState.gold, 720)
	_expect_int("boss stock after buy", RunState.seed_count("boss"), 1)
	_expect_int("guide group 3 after base+elite cores", RunState.get_guide_group(), 3)

	# 卖掉两类核心：解锁不撤销（曾获得过即可）
	RunState.recycle_cores()
	RunState.recycle_elite_cores()
	_expect_bool("pumpkin stays unlocked after selling core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss stays unlocked after selling elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("group stays 3 after selling cores", RunState.get_guide_group(), 3)

	# R 重开（reset_run）：解锁重锁、库存清空
	RunState.reset_run()
	_expect_bool("reset relocks pumpkin seed", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("reset relocks boss seed", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_int("reset clears pumpkin stock", RunState.seed_count("pumpkin"), 0)
	_expect_int("reset clears boss stock", RunState.seed_count("boss"), 0)
	_expect_int("reset guide group 0", RunState.get_guide_group(), 0)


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
