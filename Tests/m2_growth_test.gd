extends Node
## M2 作物状态机回归测试（纯逻辑，不依赖场景节点；D-019 更新）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m2_growth_test.tscn -Frames 600 -NoImport
##
## 覆盖：阶段时间线（发芽 5s / 成长 / 成熟 5s 窗口 / 异变预警 5s / 怪物）、
## 缺水 x1.5 耗时与品质扣分、施肥上限（D-019：每次 +15，最多 +30）、虫害清理、care_score、
## 胡萝卜 10s 成熟 / 早收固定 45、南瓜 15s 成熟 / 永不变异 / 按品质收获 82·90、
## 混种标记 co_planted（跳过成熟 → 5s 预警 → 强化萝卜怪 200 HP / 基础回收 300）。

const CARROT: CropData = preload("res://Resources/Crops/carrot.tres")
const PUMPKIN: CropData = preload("res://Resources/Crops/pumpkin.tres")


var _failed: bool = false


func _ready() -> void:
	_test_timeline(CARROT)
	_test_water_penalty(CARROT)
	_test_care_and_early_harvest(CARROT)
	_test_pest_spawn()
	_test_pumpkin_logic()
	_test_co_plant_logic()
	print("[m2_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


## 胡萝卜：发芽 5s → 成长 5s（grow_time=10）→ 成熟 5s 窗口 → 预警 5s → 怪物
func _test_timeline(crop: CropData) -> void:
	var g := CropGrowth.new()
	g.plant(crop)
	_expect_state("plant", g, CropGrowth.State.GERMINATING)
	g.tick(4.9)
	_expect_state("germinating 4.9s", g, CropGrowth.State.GERMINATING)
	g.tick(0.2)
	_expect_state("growing at 5.1s", g, CropGrowth.State.GROWING)
	_expect_bool("water carrot once", g.water(), true)
	# 胡萝卜 grow_time=10s：发芽 5 + 成长 5
	g.tick(4.9)
	_expect_state("growing 9.9s", g, CropGrowth.State.GROWING)
	g.tick(0.2)
	_expect_state("mature at 10.1s", g, CropGrowth.State.MATURE)
	_expect_bool("watered_ok", g.watered_ok, true)
	g.tick(4.9)
	_expect_state("mature window 4.9s", g, CropGrowth.State.MATURE)
	var monster_flag := [false]
	g.became_monster.connect(func() -> void: monster_flag[0] = true)
	g.tick(0.2)
	_expect_state("mutation warning at 15.2s", g, CropGrowth.State.MUTATING)
	g.tick(4.9)
	_expect_state("still warning 4.9s", g, CropGrowth.State.MUTATING)
	g.tick(0.2)
	_expect_state("monster at 20.2s", g, CropGrowth.State.MONSTER)
	_expect_bool("became_monster signal", monster_flag[0], true)


## 缺水：成长段 5s → 7.5s（×1.5，只罚一次），成熟约 12.5s
func _test_water_penalty(crop: CropData) -> void:
	var g := CropGrowth.new()
	g.plant(crop)
	g.tick(5.1)
	_expect_state("penalty growing", g, CropGrowth.State.GROWING)
	g.tick(5.0)
	_expect_state("still growing after dry 5s", g, CropGrowth.State.GROWING)
	_expect("growth_total x1.5", g.growth_total, 7.5, 0.2)
	g.tick(2.4)
	_expect_state("still growing before extended end", g, CropGrowth.State.GROWING)
	g.tick(0.2)
	_expect_state("mature after extension", g, CropGrowth.State.MATURE)
	_expect_bool("watered_ok false after penalty", g.watered_ok, false)
	_expect_int("care_score dry", g.compute_care_score(), 60)


func _test_care_and_early_harvest(crop: CropData) -> void:
	var g := CropGrowth.new()
	g.plant(crop)
	g.tick(5.1)
	g.water()
	g.fertilize()
	# D-019：40 + 水 20 + 肥 1×15 + 无虫 20 = 95
	_expect_int("care after water + 1 fert", g.compute_care_score(), 95)
	g.fertilize()
	_expect_bool("fertilize over max rejected", g.fertilize(), false)
	_expect_int("care full", g.compute_care_score(), 100)
	g.add_pests(2)
	# 2 次施肥（+30）+ 水（+20）+ 有虫（0）= 90
	_expect_int("care with pests", g.compute_care_score(), 90)
	g.remove_pest()
	g.remove_pest()
	_expect_int("pest cleared", g.pest_count, 0)
	_expect_int("care after pests cleared", g.compute_care_score(), 100)
	g.tick(4.9)
	_expect_state("care growing", g, CropGrowth.State.GROWING)
	g.tick(0.2)
	_expect_state("care mature", g, CropGrowth.State.MATURE)
	_expect_int("care_score full mature", g.compute_care_score(), 100)
	# 胡萝卜早收固定 45 金（不随品质）
	_expect_int("carrot harvest price preview", g.get_harvest_price(), 45)
	var gold := g.harvest_early()
	_expect_int("early harvest gold", gold, 45)
	_expect_state("empty after harvest", g, CropGrowth.State.EMPTY)
	_expect_int("harvest on empty returns 0", g.harvest_early(), 0)


func _test_pest_spawn() -> void:
	# 胡萝卜 pest_spawn_chance=0.4：多个种子下应同时出现"有虫/无虫"，验证概率分支
	var spawned := 0
	var skipped := 0
	for seed_value in range(1, 40):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var carrot_growth := CropGrowth.new()
		carrot_growth.plant(CARROT)
		carrot_growth.tick(5.1)
		var count := carrot_growth.try_spawn_pests(rng)
		if count > 0:
			spawned += 1
		else:
			skipped += 1
	_expect_bool("carrot pest probabilistic", spawned > 0 and skipped > 0, true)


## 南瓜（D-019）：15s 成熟 → 永远保持 MATURE、永不变异；收获按品质结算（care 80→82、100→90）
func _test_pumpkin_logic() -> void:
	_expect_bool("pumpkin can_mutate false", PUMPKIN.can_mutate, false)
	_expect_bool("pumpkin harvest_uses_quality", PUMPKIN.harvest_uses_quality, true)
	_expect_bool("pumpkin co-plant partner carrot", PUMPKIN.co_plant_partner_id == "carrot", true)
	_expect_int("pumpkin grow_time 15", int(PUMPKIN.grow_time), 15)

	var g := CropGrowth.new()
	g.plant(PUMPKIN)
	g.tick(4.9)
	_expect_state("pumpkin germinating", g, CropGrowth.State.GERMINATING)
	g.tick(0.2)
	_expect_state("pumpkin growing", g, CropGrowth.State.GROWING)
	g.water()
	g.tick(9.9)
	_expect_state("pumpkin growing 14.9s", g, CropGrowth.State.GROWING)
	g.tick(0.2)
	_expect_state("pumpkin mature at 15.1s", g, CropGrowth.State.MATURE)
	# 成熟后 100s + 1000s 仍保持 MATURE，永不异变
	g.tick(100.0)
	g.tick(1000.0)
	_expect_state("pumpkin stays mature forever", g, CropGrowth.State.MATURE)
	_expect_int("pumpkin care water only", g.compute_care_score(), 80)
	_expect_int("pumpkin price preview care80", g.get_harvest_price(), 82)
	var gold := g.harvest_early()
	_expect_int("pumpkin harvest care80 gold", gold, 82)
	_expect_state("pumpkin empty after harvest", g, CropGrowth.State.EMPTY)

	# care 100（水 + 2 次肥 + 无虫）→ 60 × 1.5 = 90
	var g2 := CropGrowth.new()
	g2.plant(PUMPKIN)
	g2.tick(5.1)
	g2.water()
	_expect_int("pumpkin care water", g2.compute_care_score(), 80)
	g2.fertilize()
	_expect_int("pumpkin care water+1fert", g2.compute_care_score(), 95)
	g2.fertilize()
	_expect_int("pumpkin care water+2fert", g2.compute_care_score(), 100)
	g2.tick(9.9)
	g2.tick(0.2)
	_expect_state("pumpkin mature care100", g2, CropGrowth.State.MATURE)
	_expect_int("pumpkin price preview care100", g2.get_harvest_price(), 90)
	_expect_int("pumpkin harvest care100 gold", g2.harvest_early(), 90)
	_expect_state("pumpkin empty after care100 harvest", g2, CropGrowth.State.EMPTY)

	# 未成熟不可收获（生长中 harvest_early 返回 0 且不改变状态）
	var g3 := CropGrowth.new()
	g3.plant(PUMPKIN)
	g3.tick(6.0)
	_expect_int("pumpkin early harvest while growing = 0", g3.harvest_early(), 0)
	_expect_state("pumpkin still growing after rejected harvest", g3, CropGrowth.State.GROWING)


## 套种纯逻辑（D-019）：只打标记、不重置进度与照料；成熟点跳过 MATURE → 5s 预警 → 强化怪
func _test_co_plant_logic() -> void:
	# 不能套种的情况
	var reject := CropGrowth.new()
	reject.plant(CARROT)
	reject.tick(5.1)
	_expect_bool("carrot cannot co-plant", reject.can_co_plant(CARROT), false)
	_expect_bool("carrot co_plant false", reject.co_plant(CARROT), false)

	var late := CropGrowth.new()
	late.plant(PUMPKIN)
	late.tick(5.1)
	late.water()
	late.tick(10.1)
	_expect_state("pumpkin mature for late co-plant", late, CropGrowth.State.MATURE)
	_expect_bool("co-plant rejected at mature", late.can_co_plant(CARROT), false)
	_expect_bool("co-plant at mature returns false", late.co_plant(CARROT), false)
	_expect_bool("mature pumpkin not mixed", late.co_planted, false)

	# 成长中（第 8s）套种：进度 / 水 / 肥 / 品质全部保留
	var g := CropGrowth.new()
	g.plant(PUMPKIN)
	g.tick(5.1)
	g.water()
	g.fertilize()
	g.tick(3.0)
	_expect_bool("co-plant only carrot partner", g.can_co_plant(PUMPKIN), false)
	_expect_bool("co-plant allowed while growing", g.can_co_plant(CARROT), true)
	var progress_before := g.get_progress()
	var care_before := g.compute_care_score()
	_expect_int("care before co-plant", care_before, 95)
	_expect_bool("co-plant carrot ok", g.co_plant(CARROT), true)
	_expect_bool("co-planted flag", g.co_planted, true)
	_expect_bool("co-plant partner stored", g.co_partner == CARROT, true)
	_expect_bool("co-plant keeps progress", is_equal_approx(g.get_progress(), progress_before), true)
	_expect_int("co-plant keeps water", g.water_units, 1)
	_expect_int("co-plant keeps fert", g.fertilized_count, 1)
	_expect_int("co-plant keeps care", g.compute_care_score(), care_before)
	_expect_bool("co-plant second time rejected", g.co_plant(CARROT), false)
	_expect_str("mixed monster kind", g.get_monster_kind(), "carrot_monster_elite")
	_expect_int("mixed monster hp", g.get_monster_hp(), 200)
	_expect_int("mixed base recycle price", g.get_base_recycle_price(), 300)

	# 等效一株：水只加一份、肥 +15 且最多 2 次、虫害共享一份品质
	_expect_bool("mixed second water rejected", g.water(), false)
	_expect_int("mixed water units", g.water_units, 1)
	g.fertilize()
	_expect_int("mixed care with 2 fert", g.compute_care_score(), 100)
	_expect_bool("mixed third fertilize rejected", g.fertilize(), false)
	g.add_pests(1)
	_expect_int("mixed care with pest", g.compute_care_score(), 90)
	g.remove_pest()
	_expect_int("mixed care after pest removed", g.compute_care_score(), 100)

	# 到 15s 成熟点：直接进入 MUTATING（跳过 MATURE），预警期不可采收
	g.tick(6.9)
	_expect_state("mixed still growing 14.9s", g, CropGrowth.State.GROWING)
	g.tick(0.2)
	_expect_state("mixed enters warning directly at 15s", g, CropGrowth.State.MUTATING)
	_expect_int("mixed cannot harvest during warning", g.harvest_early(), 0)
	_expect_state("mixed stays warning after rejected harvest", g, CropGrowth.State.MUTATING)
	var monster_flag := [false]
	g.became_monster.connect(func() -> void: monster_flag[0] = true)
	g.tick(4.9)
	_expect_state("mixed still warning 4.9s", g, CropGrowth.State.MUTATING)
	g.tick(0.2)
	_expect_state("mixed monster at 20s", g, CropGrowth.State.MONSTER)
	_expect_bool("mixed became_monster signal", monster_flag[0], true)

	# 发芽期立即套种：总时长不变（同样 15s 预警 / 20s 强化怪）
	var immediate := CropGrowth.new()
	immediate.plant(PUMPKIN)
	immediate.water()
	_expect_bool("co-plant during germination", immediate.co_plant(CARROT), true)
	immediate.tick(5.1)
	_expect_state("immediate mixed growing", immediate, CropGrowth.State.GROWING)
	immediate.tick(9.9)
	_expect_state("immediate mixed still growing 14.9s", immediate, CropGrowth.State.GROWING)
	immediate.tick(0.2)
	_expect_state("immediate mixed warning at 15s", immediate, CropGrowth.State.MUTATING)
	immediate.tick(4.9)
	_expect_state("immediate mixed still warning 4.9s", immediate, CropGrowth.State.MUTATING)
	immediate.tick(0.2)
	_expect_state("immediate mixed monster at 20s", immediate, CropGrowth.State.MONSTER)


func _expect_state(label: String, growth: CropGrowth, expected: int) -> void:
	var ok := growth.state == expected
	if not ok:
		_failed = true
	print("[m2_test] %s %s: state=%s expected=%s" % [
		"OK  " if ok else "FAIL",
		label,
		growth.get_state_label(),
		CropGrowth.State.keys()[expected],
	])


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m2_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m2_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m2_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect(label: String, actual: float, expected: float, tolerance: float) -> void:
	var ok := absf(actual - expected) <= tolerance
	if not ok:
		_failed = true
	print("[m2_test] %s %s: %.3f (expected %.2f +- %.2f)" % ["OK  " if ok else "FAIL", label, actual, expected, tolerance])
