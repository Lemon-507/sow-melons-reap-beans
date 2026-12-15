extends Node
## M2 作物状态机回归测试（纯逻辑，不依赖场景节点；D-019 更新；D-032 成长硬暂停）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m2_growth_test.tscn -Frames 600 -NoImport
##
## 覆盖：阶段时间线（发芽 5s / 成长 / 成熟 5s 窗口 / 异变预警 5s / 怪物）、
## D-032 成长门槛（缺水 / 有虫 / 双条件暂停、标签与 is_growth_paused、浇水清虫后从冻结进度继续）、
## 肥料（D-033：每株 1 次、不再加 care/品质，最终收获价 +30）、虫害清理、care_score（水+无虫=80）、
## 胡萝卜 10s 成熟 / 早收 45（施肥 75）、南瓜 15s 成熟 / 永不变异 / 按品质收获 82（施肥 112）、
## 混种标记 co_planted（跳过成熟 → 5s 预警 → 强化萝卜怪 200 HP / 基础回收 300）。

const CARROT: CropData = preload("res://Resources/Crops/carrot.tres")
const PUMPKIN: CropData = preload("res://Resources/Crops/pumpkin.tres")


var _failed: bool = false


func _ready() -> void:
	_test_timeline(CARROT)
	_test_growth_pause_gates(CARROT)
	_test_growth_pause_pumpkin_and_mixed()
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


## D-032 成长硬暂停：发芽照常 5s；GROWING 必须「水达标且无虫」才推进 growth_elapsed。
## 覆盖：只缺水、只有害虫、两者都有、标签四态、is_growth_paused 一致、恢复不重置、无 ×1.5 兜底。
func _test_growth_pause_gates(crop: CropData) -> void:
	# ---- 只缺水：发芽照常，进入 GROWING 后冻结；浇水后按剩余 5.0s 成熟（不是 7.5s） ----
	var g := CropGrowth.new()
	g.plant(crop)
	g.tick(4.9)
	_expect_state("dry: still germinating 4.9s", g, CropGrowth.State.GERMINATING)
	_expect_str("dry: germinating label", g.get_state_label(), "发芽中")
	_expect_bool("dry: not paused while germinating", g.is_growth_paused(), false)
	g.tick(0.2)
	_expect_state("dry: germinating still advances into GROWING", g, CropGrowth.State.GROWING)
	_expect_str("dry: growing label is 缺水暂停", g.get_state_label(), "缺水暂停")
	_expect_bool("dry: is_growth_paused true", g.is_growth_paused(), true)
	_expect("dry: growth_total stays 5.0", g.growth_total, 5.0, 0.001)
	_expect("dry: growth_elapsed frozen at 0", g.growth_elapsed, 0.0, 0.001)
	_expect("dry: progress frozen at 0.1", g.get_progress(), 0.1, 0.001)
	g.tick(100.0)
	_expect_state("dry: still GROWING after 100s", g, CropGrowth.State.GROWING)
	_expect_str("dry: label still 缺水暂停 after 100s", g.get_state_label(), "缺水暂停")
	_expect("dry: growth_elapsed still frozen", g.growth_elapsed, 0.0, 0.001)
	_expect("dry: progress still frozen", g.get_progress(), 0.1, 0.001)
	_expect("dry: growth_total still 5.0 after wait", g.growth_total, 5.0, 0.001)
	_expect_bool("dry: cannot harvest while paused", g.can_harvest(), false)
	_expect_bool("dry: watering succeeds", g.water(), true)
	_expect_int("dry: water units 1", g.water_units, 1)
	_expect_str("dry: label becomes 成长中", g.get_state_label(), "成长中")
	_expect_bool("dry: is_growth_paused false after water", g.is_growth_paused(), false)
	_expect_int("dry: care after water/no pest = 80", g.compute_care_score(), 80)
	g.tick(4.9)
	_expect_state("dry: still GROWING after 4.9s resumed", g, CropGrowth.State.GROWING)
	g.tick(0.2)
	_expect_state("dry: mature after remaining 5.0s", g, CropGrowth.State.MATURE)
	_expect_bool("dry: watered_ok true at maturity", g.watered_ok, true)
	_expect("dry: growth_total never changed", g.growth_total, 5.0, 0.001)
	_expect_int("dry: care 80 at maturity", g.compute_care_score(), 80)

	# ---- 只有害虫：进度先走一点再冻结；清一部分仍停，清完从原进度继续且不重置 ----
	var p := CropGrowth.new()
	p.plant(crop)
	p.tick(5.1)
	_expect_bool("pest: watering succeeds", p.water(), true)
	p.tick(1.3)
	var elapsed_before_pests := p.growth_elapsed
	var progress_before_pests := p.get_progress()
	_expect_bool("pest: progress advanced before pests", elapsed_before_pests > 1.0, true)
	p.add_pests(2)
	_expect_str("pest: label 虫害暂停", p.get_state_label(), "虫害暂停")
	_expect_bool("pest: is_growth_paused true", p.is_growth_paused(), true)
	p.tick(100.0)
	_expect_state("pest: still GROWING after 100s", p, CropGrowth.State.GROWING)
	_expect("pest: growth_elapsed frozen", p.growth_elapsed, elapsed_before_pests, 0.001)
	_expect("pest: progress frozen", p.get_progress(), progress_before_pests, 0.001)
	_expect_bool("pest: partial clear still paused", p.remove_pest() and p.is_growth_paused(), true)
	_expect_int("pest: one pest remains", p.pest_count, 1)
	_expect_str("pest: label still 虫害暂停", p.get_state_label(), "虫害暂停")
	_expect_bool("pest: last pest cleared", p.remove_pest(), true)
	_expect_bool("pest: not paused after last pest", p.is_growth_paused(), false)
	_expect_str("pest: label becomes 成长中", p.get_state_label(), "成长中")
	_expect("pest: growth_elapsed not reset", p.growth_elapsed, elapsed_before_pests, 0.001)
	p.tick(3.6)
	_expect_state("pest: still GROWING before remaining time elapses", p, CropGrowth.State.GROWING)
	p.tick(0.2)
	_expect_state("pest: mature after remaining time", p, CropGrowth.State.MATURE)
	_expect_bool("pest: watered_ok true", p.watered_ok, true)
	# 恢复后成熟窗口 5s / 异变预警 5s / 怪物时间线保持原值
	p.tick(4.9)
	_expect_state("pest: mature window still 4.9s", p, CropGrowth.State.MATURE)
	p.tick(0.2)
	_expect_state("pest: warning after 5s window", p, CropGrowth.State.MUTATING)
	p.tick(4.9)
	_expect_state("pest: warning still 4.9s", p, CropGrowth.State.MUTATING)
	p.tick(0.2)
	_expect_state("pest: monster after 5s warning", p, CropGrowth.State.MONSTER)

	# ---- 双条件：水未达标 + 有虫；只解决一项仍暂停；两项都满足才成长 ----
	var b := CropGrowth.new()
	b.plant(crop)
	b.tick(5.1)
	b.add_pests(1)
	_expect_str("both: label 缺水+虫害暂停", b.get_state_label(), "缺水+虫害暂停")
	_expect_bool("both: is_growth_paused true", b.is_growth_paused(), true)
	_expect_bool("both: watering succeeds", b.water(), true)
	_expect_str("both: after water only 虫害暂停", b.get_state_label(), "虫害暂停")
	_expect_bool("both: still paused after water only", b.is_growth_paused(), true)
	b.tick(50.0)
	_expect("both: growth frozen until pests cleared", b.growth_elapsed, 0.0, 0.001)
	_expect_bool("both: clearing pest succeeds", b.remove_pest(), true)
	_expect_str("both: after both conditions 成长中", b.get_state_label(), "成长中")
	_expect_bool("both: not paused after both", b.is_growth_paused(), false)
	b.tick(4.9)
	_expect_state("both: still GROWING 4.9s after conditions", b, CropGrowth.State.GROWING)
	b.tick(0.2)
	_expect_state("both: mature after conditions resolved", b, CropGrowth.State.MATURE)

	# 只清虫、仍不浇水：仍应 缺水暂停；浇水后才恢复
	var c := CropGrowth.new()
	c.plant(crop)
	c.tick(5.1)
	c.add_pests(1)
	_expect_bool("both-clear-first: clearing pest succeeds", c.remove_pest(), true)
	_expect_str("both-clear-first: still 缺水暂停", c.get_state_label(), "缺水暂停")
	_expect_bool("both-clear-first: is_growth_paused true", c.is_growth_paused(), true)
	c.tick(50.0)
	_expect_state("both-clear-first: still GROWING while dry", c, CropGrowth.State.GROWING)
	_expect("both-clear-first: growth frozen while dry", c.growth_elapsed, 0.0, 0.001)
	_expect_bool("both-clear-first: watering succeeds", c.water(), true)
	_expect_str("both-clear-first: label 成长中", c.get_state_label(), "成长中")
	c.tick(4.9)
	_expect_state("both-clear-first: still GROWING 4.9s", c, CropGrowth.State.GROWING)
	c.tick(0.2)
	_expect_state("both-clear-first: mature at 5s growth", c, CropGrowth.State.MATURE)


## D-032 南瓜 / 混种同样受水+虫门槛约束；南瓜成熟后永不变异；混种共享一份水/虫门槛
func _test_growth_pause_pumpkin_and_mixed() -> void:
	var pumpkin := CropGrowth.new()
	pumpkin.plant(PUMPKIN)
	pumpkin.tick(5.1)
	_expect_state("pumpkin gate: GROWING", pumpkin, CropGrowth.State.GROWING)
	_expect_str("pumpkin gate: label 缺水暂停", pumpkin.get_state_label(), "缺水暂停")
	_expect("pumpkin gate: growth_total 10.0", pumpkin.growth_total, 10.0, 0.001)
	pumpkin.tick(100.0)
	_expect_state("pumpkin gate: still GROWING after 100s dry", pumpkin, CropGrowth.State.GROWING)
	_expect("pumpkin gate: growth_elapsed frozen", pumpkin.growth_elapsed, 0.0, 0.001)
	_expect("pumpkin gate: growth_total unchanged", pumpkin.growth_total, 10.0, 0.001)
	_expect_bool("pumpkin gate: watering succeeds", pumpkin.water(), true)
	_expect_str("pumpkin gate: label 成长中", pumpkin.get_state_label(), "成长中")
	pumpkin.add_pests(1)
	_expect_str("pumpkin gate: label 虫害暂停", pumpkin.get_state_label(), "虫害暂停")
	pumpkin.tick(100.0)
	_expect_state("pumpkin gate: still GROWING after 100s pests", pumpkin, CropGrowth.State.GROWING)
	_expect_bool("pumpkin gate: clearing pest succeeds", pumpkin.remove_pest(), true)
	pumpkin.tick(9.9)
	_expect_state("pumpkin gate: still GROWING at 14.9s equivalent", pumpkin, CropGrowth.State.GROWING)
	pumpkin.tick(0.2)
	_expect_state("pumpkin gate: mature after remaining 10s growth", pumpkin, CropGrowth.State.MATURE)
	pumpkin.tick(1000.0)
	_expect_state("pumpkin gate: mature still never mutates", pumpkin, CropGrowth.State.MATURE)
	_expect_int("pumpkin gate: care 80", pumpkin.compute_care_score(), 80)
	_expect_int("pumpkin gate: price 82", pumpkin.get_harvest_price(), 82)

	var mixed := CropGrowth.new()
	mixed.plant(PUMPKIN)
	mixed.tick(5.1)
	_expect_bool("mixed gate: co-plant carrot", mixed.co_plant(CARROT), true)
	_expect_str("mixed gate: label 缺水暂停", mixed.get_state_label(), "缺水暂停")
	mixed.tick(100.0)
	_expect_state("mixed gate: still GROWING after 100s dry", mixed, CropGrowth.State.GROWING)
	mixed.add_pests(1)
	_expect_str("mixed gate: label 缺水+虫害暂停", mixed.get_state_label(), "缺水+虫害暂停")
	_expect_bool("mixed gate: watering succeeds", mixed.water(), true)
	_expect_int("mixed gate: single shared water", mixed.water_units, 1)
	_expect_str("mixed gate: label 虫害暂停", mixed.get_state_label(), "虫害暂停")
	mixed.tick(100.0)
	_expect_state("mixed gate: still GROWING after 100s pests", mixed, CropGrowth.State.GROWING)
	_expect_bool("mixed gate: clearing shared pest succeeds", mixed.remove_pest(), true)
	_expect_str("mixed gate: label 成长中", mixed.get_state_label(), "成长中")
	mixed.tick(9.9)
	_expect_state("mixed gate: still GROWING before 15s", mixed, CropGrowth.State.GROWING)
	mixed.tick(0.2)
	_expect_state("mixed gate: enters MUTATING after remaining growth", mixed, CropGrowth.State.MUTATING)
	_expect_int("mixed gate: shared care 80", mixed.compute_care_score(), 80)
	_expect_str("mixed gate: elite kind", mixed.get_monster_kind(), "carrot_monster_elite")
	_expect_int("mixed gate: elite base 300", mixed.get_base_recycle_price(), 300)


func _test_care_and_early_harvest(crop: CropData) -> void:
	_expect_int("carrot fertilize_max 1", crop.fertilize_max, 1)
	var g := CropGrowth.new()
	g.plant(crop)
	g.tick(5.1)
	g.water()
	_expect_int("care after water/no pest", g.compute_care_score(), 80)
	_expect_bool("D-033 first fertilize ok", g.fertilize(), true)
	_expect_int("D-033 fertilized count 1", g.fertilized_count, 1)
	# D-033：肥料不再加 care/品质，只加最终售价；水 + 无虫仍为 80
	_expect_int("D-033 care after water + 1 fert stays 80", g.compute_care_score(), 80)
	_expect_bool("D-033 second fertilize rejected (max 1)", g.fertilize(), false)
	_expect_int("D-033 rejected fertilize keeps count 1", g.fertilized_count, 1)
	g.add_pests(2)
	# 水（+20）+ 无虫（0，有虫）= 60
	_expect_int("care with pests", g.compute_care_score(), 60)
	g.remove_pest()
	g.remove_pest()
	_expect_int("pest cleared", g.pest_count, 0)
	_expect_int("care after pests cleared", g.compute_care_score(), 80)
	g.tick(4.9)
	_expect_state("care growing", g, CropGrowth.State.GROWING)
	g.tick(0.2)
	_expect_state("care mature", g, CropGrowth.State.MATURE)
	_expect_int("D-033 care_score mature with fert = 80", g.compute_care_score(), 80)
	# 胡萝卜早收基础 45 + 施肥 30 = 75（不随品质）
	_expect_int("D-033 fertilized carrot harvest price preview 75", g.get_harvest_price(), 75)
	var gold := g.harvest_early()
	_expect_int("D-033 fertilized early harvest gold 75", gold, 75)
	_expect_int("D-033 dry/unfertilized carrot fertilize_max 1", crop.fertilize_max, 1)
	_expect_state("empty after harvest", g, CropGrowth.State.EMPTY)
	_expect_int("harvest on empty returns 0", g.harvest_early(), 0)

	# 未施肥胡萝卜：早收仍为 45，care 80
	var plain := CropGrowth.new()
	plain.plant(crop)
	plain.tick(5.1)
	plain.water()
	plain.tick(4.9)
	plain.tick(0.2)
	_expect_state("plain carrot mature", plain, CropGrowth.State.MATURE)
	_expect_int("D-033 plain carrot care 80", plain.compute_care_score(), 80)
	_expect_int("D-033 plain carrot price preview 45", plain.get_harvest_price(), 45)
	_expect_int("D-033 plain carrot harvest gold 45", plain.harvest_early(), 45)
	_expect_int("D-033 pumpkin fertilize_max 1", PUMPKIN.fertilize_max, 1)
	_expect_int("D-033 fertilize value bonus 30", CropGrowth.FERTILIZE_VALUE_BONUS, 30)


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


## 南瓜（D-019）：15s 成熟 → 永远保持 MATURE、永不变异；收获按品质结算（care 80→82；D-033 施肥后 112）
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

	# D-033：水 + 1 次肥 + 无虫 → care 仍 80，直接收获 82 + 30 = 112；第 2 次施肥失败
	var g2 := CropGrowth.new()
	g2.plant(PUMPKIN)
	g2.tick(5.1)
	g2.water()
	_expect_int("pumpkin care water", g2.compute_care_score(), 80)
	_expect_bool("D-033 pumpkin first fertilize ok", g2.fertilize(), true)
	_expect_int("D-033 pumpkin care water+1fert stays 80", g2.compute_care_score(), 80)
	_expect_bool("D-033 pumpkin second fertilize rejected", g2.fertilize(), false)
	g2.tick(9.9)
	g2.tick(0.2)
	_expect_state("pumpkin mature fertilized", g2, CropGrowth.State.MATURE)
	_expect_int("D-033 pumpkin care stays 80 at maturity", g2.compute_care_score(), 80)
	_expect_int("D-033 pumpkin price preview 112", g2.get_harvest_price(), 112)
	_expect_int("D-033 pumpkin harvest fertilized gold 112", g2.harvest_early(), 112)
	_expect_state("pumpkin empty after fertilized harvest", g2, CropGrowth.State.EMPTY)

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

	# 成长中（第 8s）套种：进度 / 水 / 肥 / 品质全部保留（D-033：肥只 1 次、品质仍 80）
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
	_expect_int("D-033 care before co-plant", care_before, 80)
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

	# 等效一株：水只加一份、肥最多 1 次（不再加品质）、虫害共享一份品质
	_expect_bool("mixed second water rejected", g.water(), false)
	_expect_int("mixed water units", g.water_units, 1)
	_expect_bool("D-033 mixed second fertilize rejected", g.fertilize(), false)
	_expect_int("D-033 mixed fertilized count stays 1", g.fertilized_count, 1)
	_expect_int("D-033 mixed care stays 80 with fert", g.compute_care_score(), 80)
	g.add_pests(1)
	_expect_int("mixed care with pest", g.compute_care_score(), 60)
	g.remove_pest()
	_expect_int("mixed care after pest removed", g.compute_care_score(), 80)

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
