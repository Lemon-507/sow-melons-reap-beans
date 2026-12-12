extends Node
## M2 作物状态机回归测试（纯逻辑，不依赖场景节点）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m2_growth_test.tscn -Frames 600 -NoImport
##
## 覆盖：阶段时间线（发芽 5s / 成长 / 成熟 5s 窗口 / 异变预警 5s / 怪物）、
## 缺水 x1.5 耗时与品质扣分、施肥上限、虫害清理、care_score、提前收割价、肉瓜需水 2 格。

const BEAN: CropData = preload("res://Resources/Crops/bean.tres")
const MELON: CropData = preload("res://Resources/Crops/melon.tres")

var _failed: bool = false


func _ready() -> void:
	_test_timeline(BEAN)
	_test_water_penalty(BEAN)
	_test_care_and_early_harvest(BEAN)
	_test_melon_requirements(MELON)
	_test_pest_spawn()
	print("[m2_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


func _test_timeline(crop: CropData) -> void:
	var g := CropGrowth.new()
	g.plant(crop)
	_expect_state("plant", g, CropGrowth.State.GERMINATING)
	g.tick(4.9)
	_expect_state("germinating 4.9s", g, CropGrowth.State.GERMINATING)
	g.tick(0.2)
	_expect_state("growing at 5.1s", g, CropGrowth.State.GROWING)
	_expect_bool("water bean once", g.water(), true)
	# 快豆 grow_time=30s：发芽 5 + 成长 25
	g.tick(24.9)
	_expect_state("growing 30s", g, CropGrowth.State.GROWING)
	g.tick(0.2)
	_expect_state("mature", g, CropGrowth.State.MATURE)
	_expect_bool("watered_ok", g.watered_ok, true)
	g.tick(4.9)
	_expect_state("mature window 4.9s", g, CropGrowth.State.MATURE)
	var monster_flag := [false]
	g.became_monster.connect(func() -> void: monster_flag[0] = true)
	g.tick(0.2)
	_expect_state("mutation warning", g, CropGrowth.State.MUTATING)
	g.tick(4.9)
	_expect_state("still warning 4.9s", g, CropGrowth.State.MUTATING)
	g.tick(0.2)
	_expect_state("monster", g, CropGrowth.State.MONSTER)
	_expect_bool("became_monster signal", monster_flag[0], true)


func _test_water_penalty(crop: CropData) -> void:
	var g := CropGrowth.new()
	g.plant(crop)
	g.tick(5.1)
	_expect_state("penalty growing", g, CropGrowth.State.GROWING)
	# 缺水：成长 25 -> 37.5（x1.5），仍停在 GROWING
	g.tick(25.1)
	_expect_state("still growing after dry 25.1s", g, CropGrowth.State.GROWING)
	_expect("growth_total x1.5", g.growth_total, 37.5, 0.2)
	g.tick(12.1)
	_expect_state("still growing before extended end", g, CropGrowth.State.GROWING)
	g.tick(0.5)
	_expect_state("mature after extension", g, CropGrowth.State.MATURE)
	_expect_bool("watered_ok false after penalty", g.watered_ok, false)
	_expect_int("care_score dry", g.compute_care_score(), 60)


func _test_care_and_early_harvest(crop: CropData) -> void:
	var g := CropGrowth.new()
	g.plant(crop)
	g.tick(5.1)
	g.water()
	g.fertilize()
	g.fertilize()
	_expect_bool("fertilize over max rejected", g.fertilize(), false)
	g.add_pests(2)
	g.remove_pest()
	g.remove_pest()
	_expect_int("pest cleared", g.pest_count, 0)
	g.tick(24.9)
	_expect_state("care growing", g, CropGrowth.State.GROWING)
	g.tick(0.2)
	_expect_state("care mature", g, CropGrowth.State.MATURE)
	_expect_int("care_score full", g.compute_care_score(), 100)
	var gold := g.harvest_early()
	_expect_int("early harvest gold", gold, crop.early_harvest_price)
	_expect_state("empty after harvest", g, CropGrowth.State.EMPTY)
	_expect_int("harvest on empty returns 0", g.harvest_early(), 0)


func _test_melon_requirements(crop: CropData) -> void:
	var g := CropGrowth.new()
	g.plant(crop)
	g.tick(5.1)
	_expect_bool("melon water 1/2", g.water(), true)
	# 5s 冷却内不能再浇
	_expect_bool("melon water blocked by cooldown", g.water(), false)
	g.tick(5.1)
	_expect_bool("melon water 2/2", g.water(), true)
	g.fertilize()
	g.fertilize()
	g.tick(25.1)
	_expect_state("melon mature", g, CropGrowth.State.MATURE)
	_expect_bool("melon watered_ok", g.watered_ok, true)
	_expect_int("melon care_score", g.compute_care_score(), 100)


func _test_pest_spawn() -> void:
	# 肉瓜 pest_spawn_chance=1.0：必定生成 1~2 只，且数量与 pest_count 一致
	var melon_rng := RandomNumberGenerator.new()
	melon_rng.seed = 42
	var melon_growth := CropGrowth.new()
	melon_growth.plant(MELON)
	melon_growth.tick(5.1)
	var melon_pests := melon_growth.try_spawn_pests(melon_rng)
	_expect_bool("melon pests in range", melon_pests >= 1 and melon_pests <= 2, true)
	_expect_int("melon pest_count synced", melon_growth.pest_count, melon_pests)

	# 快豆 pest_spawn_chance=0.4：多个种子下应同时出现"有虫/无虫"，验证概率分支
	var spawned := 0
	var skipped := 0
	for seed_value in range(1, 40):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var bean_growth := CropGrowth.new()
		bean_growth.plant(BEAN)
		bean_growth.tick(5.1)
		var count := bean_growth.try_spawn_pests(rng)
		if count > 0:
			spawned += 1
		else:
			skipped += 1
	_expect_bool("bean pest probabilistic", spawned > 0 and skipped > 0, true)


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


func _expect(label: String, actual: float, expected: float, tolerance: float) -> void:
	var ok := absf(actual - expected) <= tolerance
	if not ok:
		_failed = true
	print("[m2_test] %s %s: %.3f (expected %.2f +- %.2f)" % ["OK  " if ok else "FAIL", label, actual, expected, tolerance])
