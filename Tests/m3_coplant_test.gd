extends Node
## D-025 南瓜 / 套种 / 强化萝卜怪 / 强化核心 专项回归测试（M3）
##
## 运行（唯一日志）：
##   cmd /c "set APPDATA=%CD%\.engine_data&& tools\engine\godot.exe --headless --path . --quit-after 1200 --scene res://Tests/m3_coplant_test.tscn --log-file logs\owner_m3_coplant_test.log"
##
## D-025 新口径（对照 Tests/_tmp/D025_TEST_PLAN.md §4）：
## - 种植/套种 = 先选中种子再按左键（PlayerTool 左键入口或直接 Plot.use_seed）；E 只收获（成熟/预警胡萝卜、成熟南瓜），
##   其余状态只提示；失败/拒绝不消耗种子。
## - 作物收获变物品（胡萝卜 45 / 施肥 75；南瓜 care80→82 / 施肥 112）入 5 格物品栏；金币经 F 交付（PlayerTool.debug_deliver，
##   阿豆在 2.8m 内；或直接 deliver_selected_item）才增加；只卖作物不置蘑菇标记、不触组 1。
## - 套种全流程数值断言全部保留：混种不可收获；15s 预警；20s 强化萝卜怪（HP 200 / 伤 20 / 速 2.6 / 距 1.5 / 冷却 1.0 /
##   击退 0）；掉强化核心（D-033：300 基价、care 80→408，+施肥 30→438）；普通怪掉基础核心（100 基价，care 80→136，+施肥 30→166）；
##   核心改为 E 拾取。
## - 核心用途：步枪购买消耗物品栏内最低价值基础核心（不消耗强化核心）；霸主仪式只认强化核心（选中后左键投喂），
##   基础核心不能顶替、E 绝不推进；阶段顺序错误/未选中对应物时不消耗。
## - 提示/商店/阿豆/HUD 关键词适配 D-025；删除旧 Tab / 旧种子库存 / 旧核心库存 / 旧面板相关断言。
## 随机性控制：涉及精确 care/价值的用例先清除虫害（或怪物出现时地块自动清虫）后再断言，避免 flaky。

const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")
const BOSS_PLOT_SCENE := preload("res://Scenes/Props/BossPlot.tscn")
const GUIDE_NPC_SCENE := preload("res://Scenes/Props/GuideNPC.tscn")
const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
const CARROT: CropData = preload("res://Resources/Crops/carrot.tres")
const PUMPKIN: CropData = preload("res://Resources/Crops/pumpkin.tres")

## 玩家站在地面高度（胶囊中心 y≈0.9，与 Level01 一致）；左键近场地块 1.2m、远场 4.0m
const PLAYER_HOME := Vector3(0.0, 0.9, 0.0)
const GUIDE_POS := Vector3(0.0, 0.0, 0.6)
const NEAR_POS := Vector3(0.0, 0.0, 1.2)
const FAR_POS := Vector3(0.0, 0.0, 4.0)
const EMPTY_PROMPT := "空地：选中种子后按左键种植"
const CARROT_PLANT_TOAST := "种下 胡萝卜（10 秒成熟；5 秒窗口内可早收 45 金，否则变异）"
const PUMPKIN_PLANT_TOAST := "种下 南瓜（15 秒成熟；未成熟时选中胡萝卜种子按左键可套种）"
const CO_PLANT_TOAST := "套种胡萝卜成功：混种后不可收获，成熟将直接异变为强化萝卜怪"
const CARROT_HARVEST_TOAST := "提前收割 胡萝卜：价值 45 金（已放入物品栏）"
const PUMPKIN_HARVEST_TOAST_CARE80 := "收获 南瓜：价值 82 金 · 品质 80（已放入物品栏）"
const PUMPKIN_HARVEST_TOAST_FERTILIZED := "收获 南瓜：价值 112 金 · 品质 80（已放入物品栏）"
const CONTROLS_TEXT := "WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付"

var _failed: bool = false
var _hud: Node = null
var _player: Node3D = null
var _player_tool: Node = null
var _guide: Node3D = null
var _plots: Array[Node] = []
var _boss_plots: Array[Node] = []


func _ready() -> void:
	_hud = HUD_SCENE.instantiate()
	add_child(_hud)
	_player = PLAYER_SCENE.instantiate() as Node3D
	add_child(_player)
	_player.global_position = PLAYER_HOME
	_player.set_physics_process(false)
	_player_tool = _player.get_node("PlayerTool")
	_guide = GUIDE_NPC_SCENE.instantiate() as Node3D
	add_child(_guide)
	_guide.global_position = GUIDE_POS

	_test_carrot_timeline()
	_test_growth_pause_coplant_gates()
	_test_pumpkin_logic()
	_test_plant_rejections()
	await _test_co_plant_flow()
	_test_co_plant_timing()
	_test_shared_care()
	_test_harvest_rules()
	_test_core_inventory_and_usage()
	_test_shop_and_reset()
	await _test_prompt_keywords()

	_cleanup()
	print("[m3_coplant_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


# ================================================================ 1) 胡萝卜时间线（纯逻辑，不变）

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

	# D-032：缺水成长暂停；浇水后按剩余 5.0s 成熟（不再 ×1.5）
	var dry := CropGrowth.new()
	dry.plant(CARROT)
	dry.tick(5.1)
	_expect_state("dry carrot growing at 5.1s", dry, CropGrowth.State.GROWING)
	_expect_str("dry carrot label 缺水暂停", dry.get_state_label(), "缺水暂停")
	_expect_bool("dry carrot is_growth_paused", dry.is_growth_paused(), true)
	dry.tick(100.0)
	_expect_state("dry carrot still growing after 100s", dry, CropGrowth.State.GROWING)
	_expect("dry carrot growth_total unchanged", dry.growth_total, 5.0, 0.001)
	_expect("dry carrot growth_elapsed frozen", dry.growth_elapsed, 0.0, 0.001)
	_expect_bool("dry carrot not harvestable", dry.can_harvest(), false)
	_expect_bool("dry carrot water succeeds", dry.water(), true)
	_expect_str("dry carrot label after water", dry.get_state_label(), "成长中")
	_expect_bool("dry carrot not paused after water", dry.is_growth_paused(), false)
	dry.tick(4.9)
	_expect_state("dry carrot still growing 4.9s after water", dry, CropGrowth.State.GROWING)
	dry.tick(0.2)
	_expect_state("dry carrot mature after remaining 5.0s", dry, CropGrowth.State.MATURE)
	_expect_bool("dry carrot watered_ok true", dry.watered_ok, true)
	_expect_int("dry carrot care 80 after water/no pest", dry.compute_care_score(), 80)


# ================================================================ 1b) D-032 南瓜 / 混种成长门槛

func _test_growth_pause_coplant_gates() -> void:
	# 南瓜：缺水/有虫暂停，条件满足后 15s 成熟（5 + 10）且永不变异
	var pumpkin := CropGrowth.new()
	pumpkin.plant(PUMPKIN)
	pumpkin.tick(5.1)
	_expect_state("gate pumpkin growing", pumpkin, CropGrowth.State.GROWING)
	_expect_str("gate pumpkin 缺水暂停", pumpkin.get_state_label(), "缺水暂停")
	_expect("gate pumpkin growth_total 10.0", pumpkin.growth_total, 10.0, 0.001)
	pumpkin.tick(100.0)
	_expect_state("gate pumpkin still growing after 100s dry", pumpkin, CropGrowth.State.GROWING)
	_expect("gate pumpkin growth_elapsed frozen", pumpkin.growth_elapsed, 0.0, 0.001)
	_expect_bool("gate pumpkin water succeeds", pumpkin.water(), true)
	pumpkin.add_pests(1)
	_expect_str("gate pumpkin 虫害暂停", pumpkin.get_state_label(), "虫害暂停")
	pumpkin.tick(100.0)
	_expect_state("gate pumpkin still growing after 100s pests", pumpkin, CropGrowth.State.GROWING)
	_expect("gate pumpkin growth_total still 10.0", pumpkin.growth_total, 10.0, 0.001)
	_expect_bool("gate pumpkin clear pest", pumpkin.remove_pest(), true)
	_expect_str("gate pumpkin 成长中", pumpkin.get_state_label(), "成长中")
	pumpkin.tick(9.9)
	_expect_state("gate pumpkin still growing 14.9s", pumpkin, CropGrowth.State.GROWING)
	pumpkin.tick(0.2)
	_expect_state("gate pumpkin mature 15.1s", pumpkin, CropGrowth.State.MATURE)
	pumpkin.tick(1000.0)
	_expect_state("gate pumpkin mature forever", pumpkin, CropGrowth.State.MATURE)
	_expect_int("gate pumpkin care 80", pumpkin.compute_care_score(), 80)
	_expect_int("gate pumpkin price 82", pumpkin.get_harvest_price(), 82)

	# 混种：共享一份水与虫门槛；两者都满足后才继续成长并进入异变预警
	var mixed := CropGrowth.new()
	mixed.plant(PUMPKIN)
	mixed.tick(5.1)
	_expect_bool("gate mixed co-plant during growing", mixed.co_plant(CARROT), true)
	_expect_str("gate mixed 缺水暂停", mixed.get_state_label(), "缺水暂停")
	mixed.tick(100.0)
	_expect_state("gate mixed still growing dry", mixed, CropGrowth.State.GROWING)
	mixed.add_pests(1)
	_expect_str("gate mixed 缺水+虫害暂停", mixed.get_state_label(), "缺水+虫害暂停")
	_expect_bool("gate mixed shared water succeeds", mixed.water(), true)
	_expect_int("gate mixed only one shared water", mixed.water_units, 1)
	_expect_str("gate mixed 虫害暂停", mixed.get_state_label(), "虫害暂停")
	mixed.tick(100.0)
	_expect_state("gate mixed still growing pests", mixed, CropGrowth.State.GROWING)
	_expect_bool("gate mixed clear shared pest", mixed.remove_pest(), true)
	_expect_str("gate mixed 成长中", mixed.get_state_label(), "成长中")
	mixed.tick(9.9)
	_expect_state("gate mixed still growing before 15s", mixed, CropGrowth.State.GROWING)
	mixed.tick(0.2)
	_expect_state("gate mixed enters warning after remaining growth", mixed, CropGrowth.State.MUTATING)
	mixed.tick(4.9)
	_expect_state("gate mixed warning still 4.9s", mixed, CropGrowth.State.MUTATING)
	mixed.tick(0.2)
	_expect_state("gate mixed monster after 5s warning", mixed, CropGrowth.State.MONSTER)
	_expect_str("gate mixed elite kind", mixed.get_monster_kind(), "carrot_monster_elite")
	_expect_int("gate mixed care 80", mixed.compute_care_score(), 80)
	_expect_int("gate mixed shared carrot care not double counted", mixed.fertilized_count, 0)


# ================================================================ 2) 南瓜纯逻辑（不变）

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

	# D-033：水 + 1 肥 + 无虫 → care 仍 80；第 2 次施肥失败；售价 82 + 30 = 112
	var g2 := CropGrowth.new()
	g2.plant(PUMPKIN)
	g2.tick(5.1)
	g2.water()
	g2.fertilize()
	_expect_int("D-033 pumpkin care water+fert stays 80", g2.compute_care_score(), 80)
	_expect_bool("D-033 pumpkin second fertilize rejected", g2.fertilize(), false)
	_expect_int("D-033 pumpkin care stays 80 after rejected fert", g2.compute_care_score(), 80)
	g2.tick(9.9)
	g2.tick(0.2)
	_expect_state("pumpkin mature fertilized", g2, CropGrowth.State.MATURE)
	_expect_int("D-033 pumpkin fertilized price 112", g2.get_harvest_price(), 112)
	_expect_int("D-033 pumpkin fertilized harvest 112", g2.harvest_early(), 112)
	_expect_state("pumpkin empty after fertilized harvest", g2, CropGrowth.State.EMPTY)


# ================================================================ 3) 种植 / 套种拒绝（选中种子 + 左键 / use_seed；失败不消耗）

func _test_plant_rejections() -> void:
	# ---- 南瓜地：直接 use_seed 种南瓜；南瓜+南瓜拒绝、参数不一致拒绝（均不消耗） ----
	_fresh_run(["pumpkin_seed", "pumpkin_seed", "carrot_seed"])
	var pumpkin_plot := _new_plot(FAR_POS)
	RunState.select_slot(0)
	_expect_str("use_seed plants pumpkin", str(pumpkin_plot.use_seed("pumpkin_seed")), PUMPKIN_PLANT_TOAST)
	_expect_int("pumpkin seed consumed", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_int("selected after pumpkin plant", RunState.get_selected_slot(), 1)
	_expect_contains("pumpkin prompt", str(pumpkin_plot.get_prompt(null)), "南瓜")
	_expect_contains("pumpkin prompt without carrot selected", str(pumpkin_plot.get_prompt(null)), "选中胡萝卜种子按左键可套种")
	# 南瓜 + 选中南瓜 → 拒绝（不消耗）
	_expect_str("pumpkin on pumpkin rejected", str(pumpkin_plot.use_seed("pumpkin_seed")), "南瓜不能叠种南瓜（选中胡萝卜种子按左键可套种）")
	_expect_int("pumpkin seed unchanged after reject", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_bool("pumpkin plot not mixed", bool(pumpkin_plot.get_visual_state()["mixed"]), false)
	# 选中物与参数不一致 → 拒绝（不消耗）
	_expect_str("mismatched seed rejected", str(pumpkin_plot.use_seed("carrot_seed")), "现在不能种植")
	_expect_int("carrot seed unchanged after mismatch", RunState.get_item_count("carrot_seed"), 1)

	# ---- 胡萝卜地：左键路径（PlayerTool）种植；胡萝卜+胡萝卜 / 胡萝卜+南瓜拒绝（均不消耗）；E 不种植 ----
	_fresh_run(["carrot_seed", "carrot_seed", "pumpkin_seed"])
	var carrot_plot := _new_plot(NEAR_POS)
	RunState.select_slot(0)
	_clear_toast()
	var used: bool = bool(_player_tool.call("debug_use_tool"))
	_expect_bool("left click plants carrot", used, true)
	_expect_str("left click carrot toast", _toast(), CARROT_PLANT_TOAST)
	_expect_int("carrot seed consumed by left click", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("selected after carrot left click", RunState.get_selected_slot(), 1)
	_expect_contains("carrot prompt after left click", str(carrot_plot.get_prompt(null)), "胡萝卜")

	# 胡萝卜地 + 选中胡萝卜（左键）→ 拒绝（不消耗）
	_clear_toast()
	_player_tool.call("debug_use_tool")
	_expect_str("carrot on carrot rejected", _toast(), "胡萝卜不能叠种胡萝卜")
	_expect_int("carrot seed unchanged after double reject", RunState.get_item_count("carrot_seed"), 1)

	# 胡萝卜地 + 选中南瓜（左键）→ 拒绝（不消耗）
	RunState.select_slot(2)
	_clear_toast()
	_player_tool.call("debug_use_tool")
	_expect_str("pumpkin on carrot rejected", _toast(), "只能先种南瓜，再在南瓜未成熟时套种胡萝卜")
	_expect_int("pumpkin seed unchanged after reject", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_int("carrot seed unchanged after pumpkin reject", RunState.get_item_count("carrot_seed"), 1)
	_expect_bool("carrot plot not mixed", bool(carrot_plot.get_visual_state()["mixed"]), false)

	# 成长中胡萝卜按 E：只提示，不种植/不套种/不消耗/不收获
	var carrot_crop := carrot_plot.get("_crop") as CropGrowth
	var growth_prompt: String = str(carrot_plot.get_prompt(null))
	_clear_toast()
	carrot_plot.interact(null)
	_expect_str("E on growing carrot toasts prompt only", _toast(), growth_prompt)
	_expect_state("E on growing carrot keeps state", carrot_crop, CropGrowth.State.GERMINATING)
	_expect_int("E on growing carrot consumes no carrot seed", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("E on growing carrot consumes no pumpkin seed", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_int("E on growing carrot harvests nothing", RunState.get_item_count("carrot"), 0)
	_expect_int("E on growing carrot adds no gold", RunState.gold, 0)


# ================================================================ 4) 套种全流程（选中/左键 → 混种 → 强化怪 → 强化核心 E 拾取）

func _test_co_plant_flow() -> void:
	# ============ A) 混种体全流程（D-033：care 80 + 施肥 → 强化核心 438） ============
	_fresh_run(["pumpkin_seed", "carrot_seed", "pumpkin_seed", "carrot_seed", "fertilizer"])
	var plot := _new_plot(NEAR_POS)
	RunState.select_slot(0)

	# 左键种南瓜：消耗 slot0 南瓜种子，自动选中 slot1 胡萝卜种子；提示“左键套种胡萝卜”
	_clear_toast()
	var used: bool = bool(_player_tool.call("debug_use_tool"))
	_expect_bool("left click plants pumpkin", used, true)
	_expect_str("pumpkin plant toast via left click", _toast(), PUMPKIN_PLANT_TOAST)
	_expect_int("pumpkin seed consumed", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_int("selected after pumpkin plant (carrot seed)", RunState.get_selected_slot(), 1)
	_expect_contains("growing pumpkin prompt with carrot selected", str(plot.get_prompt(null)), "左键套种胡萝卜")

	# 补 1 个肥料到空槽 slot0；浇水 + 左键施肥 1 次成功（自动选槽回绕）；D-033 第 2 次失败不消耗
	_expect_int("extra fertilizer into slot0", RunState.add_item("fertilizer"), 0)
	_expect_str("water pumpkin", plot.water_crop(), "浇水成功！")
	RunState.select_slot(4)
	_clear_toast()
	_player_tool.call("debug_use_tool")
	_expect_str("D-033 fert pumpkin 1 via left click", _toast(), "施肥成功！")
	_expect_int("fert 1 consumed one fertilizer", RunState.get_item_count("fertilizer"), 1)
	_expect_int("fert 1 auto selects wrapped slot0", RunState.get_selected_slot(), 0)
	_clear_toast()
	_player_tool.call("debug_use_tool")
	_expect_str("D-033 fert pumpkin 2 rejected via left click", _toast(), "施肥已达上限（1/1）")
	_expect_int("D-033 rejected fertilize keeps fertilizer", RunState.get_item_count("fertilizer"), 1)
	_expect_int("D-033 rejected fertilize keeps selection", RunState.get_selected_slot(), 0)
	RunState.select_slot(1)

	var visual := plot.get_node("Visual")
	var carrot_root := visual.get_node("CarrotRoot") as Node3D
	var pumpkin_root := visual.get_node("PumpkinRoot") as Node3D

	# 到 8s（发芽 5s + 成长 3s）；进入成长时清掉随机虫害（D-032），保证 care 确定
	_advance_clean(plot, 8.0)
	var crop := plot.get("_crop") as CropGrowth
	_expect_int("pests cleared before co-plant", crop.pest_count, 0)
	_expect_bool("single pumpkin shows only pumpkin root", pumpkin_root.visible and not carrot_root.visible, true)
	var before: Dictionary = plot.get_visual_state()
	_expect_str("before co-plant crop id", str(before["crop_id"]), "pumpkin")
	_expect_bool("before co-plant not mixed", bool(before["mixed"]), false)
	var progress_before: float = float(before["progress"])
	_expect_bool("progress advanced before co-plant", progress_before > 0.3, true)

	# 左键套种：选中胡萝卜种子（slot1）→ PlayerTool 左键 → Plot.use_seed → 消耗 1 个胡萝卜种子
	_expect_int("selected carrot seed before co-plant", RunState.get_selected_slot(), 1)
	_expect_contains("prompt advertises left click co-plant", str(plot.get_prompt(null)), "左键套种胡萝卜")
	var carrot_before: int = RunState.get_item_count("carrot_seed")
	var pumpkin_before: int = RunState.get_item_count("pumpkin_seed")
	_clear_toast()
	used = bool(_player_tool.call("debug_use_tool"))
	_expect_bool("left click co-plant handled", used, true)
	_expect_int("co-plant consumes 1 carrot seed", RunState.get_item_count("carrot_seed"), carrot_before - 1)
	_expect_int("co-plant keeps pumpkin stock", RunState.get_item_count("pumpkin_seed"), pumpkin_before)
	_expect_str("co-plant toast (D-025)", _toast(), CO_PLANT_TOAST)
	_expect_contains("co-plant toast not harvestable", _toast(), "不可收获")
	_expect_contains("co-plant toast elite", _toast(), "强化萝卜怪")
	_expect_int("co-plant auto selects next non-empty (pumpkin seed)", RunState.get_selected_slot(), 2)
	var after: Dictionary = plot.get_visual_state()
	_expect_bool("after co-plant mixed", bool(after["mixed"]), true)
	_expect_str("crop id stays pumpkin", str(after["crop_id"]), "pumpkin")
	_expect_bool("co-plant keeps progress", is_equal_approx(float(after["progress"]), progress_before), true)
	# 混种后两株都显示（等两帧让视觉层读到 mixed 状态）
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("mixed shows both roots", carrot_root.visible and pumpkin_root.visible, true)

	# 共享照料：水 1/1、肥 1/1（只一份），D-033 care = 40+20+20 = 80
	var status: String = str(plot.get_crop_status_text())
	_expect_contains("mixed status", status, "混种")
	_expect_contains("mixed status carrot", status, "胡萝卜")
	_expect_contains("mixed status pumpkin", status, "南瓜")
	_expect_contains("mixed status water", status, "水 1/1")
	_expect_contains("D-033 mixed status fert", status, "肥 1/1")
	_expect_str("mixed second water rejected", plot.water_crop(), "水量已够（1/1）")
	_expect_str("D-033 mixed second fert rejected", plot.fertilize_crop(), "施肥已达上限（1/1）")
	var mixed_prompt: String = str(plot.get_prompt(null))
	_expect_contains("mixed prompt", mixed_prompt, "混种")
	_expect_contains("mixed prompt elite", mixed_prompt, "强化萝卜怪")
	_expect_contains("mixed prompt no harvest", mixed_prompt, "不可采收")

	# 成长中混种体 E 无效（只提示）；不种植/不收获/不加金币
	var gold_before: int = RunState.gold
	_clear_toast()
	plot.interact(null)
	_expect_contains("mixed E during growing only toasts", _toast(), "混种")
	_expect_contains("mixed E growing toast no harvest", _toast(), "不可采收")
	_expect_int("mixed E growing adds no gold", RunState.gold, gold_before)
	_expect_int("mixed E growing adds no item", RunState.get_item_count("carrot") + RunState.get_item_count("pumpkin"), 0)
	_expect_state("mixed still growing after E", crop, CropGrowth.State.GROWING)

	# 混种体上再次 use_seed（选中胡萝卜种子 slot3）→ 拒绝且不消耗
	RunState.select_slot(3)
	_expect_str("mixed use_seed rejected", str(plot.use_seed("carrot_seed")), "现在不能种植")
	_expect_int("mixed use_seed keeps carrot seed", RunState.get_item_count("carrot_seed"), 1)

	# 到 15.2s：跳过成熟直接进入 5s 异变预警
	plot.debug_advance(7.2)
	_expect_state("mixed skips mature to warning", crop, CropGrowth.State.MUTATING)
	_expect_bool("warning shows both roots", carrot_root.visible and pumpkin_root.visible, true)
	var warning_prompt: String = str(plot.get_prompt(null))
	_expect_contains("mixed warning prompt", warning_prompt, "异变预警")
	_expect_contains("mixed warning prompt elite", warning_prompt, "强化萝卜怪")
	_expect_contains("mixed warning prompt no harvest", warning_prompt, "不可采收")
	_expect_contains("mixed warning status no harvest", str(plot.get_crop_status_text()), "不可采收")

	# 预警期 E 不可用（只提示）；harvest_early 返回 0 且不改状态
	gold_before = RunState.gold
	_clear_toast()
	plot.interact(null)
	_expect_contains("mixed E during warning only toasts", _toast(), "异变预警")
	_expect_contains("mixed E warning toast no harvest", _toast(), "不可采收")
	_expect_int("mixed E warning adds no gold", RunState.gold, gold_before)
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
		_expect_contains("elite spawn toast", _toast(), "强化萝卜怪")
		_expect_contains("elite spawn toast core", _toast(), "强化核心")
		var stats := _monster_stats()
		var elite_stats: Dictionary = stats.get("carrot_monster_elite", {})
		_expect_int("elite stats damage 20", int(elite_stats.get("damage", -1)), 20)
		_expect("elite stats speed 2.6", float(elite_stats.get("speed", -1.0)), 2.6, 0.001)
		_expect("elite stats attack range 1.5", float(elite_stats.get("attack_range", -1.0)), 1.5, 0.001)
		_expect("elite stats cooldown 1.0", float(elite_stats.get("attack_cooldown", -1.0)), 1.0, 0.001)
		_expect("elite stats knockback 0", float(elite_stats.get("knockback", -1.0)), 0.0, 0.001)

		# 击杀：掉强化核心（D-033：基础 300 × care80 1.36 = 408，+ 施肥 30 = 438），
		# 地块清空并清除混种标记；不直接加金币、不自动入包
		var cores_before := get_tree().get_nodes_in_group("cores").size()
		gold_before = RunState.gold
		elite.call("take_damage", 9999)
		_expect_str("mixed plot cleared after kill", str(plot.get_prompt(null)), EMPTY_PROMPT)
		var dead_state: Dictionary = plot.get_visual_state()
		_expect_str("crop id cleared after kill", str(dead_state["crop_id"]), "")
		_expect_bool("mixed cleared after kill", bool(dead_state["mixed"]), false)
		var cores := get_tree().get_nodes_in_group("cores")
		_expect_int("elite core dropped", cores.size(), cores_before + 1)
		_expect_int("kill adds no gold directly", RunState.gold, gold_before)
		_expect_int("core not auto added to inventory", RunState.get_item_count("elite_core"), 0)
		if cores.size() > cores_before:
			var core: Node = cores[cores.size() - 1]
			_expect_str("dropped core kind elite", str(core.get("kind")), "elite")
			_expect_int("D-033 fertilized elite core value 438", int(core.get("value")), 438)
			_expect_contains("elite kill toast core", _toast(), "强化核心")
			_expect_str("elite core prompt (E pickup)", str(core.call("get_prompt", _player)), "按 E 拾取 强化核心（价值 438 金）")
			# E 拾取（核心不再自动入包）：进物品栏第一个空槽 slot0、保留价值、置强化核心标记/组 3
			_clear_toast()
			core.call("interact", _player)
			_expect_int("elite core picked via E", RunState.get_item_count("elite_core"), 1)
			_expect_str("D-033 elite core item id in first free slot1 (fertilizer kept in slot0)", str(RunState.get_slot(1).get("item_id", "")), "elite_core")
			_expect_int("elite core kept value 438", int(RunState.get_slot(1).get("value", -1)), 438)
			_expect_str("elite core pickup toast", _toast(), "拾取 强化核心（价值 438 金）")
			_expect_bool("elite core sets guide flag", RunState.guide_elite_core_obtained, true)
			_expect_int("guide group 3 after elite core", RunState.get_guide_group(), 3)
			_expect_int("pickup keeps selected slot", RunState.get_selected_slot(), 3)
			await get_tree().process_frame
			await get_tree().process_frame
			_expect_int("cores group empty after pickup", get_tree().get_nodes_in_group("cores").size(), 0)

	# ============ B) 普通胡萝卜 → 基础核心（基础 100；水达标 + 无虫 care 80 → 136） ============
	_fresh_run(["carrot_seed"])
	var normal_plot := _new_plot(FAR_POS)
	RunState.select_slot(0)
	_expect_str("use_seed plants carrot", str(normal_plot.use_seed("carrot_seed")), CARROT_PLANT_TOAST)
	_expect_str("water normal carrot", normal_plot.water_crop(), "浇水成功！")
	_advance_clean(normal_plot, 20.5)
	var normal: Node = _find_monster(normal_plot)
	_expect_bool("normal monster spawned", normal != null, true)
	if normal != null:
		_expect_str("normal monster kind", str(normal.get("kind")), "carrot_monster")
		_expect_int("normal monster hp", int(normal.call("get_hp")), 30)
		var cores_before2 := get_tree().get_nodes_in_group("cores").size()
		normal.call("take_damage", 9999)
		var cores2 := get_tree().get_nodes_in_group("cores")
		_expect_int("normal core dropped", cores2.size(), cores_before2 + 1)
		_expect_str("normal plot cleared after kill", str(normal_plot.get_prompt(null)), EMPTY_PROMPT)
		if cores2.size() > cores_before2:
			var core2: Node = cores2[cores2.size() - 1]
			_expect_str("dropped core kind normal", str(core2.get("kind")), "normal")
			_expect_int("normal core value care80 = 136", int(core2.get("value")), 136)
			_expect_str("normal core prompt (E pickup)", str(core2.call("get_prompt", _player)), "按 E 拾取 基础核心（价值 136 金）")
			core2.call("interact", _player)
			_expect_int("base core picked via E", RunState.get_item_count("base_core"), 1)
			_expect_int("base core kept value 136", int(RunState.get_slot(0).get("value", -1)), 136)
			_expect_str("base core pickup toast", _toast(), "拾取 基础核心（价值 136 金）")
			_expect_bool("base core sets guide flag", RunState.guide_base_core_obtained, true)
			_expect_int("guide group 2 after base core", RunState.get_guide_group(), 2)
			await get_tree().process_frame
			await get_tree().process_frame
			_expect_int("cores group empty after base pickup", get_tree().get_nodes_in_group("cores").size(), 0)


# ================================================================ 5) 套种时机不影响总时长（纯逻辑，不变）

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


# ================================================================ 6) 共享照料（纯逻辑，不变）

func _test_shared_care() -> void:
	var g := CropGrowth.new()
	g.plant(PUMPKIN)
	g.tick(5.1)
	g.water()
	g.fertilize()
	g.tick(1.0)
	_expect_int("D-033 care before co-plant", g.compute_care_score(), 80)
	var progress_before := g.get_progress()
	_expect_bool("co-plant ok", g.co_plant(CARROT), true)
	_expect_int("D-033 mixed care preserved", g.compute_care_score(), 80)
	_expect_bool("mixed progress preserved", is_equal_approx(g.get_progress(), progress_before), true)
	_expect_bool("D-033 mixed second fertilize rejected", g.fertilize(), false)
	_expect_int("D-033 mixed care stays 80", g.compute_care_score(), 80)
	g.add_pests(1)
	_expect_int("D-033 mixed pest -20 once", g.compute_care_score(), 60)
	g.remove_pest()
	_expect_int("D-033 mixed pest cleared", g.compute_care_score(), 80)
	_expect_bool("mixed second water rejected", g.water(), false)
	_expect_int("mixed water units single", g.water_units, 1)


# ================================================================ 7) 收获规则：E 收获入物品栏、不加金币；F 交付才加金币

func _test_harvest_rules() -> void:
	# ---- 普通胡萝卜单作：MUTATING 预警期仍可按 E 早收 45 → 入栏 → F 交付加金 ----
	_fresh_run(["carrot_seed"])
	var carrot_plot := _new_plot(FAR_POS)
	RunState.select_slot(0)
	_expect_str("use_seed plants carrot", str(carrot_plot.use_seed("carrot_seed")), CARROT_PLANT_TOAST)
	_expect_str("water carrot", carrot_plot.water_crop(), "浇水成功！")
	_advance_clean(carrot_plot, 16.0)
	var carrot_crop := carrot_plot.get("_crop") as CropGrowth
	_expect_state("carrot in warning at 16s", carrot_crop, CropGrowth.State.MUTATING)
	var carrot_prompt: String = str(carrot_plot.get_prompt(null))
	_expect_contains("carrot warning prompt", carrot_prompt, "异变预警")
	_expect_contains("carrot warning prompt E harvest", carrot_prompt, "按 E 收获")
	_expect_contains("carrot warning prompt value", carrot_prompt, "价值 45 金")
	_expect_bool("carrot warning prompt drops old E plant", not carrot_prompt.contains("按 E 种下"), true)
	var gold_before: int = RunState.gold
	_clear_toast()
	carrot_plot.interact(null)
	_expect_int("carrot warning early harvest adds no direct gold", RunState.gold, gold_before)
	_expect_int("carrot warning early harvest into inventory", RunState.get_item_count("carrot"), 1)
	_expect_int("carrot item value 45", int(RunState.get_slot(0).get("value", -1)), 45)
	_expect_str("carrot harvest toast (D-025)", _toast(), CARROT_HARVEST_TOAST)
	_expect_str("carrot plot cleared after warning harvest", str(carrot_plot.get_prompt(null)), EMPTY_PROMPT)
	# F 交付（阿豆在 2.8m 内；选中槽 0 胡萝卜）→ 加 45 金；只卖作物不置蘑菇标记、不触组 1
	_expect_int("carrot still selected slot 0", RunState.get_selected_slot(), 0)
	_clear_toast()
	var delivered: bool = bool(_player_tool.call("debug_deliver"))
	_expect_bool("F deliver carrot handled", delivered, true)
	_expect_int("F delivery adds carrot 45 gold", RunState.gold, 45)
	_expect_str("F carrot delivery toast", _toast(), "交付 胡萝卜：+45 金（当前金币 45）")
	_expect_bool("carrot slot cleared after F delivery", RunState.get_slot(0).is_empty(), true)
	_expect_bool("selling carrot keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("selling carrot keeps guide group 0", RunState.get_guide_group(), 0)
	_expect_bool("F delivery does not pause", get_tree().paused, false)

	# ---- 南瓜单作 care 80：水达标 + 无虫（清虫）→ 82 金 → 入栏 → F 交付 ----
	_fresh_run(["pumpkin_seed"])
	var p80 := _new_plot(FAR_POS)
	RunState.select_slot(0)
	_expect_str("use_seed plants pumpkin", str(p80.use_seed("pumpkin_seed")), PUMPKIN_PLANT_TOAST)
	_expect_str("water p80", p80.water_crop(), "浇水成功！")
	_advance_clean(p80, 15.2)
	var p80_crop := p80.get("_crop") as CropGrowth
	_expect_state("pumpkin mature at 15.2s", p80_crop, CropGrowth.State.MATURE)
	_expect_int("pumpkin care 80 on plot", p80_crop.compute_care_score(), 80)
	var mature_prompt: String = str(p80.get_prompt(null))
	_expect_str("mature pumpkin prompt (D-025)", mature_prompt, "南瓜：成熟可收获 100%  按 E 收获（品质 80，价值 82 金）")
	_expect_bool("mature pumpkin prompt no co-plant", not mature_prompt.contains("套种"), true)
	_expect_bool("mature pumpkin prompt drops old E plant", not mature_prompt.contains("按 E 种下"), true)
	var mature_status: String = str(p80.get_crop_status_text())
	_expect_contains("mature pumpkin status harvest", mature_status, "可收获（品质 80，价值 82 金）")
	_expect_bool("mature pumpkin status drops old wording", not mature_status.contains("按品质结算"), true)
	gold_before = RunState.gold
	_clear_toast()
	p80.interact(null)
	_expect_int("pumpkin E harvest adds no direct gold", RunState.gold, gold_before)
	_expect_int("pumpkin E harvest into inventory", RunState.get_item_count("pumpkin"), 1)
	_expect_int("pumpkin care80 value 82 in inventory", int(RunState.get_slot(0).get("value", -1)), 82)
	_expect_str("pumpkin care80 harvest toast", _toast(), PUMPKIN_HARVEST_TOAST_CARE80)
	_expect_str("pumpkin plot cleared after harvest", str(p80.get_prompt(null)), EMPTY_PROMPT)
	_expect_bool("pumpkin status cleared", str(p80.get_crop_status_text()).is_empty(), true)
	_clear_toast()
	delivered = bool(_player_tool.call("debug_deliver"))
	_expect_bool("F deliver pumpkin handled", delivered, true)
	_expect_int("F delivery adds pumpkin 82 gold", RunState.gold, 82)
	_expect_str("F pumpkin delivery toast", _toast(), "交付 南瓜：+82 金（当前金币 82）")
	_expect_bool("selling pumpkin keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("selling pumpkin keeps guide group 0", RunState.get_guide_group(), 0)

	# ---- D-033 南瓜单作施肥：水 + 1 肥 + 无虫 → care 仍 80 → 82 + 30 = 112 金；第 2 次施肥失败不消耗 ----
	_fresh_run(["pumpkin_seed", "fertilizer", "fertilizer"])
	var p100 := _new_plot(FAR_POS)
	RunState.select_slot(0)
	_expect_str("use_seed plants pumpkin (D-033 fertilized)", str(p100.use_seed("pumpkin_seed")), PUMPKIN_PLANT_TOAST)
	_expect_int("selected auto goes to fertilizer slot1", RunState.get_selected_slot(), 1)
	_expect_str("water p100", p100.water_crop(), "浇水成功！")
	_expect_str("D-033 fert pumpkin 1", p100.fertilize_crop(), "施肥成功！")
	_expect_int("fert 1 auto selects slot2", RunState.get_selected_slot(), 2)
	_expect_str("D-033 fert pumpkin 2 rejected", p100.fertilize_crop(), "施肥已达上限（1/1）")
	_expect_int("D-033 rejected fertilize keeps second fertilizer", RunState.get_item_count("fertilizer"), 1)
	_expect_int("D-033 rejected fertilize keeps selection", RunState.get_selected_slot(), 2)
	_advance_clean(p100, 15.2)
	var p100_crop := p100.get("_crop") as CropGrowth
	_expect_state("pumpkin mature fertilized", p100_crop, CropGrowth.State.MATURE)
	_expect_int("D-033 pumpkin care stays 80 on plot", p100_crop.compute_care_score(), 80)
	_expect_contains("D-033 mature pumpkin fertilized prompt", str(p100.get_prompt(null)), "品质 80，价值 112 金")
	gold_before = RunState.gold
	_clear_toast()
	p100.interact(null)
	_expect_int("D-033 fertilized pumpkin E harvest adds no gold", RunState.gold, gold_before)
	_expect_str("D-033 fertilized pumpkin in slot0", str(RunState.get_slot(0).get("item_id", "")), "pumpkin")
	_expect_int("D-033 fertilized pumpkin value 112", int(RunState.get_slot(0).get("value", -1)), 112)
	_expect_str("D-033 fertilized pumpkin harvest toast", _toast(), PUMPKIN_HARVEST_TOAST_FERTILIZED)
	RunState.select_slot(0)
	_clear_toast()
	delivered = bool(_player_tool.call("debug_deliver"))
	_expect_bool("F deliver fertilized pumpkin handled", delivered, true)
	_expect_int("D-033 F delivery adds pumpkin 112 gold", RunState.gold, 112)
	_expect_str("D-033 F fertilized pumpkin delivery toast", _toast(), "交付 南瓜：+112 金（当前金币 112）")
	_expect_bool("D-033 fertilized pumpkin slot cleared", RunState.get_slot(0).is_empty(), true)


# ================================================================ 8) 核心用途：物品栏/步枪/霸主仪式（选中 + 左键；E 不推进）

func _test_core_inventory_and_usage() -> void:
	# ---- 解锁规则 + 物品栏核心价值 + 交付（E 拾取后 F/选中交付） ----
	_fresh_run([])
	_expect_bool("pumpkin seed locked before base core", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("boss seed locked before elite core", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_int("base core slot0", RunState.add_item("base_core", 108), 0)
	_expect_bool("pumpkin seed unlocked by base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss seed still locked with base core only", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_int("elite core slot1", RunState.add_item("elite_core", 450), 1)
	_expect_int("elite core slot2", RunState.add_item("elite_core", 324), 2)
	_expect_bool("boss seed unlocked by elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("guide group 3 after base+elite cores", RunState.get_guide_group(), 3)
	_expect_int("base core count", RunState.get_item_count("base_core"), 1)
	_expect_int("elite core count", RunState.get_item_count("elite_core"), 2)
	_expect_int("base core value 108 stored", int(RunState.get_slot(0).get("value", -1)), 108)
	_expect_int("elite core value 450 stored", int(RunState.get_slot(1).get("value", -1)), 450)
	_expect_int("elite core value 324 stored", int(RunState.get_slot(2).get("value", -1)), 324)
	# 交付两枚强化核心：逐枚按 value 加金、自动选槽（不置蘑菇标记/组不倒退）
	RunState.select_slot(1)
	var d1: Dictionary = RunState.deliver_selected_item()
	_expect_bool("deliver elite 450 ok", bool(d1.get("ok", false)), true)
	_expect_int("gold after elite 450", RunState.gold, 450)
	_expect_int("auto-select after elite slot1 -> slot2", RunState.get_selected_slot(), 2)
	var d2: Dictionary = RunState.deliver_selected_item()
	_expect_bool("deliver elite 324 ok", bool(d2.get("ok", false)), true)
	_expect_int("gold after elite 324", RunState.gold, 774)
	_expect_int("auto-select after elite slot2 -> base core slot0", RunState.get_selected_slot(), 0)
	_expect_int("elite cores cleared after delivery", RunState.get_item_count("elite_core"), 0)
	_expect_int("base core kept after elite deliveries", RunState.get_item_count("base_core"), 1)
	# 交付基础核心
	_expect_bool("deliver base core ok", bool(RunState.deliver_selected_item().get("ok", false)), true)
	_expect_int("gold after base core delivery", RunState.gold, 882)
	_expect_int("base core count 0 after delivery", RunState.get_item_count("base_core"), 0)
	_expect_bool("boss seed stays unlocked after selling elite cores", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_bool("pumpkin seed stays unlocked after selling base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("base core guide flag kept", RunState.guide_base_core_obtained, true)
	_expect_bool("elite core guide flag kept", RunState.guide_elite_core_obtained, true)
	_expect_int("guide group stays 3 after selling cores", RunState.get_guide_group(), 3)
	_expect_bool("selling cores keeps mushroom flag false", RunState.guide_mushroom_delivered, false)

	# ---- 步枪只认基础核心（物品栏内）；只有强化核心时被拒；不消耗强化核心 ----
	_fresh_run([])
	RunState.add_gold(1000)
	RunState.add_item("elite_core", 450)
	_expect_contains("rifle rejects elite-only", RunState.buy_item("rifle"), "基础核心")
	_expect_bool("rifle rejection drops old term", not RunState.buy_item("rifle").contains("普通核心"), true)
	_expect_bool("rifle not owned with elite-only", RunState.get_item_count("rifle") == 0, true)
	_expect_int("gold unchanged with elite-only", RunState.gold, 1000)
	_expect_int("elite core untouched", RunState.get_item_count("elite_core"), 1)
	_expect_int("base core added slot1", RunState.add_item("base_core", 108), 1)
	_expect_str("rifle buys with base core", RunState.buy_item("rifle"), "")
	_expect_int("gold after rifle", RunState.gold, 700)
	_expect_int("base core consumed by rifle", RunState.get_item_count("base_core"), 0)
	_expect_int("elite core kept after rifle", RunState.get_item_count("elite_core"), 1)
	_expect_int("rifle count after buy", RunState.get_item_count("rifle"), 1)
	_expect_str("rifle placed in freed base core slot", str(RunState.get_slot(1).get("item_id", "")), "rifle")
	_expect_int("rifle auto selected", RunState.get_selected_slot(), 1)
	_expect_int("rifle full ammo", int(RunState.get_slot(1).get("ammo", -1)), 30)
	_expect_bool("pumpkin seed stays unlocked after rifle consumes base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_int("guide group stays 3 after rifle", RunState.get_guide_group(), 3)

	# ---- 霸主仪式：选中霸主种子/肥料/强化核心 + 左键方法；E 绝不推进；基础核心不能顶替 ----
	_fresh_run(["boss_seed", "base_core", "fertilizer", "elite_core"])
	var boss_plot := _new_boss_plot()
	RunState.select_slot(0)
	_expect_bool("boss seed in slot0", str(RunState.get_slot(0).get("item_id", "")) == "boss_seed", true)
	_expect_int("base core in slot1", int(RunState.get_slot(1).get("value", -1)), 150)
	_expect_str("boss plot empty prompt", str(boss_plot.get_prompt(null)), "霸主南瓜地：选中霸主种子按左键种下")
	# E 在空仪式：只提示，不推进、不消耗
	_clear_toast()
	boss_plot.interact(null)
	_expect_str("boss E on empty only toasts prompt", _toast(), "霸主南瓜地：选中霸主种子按左键种下")
	_expect_int("boss E on empty keeps boss seed", RunState.get_item_count("boss_seed"), 1)

	# 阶段不对时投喂：顺序提示、不消耗（选精英核）
	RunState.select_slot(3)
	_expect_str("boss feed wrong order rejected", str(boss_plot.feed_elite_core()), "现在不需要投喂强化核心（仪式顺序：霸主种子 → 浇水 → 施肥 → 强化核心）")
	_expect_int("wrong-order feed keeps elite core", RunState.get_item_count("elite_core"), 1)

	# 种霸主种子（选中 slot0）→ 消耗、自动选下一非空 slot1 基础核心；仪式 1/3
	RunState.select_slot(0)
	_expect_str("plant boss seed", str(boss_plot.plant_boss_seed()), "种下霸主种子（仪式 1/3：浇水）")
	_expect_int("boss seed consumed", RunState.get_item_count("boss_seed"), 0)
	_expect_int("auto-select lands on base core slot1", RunState.get_selected_slot(), 1)
	_expect_str("boss plot step1 prompt", str(boss_plot.get_prompt(null)), "养育仪式 1/3：选中喷壶按左键浇水")
	# E 在 PLANTED：只提示，不推进、不消耗
	_clear_toast()
	boss_plot.interact(null)
	_expect_str("boss E on planted only toasts step1", _toast(), "养育仪式 1/3：选中喷壶按左键浇水")
	_expect_str("boss E on planted keeps step1", str(boss_plot.get_prompt(null)), "养育仪式 1/3：选中喷壶按左键浇水")

	# 浇水（选中喷壶的左键入口；不消耗物品）→ 仪式 2/3
	_expect_str("boss water", str(boss_plot.water_crop()), "仪式 1/3 完成：已浇水")
	_expect_str("boss plot step2 prompt", str(boss_plot.get_prompt(null)), "养育仪式 2/3：选中肥料按左键施肥")

	# 未选中肥料（当前选中基础核心）→ 失败不消耗、不推进
	_expect_str("boss fertilize without fertilizer selected", str(boss_plot.fertilize_crop()), "现在不能施肥")
	_expect_int("failed boss fertilize keeps fertilizer", RunState.get_item_count("fertilizer"), 1)
	_expect_str("boss still step2 after failed fertilize", str(boss_plot.get_prompt(null)), "养育仪式 2/3：选中肥料按左键施肥")

	# 选肥料 slot2 → 施肥成功，消耗选中的 1 个肥料；自动选下一非空 slot3 强化核心；仪式 3/3
	RunState.select_slot(2)
	_expect_str("boss fertilize", str(boss_plot.fertilize_crop()), "仪式 2/3 完成：已施肥")
	_expect_int("boss fertilize consumed fertilizer", RunState.get_item_count("fertilizer"), 0)
	_expect_int("auto-select lands on elite core slot3", RunState.get_selected_slot(), 3)
	_expect_str("boss plot step3 prompt", str(boss_plot.get_prompt(null)), "养育仪式 3/3：选中强化核心按左键投喂")
	_expect_contains("boss step3 status elite core", str(boss_plot.get_crop_status_text()), "强化核心")

	# 基础核心不能顶替强化核心：选基础核心 slot1 → 投喂失败、不消耗；左键只提示用途
	RunState.select_slot(1)
	_expect_str("boss feed with base core selected", str(boss_plot.feed_elite_core()), "先选中强化核心按左键投喂")
	_expect_int("base core not consumed by feed attempt", RunState.get_item_count("base_core"), 1)
	_expect_int("elite core not consumed by failed feed", RunState.get_item_count("elite_core"), 1)
	_expect_str("boss still step3 after wrong feed", str(boss_plot.get_prompt(null)), "养育仪式 3/3：选中强化核心按左键投喂")
	_clear_toast()
	_player_tool.call("debug_use_tool")
	_expect_str("base core left click only hints usage", _toast(), "基础核心：可购买步枪 / 交给阿豆（F）；霸主仪式需要强化核心")
	_expect_int("base core not consumed by left click", RunState.get_item_count("base_core"), 1)
	_expect_int("elite core not consumed by left click", RunState.get_item_count("elite_core"), 1)

	# 选强化核心 slot3 → 投喂成功：只消耗选中的那一枚；自动选槽跨回绕到基础核心 slot1
	RunState.select_slot(3)
	_expect_str("boss feed elite core", str(boss_plot.feed_elite_core()), "强化核心投喂完成！霸主南瓜将在 5 秒后破土")
	_expect_int("boss feed consumed elite core", RunState.get_item_count("elite_core"), 0)
	_expect_int("base core kept after feed", RunState.get_item_count("base_core"), 1)
	_expect_int("auto-select after feed wraps to base core slot1", RunState.get_selected_slot(), 1)
	_expect_contains("boss waiting prompt", str(boss_plot.get_prompt(null)), "仪式完成！霸主南瓜")
	_expect_contains("boss waiting status", str(boss_plot.get_crop_status_text()), "等待破土")
	# E 在 WAITING 只提示，不推进
	_clear_toast()
	boss_plot.interact(null)
	_expect_contains("boss E on waiting only toasts", _toast(), "仪式完成！霸主南瓜")
	# 快进破土：霸主南瓜 HP 3000 出现
	boss_plot.debug_advance_ritual(5.1)
	_expect_int("boss spawned after elite ritual", get_tree().get_nodes_in_group("boss").size(), 1)
	var boss_prompt: String = str(boss_plot.get_prompt(null))
	_expect_contains("boss prompt during fight", boss_prompt, "霸主南瓜战进行中")
	_expect_contains("boss prompt hp 3000", boss_prompt, "HP 3000/3000")
	_clear_world()


# ================================================================ 9) 自动售货机 / 重置（D-025：9 项、物品栏）

func _test_shop_and_reset() -> void:
	_fresh_run([])
	_expect_int("carrot seed price 20", int(RunState.SHOP_ITEMS["carrot_seed"]["price"]), 20)
	_expect_int("pumpkin seed price 30", int(RunState.SHOP_ITEMS["pumpkin_seed"]["price"]), 30)
	_expect_int("fertilizer price 10", int(RunState.SHOP_ITEMS["fertilizer"]["price"]), 10)
	_expect_int("pitchfork price 20 (D-025)", int(RunState.SHOP_ITEMS["pitchfork"]["price"]), 20)
	_expect_int("watering can price 20 (D-025)", int(RunState.SHOP_ITEMS["watering_can"]["price"]), 20)
	_expect_int("shop has 9 items", RunState.SHOP_ITEMS.size(), 9)
	_expect_bool("no bean_seed in shop", not RunState.SHOP_ITEMS.has("bean_seed"), true)
	_expect_bool("no melon_seed in shop", not RunState.SHOP_ITEMS.has("melon_seed"), true)

	# D-023/D-025：开局两种种子锁定；其它 7 项始终可买；锁定购买不扣钱、不入栏
	_expect_bool("pumpkin seed locked after reset", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("boss seed locked after reset", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_bool("carrot/fertilizer/rifle/pitchfork/watering_can always unlocked", RunState.is_shop_item_unlocked("carrot_seed") and RunState.is_shop_item_unlocked("fertilizer") and RunState.is_shop_item_unlocked("rifle") and RunState.is_shop_item_unlocked("pitchfork") and RunState.is_shop_item_unlocked("watering_can"), true)
	_expect_str("pumpkin lock hint base core", RunState.get_shop_item_lock_hint("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("boss lock hint elite core", RunState.get_shop_item_lock_hint("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_str("locked pumpkin buy rejected after reset", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("locked boss buy rejected after reset", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_int("locked buys keep gold 0", RunState.gold, 0)
	_expect_int("locked buys keep inventory empty", RunState.get_item_count("pumpkin_seed") + RunState.get_item_count("boss_seed"), 0)
	_expect_bool("initial inventory empty/selected 0", RunState.has_free_slot() and RunState.get_selected_slot() == 0 and RunState.get_selected_item().is_empty(), true)

	# 获得基础核心 → 南瓜种子解锁；获得强化核心 → 霸主种子解锁；组 3
	RunState.add_item("base_core", 108)
	_expect_bool("pumpkin seed unlocked by base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss seed still locked with base core only", RunState.is_shop_item_unlocked("boss_seed"), false)
	RunState.add_item("elite_core", 450)
	_expect_bool("boss seed unlocked by elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("guide group 3 with both cores", RunState.get_guide_group(), 3)
	# 卖掉两类核心（选中后交付）：解锁不撤销、阶段不倒退
	RunState.select_slot(RunState.find_item_slot("base_core"))
	_expect_bool("deliver base core in shop test", bool(RunState.deliver_selected_item().get("ok", false)), true)
	_expect_int("auto-select after base core -> elite core", RunState.get_selected_slot(), 1)
	_expect_bool("deliver elite core in shop test", bool(RunState.deliver_selected_item().get("ok", false)), true)
	_expect_int("gold after both core deliveries", RunState.gold, 558)
	_expect_bool("pumpkin seed stays unlocked after selling base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss seed stays unlocked after selling elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("guide group stays 3 after selling cores", RunState.get_guide_group(), 3)

	# 放入种子/核心后 reset_run：物品栏清空、选中归 0、金币 0、解锁重锁、阶段标记清空
	RunState.add_item("carrot_seed")
	RunState.add_item("pumpkin_seed")
	RunState.add_item("boss_seed")
	RunState.add_item("base_core", 150)
	RunState.add_item("elite_core", 450)
	_expect_bool("inventory full before reset", RunState.has_free_slot(), false)
	RunState.select_slot(2)
	RunState.reset_run()
	var empty_slots := 0
	for index in range(RunState.INVENTORY_SIZE):
		if RunState.get_slot(index).is_empty():
			empty_slots += 1
	_expect_int("reset clears all 5 slots", empty_slots, 5)
	_expect_int("reset selected slot 0", RunState.get_selected_slot(), 0)
	_expect_int("reset gold 0", RunState.gold, 0)
	_expect_int("reset hp 100", RunState.hp, 100)
	_expect_int("reset carrot stock (inventory)", RunState.get_item_count("carrot_seed"), 0)
	_expect_int("reset pumpkin stock (inventory)", RunState.get_item_count("pumpkin_seed"), 0)
	_expect_int("reset boss stock (inventory)", RunState.get_item_count("boss_seed"), 0)
	_expect_int("reset base cores (inventory)", RunState.get_item_count("base_core"), 0)
	_expect_int("reset elite cores (inventory)", RunState.get_item_count("elite_core"), 0)
	_expect_bool("reset relocks pumpkin seed", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("reset relocks boss seed", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_bool("reset clears base core flag", RunState.guide_base_core_obtained, false)
	_expect_bool("reset clears elite core flag", RunState.guide_elite_core_obtained, false)
	_expect_int("reset guide group 0", RunState.get_guide_group(), 0)


# ================================================================ 10) 提示 / 商店 / 阿豆 / HUD 关键词（D-025 口径）

func _test_prompt_keywords() -> void:
	# D-031 自动售货机文案：9 项新描述；步枪基础核心条件仅由价格展示文本承载；无旧“普通核心 / 商店”
	_expect_str("D-033 pitchfork desc verbatim", str(RunState.SHOP_ITEMS["pitchfork"]["desc"]), "可以用来对付害虫，也可以用来对付作物")
	_expect_str("D-033 pistol desc verbatim", str(RunState.SHOP_ITEMS["pistol"]["desc"]), "七步之内，枪又准又快")
	_expect_str("watering can desc verbatim", str(RunState.SHOP_ITEMS["watering_can"]["desc"]), "给作物浇水，快快长高")
	_expect_str("boss seed desc verbatim", str(RunState.SHOP_ITEMS["boss_seed"]["desc"]), "好吧，这是不一般的南瓜")
	_expect_str("rifle desc verbatim", str(RunState.SHOP_ITEMS["rifle"]["desc"]), "我建议最终boss前带上这个")
	_expect_contains("rifle price text base core", str(RunState.SHOP_ITEMS["rifle"].get("price_text", "")), "基础核心")
	_expect_str("rifle price text verbatim", str(RunState.SHOP_ITEMS["rifle"].get("price_text", "")), "300金且物品栏内至少有一个基础核心")
	_expect_bool("rifle desc no longer carries base core wording", not str(RunState.SHOP_ITEMS["rifle"]["desc"]).contains("基础核心"), true)
	_expect_bool("rifle desc and price text drop old term", not (str(RunState.SHOP_ITEMS["rifle"]["desc"]) + str(RunState.SHOP_ITEMS["rifle"].get("price_text", ""))).contains("普通核心"), true)
	_expect_str("pumpkin seed lock hint base core", RunState.get_shop_item_lock_hint("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("boss seed lock hint elite core", RunState.get_shop_item_lock_hint("boss_seed"), "未解锁：获得强化核心后解锁")

	# HUD 基础操作行：D-025 逐字；无 Tab / 旧术语 / 旧占位
	var controls_text: String = str(_hud.call("get_controls_text"))
	_expect_str("HUD controls text (D-025)", controls_text, CONTROLS_TEXT)
	_expect_bool("HUD controls drop Tab", not controls_text.contains("Tab"), true)
	_expect_bool("HUD controls drop old Tab inventory hint", not controls_text.contains("Tab 物品栏"), true)
	_expect_bool("HUD controls drop old M1 placeholder", not controls_text.contains("M1 " + "灰盒"), true)
	_expect_bool("HUD controls drop old core term", not controls_text.contains("普通核心"), true)
	_expect_contains("HUD controls mention F deliver", controls_text, "F 交付")
	_expect_contains("HUD controls mention Q drop", controls_text, "Q 丢弃")
	_expect_contains("HUD controls mention 1-5 hotbar", controls_text, "1-5 选择物品栏")

	# HUD 左下当前物品说明（ItemInfo）：空槽 / 蘑菇 / 基础核心（D-025 逐字）
	RunState.reset_run()
	RunState.select_slot(4)
	_expect_str("HUD item info empty slot", str(_hud.call("get_item_info_text")), "当前物品：空")
	RunState.add_item("mushroom", 20)
	RunState.select_slot(0)
	_expect_str("HUD item info mushroom", str(_hud.call("get_item_info_text")), "当前物品：蘑菇\n价值 20 金 · 交给阿豆（F）")
	RunState.add_item("base_core", 150)
	RunState.select_slot(1)
	_expect_str("HUD item info base core", str(_hud.call("get_item_info_text")), "当前物品：基础核心\n价值 150 金 · 可买步枪 / 交给阿豆（F）")
	RunState.select_slot(4)
	_expect_str("HUD item info back to empty", str(_hud.call("get_item_info_text")), "当前物品：空")

	# 阿豆提示（D-025：F 直接交付当前选中物）与 F 交付（PlayerTool.debug_deliver → 阿豆 secondary_interact）
	_fresh_run([])
	RunState.add_item("base_core", 108)   # slot0
	RunState.add_item("elite_core", 324)  # slot1
	RunState.add_item("mushroom", 20)     # slot2
	RunState.add_item("mushroom", 20)     # slot3
	_expect_bool("pumpkin unlocked before F delivery", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss unlocked before F delivery", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("guide group 3 before F delivery", RunState.get_guide_group(), 3)
	_expect_bool("mushroom flag false before F delivery", RunState.guide_mushroom_delivered, false)
	var guide_prompt: String = str(_guide.call("get_prompt", _player))
	_expect_str("guide prompt (D-025)", guide_prompt, "按 E 与阿豆对话 · 按 F 交付选中物品")
	_expect_contains("guide prompt mentions F deliver", guide_prompt, "按 F 交付选中物品")

	# F：逐件交付选中物、按 value 加金、自动选槽；不暂停、不改鼠标、不开面板
	var delivered: bool = bool(_player_tool.call("debug_deliver"))
	_expect_bool("F deliver base core handled", delivered, true)
	_expect_int("gold after F base core", RunState.gold, 108)
	_expect_str("F base core toast", _toast(), "交付 基础核心：+108 金（当前金币 108）")
	_expect_int("auto-select after F base core", RunState.get_selected_slot(), 1)
	_expect_bool("selling base core via F keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	delivered = bool(_player_tool.call("debug_deliver"))
	_expect_bool("F deliver elite core handled", delivered, true)
	_expect_int("gold after F elite core", RunState.gold, 432)
	_expect_str("F elite core toast", _toast(), "交付 强化核心：+324 金（当前金币 432）")
	_expect_int("auto-select after F elite core", RunState.get_selected_slot(), 2)
	_expect_bool("selling elite core via F keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("guide group stays 3 before mushrooms", RunState.get_guide_group(), 3)
	delivered = bool(_player_tool.call("debug_deliver"))
	_expect_bool("F deliver mushroom 1 handled", delivered, true)
	_expect_int("gold after F mushroom 1", RunState.gold, 452)
	_expect_str("F mushroom toast", _toast(), "交付 蘑菇：+20 金（当前金币 452）")
	_expect_int("auto-select after F mushroom 1", RunState.get_selected_slot(), 3)
	_expect_bool("selling mushroom sets delivered flag", RunState.guide_mushroom_delivered, true)
	_expect_int("guide group stays 3 after mushrooms", RunState.get_guide_group(), 3)
	delivered = bool(_player_tool.call("debug_deliver"))
	_expect_bool("F deliver mushroom 2 handled", delivered, true)
	_expect_int("gold after F mushroom 2", RunState.gold, 472)
	_expect_str("F second mushroom toast", _toast(), "交付 蘑菇：+20 金（当前金币 472）")
	_expect_bool("all delivered slots cleared", RunState.get_slot(0).is_empty() and RunState.get_slot(1).is_empty() and RunState.get_slot(2).is_empty() and RunState.get_slot(3).is_empty(), true)
	_expect_int("empty delivery auto-select stays", RunState.get_selected_slot(), 3)
	_expect_bool("F delivery keeps game unpaused", get_tree().paused, false)
	_expect_bool("F delivery keeps boss seed unlocked", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_bool("F delivery keeps pumpkin seed unlocked", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	# 空槽 F：无动作、无提示、不加金（清空 toast 后调用，保持空）
	_clear_toast()
	delivered = bool(_player_tool.call("debug_deliver"))
	_expect_bool("F on empty slot does nothing", delivered, true)
	_expect_int("F on empty slot keeps gold", RunState.gold, 472)
	_expect_contains("F on empty slot toasts select hint", _toast(), "请先选中要交付的物品")
	await get_tree().process_frame
	_clear_toast()

	# 空地提示新口径（不再出现旧 E 种植/商店文案）
	_fresh_run([])
	var empty_plot := _new_plot(FAR_POS)
	var no_seed_prompt: String = str(empty_plot.get_prompt(null))
	_expect_str("empty plot prompt (D-025)", no_seed_prompt, EMPTY_PROMPT)
	_expect_bool("empty plot prompt drops old E plant", not no_seed_prompt.contains("按 E 种下"), true)
	_expect_bool("empty plot prompt drops old shop term", not no_seed_prompt.contains("商店"), true)
	_clear_toast()
	empty_plot.interact(null)
	_expect_str("empty plot toast (D-025)", _toast(), EMPTY_PROMPT)
	_expect_bool("empty plot toast drops old shop term", not _toast().contains("商店"), true)

	# 南瓜生长提示（选中/未选中胡萝卜种子时后缀不同）与混种提示关键词
	_fresh_run(["pumpkin_seed", "carrot_seed", "fertilizer"])
	var plot := _new_plot(FAR_POS)
	RunState.select_slot(0)
	_expect_str("use_seed plants pumpkin", str(plot.use_seed("pumpkin_seed")), PUMPKIN_PLANT_TOAST)
	# 自动选中 slot1 胡萝卜种子 → 提示“左键套种胡萝卜”
	_expect_int("selected carrot seed slot1", RunState.get_selected_slot(), 1)
	var grow_prompt: String = str(plot.get_prompt(null))
	_expect_contains("growing pumpkin prompt pumpkin", grow_prompt, "南瓜")
	_expect_contains("growing pumpkin prompt carrot", grow_prompt, "胡萝卜")
	_expect_contains("growing pumpkin prompt co-plant", grow_prompt, "套种")
	_expect_contains("growing pumpkin prompt left click co-plant", grow_prompt, "左键套种胡萝卜")
	# 选中非胡萝卜种子（肥料）→ 提示“选中胡萝卜种子按左键可套种”
	RunState.select_slot(2)
	var grow_prompt_other: String = str(plot.get_prompt(null))
	_expect_contains("growing pumpkin prompt other selection suffix", grow_prompt_other, "选中胡萝卜种子按左键可套种")
	_expect_bool("growing pumpkin prompt other selection drops click hint", not grow_prompt_other.contains("左键套种胡萝卜"), true)
	# 套种后混种提示关键词
	RunState.select_slot(1)
	_expect_str("co-plant via use_seed", str(plot.use_seed("carrot_seed")), CO_PLANT_TOAST)
	var mixed_prompt: String = str(plot.get_prompt(null))
	_expect_contains("mixed prompt mixed", mixed_prompt, "混种")
	_expect_contains("mixed prompt carrot", mixed_prompt, "胡萝卜")
	_expect_contains("mixed prompt pumpkin", mixed_prompt, "南瓜")
	_expect_contains("mixed prompt elite", mixed_prompt, "强化萝卜怪")
	_expect_contains("mixed prompt no harvest", mixed_prompt, "不可采收")

	# 仪式第 3 步提示含“强化核心”；E 不推进
	_fresh_run(["boss_seed", "fertilizer"])
	var boss_plot := _new_boss_plot()
	RunState.select_slot(0)
	_expect_str("plant boss seed", str(boss_plot.plant_boss_seed()), "种下霸主种子（仪式 1/3：浇水）")
	_expect_int("auto selected fertilizer slot1", RunState.get_selected_slot(), 1)
	boss_plot.water_crop()
	_expect_str("boss fertilize", str(boss_plot.fertilize_crop()), "仪式 2/3 完成：已施肥")
	_expect_str("ritual step3 prompt elite core", str(boss_plot.get_prompt(null)), "养育仪式 3/3：选中强化核心按左键投喂")
	_expect_contains("ritual step3 prompt keyword elite core", str(boss_plot.get_prompt(null)), "强化核心")
	_expect_contains("ritual step3 status elite core", str(boss_plot.get_crop_status_text()), "强化核心")
	_clear_toast()
	boss_plot.interact(null)
	_expect_str("boss E step3 only toasts prompt", _toast(), "养育仪式 3/3：选中强化核心按左键投喂")
	_expect_str("boss E step3 keeps prompt", str(boss_plot.get_prompt(null)), "养育仪式 3/3：选中强化核心按左键投喂")


# ================================================================ 辅助

func _fresh_run(item_ids: Array) -> void:
	RunState.reset_run()
	_clear_world()
	_player.global_position = PLAYER_HOME
	for item_id in item_ids:
		RunState.add_item(str(item_id))
	RunState.select_slot(0)


func _new_plot(pos: Vector3 = FAR_POS) -> Node:
	var plot := PLOT_SCENE.instantiate()
	add_child(plot)
	plot.global_position = pos
	_plots.append(plot)
	return plot


func _new_boss_plot() -> Node:
	var boss_plot := BOSS_PLOT_SCENE.instantiate()
	add_child(boss_plot)
	boss_plot.global_position = FAR_POS
	_boss_plots.append(boss_plot)
	return boss_plot


func _clear_world() -> void:
	for plot in _plots:
		_free_node(plot)
	_plots.clear()
	for plot in _boss_plots:
		_free_node(plot)
	_boss_plots.clear()
	for group_name in ["monsters", "cores", "boss"]:
		for node in get_tree().get_nodes_in_group(group_name):
			_free_node(node)


func _free_node(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.is_queued_for_deletion():
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()


func _find_monster(plot: Node) -> Node:
	for node in get_tree().get_nodes_in_group("monsters"):
		if node.get("plot") == plot:
			return node
	return null


## D-032：按正常玩家行为快进——进入成长时若随机生虫则清掉，再推进剩余时间。
## 不自动浇水，也不绕过缺水/虫害暂停；只用于原本就要求 care 可复现的既有用例。
func _advance_clean(plot: Node, seconds: float) -> void:
	var crop := plot.get("_crop") as CropGrowth
	var remaining := seconds
	while remaining > 0.0:
		var step := minf(remaining, 0.05)
		var before_state := crop.state
		plot.call("debug_advance", step)
		remaining -= step
		if before_state != CropGrowth.State.GROWING and crop.state == CropGrowth.State.GROWING:
			plot.call("_clear_pests")


func _toast() -> String:
	return str(_hud.get_node("Root/Toast").text)


func _clear_toast() -> void:
	_hud.get_node("Root/Toast").text = ""


func _monster_stats() -> Dictionary:
	var script := load("res://Scripts/world/Monster.gd") as GDScript
	if script == null:
		return {}
	var constants: Dictionary = script.get_script_constant_map()
	return constants.get("STATS", {})


func _cleanup() -> void:
	_clear_world()
	RunState.reset_run()
	get_tree().paused = false
	_free_node(_guide)
	_free_node(_player)
	_free_node(_hud)


# ================================================================ 断言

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
