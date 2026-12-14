extends Node
## D-019 南瓜 / 套种 / 强化萝卜怪 / 强化核心 专项回归测试（D-023 适配解锁/术语；D-024 适配 HUD 旧种子信息断言；数值断言不变）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m3_coplant_test.tscn -Frames 900 -NoImport
##
## 覆盖：
## 1) 胡萝卜 10s 成熟 / 15s 预警 / 20s 萝卜怪；缺水 12.5s。
## 2) 南瓜 15s 成熟后长期保持 MATURE、永不变异；E 收获按品质结算（care 80→82、100→90）；收获后清空。
## 3) 南瓜地 / 胡萝卜地选错种子的拒绝文案与不消耗种子。
## 4) 南瓜未成熟时套种胡萝卜：消耗 1 胡萝卜种子、进度保留；15s 直接预警（无成熟期）；
##    预警期 E 无效（不可采收）；20s 生成强化萝卜怪（HP 200）；两株一起消失；击杀掉强化核心并清空。
## 5) 强化怪数值：HP 200 / 伤害 20 / 移速 2.6 / 攻击距离 1.5 / 冷却 1.0 / 击退 0（红线，不改）。
## 6) 击杀：强化怪掉强化核心（基础 300 按品质 450@care100）；普通怪掉基础核心（基础 100 → 136@care80）；地块清空。
## 7) 基础核心 / 强化核心库存分开（add/count/total/consume/recycle）；步枪只认基础核心；
##    仪式只消耗强化核心、基础核心不能顶替；获得/消耗核心不清解锁。
## 8) 混种体水/肥/虫/品质共享；套种不重置已有进度与照料；害虫只算一份。
## 9) 预警期不可采收只限混种体：普通胡萝卜预警期仍可按 E 早收 45。
## 10) 套种时机不影响总时长（立即套种 vs 8s 套种，均 20s 出强化怪）。
## 11) 关键提示/自动售货机/阿豆交付/HUD 文案含 套种/混种/强化萝卜怪/强化核心/基础核心/胡萝卜/南瓜；
##     D-024：HUD 操作行含「Tab 物品栏」、无旧 M1 占位文案与旧核心术语（旧种子信息文本已删除，工具栏/种子栏结构见 m5_hud_test）；
##     无旧术语“普通核心 / 商店”；F 是唯一交付入口（无 DialoguePanel）。
## 12) 自动售货机/经济（D-023）：胡萝卜种子 20、南瓜种子 30、肥料 10；南瓜种子←基础核心、霸主种子←强化核心解锁；
##     开局锁定；卖核心仍解锁；重置重锁并清空三类种子与两类核心。
## 随机性控制：涉及精确 care/价值的用例先清除虫害（或怪物出现时地块自动清虫）后再断言，避免 flaky。

const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")
const BOSS_PLOT_SCENE := preload("res://Scenes/Props/BossPlot.tscn")
const GUIDE_NPC_SCENE := preload("res://Scenes/Props/GuideNPC.tscn")
const INVENTORY_SCENE := preload("res://Scenes/UI/InventoryPanel.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
const CARROT: CropData = preload("res://Resources/Crops/carrot.tres")
const PUMPKIN: CropData = preload("res://Resources/Crops/pumpkin.tres")

var _failed: bool = false
var _hud: Node = null


func _ready() -> void:
	_hud = HUD_SCENE.instantiate()
	add_child(_hud)
	_test_carrot_timeline()
	_test_pumpkin_logic()
	_test_plant_rejections()
	await _test_co_plant_flow()
	_test_co_plant_timing()
	_test_shared_care()
	_test_harvest_rules()
	_test_core_inventory_and_usage()
	_test_shop_and_reset()
	await _test_prompt_keywords()
	print("[m3_coplant_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


# ================================================================ 1) 胡萝卜时间线

func _test_carrot_timeline() -> void:
	var g := CropGrowth.new()
	g.plant(CARROT)
	g.tick(5.1)
	_expect_state("carrot growing at 5.1s", g, CropGrowth.State.GROWING)
	g.water()
	g.tick(4.9)
	_expect_state("carrot growing at 10.0s", g, CropGrowth.State.GROWING)
	g.tick(0.2)
	_expect_state("carrot mature at 10.2s", g, CropGrowth.State.MATURE)
	g.tick(4.9)
	_expect_state("carrot mature window 14.9s", g, CropGrowth.State.MATURE)
	g.tick(0.2)
	_expect_state("carrot warning at 15.2s", g, CropGrowth.State.MUTATING)
	g.tick(4.9)
	_expect_state("carrot warning 19.1s", g, CropGrowth.State.MUTATING)
	g.tick(0.2)
	_expect_state("carrot monster at 20.2s", g, CropGrowth.State.MONSTER)
	_expect_str("carrot monster kind", g.get_monster_kind(), "carrot_monster")
	_expect_int("carrot monster hp", g.get_monster_hp(), 30)
	_expect_int("carrot base recycle", g.get_base_recycle_price(), 100)

	# 缺水：成长段 5s → 7.5s，约 12.5s 成熟
	var dry := CropGrowth.new()
	dry.plant(CARROT)
	dry.tick(5.1)
	dry.tick(5.0)
	_expect_state("dry carrot still growing 10.1s", dry, CropGrowth.State.GROWING)
	_expect("dry carrot growth_total x1.5", dry.growth_total, 7.5, 0.2)
	dry.tick(2.4)
	_expect_state("dry carrot still growing 12.5s", dry, CropGrowth.State.GROWING)
	dry.tick(0.2)
	_expect_state("dry carrot mature ~12.7s", dry, CropGrowth.State.MATURE)
	_expect_bool("dry carrot watered_ok false", dry.watered_ok, false)


# ================================================================ 2) 南瓜纯逻辑

func _test_pumpkin_logic() -> void:
	_expect_str("pumpkin id", PUMPKIN.id, "pumpkin")
	_expect_str("pumpkin display name", PUMPKIN.display_name, "南瓜")
	_expect_int("pumpkin price 30", PUMPKIN.price, 30)
	_expect_int("pumpkin grow 15", int(PUMPKIN.grow_time), 15)
	_expect_int("pumpkin early/harvest base 60", PUMPKIN.early_harvest_price, 60)
	_expect_bool("pumpkin never mutates", PUMPKIN.can_mutate, false)
	_expect_bool("pumpkin quality harvest", PUMPKIN.harvest_uses_quality, true)
	_expect_str("pumpkin co-plant partner", PUMPKIN.co_plant_partner_id, "carrot")
	_expect_str("pumpkin co-plant monster", PUMPKIN.co_plant_monster_kind, "carrot_monster_elite")
	_expect_int("pumpkin co-plant monster hp", PUMPKIN.co_plant_monster_hp, 200)
	_expect_int("pumpkin co-plant core base", PUMPKIN.co_plant_base_recycle_price, 300)

	# care 80（水 + 无虫）→ 60 × 1.36 = 81.6 → 82
	var g := CropGrowth.new()
	g.plant(PUMPKIN)
	g.tick(5.1)
	g.water()
	g.tick(9.9)
	_expect_state("pumpkin still growing 14.9s", g, CropGrowth.State.GROWING)
	g.tick(0.2)
	_expect_state("pumpkin mature 15.2s", g, CropGrowth.State.MATURE)
	g.tick(50.0)
	g.tick(500.0)
	_expect_state("pumpkin mature forever", g, CropGrowth.State.MATURE)
	_expect_int("pumpkin care 80", g.compute_care_score(), 80)
	_expect_int("pumpkin care80 price", g.get_harvest_price(), 82)
	_expect_int("pumpkin harvest care80", g.harvest_early(), 82)
	_expect_state("pumpkin empty after harvest", g, CropGrowth.State.EMPTY)

	# care 100（水 + 2 肥 + 无虫）→ 60 × 1.5 = 90
	var g2 := CropGrowth.new()
	g2.plant(PUMPKIN)
	g2.tick(5.1)
	g2.water()
	g2.fertilize()
	_expect_int("pumpkin care water+fert", g2.compute_care_score(), 95)
	g2.fertilize()
	_expect_int("pumpkin care water+2fert", g2.compute_care_score(), 100)
	g2.tick(9.9)
	g2.tick(0.2)
	_expect_state("pumpkin mature care100", g2, CropGrowth.State.MATURE)
	_expect_int("pumpkin care100 price", g2.get_harvest_price(), 90)
	_expect_int("pumpkin harvest care100", g2.harvest_early(), 90)
	_expect_state("pumpkin empty after care100 harvest", g2, CropGrowth.State.EMPTY)


# ================================================================ 3) 种植 / 套种拒绝

func _test_plant_rejections() -> void:
	_fresh_run(2, 2, 5)
	# 南瓜地：先种南瓜
	RunState.selected_seed_id = "pumpkin"
	var pumpkin_plot := _new_plot()
	pumpkin_plot.interact(null)
	_expect_int("pumpkin seed consumed", RunState.seed_count("pumpkin"), 1)
	_expect_contains("pumpkin prompt", pumpkin_plot.get_prompt(null), "南瓜")

	# 南瓜 + 选中南瓜 → 拒绝
	RunState.selected_seed_id = "pumpkin"
	pumpkin_plot.interact(null)
	_expect_contains("pumpkin on pumpkin rejected", _toast_text(), "南瓜不能叠种南瓜")
	_expect_int("pumpkin stock unchanged", RunState.seed_count("pumpkin"), 1)
	_expect_bool("pumpkin plot not mixed", bool(pumpkin_plot.get_visual_state()["mixed"]), false)

	# 南瓜 + 选中胡萝卜但无种子 → 提示买胡萝卜种子
	RunState.seed_stock["carrot"] = 0
	RunState.selected_seed_id = "carrot"
	pumpkin_plot.interact(null)
	_expect_contains("co-plant needs carrot seed", _toast_text(), "胡萝卜种子")
	_expect_bool("pumpkin plot still not mixed", bool(pumpkin_plot.get_visual_state()["mixed"]), false)

	# 胡萝卜地：先种胡萝卜
	RunState.seed_stock["carrot"] = 2
	RunState.selected_seed_id = "carrot"
	var carrot_plot := _new_plot()
	carrot_plot.interact(null)
	_expect_int("carrot seed consumed", RunState.seed_count("carrot"), 1)
	_expect_contains("carrot prompt", carrot_plot.get_prompt(null), "胡萝卜")

	# 胡萝卜地 + 选中南瓜 → 拒绝（不消耗种子）
	RunState.selected_seed_id = "pumpkin"
	carrot_plot.interact(null)
	_expect_contains("pumpkin on carrot rejected", _toast_text(), "只能先种南瓜，再在南瓜未成熟时套种胡萝卜")
	_expect_int("pumpkin stock unchanged", RunState.seed_count("pumpkin"), 1)
	_expect_int("carrot stock unchanged after reject", RunState.seed_count("carrot"), 1)

	# 胡萝卜地 + 选中胡萝卜 → 拒绝（不消耗种子）
	RunState.selected_seed_id = "carrot"
	carrot_plot.interact(null)
	_expect_contains("carrot on carrot rejected", _toast_text(), "胡萝卜不能叠种胡萝卜")
	_expect_int("carrot stock unchanged after double reject", RunState.seed_count("carrot"), 1)
	_expect_bool("carrot plot not mixed", bool(carrot_plot.get_visual_state()["mixed"]), false)


# ================================================================ 4) 套种全流程

func _test_co_plant_flow() -> void:
	_fresh_run(2, 2, 5)
	RunState.selected_seed_id = "pumpkin"
	var plot := _new_plot()
	plot.interact(null)  # 0s 种南瓜
	_expect_bool("water pumpkin", plot.water_crop().contains("1/1"), true)
	_expect_bool("fert pumpkin 1", plot.fertilize_crop().begins_with("施肥 +15"), true)
	_expect_bool("fert pumpkin 2", plot.fertilize_crop().begins_with("施肥 +15"), true)
	var visual := plot.get_node("Visual")
	var carrot_root := visual.get_node("CarrotRoot") as Node3D
	var pumpkin_root := visual.get_node("PumpkinRoot") as Node3D

	# 到 8s（发芽 5s + 成长 3s）；清掉随机虫害，保证 care 确定
	plot.debug_advance(8.0)
	plot.call("_clear_pests")
	var crop := plot.get("_crop") as CropGrowth
	_expect_int("pests cleared before co-plant", crop.pest_count, 0)
	_expect_bool("single pumpkin shows only pumpkin root", pumpkin_root.visible and not carrot_root.visible, true)
	var before: Dictionary = plot.get_visual_state()
	_expect_str("before co-plant crop id", str(before["crop_id"]), "pumpkin")
	_expect_bool("before co-plant not mixed", bool(before["mixed"]), false)
	var progress_before := float(before["progress"])
	_expect_bool("progress advanced before co-plant", progress_before > 0.3, true)

	# 套种（选中胡萝卜，消耗 1 个）
	var carrot_before := RunState.seed_count("carrot")
	var pumpkin_before := RunState.seed_count("pumpkin")
	RunState.selected_seed_id = "carrot"
	plot.interact(null)
	_expect_int("co-plant consumes 1 carrot seed", RunState.seed_count("carrot"), carrot_before - 1)
	_expect_int("co-plant keeps pumpkin stock", RunState.seed_count("pumpkin"), pumpkin_before)
	var after: Dictionary = plot.get_visual_state()
	_expect_bool("after co-plant mixed", bool(after["mixed"]), true)
	_expect_str("crop id stays pumpkin", str(after["crop_id"]), "pumpkin")
	_expect_bool("co-plant keeps progress", is_equal_approx(float(after["progress"]), progress_before), true)
	_expect_contains("co-plant toast", _toast_text(), "混种")
	_expect_contains("co-plant toast not harvestable", _toast_text(), "不可收获")
	_expect_contains("co-plant toast elite", _toast_text(), "强化萝卜怪")
	# 混种后两株都显示（等两帧让视觉层 _process 读到 mixed 状态）
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("mixed shows both roots", carrot_root.visible and pumpkin_root.visible, true)

	# 共享照料：水 1/1、肥 2/2（只一份），care = 40+20+30+20 = 100
	var status: String = str(plot.get_crop_status_text())
	_expect_contains("mixed status", status, "混种")
	_expect_contains("mixed status carrot", status, "胡萝卜")
	_expect_contains("mixed status pumpkin", status, "南瓜")
	_expect_contains("mixed status water", status, "水 1/1")
	_expect_contains("mixed status fert", status, "肥 2/2")
	_expect_bool("mixed second water rejected", plot.water_crop().contains("水量已够"), true)
	_expect_bool("mixed third fert rejected", plot.fertilize_crop().begins_with("施肥已达上限"), true)
	var mixed_prompt: String = str(plot.get_prompt(null))
	_expect_contains("mixed prompt", mixed_prompt, "混种")
	_expect_contains("mixed prompt elite", mixed_prompt, "强化萝卜怪")
	_expect_contains("mixed prompt no harvest", mixed_prompt, "不可采收")

	# 成长中混种体 E 无效
	var gold_before := RunState.gold
	plot.interact(null)
	_expect_contains("mixed E during growing rejected", _toast_text(), "混种中")
	_expect_int("mixed E growing no gold", RunState.gold, gold_before)
	_expect_state("mixed still growing", crop, CropGrowth.State.GROWING)

	# 到 15.2s：跳过成熟直接进入 5s 异变预警
	plot.debug_advance(7.2)
	_expect_state("mixed skips mature to warning", crop, CropGrowth.State.MUTATING)
	_expect_bool("warning shows both roots", carrot_root.visible and pumpkin_root.visible, true)
	var warning_prompt: String = str(plot.get_prompt(null))
	_expect_contains("mixed warning prompt", warning_prompt, "异变预警")
	_expect_contains("mixed warning prompt elite", warning_prompt, "强化萝卜怪")
	_expect_contains("mixed warning prompt no harvest", warning_prompt, "不可采收")
	var warning_status: String = str(plot.get_crop_status_text())
	_expect_contains("mixed warning status no harvest", warning_status, "不可采收")

	# 预警期 E / 收获都不可用
	gold_before = RunState.gold
	plot.interact(null)
	_expect_contains("mixed E during warning rejected", _toast_text(), "无法采收")
	_expect_int("mixed E warning no gold", RunState.gold, gold_before)
	_expect_state("mixed still warning after E", crop, CropGrowth.State.MUTATING)
	_expect_int("mixed harvest_early during warning = 0", crop.harvest_early(), 0)
	_expect_state("mixed still warning after harvest_early", crop, CropGrowth.State.MUTATING)

	# 到 20.2s：强化萝卜怪出现；两株一起消失
	plot.debug_advance(5.0)
	_expect_state("mixed monster state", crop, CropGrowth.State.MONSTER)
	_expect_bool("mixed roots hidden on monster", (not carrot_root.visible) and (not pumpkin_root.visible), true)
	var elite: Node = _find_monster(plot)
	_expect_bool("elite monster spawned for plot", elite != null, true)
	if elite != null:
		_expect_str("elite monster kind", str(elite.get("kind")), "carrot_monster_elite")
		_expect_int("elite monster hp", int(elite.call("get_hp")), 200)
		_expect_int("elite monster max hp", int(elite.call("get_max_hp")), 200)
		_expect_contains("elite spawn toast", _toast_text(), "强化萝卜怪")
		_expect_contains("elite spawn toast core", _toast_text(), "强化核心")
		# 强化怪数值表（只读脚本常量）
		var stats := _monster_stats()
		var elite_stats: Dictionary = stats.get("carrot_monster_elite", {})
		_expect_int("elite stats damage 20", int(elite_stats.get("damage", -1)), 20)
		_expect("elite stats speed 2.6", float(elite_stats.get("speed", -1.0)), 2.6, 0.001)
		_expect("elite stats attack range 1.5", float(elite_stats.get("attack_range", -1.0)), 1.5, 0.001)
		_expect("elite stats cooldown 1.0", float(elite_stats.get("attack_cooldown", -1.0)), 1.0, 0.001)
		_expect("elite stats knockback 0", float(elite_stats.get("knockback", -1.0)), 0.0, 0.001)

		# 击杀：掉强化核心（基础 300，care 100 → 450），地块清空并清除混种标记
		var cores_before := get_tree().get_nodes_in_group("cores").size()
		gold_before = RunState.gold
		elite.call("take_damage", 9999)
		_expect_contains("mixed plot cleared after kill", plot.get_prompt(null), "按 E 种下")
		var dead_state: Dictionary = plot.get_visual_state()
		_expect_str("crop id cleared after kill", str(dead_state["crop_id"]), "")
		_expect_bool("mixed cleared after kill", bool(dead_state["mixed"]), false)
		var cores := get_tree().get_nodes_in_group("cores")
		_expect_int("elite core dropped", cores.size(), cores_before + 1)
		if cores.size() > cores_before:
			var core: Node = cores[cores.size() - 1]
			_expect_str("dropped core kind elite", str(core.get("kind")), "elite")
			_expect_int("elite core value care100 = 450", int(core.get("value")), 450)
			_expect_contains("elite kill toast core", _toast_text(), "强化核心")
		_expect_int("kill adds no gold directly", RunState.gold, gold_before)

	# 普通胡萝卜 → 基础核心（基础 100；水达标 + 无虫 care 80 → 136）
	_fresh_run(2, 1, 5)
	RunState.selected_seed_id = "carrot"
	var normal_plot := _new_plot()
	normal_plot.interact(null)
	normal_plot.water_crop()
	normal_plot.debug_advance(20.5)
	var normal: Node = _find_monster(normal_plot)
	_expect_bool("normal monster spawned", normal != null, true)
	if normal != null:
		_expect_str("normal monster kind", str(normal.get("kind")), "carrot_monster")
		_expect_int("normal monster hp", int(normal.call("get_hp")), 30)
		var cores_before2 := get_tree().get_nodes_in_group("cores").size()
		normal.call("take_damage", 9999)
		var cores2 := get_tree().get_nodes_in_group("cores")
		_expect_int("normal core dropped", cores2.size(), cores_before2 + 1)
		if cores2.size() > cores_before2:
			var core2: Node = cores2[cores2.size() - 1]
			_expect_str("dropped core kind normal", str(core2.get("kind")), "normal")
			_expect_int("normal core value care80 = 136", int(core2.get("value")), 136)


# ================================================================ 5) 套种时机不影响总时长

func _test_co_plant_timing() -> void:
	# 立即套种（发芽期）
	var immediate := CropGrowth.new()
	immediate.plant(PUMPKIN)
	immediate.water()
	_expect_bool("co-plant in germination", immediate.co_plant(CARROT), true)
	immediate.tick(5.1)
	immediate.tick(9.9)
	_expect_state("immediate mixed growing at 15.0s", immediate, CropGrowth.State.GROWING)
	immediate.tick(0.2)
	_expect_state("immediate mixed warning at 15.2s", immediate, CropGrowth.State.MUTATING)
	immediate.tick(4.9)
	_expect_state("immediate mixed warning 19.1s", immediate, CropGrowth.State.MUTATING)
	immediate.tick(0.2)
	_expect_state("immediate mixed monster at 20.2s", immediate, CropGrowth.State.MONSTER)

	# 8s 套种（成长中）
	var delayed := CropGrowth.new()
	delayed.plant(PUMPKIN)
	delayed.water()
	delayed.tick(5.1)
	delayed.tick(3.0)
	_expect_bool("co-plant in growing at 8s", delayed.co_plant(CARROT), true)
	delayed.tick(6.9)
	delayed.tick(0.2)
	_expect_state("delayed mixed warning at 15.2s", delayed, CropGrowth.State.MUTATING)
	delayed.tick(4.9)
	_expect_state("delayed mixed warning 19.1s", delayed, CropGrowth.State.MUTATING)
	delayed.tick(0.2)
	_expect_state("delayed mixed monster at 20.2s", delayed, CropGrowth.State.MONSTER)
	_expect_str("delayed mixed monster kind", delayed.get_monster_kind(), "carrot_monster_elite")


# ================================================================ 6) 共享照料（纯逻辑）

func _test_shared_care() -> void:
	var g := CropGrowth.new()
	g.plant(PUMPKIN)
	g.tick(5.1)
	g.water()
	g.fertilize()
	g.tick(1.0)
	_expect_int("care before co-plant", g.compute_care_score(), 95)
	var progress_before := g.get_progress()
	_expect_bool("co-plant ok", g.co_plant(CARROT), true)
	_expect_int("mixed care preserved", g.compute_care_score(), 95)
	_expect_bool("mixed progress preserved", is_equal_approx(g.get_progress(), progress_before), true)
	# 肥 +15 且两株等效（同一 care）；上限 2 次
	g.fertilize()
	_expect_int("mixed care +15", g.compute_care_score(), 100)
	_expect_bool("mixed third fertilize rejected", g.fertilize(), false)
	# 虫害共享一份：-20（40+20+30+0 = 90）
	g.add_pests(1)
	_expect_int("mixed pest -20 once", g.compute_care_score(), 90)
	g.remove_pest()
	_expect_int("mixed pest cleared", g.compute_care_score(), 100)
	# 水只加一份（第二份被拒）
	_expect_bool("mixed second water rejected", g.water(), false)
	_expect_int("mixed water units single", g.water_units, 1)


# ================================================================ 7) 收获规则

func _test_harvest_rules() -> void:
	# 普通胡萝卜单作：MUTATING 预警期仍可按 E 早收 45
	_fresh_run(2, 2, 5)
	RunState.selected_seed_id = "carrot"
	var carrot_plot := _new_plot()
	carrot_plot.interact(null)
	carrot_plot.water_crop()
	carrot_plot.debug_advance(16.0)
	var carrot_crop := carrot_plot.get("_crop") as CropGrowth
	_expect_state("carrot in warning at 16s", carrot_crop, CropGrowth.State.MUTATING)
	_expect_contains("carrot warning prompt has early harvest", carrot_plot.get_prompt(null), "提前收割")
	var gold_before := RunState.gold
	carrot_plot.interact(null)
	_expect_int("carrot warning early harvest +45", RunState.gold - gold_before, 45)
	_expect_contains("carrot plot cleared after warning harvest", carrot_plot.get_prompt(null), "按 E 种下")

	# 南瓜单作 care 80：水达标 + 无虫（清虫）→ 82 金
	_fresh_run(2, 2, 5)
	RunState.selected_seed_id = "pumpkin"
	var p80 := _new_plot()
	p80.interact(null)
	p80.water_crop()
	p80.debug_advance(15.2)
	p80.call("_clear_pests")
	var p80_crop := p80.get("_crop") as CropGrowth
	_expect_state("pumpkin mature at 15.2s", p80_crop, CropGrowth.State.MATURE)
	_expect_int("pumpkin care 80 on plot", p80_crop.compute_care_score(), 80)
	var mature_prompt: String = str(p80.get_prompt(null))
	_expect_contains("mature pumpkin prompt harvest", mature_prompt, "按 E 收获")
	_expect_contains("mature pumpkin prompt quality", mature_prompt, "品质 80")
	_expect_bool("mature pumpkin prompt no co-plant", not mature_prompt.contains("套种"), true)
	_expect_contains("mature pumpkin status", p80.get_crop_status_text(), "可收获")
	gold_before = RunState.gold
	p80.interact(null)
	_expect_int("pumpkin E harvest care80 = 82", RunState.gold - gold_before, 82)
	_expect_contains("pumpkin plot cleared after harvest", p80.get_prompt(null), "按 E 种下")
	_expect_bool("pumpkin status cleared", p80.get_crop_status_text().is_empty(), true)

	# 南瓜单作 care 100：水 + 2 肥 + 无虫 → 90 金
	_fresh_run(2, 2, 5)
	RunState.selected_seed_id = "pumpkin"
	var p100 := _new_plot()
	p100.interact(null)
	p100.water_crop()
	_expect_bool("fert pumpkin 1", p100.fertilize_crop().begins_with("施肥 +15"), true)
	_expect_bool("fert pumpkin 2", p100.fertilize_crop().begins_with("施肥 +15"), true)
	p100.debug_advance(15.2)
	p100.call("_clear_pests")
	var p100_crop := p100.get("_crop") as CropGrowth
	_expect_int("pumpkin care 100 on plot", p100_crop.compute_care_score(), 100)
	gold_before = RunState.gold
	p100.interact(null)
	_expect_int("pumpkin E harvest care100 = 90", RunState.gold - gold_before, 90)


# ================================================================ 8) 核心库存与用途

func _test_core_inventory_and_usage() -> void:
	RunState.reset_run()
	# D-023：开局两种种子锁定；获得基础核心→南瓜种子，获得强化核心→霸主种子
	_expect_bool("pumpkin seed locked before base core", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("boss seed locked before elite core", RunState.is_shop_item_unlocked("boss_seed"), false)
	RunState.add_core(108)
	_expect_bool("pumpkin seed unlocked by base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss seed still locked with base core only", RunState.is_shop_item_unlocked("boss_seed"), false)
	RunState.add_elite_core(450)
	RunState.add_elite_core(324)
	_expect_bool("boss seed unlocked by elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("guide group 3 after base+elite cores", RunState.get_guide_group(), 3)
	_expect_int("base core count", RunState.core_count(), 1)
	_expect_int("elite core count", RunState.elite_core_count(), 2)
	_expect_int("base core total", RunState.core_total_gold(), 108)
	_expect_int("elite core total", RunState.elite_core_total_gold(), 774)
	_expect_bool("consume base core", RunState.consume_core(), true)
	_expect_int("base core count after consume", RunState.core_count(), 0)
	_expect_int("elite cores unaffected by consume_core", RunState.elite_core_count(), 2)
	_expect_bool("consume base core again false", RunState.consume_core(), false)
	_expect_bool("consume elite core", RunState.consume_elite_core(), true)
	_expect_int("elite core count after consume", RunState.elite_core_count(), 1)
	_expect_bool("consume base core still false", RunState.consume_core(), false)
	# 消耗基础核心不清解锁/阶段
	_expect_bool("pumpkin seed stays unlocked after consuming base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("base core flag kept after consume", RunState.guide_base_core_obtained, true)
	_expect_int("guide group stays 3 after consume", RunState.get_guide_group(), 3)
	var recycled := RunState.recycle_elite_cores()
	_expect_int("recycle remaining elite count", int(recycled["count"]), 1)
	_expect_int("recycle remaining elite gold", int(recycled["gold"]), 450)
	_expect_int("gold after elite recycle", RunState.gold, 450)
	_expect_int("elite cleared after recycle", RunState.elite_core_count(), 0)
	# 卖掉强化核心：解锁不撤销、阶段不倒退
	_expect_bool("boss seed stays unlocked after selling elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("guide group stays 3 after selling elite core", RunState.get_guide_group(), 3)

	# 步枪只认基础核心：只有强化核心时被拒
	RunState.reset_run()
	RunState.add_gold(1000)
	RunState.add_elite_core(450)
	_expect_contains("rifle rejects elite-only", RunState.buy_item("rifle"), "基础核心")
	_expect_bool("rifle rejection drops old term", not RunState.buy_item("rifle").contains("普通核心"), true)
	_expect_bool("rifle not owned with elite-only", RunState.owned_tools.has("rifle"), false)
	_expect_int("gold unchanged with elite-only", RunState.gold, 1000)
	_expect_int("elite core untouched", RunState.elite_core_count(), 1)
	RunState.add_core(108)
	_expect_bool("rifle buys with base core", RunState.buy_item("rifle").is_empty(), true)
	_expect_int("gold after rifle", RunState.gold, 700)
	_expect_int("base core consumed by rifle", RunState.core_count(), 0)
	_expect_int("elite core kept after rifle", RunState.elite_core_count(), 1)
	# 步枪消耗基础核心后：南瓜种子仍解锁（曾获得过即可）
	_expect_bool("pumpkin seed stays unlocked after rifle consumes base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)

	# 仪式只认强化核心：基础核心不能顶替
	RunState.reset_run()
	RunState.seed_stock["boss"] = 1
	RunState.add_core(150)
	RunState.add_gold(150)
	var boss_plot := BOSS_PLOT_SCENE.instantiate()
	add_child(boss_plot)
	boss_plot.interact(null)  # 种霸主种子
	boss_plot.water_crop()
	boss_plot.fertilize_crop()
	boss_plot.interact(null)  # 无强化核心 → 拒绝
	_expect_contains("ritual rejects without elite core", _toast_text(), "强化核心")
	_expect_int("normal core not consumed by ritual", RunState.core_count(), 1)
	_expect_contains("ritual prompt still feed", boss_plot.get_prompt(null), "投喂")
	RunState.add_elite_core(450)
	boss_plot.interact(null)  # 投喂强化核心
	_expect_int("ritual consumed elite core", RunState.elite_core_count(), 0)
	_expect_int("normal core kept after ritual", RunState.core_count(), 1)
	_expect_contains("ritual waiting prompt", boss_plot.get_prompt(null), "破土")
	boss_plot.debug_advance_ritual(5.1)
	_expect_int("boss spawned after elite ritual", get_tree().get_nodes_in_group("boss").size(), 1)
	boss_plot.queue_free()
	for boss in get_tree().get_nodes_in_group("boss"):
		boss.queue_free()


# ================================================================ 9) 自动售货机 / 重置

func _test_shop_and_reset() -> void:
	RunState.reset_run()
	_expect_int("carrot seed price 20", int(RunState.SHOP_ITEMS["carrot_seed"]["price"]), 20)
	_expect_int("pumpkin seed price 30", int(RunState.SHOP_ITEMS["pumpkin_seed"]["price"]), 30)
	_expect_int("fertilizer price 10", int(RunState.SHOP_ITEMS["fertilizer"]["price"]), 10)
	_expect_bool("no bean_seed in shop", not RunState.SHOP_ITEMS.has("bean_seed"), true)
	_expect_bool("no melon_seed in shop", not RunState.SHOP_ITEMS.has("melon_seed"), true)

	# D-023：开局两种种子锁定（提示原文）；其它商品始终可买；锁定购买不扣钱
	_expect_bool("pumpkin seed locked after reset", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("boss seed locked after reset", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_bool("carrot/fertilizer/rifle always unlocked", RunState.is_shop_item_unlocked("carrot_seed") and RunState.is_shop_item_unlocked("fertilizer") and RunState.is_shop_item_unlocked("rifle"), true)
	_expect_str("pumpkin lock hint base core", RunState.get_shop_item_lock_hint("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("boss lock hint elite core", RunState.get_shop_item_lock_hint("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_str("locked pumpkin buy rejected after reset", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("locked boss buy rejected after reset", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_int("locked buys keep gold 0", RunState.gold, 0)
	_expect_int("locked buys keep pumpkin stock 0", RunState.seed_count("pumpkin"), 0)
	_expect_int("locked buys keep boss stock 0", RunState.seed_count("boss"), 0)

	# 获得基础核心 → 南瓜种子解锁；获得强化核心 → 霸主种子解锁
	RunState.add_core(108)
	_expect_bool("pumpkin seed unlocked by base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss seed still locked with base core only", RunState.is_shop_item_unlocked("boss_seed"), false)
	RunState.add_elite_core(450)
	_expect_bool("boss seed unlocked by elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("guide group 3 with both cores", RunState.get_guide_group(), 3)
	# 卖掉两类核心：解锁不撤销、阶段不倒退
	RunState.recycle_cores()
	RunState.recycle_elite_cores()
	_expect_bool("pumpkin seed stays unlocked after selling base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss seed stays unlocked after selling elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("guide group stays 3 after selling cores", RunState.get_guide_group(), 3)

	RunState.seed_stock = {"carrot": 1, "pumpkin": 2, "boss": 1}
	RunState.selected_seed_id = "pumpkin"
	RunState.reset_run()
	_expect_int("reset clears base cores", RunState.core_count(), 0)
	_expect_int("reset clears elite cores", RunState.elite_core_count(), 0)
	_expect_int("reset carrot stock", RunState.seed_count("carrot"), 0)
	_expect_int("reset pumpkin stock", RunState.seed_count("pumpkin"), 0)
	_expect_int("reset boss stock", RunState.seed_count("boss"), 0)
	_expect_str("reset selected seed carrot", RunState.selected_seed_id, "carrot")
	# D-023：reset 重锁解锁、清阶段标记（重开新一局需重新获得核心解锁）
	_expect_bool("reset relocks pumpkin seed", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("reset relocks boss seed", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_bool("reset clears base core flag", RunState.guide_base_core_obtained, false)
	_expect_bool("reset clears elite core flag", RunState.guide_elite_core_obtained, false)
	_expect_int("reset guide group 0", RunState.get_guide_group(), 0)


# ================================================================ 10) 提示 / 文案关键词

func _test_prompt_keywords() -> void:
	# 自动售货机 / HUD / 阿豆交付文案（D-023：术语“基础核心 / 自动售货机”；F 是唯一交付入口）
	_expect_contains("boss seed desc elite core", str(RunState.SHOP_ITEMS["boss_seed"]["desc"]), "强化核心")
	_expect_contains("rifle desc base core", str(RunState.SHOP_ITEMS["rifle"]["desc"]), "基础核心")
	_expect_bool("rifle desc drops old term", not str(RunState.SHOP_ITEMS["rifle"]["desc"]).contains("普通核心"), true)
	_expect_str("pumpkin seed lock hint base core", RunState.get_shop_item_lock_hint("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("boss seed lock hint elite core", RunState.get_shop_item_lock_hint("boss_seed"), "未解锁：获得强化核心后解锁")
	# D-024：旧 RunState 种子信息文本与 HUD 种子信息标签已删除；HUD 操作行含「Tab 物品栏」，
	# 不再出现旧 M1 占位文案 / 旧核心术语；工具栏与种子栏结构由 m5_hud_test 专项覆盖
	var controls_text := str(_hud.get_node("Root/Controls").text)
	_expect_contains("HUD controls keep Tab inventory hint", controls_text, "Tab 物品栏")
	_expect_bool("HUD controls drop old M1 placeholder text", not controls_text.contains("M1 " + "灰盒"), true)
	_expect_bool("HUD controls drop old core term", not controls_text.contains("普通核心"), true)

	_fresh_run(2, 2, 5)
	# D-023：开局两种种子锁定；获得基础/强化核心后解锁
	_expect_bool("pumpkin locked before F delivery setup", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("boss locked before F delivery setup", RunState.is_shop_item_unlocked("boss_seed"), false)
	RunState.add_core(108)
	RunState.add_elite_core(324)
	RunState.add_mushroom(2)
	_expect_bool("pumpkin unlocked before F delivery", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss unlocked before F delivery", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("guide group 3 before F delivery", RunState.get_guide_group(), 3)
	_expect_bool("mushroom flag false before F delivery", RunState.guide_mushroom_delivered, false)

	# D-023：DialoguePanel 已删除、dialogue_panel 组不再存在；阿豆 F（secondary_interact）打开交付面板（F 是唯一交付入口）；
	# 全选 → 确认后三类一次结算（D-022 逻辑不变）
	_expect_bool("DialoguePanel scene removed", ResourceLoader.exists("res://Scenes/UI/DialoguePanel.tscn"), false)
	_expect_bool("DialoguePanel script removed", ResourceLoader.exists("res://Scripts/ui/DialoguePanel.gd"), false)
	_expect_bool("no dialogue_panel group node", get_tree().get_first_node_in_group("dialogue_panel") == null, true)
	var guide := GUIDE_NPC_SCENE.instantiate()
	add_child(guide)
	var inventory := INVENTORY_SCENE.instantiate()
	add_child(inventory)
	_expect_bool("guide secondary_interact handled", bool(guide.call("secondary_interact", null)), true)
	_expect_bool("guide F opens delivery panel", bool(inventory.get("visible")), true)
	_expect_str("guide F opens delivery mode", str(inventory.call("get_mode")), "deliver")
	_expect_int("guide F does not sell before confirm", RunState.gold, 0)
	inventory.call("select_all")
	_expect_bool("guide F confirm", bool(inventory.call("confirm")), true)
	var deliver_toast := _toast_text()
	_expect_contains("guide deliver toast base core", deliver_toast, "基础核心")
	_expect_contains("guide deliver toast elite core", deliver_toast, "强化核心")
	_expect_contains("guide deliver toast mushroom", deliver_toast, "蘑菇")
	_expect_bool("guide deliver toast drops old term", not deliver_toast.contains("普通核心"), true)
	_expect_int("guide deliver combined gold", RunState.gold, 108 + 324 + 40)
	_expect_bool("guide deliver panel closed", bool(inventory.get("visible")), false)
	# 交付确认：卖出蘑菇 → 蘑菇标记；已获得基础/强化核心 → 组保持 3（不倒退）；解锁保持
	_expect_bool("guide deliver marks mushroom delivered", RunState.guide_mushroom_delivered, true)
	_expect_int("guide deliver group stays 3", RunState.get_guide_group(), 3)
	_expect_bool("guide deliver keeps pumpkin unlocked", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("guide deliver keeps boss unlocked", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_bool("guide deliver clears cores and mushrooms", RunState.core_count() + RunState.elite_core_count() + RunState.mushroom_count == 0, true)
	await get_tree().process_frame
	inventory.queue_free()
	guide.queue_free()
	await get_tree().process_frame

	# 术语“自动售货机”：缺种时地块提示 / toast 不再出现“商店”
	_fresh_run(0, 0, 5)
	var empty_plot := _new_plot()
	var no_seed_prompt := str(empty_plot.get_prompt(null))
	_expect_contains("empty plot prompt vending machine", no_seed_prompt, "自动售货机")
	_expect_bool("empty plot prompt drops old shop term", not no_seed_prompt.contains("商店"), true)
	empty_plot.interact(null)
	_expect_contains("empty plot toast vending machine", _toast_text(), "自动售货机")
	_expect_bool("empty plot toast drops old shop term", not _toast_text().contains("商店"), true)
	empty_plot.queue_free()

	# 南瓜生长提示（选中胡萝卜且有余种）与混种提示关键词
	_fresh_run(2, 2, 5)
	RunState.selected_seed_id = "pumpkin"
	var plot := _new_plot()
	plot.interact(null)
	RunState.selected_seed_id = "carrot"
	var grow_prompt: String = str(plot.get_prompt(null))
	_expect_contains("growing pumpkin prompt pumpkin", grow_prompt, "南瓜")
	_expect_contains("growing pumpkin prompt carrot", grow_prompt, "胡萝卜")
	_expect_contains("growing pumpkin prompt co-plant", grow_prompt, "套种")
	_expect_contains("growing pumpkin prompt mixed", grow_prompt, "混种")
	_expect_contains("growing pumpkin prompt elite", grow_prompt, "强化萝卜怪")
	plot.interact(null)  # 套种
	var mixed_prompt: String = str(plot.get_prompt(null))
	_expect_contains("mixed prompt mixed", mixed_prompt, "混种")
	_expect_contains("mixed prompt carrot", mixed_prompt, "胡萝卜")
	_expect_contains("mixed prompt pumpkin", mixed_prompt, "南瓜")
	_expect_contains("mixed prompt elite", mixed_prompt, "强化萝卜怪")

	# 仪式第 3 步提示含“强化核心”
	RunState.reset_run()
	RunState.seed_stock["boss"] = 1
	var boss_plot := BOSS_PLOT_SCENE.instantiate()
	add_child(boss_plot)
	boss_plot.interact(null)
	boss_plot.water_crop()
	boss_plot.fertilize_crop()
	_expect_contains("ritual step3 prompt elite core", boss_plot.get_prompt(null), "强化核心")
	_expect_contains("ritual step3 status elite core", boss_plot.get_crop_status_text(), "强化核心")
	boss_plot.queue_free()


# ================================================================ 工具

func _fresh_run(carrot_seeds: int = 3, pumpkin_seeds: int = 3, fertilizer: int = 5) -> void:
	RunState.reset_run()
	RunState.seed_stock["carrot"] = carrot_seeds
	RunState.seed_stock["pumpkin"] = pumpkin_seeds
	RunState.fertilizer_count = fertilizer
	RunState.selected_seed_id = "carrot"


func _new_plot() -> Node:
	var plot := PLOT_SCENE.instantiate()
	add_child(plot)
	return plot


func _find_monster(plot: Node) -> Node:
	for node in get_tree().get_nodes_in_group("monsters"):
		if node.get("plot") == plot:
			return node
	return null


func _toast_text() -> String:
	return str(_hud.get_node("Root/Toast").text)


func _monster_stats() -> Dictionary:
	var script := load("res://Scripts/world/Monster.gd") as GDScript
	if script == null:
		return {}
	var constants: Dictionary = script.get_script_constant_map()
	return constants.get("STATS", {})


func _expect_state(label: String, growth: CropGrowth, expected: int) -> void:
	var ok := growth.state == expected
	if not ok:
		_failed = true
	print("[m3_coplant_test] %s %s: state=%s expected=%s" % [
		"OK  " if ok else "FAIL",
		label,
		growth.get_state_label(),
		CropGrowth.State.keys()[expected],
	])


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_coplant_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_coplant_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_coplant_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m3_coplant_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])


func _expect(label: String, actual: float, expected: float, tolerance: float) -> void:
	var ok := absf(actual - expected) <= tolerance
	if not ok:
		_failed = true
	print("[m3_coplant_test] %s %s: %.3f (expected %.3f +- %.3f)" % ["OK  " if ok else "FAIL", label, actual, expected, tolerance])
