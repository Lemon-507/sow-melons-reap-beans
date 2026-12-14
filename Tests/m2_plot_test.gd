extends Node
## D-025 地块集成回归测试（M2）
##
## 运行（唯一日志，避免多人冲突）：
##   cmd /c "set APPDATA=%CD%\.engine_data&& tools\engine\godot.exe --headless --path . --quit-after 900 --scene res://Tests/m2_plot_test.tscn --log-file logs\owner_m2_plot_test.log"
##
## D-025 新口径（对照 Tests/_tmp/D025_TEST_PLAN.md §4）：
## - 种植/套种 = 先选中种子再按左键（PlayerTool 左键入口或直接 Plot.use_seed）；E 只收获，其余状态只提示。
## - 浇水直接调用 plot.water_crop（不消耗喷壶）；施肥前必须选中肥料，成功才消耗选中 1 个（失败不消耗）。
## - 收获把作物作为物品放进 5 格物品栏（不加金币）；经 F 交给阿豆（PlayerTool.debug_deliver）才加金币。
## - 满 5 格时 E 收获被拒绝、作物保持原状态；提示文案按 D-025（空地/成熟/按 E 收获/已放入物品栏）。
## - 套种全流程：南瓜未成熟 + 选中胡萝卜种子左键套种 → 混种不可收获 → 15s 预警 → 20s 强化萝卜怪 →
##   击杀掉强化核心（E 拾取，价值 450）。
## - 直接调用 Plot.use_seed 与 PlayerTool 左键路径均覆盖；每个场景 RunState.reset_run() 并显式选槽。

const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")
const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
const GUIDE_SCENE := preload("res://Scenes/Props/GuideNPC.tscn")

## 玩家站在地面高度（胶囊中心 y≈0.9，与 Level01 一致），保证交互距离/最近对象判定贴近真实游玩。
const PLAYER_HOME := Vector3(0.0, 0.9, 0.0)
const GUIDE_POS := Vector3(0.0, 0.0, 0.6)
const PLOT_POS := Vector3(0.0, 0.0, 1.2)
const EMPTY_PROMPT := "空地：选中种子后按左键种植"
const FULL_HARVEST_TOAST := "物品栏已满（5/5），无法收获（先丢弃或交付一件物品）"
const CARROT_PLANT_TOAST := "种下 胡萝卜（10 秒成熟；5 秒窗口内可早收 45 金，否则变异）"
const PUMPKIN_PLANT_TOAST := "种下 南瓜（15 秒成熟；未成熟时选中胡萝卜种子按左键可套种）"
const CARROT_HARVEST_TOAST := "提前收割 胡萝卜：价值 45 金（已放入物品栏）"
const PUMPKIN_HARVEST_TOAST_CARE80 := "收获 南瓜：价值 82 金 · 品质 80（已放入物品栏）"
const CO_PLANT_TOAST := "套种胡萝卜成功：混种后不可收获，成熟将直接异变为强化萝卜怪"

var _failed: bool = false
var _hud: Node = null
var _player: Node3D = null
var _player_tool: Node = null
var _guide: Node3D = null
var _plots: Array[Node] = []
var _harvest_count: int = 0
var _harvest_gold: int = 0
var _harvest_care: int = -1


func _ready() -> void:
	_hud = HUD_SCENE.instantiate()
	add_child(_hud)
	_player = PLAYER_SCENE.instantiate() as Node3D
	add_child(_player)
	_player.global_position = PLAYER_HOME
	_player.set_physics_process(false)
	_player_tool = _player.get_node("PlayerTool")
	_guide = GUIDE_SCENE.instantiate() as Node3D
	add_child(_guide)
	_guide.global_position = GUIDE_POS

	_test_empty_plot_and_e_only()
	_test_plant_water_fertilize_and_harvest_into_inventory()
	_test_full_inventory_keeps_crop()
	_test_co_plant_flow()
	_test_direct_use_seed_rejections()
	_test_left_click_edge_cases()

	_cleanup()
	print("[m2_plot_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


# ================================================================ 1) 空地提示 / E 只收获 / 左键种植

func _test_empty_plot_and_e_only() -> void:
	_fresh_run(["carrot_seed", "carrot_seed"])
	var plot := _new_plot()
	RunState.select_slot(0)

	var prompt_empty: String = str(plot.get_prompt(null))
	_expect_str("empty plot prompt (D-025)", prompt_empty, EMPTY_PROMPT)
	_expect_bool("empty prompt drops old E plant hint", not prompt_empty.contains("按 E 种下"), true)

	# E 空地：不种植、不消耗、不改状态，只提示空地文案
	_clear_toast()
	plot.interact(_player)
	_expect_int("E on empty consumes no seed", RunState.get_item_count("carrot_seed"), 2)
	_expect_str("E on empty keeps prompt", str(plot.get_prompt(null)), EMPTY_PROMPT)
	_expect_str("E on empty toast = prompt", _toast(), EMPTY_PROMPT)

	# 左键入口（PlayerTool.debug_use_tool）种植：选中 slot0 胡萝卜种子被消耗，自动选中下一非空槽 slot1
	var used: bool = bool(_player_tool.call("debug_use_tool"))
	_expect_bool("left click uses selected seed", used, true)
	_expect_int("left click consumes 1 carrot seed", RunState.get_item_count("carrot_seed"), 1)
	_expect_bool("planted seed slot cleared", RunState.get_slot(0).is_empty(), true)
	_expect_int("auto select next non-empty slot after plant", RunState.get_selected_slot(), 1)
	_expect_str("plant carrot toast (D-025)", _toast(), CARROT_PLANT_TOAST)
	var planted_prompt: String = str(plot.get_prompt(null))
	_expect_contains("planted carrot prompt", planted_prompt, "胡萝卜")
	_expect_contains("planted prompt keeps E harvest hint", planted_prompt, "成熟后按 E 收获")
	_expect_bool("planted prompt drops old E plant", not planted_prompt.contains("按 E 种下"), true)

	# E 发芽中：不收获、不种植、不消耗；只提示当前状态
	_clear_toast()
	plot.interact(_player)
	_expect_str("E while growing toast = prompt", _toast(), planted_prompt)
	_expect_int("E while growing consumes no seed", RunState.get_item_count("carrot_seed"), 1)
	_expect_str("E while growing keeps prompt", str(plot.get_prompt(null)), planted_prompt)
	_expect_str("E while growing keeps empty toast", _toast(), planted_prompt)


# ================================================================ 2) 浇水 / 施肥（选中+消耗）/ 成熟 E 收获入栏 / F 交付才加金币

func _test_plant_water_fertilize_and_harvest_into_inventory() -> void:
	_fresh_run(["carrot_seed", "carrot_seed", "fertilizer", "fertilizer"])
	_harvest_count = 0
	_harvest_gold = 0
	_harvest_care = -1
	var plot := _new_plot()
	RunState.select_slot(0)

	# 左键种植（自动选中 slot1 胡萝卜种子）
	_player_tool.call("debug_use_tool")
	_expect_int("plant consumes first seed", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("selected after plant", RunState.get_selected_slot(), 1)

	# 浇水直接调用 plot.water_crop：不消耗任何物品
	_expect_str("water first", plot.water_crop(), "浇水 +1 格（1/1）")
	_expect_str("water capped", plot.water_crop(), "水量已够（1/1）")
	_expect_int("water consumes nothing", RunState.get_item_count("carrot_seed") + RunState.get_item_count("fertilizer"), 3)

	# 未选中肥料时施肥失败且不消耗
	_expect_str("fertilize without fertilizer selected", plot.fertilize_crop(), "现在不能施肥")
	_expect_int("failed fertilize keeps 2 fertilizers", RunState.get_item_count("fertilizer"), 2)

	# 选中肥料（slot2）后施肥成功 → 消耗 1 个并自动选中下一非空槽 slot3（肥料）
	RunState.select_slot(2)
	_expect_str("fertilize 1", plot.fertilize_crop(), "施肥 +15 品质（1/2）")
	_expect_int("fertilize 1 consumed one", RunState.get_item_count("fertilizer"), 1)
	_expect_int("fertilize 1 auto selects next fertilizer", RunState.get_selected_slot(), 3)
	_expect_str("fertilize 2", plot.fertilize_crop(), "施肥 +15 品质（2/2）")
	_expect_int("fertilize 2 consumed last", RunState.get_item_count("fertilizer"), 0)
	_expect_int("fertilize 2 auto selects next non-empty", RunState.get_selected_slot(), 1)

	# 第三次：已达上限；此时选中的不是肥料也先报上限；不再消耗
	_expect_str("fertilize capped", plot.fertilize_crop(), "施肥已达上限（2/2）")
	_expect_int("capped fertilize keeps fertilizer count 0", RunState.get_item_count("fertilizer"), 0)

	# 状态/提示：新口径
	var status: String = str(plot.get_crop_status_text())
	_expect_contains("status water", status, "水 1/1")
	_expect_contains("status fertilize", status, "肥 2/2")
	_expect_contains("status carrot", status, "胡萝卜")

	# 到 11s：成熟窗口内
	plot.debug_advance(11.0)
	plot.call("_clear_pests")
	var mature_prompt: String = str(plot.get_prompt(null))
	_expect_contains("mature carrot prompt", mature_prompt, "成熟可收割")
	_expect_contains("mature carrot prompt E harvest", mature_prompt, "按 E 收获")
	_expect_contains("mature carrot prompt value", mature_prompt, "价值 45 金")
	_expect_bool("mature prompt drops old E plant", not mature_prompt.contains("按 E 种下"), true)

	# E 收获入物品栏（不加金币）：先入第一个空槽 slot0；不改变当前选中槽（slot1 种子）
	var gold_before: int = RunState.gold
	_clear_toast()
	plot.interact(_player)
	_expect_int("harvest adds no gold", RunState.gold, gold_before)
	_expect_int("harvest carrot count", RunState.get_item_count("carrot"), 1)
	_expect_int("harvest did not consume selected seed", RunState.get_item_count("carrot_seed"), 1)
	var carrot_slot: Dictionary = RunState.get_slot(0)
	_expect_str("harvested carrot item id", str(carrot_slot.get("item_id", "")), "carrot")
	_expect_str("harvested carrot name", str(carrot_slot.get("name", "")), "胡萝卜")
	_expect_int("harvested carrot value", int(carrot_slot.get("value", -1)), 45)
	_expect_int("harvest keeps selected slot", RunState.get_selected_slot(), 1)
	_expect_int("harvested signal count", _harvest_count, 1)
	_expect_int("harvested signal gold", _harvest_gold, 45)
	_expect_int("harvested signal care (water+2fert+no pest)", _harvest_care, 100)
	_expect_str("harvest toast (D-025)", _toast(), CARROT_HARVEST_TOAST)
	_expect_str("plot cleared prompt after harvest", str(plot.get_prompt(null)), EMPTY_PROMPT)
	_expect_bool("plot cleared status after harvest", str(plot.get_crop_status_text()).is_empty(), true)

	# F 交付才加金币：选中刚收获的胡萝卜 → PlayerTool.debug_deliver（阿豆在 2.8m 内）
	RunState.select_slot(0)
	var delivered: bool = bool(_player_tool.call("debug_deliver"))
	_expect_bool("F deliver handled", delivered, true)
	_expect_int("F delivery adds carrot value to gold", RunState.gold, gold_before + 45)
	_expect_bool("delivered carrot removed from inventory", RunState.get_slot(0).is_empty(), true)
	_expect_int("F delivery auto selects next non-empty", RunState.get_selected_slot(), 1)
	_expect_str("F delivery toast", _toast(), "交付 胡萝卜：+45 金（当前金币 45）")
	_expect_bool("F delivery does not pause", get_tree().paused, false)


# ================================================================ 3) 满格 E 收获被拒绝、作物保持；腾格后可再收获

func _test_full_inventory_keeps_crop() -> void:
	_fresh_run(["carrot_seed", "pitchfork", "watering_can", "fertilizer", "medkit"])
	_harvest_count = 0
	var plot := _new_plot()
	RunState.select_slot(0)
	var used: bool = bool(_player_tool.call("debug_use_tool"))
	_expect_bool("left click plants carrot", used, true)
	_expect_bool("seed consumed leaves one free slot", RunState.has_free_slot(), true)
	_expect_int("selected after planting pitchfork", RunState.get_selected_slot(), 1)

	# 用蘑菇把最后一个空槽填满 → 5/5
	RunState.add_item("mushroom", 20)
	_expect_bool("inventory now full", RunState.has_free_slot(), false)
	_expect_int("mushroom fills first free slot", RunState.find_item_slot("mushroom"), 0)

	_expect_str("water carrot before full check", plot.water_crop(), "浇水 +1 格（1/1）")
	plot.debug_advance(11.0)
	plot.call("_clear_pests")
	_expect_contains("mature before full check", str(plot.get_prompt(null)), "成熟可收割")

	var gold_before: int = RunState.gold
	_clear_toast()
	plot.interact(_player)
	_expect_str("full inventory harvest rejected toast", _toast(), FULL_HARVEST_TOAST)
	_expect_int("full inventory harvest adds no carrot", RunState.get_item_count("carrot"), 0)
	_expect_int("full inventory harvest adds no gold", RunState.gold, gold_before)
	_expect_int("full inventory keeps mushroom", RunState.get_item_count("mushroom"), 1)
	_expect_contains("crop kept after rejected harvest", str(plot.get_prompt(null)), "成熟可收割")
	_expect_contains("crop status kept after rejected harvest", str(plot.get_crop_status_text()), "胡萝卜")
	_expect_str("no harvested signal on rejected harvest", str(_harvest_count), "0")

	# 丢弃/交付一件物品腾出空槽（移除 slot0 蘑菇；当前选中 slot1 不受影响）
	var removed: Dictionary = RunState.remove_item_at(0)
	_expect_str("removed mushroom for free slot", str(removed.get("item_id", "")), "mushroom")
	_expect_bool("inventory has free slot again", RunState.has_free_slot(), true)
	_expect_int("removing unselected slot keeps selection", RunState.get_selected_slot(), 1)

	_clear_toast()
	plot.interact(_player)
	_expect_int("harvest succeeds after free slot", RunState.get_item_count("carrot"), 1)
	_expect_str("carrot placed into freed slot", str(RunState.get_slot(0).get("item_id", "")), "carrot")
	_expect_int("carrot value 45", int(RunState.get_slot(0).get("value", -1)), 45)
	_expect_int("still no direct gold on harvest", RunState.gold, gold_before)
	_expect_str("harvest toast after freeing slot", _toast(), CARROT_HARVEST_TOAST)
	_expect_str("plot cleared after retry", str(plot.get_prompt(null)), EMPTY_PROMPT)


# ================================================================ 4) 套种全流程（直接 use_seed 种南瓜 + 左键套种 + 强化核心 E 拾取）

func _test_co_plant_flow() -> void:
	_fresh_run(["pumpkin_seed", "carrot_seed", "pumpkin_seed", "carrot_seed", "fertilizer"])
	var plot := _new_plot()
	RunState.select_slot(0)

	# 直接调用 Plot.use_seed 种南瓜：成功才消耗并自动选下一非空 slot1 胡萝卜种子
	var plant_text: String = str(plot.use_seed("pumpkin_seed"))
	_expect_str("use_seed plants pumpkin", plant_text, PUMPKIN_PLANT_TOAST)
	_expect_int("pumpkin seed consumed", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_int("selected after pumpkin plant", RunState.get_selected_slot(), 1)
	_expect_contains("growing pumpkin prompt suffix with carrot selected", str(plot.get_prompt(null)), "左键套种胡萝卜")

	# 选中南瓜种子：提示改为“选中胡萝卜种子按左键可套种”；南瓜不能叠种南瓜（不消耗）
	RunState.select_slot(2)
	_expect_contains("growing pumpkin prompt suffix without carrot", str(plot.get_prompt(null)), "选中胡萝卜种子按左键可套种")
	_expect_str("pumpkin on pumpkin rejected", str(plot.use_seed("pumpkin_seed")), "南瓜不能叠种南瓜（选中胡萝卜种子按左键可套种）")
	_expect_int("failed pumpkin stack keeps seed", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_bool("pumpkin plot still not mixed", bool(plot.get_visual_state()["mixed"]), false)

	# 参数与当前选中不一致：拒绝且不消耗
	RunState.select_slot(1)
	_expect_str("use_seed mismatch rejected", str(plot.use_seed("pumpkin_seed")), "现在不能种植")
	_expect_int("mismatch keeps carrot seeds", RunState.get_item_count("carrot_seed"), 2)

	# 补 1 个肥料到空槽 slot0；浇水 + 2 次施肥（选肥料后成功才消耗；自动选槽跨回绕）
	var fertilizer_slot: int = RunState.add_item("fertilizer")
	_expect_int("extra fertilizer into slot0", fertilizer_slot, 0)
	_expect_str("water pumpkin", plot.water_crop(), "浇水 +1 格（1/1）")
	RunState.select_slot(4)
	_expect_str("fert pumpkin 1", plot.fertilize_crop(), "施肥 +15 品质（1/2）")
	_expect_int("fert 1 consumed one fertilizer", RunState.get_item_count("fertilizer"), 1)
	_expect_int("fert 1 auto selects wrapped slot0", RunState.get_selected_slot(), 0)
	_expect_str("fert pumpkin 2", plot.fertilize_crop(), "施肥 +15 品质（2/2）")
	_expect_int("fert 2 consumed last fertilizer", RunState.get_item_count("fertilizer"), 0)
	_expect_int("fert 2 auto selects next non-empty carrot seed", RunState.get_selected_slot(), 1)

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
	var progress_before: float = float(before["progress"])
	_expect_bool("progress advanced before co-plant", progress_before > 0.3, true)

	# 左键套种：选中 slot1 胡萝卜种子 → PlayerTool 左键 → Plot.use_seed → 消耗 1 个胡萝卜种子
	_expect_int("selected carrot seed before co-plant", RunState.get_selected_slot(), 1)
	_expect_contains("prompt advertises left click co-plant", str(plot.get_prompt(null)), "左键套种胡萝卜")
	_clear_toast()
	var used: bool = bool(_player_tool.call("debug_use_tool"))
	_expect_bool("left click co-plant handled", used, true)
	_expect_int("co-plant consumes 1 carrot seed", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("co-plant keeps pumpkin seed", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_str("co-plant toast (D-025)", _toast(), CO_PLANT_TOAST)
	_expect_int("co-plant auto selects next non-empty", RunState.get_selected_slot(), 2)
	var after: Dictionary = plot.get_visual_state()
	_expect_bool("after co-plant mixed", bool(after["mixed"]), true)
	_expect_str("crop id stays pumpkin", str(after["crop_id"]), "pumpkin")
	_expect_bool("co-plant keeps progress", is_equal_approx(float(after["progress"]), progress_before), true)
	# 混种后两株都显示（等两帧让视觉层读到 mixed 状态）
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
	_expect_str("mixed second water rejected", plot.water_crop(), "水量已够（1/1）")
	_expect_str("mixed third fert rejected", plot.fertilize_crop(), "施肥已达上限（2/2）")
	var mixed_prompt: String = str(plot.get_prompt(null))
	_expect_contains("mixed prompt", mixed_prompt, "混种")
	_expect_contains("mixed prompt elite", mixed_prompt, "强化萝卜怪")
	_expect_contains("mixed prompt no harvest", mixed_prompt, "不可采收")

	# 成长中混种体 E 无效（只提示）；不种植、不收获、不加金币
	var gold_before: int = RunState.gold
	_clear_toast()
	plot.interact(_player)
	_expect_contains("mixed E during growing only toasts", _toast(), "混种")
	_expect_contains("mixed E growing toast no harvest", _toast(), "不可采收")
	_expect_int("mixed E growing adds no gold", RunState.gold, gold_before)
	_expect_int("mixed E growing adds no crop item", RunState.get_item_count("carrot") + RunState.get_item_count("pumpkin"), 0)
	_expect_state("mixed still growing after E", crop, CropGrowth.State.GROWING)

	# 混种体上再次 use_seed（选中胡萝卜种子）→ 拒绝且不消耗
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
	plot.interact(_player)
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
	_expect_contains("mixed monster prompt", str(plot.get_prompt(null)), "强化萝卜怪 HP 200（用武器击败）")
	var elite: Node = _find_monster(plot)
	_expect_bool("elite monster spawned for plot", elite != null, true)
	if elite != null:
		_expect_str("elite monster kind", str(elite.get("kind")), "carrot_monster_elite")
		_expect_int("elite monster hp", int(elite.call("get_hp")), 200)
		_expect_int("elite monster max hp", int(elite.call("get_max_hp")), 200)
		_expect_contains("elite spawn toast", _toast(), "强化萝卜怪")
		_expect_contains("elite spawn toast core", _toast(), "强化核心")
		# 强化怪数值表（只读脚本常量）
		var stats := _monster_stats()
		var elite_stats: Dictionary = stats.get("carrot_monster_elite", {})
		_expect_int("elite stats damage 20", int(elite_stats.get("damage", -1)), 20)
		_expect_float("elite stats speed 2.6", float(elite_stats.get("speed", -1.0)), 2.6, 0.001)
		_expect_float("elite stats attack range 1.5", float(elite_stats.get("attack_range", -1.0)), 1.5, 0.001)
		_expect_float("elite stats cooldown 1.0", float(elite_stats.get("attack_cooldown", -1.0)), 1.0, 0.001)
		_expect_float("elite stats knockback 0", float(elite_stats.get("knockback", -1.0)), 0.0, 0.001)

		# 击杀：掉强化核心（基础 300，care 100 → 450），地块清空并清除混种标记；不直接加金币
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
			_expect_int("elite core value care100 = 450", int(core.get("value")), 450)
			_expect_contains("elite kill toast core", _toast(), "强化核心")
			_expect_str("elite core prompt (E pickup)", str(core.call("get_prompt", _player)), "按 E 拾取 强化核心（价值 450 金）")
			# E 拾取（核心不再自动入包）：进物品栏第一个空槽 slot0、保留价值、置强化核心标记
			_clear_toast()
			core.call("interact", _player)
			_expect_int("elite core picked via E", RunState.get_item_count("elite_core"), 1)
			var elite_slot: Dictionary = RunState.get_slot(0)
			_expect_str("elite core item id", str(elite_slot.get("item_id", "")), "elite_core")
			_expect_int("elite core kept value 450", int(elite_slot.get("value", -1)), 450)
			_expect_str("elite core pickup toast", _toast(), "拾取 强化核心（价值 450 金）")
			_expect_bool("elite core sets guide flag", RunState.guide_elite_core_obtained, true)
			_expect_int("guide group 3 after elite core", RunState.get_guide_group(), 3)
			_expect_int("pickup keeps selected slot", RunState.get_selected_slot(), 2)
			await get_tree().process_frame
			await get_tree().process_frame
			_expect_int("cores group empty after pickup", get_tree().get_nodes_in_group("cores").size(), 0)

	# 普通胡萝卜 → 基础核心（基础 100；水达标 + 无虫 care 80 → 136）
	_fresh_run(["carrot_seed"])
	var normal_plot := _new_plot()
	RunState.select_slot(0)
	_expect_str("use_seed plants carrot", str(normal_plot.use_seed("carrot_seed")), CARROT_PLANT_TOAST)
	_expect_str("water carrot for care80", normal_plot.water_crop(), "浇水 +1 格（1/1）")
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


# ================================================================ 5) 直接 Plot.use_seed 失败分支 / 成熟后拒绝 / 南瓜成熟收获 / 左键种南瓜

func _test_direct_use_seed_rejections() -> void:
	# 霸主种子对普通地块：拒绝且不消耗
	_fresh_run(["boss_seed", "carrot_seed", "carrot_seed", "pumpkin_seed"])
	var plot := _new_plot()
	RunState.select_slot(0)
	_expect_str("boss seed on normal plot rejected", str(plot.use_seed("boss_seed")), "霸主种子只能在霸主南瓜地使用（靠近霸主南瓜地后选中按左键）")
	_expect_int("rejected boss seed keeps item", RunState.get_item_count("boss_seed"), 1)
	_expect_str("rejected boss seed keeps empty prompt", str(plot.get_prompt(null)), EMPTY_PROMPT)

	# 直接 use_seed 种胡萝卜（slot1）；自动选中 slot2 胡萝卜种子
	RunState.select_slot(1)
	_expect_str("use_seed plants carrot", str(plot.use_seed("carrot_seed")), CARROT_PLANT_TOAST)
	_expect_int("carrot seed consumed by use_seed", RunState.get_item_count("carrot_seed"), 1)
	_expect_int("selected after carrot plant", RunState.get_selected_slot(), 2)
	_expect_contains("carrot prompt after use_seed", str(plot.get_prompt(null)), "胡萝卜")

	# 胡萝卜未成熟：叠种胡萝卜 / 改种南瓜 均拒绝且不消耗
	_expect_str("carrot on carrot rejected", str(plot.use_seed("carrot_seed")), "胡萝卜不能叠种胡萝卜")
	_expect_int("carrot on carrot keeps seed", RunState.get_item_count("carrot_seed"), 1)
	RunState.select_slot(3)
	_expect_str("pumpkin on carrot rejected", str(plot.use_seed("pumpkin_seed")), "只能先种南瓜，再在南瓜未成熟时套种胡萝卜")
	_expect_int("pumpkin on carrot keeps seed", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_bool("carrot plot still not mixed", bool(plot.get_visual_state()["mixed"]), false)

	# 成熟胡萝卜：任何普通种子都拒绝；E 才收获
	_expect_str("water carrot for 10s maturity", plot.water_crop(), "浇水 +1 格（1/1）")
	plot.debug_advance(10.2)
	plot.call("_clear_pests")
	_expect_contains("mature carrot prompt before seed", str(plot.get_prompt(null)), "按 E 收获（价值 45 金）")
	RunState.select_slot(2)
	_expect_str("carrot seed on mature carrot rejected", str(plot.use_seed("carrot_seed")), "胡萝卜已成熟，按 E 收获")
	_expect_int("mature carrot keeps seed", RunState.get_item_count("carrot_seed"), 1)
	RunState.select_slot(3)
	_expect_str("pumpkin seed on mature carrot rejected", str(plot.use_seed("pumpkin_seed")), "胡萝卜已成熟，按 E 收获")
	_expect_int("mature carrot keeps pumpkin seed", RunState.get_item_count("pumpkin_seed"), 1)

	var gold_before: int = RunState.gold
	_clear_toast()
	plot.interact(_player)
	_expect_int("mature carrot E harvest adds no gold", RunState.gold, gold_before)
	_expect_int("mature carrot E harvest into inventory", RunState.get_item_count("carrot"), 1)
	# 空槽 slot1（种植消耗后腾出）先入栏；当前选中 slot3 不变
	_expect_str("carrot goes to first free slot", str(RunState.get_slot(1).get("item_id", "")), "carrot")
	_expect_int("carrot value 45 in inventory", int(RunState.get_slot(1).get("value", -1)), 45)
	_expect_int("harvest keeps selected slot for seeds", RunState.get_selected_slot(), 3)
	_expect_str("carrot harvest toast", _toast(), CARROT_HARVEST_TOAST)
	_expect_str("plot empty after carrot harvest", str(plot.get_prompt(null)), EMPTY_PROMPT)

	# E 空地不再种植：选中 slot2 胡萝卜种子后按 E 也不消耗、不种
	RunState.select_slot(2)
	_clear_toast()
	plot.interact(_player)
	_expect_int("E on empty with carrot seed selected consumes nothing", RunState.get_item_count("carrot_seed"), 1)
	_expect_str("E on empty toast is empty-plot prompt", _toast(), EMPTY_PROMPT)
	_expect_str("plot stays empty after E", str(plot.get_prompt(null)), EMPTY_PROMPT)

	# 南瓜：左键种下（PlayerTool 路径）→ 浇水 → 成熟 → 拒绝套种种子 → E 收获入栏
	_fresh_run(["pumpkin_seed", "carrot_seed"])
	var pumpkin_plot := _new_plot()
	RunState.select_slot(0)
	_clear_toast()
	var used: bool = bool(_player_tool.call("debug_use_tool"))
	_expect_bool("left click plants pumpkin", used, true)
	_expect_str("pumpkin plant toast via left click", _toast(), PUMPKIN_PLANT_TOAST)
	_expect_int("pumpkin seed consumed", RunState.get_item_count("pumpkin_seed"), 0)
	_expect_int("selected after pumpkin plant", RunState.get_selected_slot(), 1)
	_expect_contains("growing pumpkin prompt with carrot selected", str(pumpkin_plot.get_prompt(null)), "左键套种胡萝卜")
	_expect_str("water pumpkin", pumpkin_plot.water_crop(), "浇水 +1 格（1/1）")
	pumpkin_plot.debug_advance(15.2)
	pumpkin_plot.call("_clear_pests")
	var pumpkin_crop := pumpkin_plot.get("_crop") as CropGrowth
	_expect_state("pumpkin mature (never mutates)", pumpkin_crop, CropGrowth.State.MATURE)
	var mature_prompt: String = str(pumpkin_plot.get_prompt(null))
	_expect_str("mature pumpkin prompt (D-025)", mature_prompt, "南瓜：成熟可收获 100%  按 E 收获（品质 80，价值 82 金）")
	_expect_bool("mature pumpkin prompt drops co-plant suffix", not mature_prompt.contains("套种"), true)
	_expect_bool("mature pumpkin prompt drops old E plant", not mature_prompt.contains("按 E 种下"), true)
	_expect_contains("mature pumpkin status harvest", str(pumpkin_plot.get_crop_status_text()), "可收获（品质 80，价值 82 金）")
	_expect_bool("mature pumpkin status drops old wording", not str(pumpkin_plot.get_crop_status_text()).contains("按品质结算"), true)
	# 成熟南瓜 + 选中胡萝卜种子 → 拒绝套种且不消耗
	_expect_str("carrot seed on mature pumpkin rejected", str(pumpkin_plot.use_seed("carrot_seed")), "南瓜已成熟，按 E 收获")
	_expect_int("mature pumpkin keeps carrot seed", RunState.get_item_count("carrot_seed"), 1)

	gold_before = RunState.gold
	_clear_toast()
	pumpkin_plot.interact(_player)
	_expect_int("pumpkin E harvest adds no gold", RunState.gold, gold_before)
	_expect_int("pumpkin E harvest into inventory", RunState.get_item_count("pumpkin"), 1)
	_expect_str("pumpkin goes to first free slot", str(RunState.get_slot(0).get("item_id", "")), "pumpkin")
	_expect_int("pumpkin value 82 (care80)", int(RunState.get_slot(0).get("value", -1)), 82)
	_expect_int("pumpkin harvest keeps selected slot", RunState.get_selected_slot(), 1)
	_expect_str("pumpkin harvest toast (D-025)", _toast(), PUMPKIN_HARVEST_TOAST_CARE80)
	_expect_str("pumpkin plot empty after harvest", str(pumpkin_plot.get_prompt(null)), EMPTY_PROMPT)
	_expect_bool("pumpkin status empty after harvest", str(pumpkin_plot.get_crop_status_text()).is_empty(), true)

	# 空地浇水/施肥提示（D-025）
	_expect_str("water on empty plot toast", pumpkin_plot.water_crop(), "地块是空的，先选中种子按左键种植")
	_expect_str("fertilize on empty plot toast", pumpkin_plot.fertilize_crop(), "现在不能施肥")

	# 选中非种子（草叉）直接 use_seed：参数与选中不一致 → 拒绝
	_fresh_run(["pitchfork", "carrot_seed"])
	var other_plot := _new_plot()
	RunState.select_slot(0)
	_expect_str("non-seed selected use_seed rejected", str(other_plot.use_seed("carrot_seed")), "现在不能种植")
	_expect_int("non-seed selected keeps carrot seed", RunState.get_item_count("carrot_seed"), 1)
	_expect_bool("non-seed selected plot stays empty", str(other_plot.get_prompt(null)) == EMPTY_PROMPT, true)


# ================================================================ 6) PlayerTool 左键边界：无地块 / 空槽

func _test_left_click_edge_cases() -> void:
	_fresh_run(["carrot_seed"])
	# 已无任何地块：左键种植 → 提示“靠近地块 2.5m 内才能种植”，不消耗
	RunState.select_slot(0)
	_clear_toast()
	var used: bool = bool(_player_tool.call("debug_use_tool"))
	_expect_bool("left click without plot handled", used, true)
	_expect_str("left click without plot toast", _toast(), "靠近地块 2.5m 内才能种植")
	_expect_int("no plot keeps carrot seed", RunState.get_item_count("carrot_seed"), 1)

	# 空槽左键：无动作、无提示、不消耗
	_clear_toast()
	RunState.select_slot(4)
	var noop: bool = bool(_player_tool.call("debug_use_tool"))
	_expect_bool("left click on empty slot returns false", noop, false)
	_expect_str("empty slot left click shows no toast", _toast(), "")
	_expect_bool("empty slot left click keeps seed", str(RunState.get_slot(0).get("item_id", "")) == "carrot_seed", true)
	_expect_int("empty slot left click keeps selection", RunState.get_selected_slot(), 4)
	_expect_int("empty slot left click adds nothing", RunState.get_item_count("carrot_seed"), 1)


# ================================================================ 辅助

func _fresh_run(item_ids: Array) -> void:
	RunState.reset_run()
	_clear_plots()
	for item_id in item_ids:
		RunState.add_item(str(item_id))


func _new_plot(pos: Vector3 = PLOT_POS) -> Node:
	var plot := PLOT_SCENE.instantiate()
	add_child(plot)
	plot.global_position = pos
	_plots.append(plot)
	plot.harvested.connect(_on_harvested)
	return plot


func _clear_plots() -> void:
	for plot in _plots:
		_free_node(plot)
	_plots.clear()
	for node in get_tree().get_nodes_in_group("monsters"):
		_free_node(node)
	for node in get_tree().get_nodes_in_group("cores"):
		_free_node(node)


func _free_node(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()


func _find_monster(plot: Node) -> Node:
	for node in get_tree().get_nodes_in_group("monsters"):
		if node.get("plot") == plot:
			return node
	return null


func _on_harvested(gold: int, care: int) -> void:
	_harvest_count += 1
	_harvest_gold = gold
	_harvest_care = care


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
	_clear_plots()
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
	print("[m2_plot_test] %s %s: state=%s expected=%s" % [
		"OK  " if ok else "FAIL",
		label,
		growth.get_state_label(),
		CropGrowth.State.keys()[expected],
	])


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m2_plot_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m2_plot_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m2_plot_test] %s %s: \"%s\" (expected \"%s\")" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m2_plot_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])


func _expect_float(label: String, actual: float, expected: float, tolerance: float) -> void:
	var ok := absf(actual - expected) <= tolerance
	if not ok:
		_failed = true
	print("[m2_plot_test] %s %s: %.4f (expected %.4f +- %.4f)" % ["OK  " if ok else "FAIL", label, actual, expected, tolerance])
