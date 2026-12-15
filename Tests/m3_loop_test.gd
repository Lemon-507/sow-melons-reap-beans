extends Node
## D-025 端到端经济闭环回归测试（M3）
##
## 运行（唯一日志）：
##   cmd /c "set APPDATA=%CD%\.engine_data&& tools\engine\godot.exe --headless --path . --quit-after 1200 --scene res://Tests/m3_loop_test.tscn --log-file logs\owner_m3_loop_test.log"
##
## D-025 新流程闭环（一局连续运行，不中途 reset；对照 Tests/_tmp/D025_TEST_PLAN.md §4）：
##   初始 0 金 / 5 空 / 无工具 → 采 3 朵蘑菇（真实 Mushroom 节点 + InteractionComponent E）→
##   F 在阿豆旁逐朵交付（PlayerTool.debug_deliver）卖钱 60 金 → 买草叉 20 / 喷壶 20 / 胡萝卜种子 20 →
##   选中种子左键种植（PlayerTool）→ 选中喷壶左键浇水 → 成熟后 E 收获（InteractionComponent，真实地块节点）→
##   胡萝卜入物品栏（45 金，不直接加金币）→ F 交付 → 45 金 →
##   买种子 → 不浇水/浇水后长成萝卜怪 → 击杀掉基础核心（不再自动入包，E 拾取；水达标 care 80 → 136）→
##   解锁南瓜种子（组 2）→ 卖核心 136 金（解锁不撤销）→ 3 轮南瓜：买种子/种/浇水/E 收获 82 金/F 交付 →
##   再种胡萝卜养怪拿基础核心（留着买步枪）→ 采 1 朵蘑菇补足金币 → 步枪 300 金 + 消耗物品栏内基础核心 →
##   剩余金币 17；霸主种子仍锁定（未获得强化核心）。
## 数值断言用确定性路径：浇水达标 + 怪物出现自动清虫（care 80）；南瓜收获 82 金；胡萝卜 45 金；蘑菇 20 金。
## 混合使用真实节点（Mushroom / Plot / GuideNPC / Player / HUD）与 RunState / PlayerTool，不依赖任何旧库存 API。

const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")
const MUSHROOM_SCENE := preload("res://Scenes/Props/Mushroom.tscn")
const GUIDE_NPC_SCENE := preload("res://Scenes/Props/GuideNPC.tscn")
const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")

## 玩家站在地面高度（胶囊中心 y≈0.9，与 Level01 一致）；地块在正前方 1.3m；
## 阿豆在远处 (8,0,8)，交付时把玩家移到 1.2m 内（F 由 PlayerTool 按距离直接交给阿豆）。
const PLAYER_HOME := Vector3(0.0, 0.9, 0.0)
const GUIDE_POS := Vector3(8.0, 0.0, 8.0)
const GUIDE_NEAR := Vector3(8.0, 0.9, 7.2)
const PLOT_POS := Vector3(0.0, 0.0, 1.3)
const MUSHROOM_POS := Vector3(0.0, 0.05, 1.2)
const EMPTY_PROMPT := "空地：选中种子后按左键种植"
const CARROT_PLANT_TOAST := "种下 胡萝卜（10 秒成熟；5 秒窗口内可早收 45 金，否则变异）"
const PUMPKIN_PLANT_TOAST := "种下 南瓜（15 秒成熟；未成熟时选中胡萝卜种子按左键可套种）"
const CARROT_HARVEST_TOAST := "提前收割 胡萝卜：价值 45 金（已放入物品栏）"
const PUMPKIN_HARVEST_TOAST_CARE80 := "收获 南瓜：价值 82 金 · 品质 80（已放入物品栏）"
const RIFLE_NEEDS_CORE := "需要 1 个基础核心（放在物品栏内）才能购买步枪"

var _failed: bool = false
var _hud: Node = null
var _player: Node3D = null
var _player_tool: Node = null
var _interaction: Node = null
var _guide: Node3D = null
var _plot: Node = null
var _mushrooms: Array[Node] = []


func _ready() -> void:
	_hud = HUD_SCENE.instantiate()
	add_child(_hud)
	_player = PLAYER_SCENE.instantiate() as Node3D
	add_child(_player)
	_player.global_position = PLAYER_HOME
	_player.set_physics_process(false)
	_player_tool = _player.get_node("PlayerTool")
	_interaction = _player.get_node("Interaction")
	_guide = GUIDE_NPC_SCENE.instantiate() as Node3D
	add_child(_guide)
	_guide.global_position = GUIDE_POS

	await _test_full_loop()

	_cleanup()
	print("[m3_loop_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


func _test_full_loop() -> void:
	RunState.reset_run()
	# ---- 0) 初始：0 金 / 5 空 / 无工具 / 组 0 / 无核心 ----
	_expect_int("initial gold 0", RunState.gold, 0)
	_expect_int("initial hp 100", RunState.hp, 100)
	_expect_bool("initial 5 empty slots", RunState.has_free_slot() and RunState.get_selected_item().is_empty(), true)
	_expect_bool("initial selected slot 0", RunState.get_selected_slot() == 0, true)
	_expect_int("initial no tools", RunState.get_item_count("pitchfork") + RunState.get_item_count("watering_can") + RunState.get_item_count("pistol") + RunState.get_item_count("rifle"), 0)
	_expect_bool("initial guide group 0", RunState.get_guide_group() == 0, true)
	_expect_bool("initial mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_bool("rifle blocked before core", RunState.buy_item("rifle") == RIFLE_NEEDS_CORE, true)
	_expect_int("rifle rejection keeps gold 0", RunState.gold, 0)

	# ---- 1) 采蘑菇（真实节点 + E）：3 朵 → 物品栏；F 交付卖钱 60 ----
	_mushrooms.append(_spawn_mushroom(Vector3(0.0, 0.05, 1.2)))
	_mushrooms.append(_spawn_mushroom(Vector3(-0.7, 0.05, 1.2)))
	_mushrooms.append(_spawn_mushroom(Vector3(0.7, 0.05, 1.2)))
	await _wait_physics(3)
	_expect_int("three mushrooms spawned", get_tree().get_nodes_in_group("mushrooms").size(), 3)
	for pick in range(3):
		_clear_toast()
		_e_interact()
		_expect_int("mushroom E pickup %d" % (pick + 1), RunState.get_item_count("mushroom"), pick + 1)
		await _wait_physics(2)
	_expect_int("all mushrooms picked", get_tree().get_nodes_in_group("mushrooms").size(), 0)
	_expect_str("mushroom pickup toast", _toast(), "拾取 蘑菇（价值 20 金）")
	_expect_int("mushrooms occupy slots 0..2", RunState.find_item_slot("mushroom"), 0)
	_expect_int("mushroom value 20 in slot0", int(RunState.get_slot(0).get("value", -1)), 20)
	_expect_int("no gold from picking mushrooms", RunState.gold, 0)

	# F 交付（阿豆在 2.8m 内）：逐朵交付，自动选槽；首次卖蘑菇 → 组 1
	_expect_bool("F deliver mushroom 1 handled", _deliver_at_guide(0), true)
	_expect_int("gold after mushroom F 1", RunState.gold, 20)
	_expect_str("F mushroom 1 toast", _toast(), "交付 蘑菇：+20 金（当前金币 20）")
	_expect_int("auto-select after mushroom 1", RunState.get_selected_slot(), 1)
	_expect_bool("mushroom delivery sets flag", RunState.guide_mushroom_delivered, true)
	_expect_int("guide group 1 after first mushroom", RunState.get_guide_group(), 1)
	_expect_bool("F deliver mushroom 2 handled", _deliver_at_guide(1), true)
	_expect_int("gold after mushroom F 2", RunState.gold, 40)
	_expect_str("F mushroom 2 toast", _toast(), "交付 蘑菇：+20 金（当前金币 40）")
	_expect_int("auto-select after mushroom 2", RunState.get_selected_slot(), 2)
	_expect_bool("F deliver mushroom 3 handled", _deliver_at_guide(2), true)
	_expect_int("gold after mushroom F 3", RunState.gold, 60)
	_expect_str("F mushroom 3 toast", _toast(), "交付 蘑菇：+20 金（当前金币 60）")
	_expect_int("auto-select stays on emptied slot 2", RunState.get_selected_slot(), 2)
	_expect_bool("inventory empty after selling mushrooms", RunState.get_selected_item().is_empty() and RunState.has_free_slot(), true)
	_expect_int("mushroom count 0 after F", RunState.get_item_count("mushroom"), 0)
	_expect_bool("F delivery keeps game unpaused", get_tree().paused, false)

	# ---- 2) 买草叉/喷壶/胡萝卜种子 → 左键种植 → 左键浇水 → E 收获 → F 交付 ----
	_expect_str("buy pitchfork", RunState.buy_item("pitchfork"), "")
	_expect_int("gold after pitchfork", RunState.gold, 40)
	_expect_int("pitchfork auto selected slot 0", RunState.get_selected_slot(), 0)
	_expect_str("buy watering can", RunState.buy_item("watering_can"), "")
	_expect_int("gold after watering can", RunState.gold, 20)
	_expect_int("watering can auto selected slot 1", RunState.get_selected_slot(), 1)
	_expect_str("buy carrot seed", RunState.buy_item("carrot_seed"), "")
	_expect_int("gold after carrot seed", RunState.gold, 0)
	_expect_int("carrot seed auto selected slot 2", RunState.get_selected_slot(), 2)
	_expect_int("inventory has 3 tools/seeds", RunState.get_item_count("pitchfork") + RunState.get_item_count("watering_can") + RunState.get_item_count("carrot_seed"), 3)

	_plot = PLOT_SCENE.instantiate()
	add_child(_plot)
	_plot.global_position = PLOT_POS
	await _wait_physics(2)
	_expect_str("empty plot prompt", str(_plot.get_prompt(null)), EMPTY_PROMPT)

	# 选中胡萝卜种子（slot2）左键种植：消耗种子、自动选下一非空槽 slot0 草叉
	_clear_toast()
	_expect_bool("left click plants carrot", _left_click(), true)
	_expect_str("carrot plant toast", _toast(), CARROT_PLANT_TOAST)
	_expect_int("carrot seed consumed", RunState.get_item_count("carrot_seed"), 0)
	_expect_int("auto-select after planting (pitchfork slot0)", RunState.get_selected_slot(), 0)
	_expect_contains("growing carrot prompt", str(_plot.get_prompt(null)), "胡萝卜")

	# 选中喷壶（slot1）左键浇水：不消耗喷壶
	RunState.select_slot(1)
	_clear_toast()
	_expect_bool("left click waters carrot", _left_click(), true)
	_expect_str("water toast (D-033)", _toast(), "浇水成功！")
	_expect_int("watering can not consumed", RunState.get_item_count("watering_can"), 1)
	var first_crop := _plot.get("_crop") as CropGrowth
	_expect_int("carrot water units 1", first_crop.water_units, 1)

	# 成熟（10s）→ E（InteractionComponent 最近可交互 = 地块）收获进物品栏（45，不加金币）
	_advance_clean(_plot, 11.0)
	_expect_contains("mature carrot prompt", str(_plot.get_prompt(null)), "按 E 收获（价值 45 金）")
	_clear_toast()
	_e_interact()
	_expect_int("E harvest adds carrot item", RunState.get_item_count("carrot"), 1)
	_expect_str("carrot item in first free slot 2", str(RunState.get_slot(2).get("item_id", "")), "carrot")
	_expect_int("carrot item value 45", int(RunState.get_slot(2).get("value", -1)), 45)
	_expect_int("harvest adds no direct gold", RunState.gold, 0)
	_expect_str("carrot harvest toast", _toast(), CARROT_HARVEST_TOAST)
	_expect_int("harvest keeps selected watering can", RunState.get_selected_slot(), 1)
	_expect_str("plot cleared after E harvest", str(_plot.get_prompt(null)), EMPTY_PROMPT)

	# F 交付胡萝卜：45 金；只卖作物不置蘑菇标记/组不变（已为 1）
	_expect_bool("F deliver carrot handled", _deliver_at_guide(2), true)
	_expect_int("gold after carrot F", RunState.gold, 45)
	_expect_str("F carrot toast", _toast(), "交付 胡萝卜：+45 金（当前金币 45）")
	_expect_int("auto-select after carrot F (pitchfork slot0)", RunState.get_selected_slot(), 0)
	_expect_int("carrot count 0 after F", RunState.get_item_count("carrot"), 0)
	_expect_bool("selling carrot keeps mushroom flag", RunState.guide_mushroom_delivered, true)
	_expect_int("guide group stays 1 after carrot", RunState.get_guide_group(), 1)

	# ---- 3) 再种胡萝卜养萝卜怪：浇水 → 怪物 → 击杀掉基础核心（E 拾取，136）→ 卖核心 → 解锁南瓜（组 2） ----
	# 核心价值公式断言（保留）：基础 100 / 强化 300；品质倍率 0.8 + care/100×0.7
	_expect_int("core value 100@40 = 108", RunState.core_value(100, 40), 108)
	_expect_int("core value 100@80 = 136", RunState.core_value(100, 80), 136)
	_expect_int("core value 100@100 = 150", RunState.core_value(100, 100), 150)
	_expect_int("core value 300@100 = 450", RunState.core_value(300, 100), 450)
	_expect_bool("quality multiplier 80 = 1.36", is_equal_approx(RunState.quality_multiplier(80), 1.36), true)

	_expect_str("buy carrot seed for monster round", RunState.buy_item("carrot_seed"), "")
	_expect_int("gold after monster-round seed", RunState.gold, 25)
	_expect_int("seed auto selected slot 2", RunState.get_selected_slot(), 2)
	_clear_toast()
	_left_click()
	_expect_str("plant carrot for monster round", _toast(), CARROT_PLANT_TOAST)
	_expect_int("seed consumed (monster round)", RunState.get_item_count("carrot_seed"), 0)
	RunState.select_slot(1)
	_clear_toast()
	_left_click()
	_expect_str("water carrot for care80 (D-033)", _toast(), "浇水成功！")
	_advance_clean(_plot, 20.5)
	var monster: Node = _find_monster(_plot)
	_expect_bool("carrot monster spawned", monster != null, true)
	if monster != null:
		_expect_str("normal monster kind", str(monster.get("kind")), "carrot_monster")
		_expect_int("normal monster hp 30", int(monster.call("get_hp")), 30)
		_clear_toast()
		monster.call("take_damage", 9999)
		_expect_str("plot cleared after monster kill", str(_plot.get_prompt(null)), EMPTY_PROMPT)
		var cores := get_tree().get_nodes_in_group("cores")
		_expect_int("base core dropped", cores.size(), 1)
		_expect_int("core not auto added to inventory", RunState.get_item_count("base_core"), 0)
		_expect_int("kill adds no gold", RunState.gold, 25)
		if cores.size() > 0:
			var core: Node = cores[0]
			_expect_str("dropped core kind normal", str(core.get("kind")), "normal")
			_expect_int("base core value care80 = 136", int(core.get("value")), 136)
			_expect_str("core prompt asks E", str(core.call("get_prompt", _player)), "按 E 拾取 基础核心（价值 136 金）")
			# 等待物理帧：核心不自动吸附/入包（E 才拾取）
			await _wait_physics(4)
			_expect_int("core still not in inventory after frames", RunState.get_item_count("base_core"), 0)
			_expect_bool("core still on ground", is_instance_valid(core) and core.is_in_group("cores"), true)
			# E：InteractionComponent 最近可交互 = 核心（y 更高，比地块近）
			_clear_toast()
			_e_interact()
			_expect_int("E picks up base core", RunState.get_item_count("base_core"), 1)
			_expect_str("base core in slot 2", str(RunState.get_slot(2).get("item_id", "")), "base_core")
			_expect_int("base core kept value 136", int(RunState.get_slot(2).get("value", -1)), 136)
			_expect_str("base core pickup toast", _toast(), "拾取 基础核心（价值 136 金）")
			_expect_bool("base core sets guide flag", RunState.guide_base_core_obtained, true)
			_expect_int("guide group 2 after base core", RunState.get_guide_group(), 2)
			_expect_int("core pickup keeps selected watering can", RunState.get_selected_slot(), 1)
			await _wait_physics(2)
			_expect_int("cores group empty after pickup", get_tree().get_nodes_in_group("cores").size(), 0)
			_expect_int("pickup adds no gold", RunState.gold, 25)

	# 南瓜种子解锁（基础核心曾入栏）；卖核心 136 金（解锁不撤销、组 2 不倒退、不置蘑菇相关变化）
	_expect_bool("pumpkin seed unlocked by base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss seed still locked", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_bool("F deliver base core handled", _deliver_at_guide(2), true)
	_expect_int("gold after base core F", RunState.gold, 161)
	_expect_str("F base core toast", _toast(), "交付 基础核心：+136 金（当前金币 161）")
	_expect_int("auto-select after core F (pitchfork slot0)", RunState.get_selected_slot(), 0)
	_expect_int("base core count 0 after F", RunState.get_item_count("base_core"), 0)
	_expect_bool("pumpkin seed stays unlocked after selling core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss seed stays locked after selling base core", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_int("guide group stays 2 after selling core", RunState.get_guide_group(), 2)

	# ---- 4) 3 轮南瓜：买种子(30) → 左键种/浇水 → 成熟 E 收获 82 → F 交付 82；每轮净 +52 ----
	for cycle in range(3):
		var gold_start: int = RunState.gold
		var label := "pumpkin cycle %d" % (cycle + 1)
		_expect_str(label + " buy seed", RunState.buy_item("pumpkin_seed"), "")
		_expect_int(label + " gold after seed", RunState.gold, gold_start - 30)
		_expect_int(label + " seed auto selected slot 2", RunState.get_selected_slot(), 2)
		_clear_toast()
		_left_click()
		_expect_str(label + " plant toast", _toast(), PUMPKIN_PLANT_TOAST)
		_expect_int(label + " seed consumed", RunState.get_item_count("pumpkin_seed"), 0)
		RunState.select_slot(1)
		_clear_toast()
		_left_click()
		_expect_str(label + " water toast (D-033)", _toast(), "浇水成功！")
		_expect_int(label + " watering can kept", RunState.get_item_count("watering_can"), 1)
		_advance_clean(_plot, 15.2)
		var crop := _plot.get("_crop") as CropGrowth
		_expect_state(label + " mature", crop, CropGrowth.State.MATURE)
		_expect_int(label + " care 80", crop.compute_care_score(), 80)
		_expect_str(label + " mature prompt", str(_plot.get_prompt(null)), "南瓜：成熟可收获 100%  按 E 收获（品质 80，价值 82 金）")
		_clear_toast()
		_e_interact()
		_expect_int(label + " harvest adds pumpkin item", RunState.get_item_count("pumpkin"), 1)
		_expect_str(label + " pumpkin in slot 2", str(RunState.get_slot(2).get("item_id", "")), "pumpkin")
		_expect_int(label + " pumpkin value 82", int(RunState.get_slot(2).get("value", -1)), 82)
		_expect_int(label + " harvest adds no direct gold", RunState.gold, gold_start - 30)
		_expect_str(label + " harvest toast", _toast(), PUMPKIN_HARVEST_TOAST_CARE80)
		_expect_int(label + " harvest keeps selected watering can", RunState.get_selected_slot(), 1)
		_expect_str(label + " plot cleared after harvest", str(_plot.get_prompt(null)), EMPTY_PROMPT)
		_expect_bool(label + " F deliver handled", _deliver_at_guide(2), true)
		_expect_int(label + " gold after F", RunState.gold, gold_start - 30 + 82)
		_expect_str(label + " F toast", _toast(), "交付 南瓜：+82 金（当前金币 %d）" % (gold_start - 30 + 82))
		_expect_int(label + " auto-select after F (pitchfork slot0)", RunState.get_selected_slot(), 0)
		_expect_int(label + " pumpkin count 0 after F", RunState.get_item_count("pumpkin"), 0)
	_expect_int("gold after 3 pumpkin cycles", RunState.gold, 317)
	_expect_int("guide group still 2", RunState.get_guide_group(), 2)

	# ---- 5) 再养一只萝卜怪拿基础核心（留着买步枪）→ 采 1 朵蘑菇补足金币 ----
	_expect_str("buy carrot seed for rifle core", RunState.buy_item("carrot_seed"), "")
	_expect_int("gold after rifle-round seed", RunState.gold, 297)
	_expect_int("carrot seed auto selected slot 2", RunState.get_selected_slot(), 2)
	_clear_toast()
	_left_click()
	_expect_str("plant carrot for rifle core", _toast(), CARROT_PLANT_TOAST)
	RunState.select_slot(1)
	_clear_toast()
	_left_click()
	_expect_str("water carrot for rifle core (D-033)", _toast(), "浇水成功！")
	_advance_clean(_plot, 20.5)
	var monster2: Node = _find_monster(_plot)
	_expect_bool("second carrot monster spawned", monster2 != null, true)
	if monster2 != null:
		_expect_int("second monster hp 30", int(monster2.call("get_hp")), 30)
		monster2.call("take_damage", 9999)
		var cores2 := get_tree().get_nodes_in_group("cores")
		_expect_int("second base core dropped", cores2.size(), 1)
		if cores2.size() > 0:
			var core2: Node = cores2[0]
			_expect_int("second base core value 136", int(core2.get("value")), 136)
			await _wait_physics(4)
			_expect_int("second core not auto added", RunState.get_item_count("base_core"), 0)
			_clear_toast()
			_e_interact()
			_expect_int("second base core picked via E", RunState.get_item_count("base_core"), 1)
			_expect_int("second base core value 136 kept", int(RunState.get_slot(2).get("value", -1)), 136)
			_expect_str("second base core pickup toast", _toast(), "拾取 基础核心（价值 136 金）")
			_expect_int("gold after second core pickup still 297", RunState.gold, 297)
			await _wait_physics(2)
			_expect_int("cores group empty after second pickup", get_tree().get_nodes_in_group("cores").size(), 0)

	# 采 1 朵蘑菇（E）补 20 金；E 选最近：蘑菇在 plot 前（1.47m）比空地块（1.58m）近
	var topup := _spawn_mushroom(Vector3(0.0, 0.05, 1.2))
	await _wait_physics(4)
	_clear_toast()
	_e_interact()
	_expect_int("top-up mushroom picked via E", RunState.get_item_count("mushroom"), 1)
	_expect_str("top-up mushroom slot 3", str(RunState.get_slot(3).get("item_id", "")), "mushroom")
	_expect_str("top-up mushroom pickup toast", _toast(), "拾取 蘑菇（价值 20 金）")
	await _wait_physics(2)
	_expect_bool("top-up mushroom freed", not is_instance_valid(topup), true)
	_expect_bool("F deliver top-up mushroom handled", _deliver_at_guide(3), true)
	_expect_int("gold after top-up mushroom F", RunState.gold, 317)
	_expect_str("top-up mushroom F toast", _toast(), "交付 蘑菇：+20 金（当前金币 317）")
	_expect_int("auto-select after top-up F (pitchfork slot0)", RunState.get_selected_slot(), 0)
	_expect_int("mushroom count 0 after top-up", RunState.get_item_count("mushroom"), 0)

	# ---- 6) 步枪：300 金 + 消耗物品栏内基础核心（slot2）→ 自动选中步枪、满弹 30；剩余 17 金 ----
	_expect_bool("base core present for rifle", RunState.get_item_count("base_core") == 1, true)
	_expect_str("buy rifle with base core", RunState.buy_item("rifle"), "")
	_expect_int("gold after rifle", RunState.gold, 17)
	_expect_int("base core consumed by rifle", RunState.get_item_count("base_core"), 0)
	_expect_int("rifle in inventory", RunState.get_item_count("rifle"), 1)
	_expect_int("rifle auto selected slot 2", RunState.get_selected_slot(), 2)
	_expect_str("rifle placed in freed core slot", str(RunState.get_slot(2).get("item_id", "")), "rifle")
	_expect_int("rifle full ammo 30", int(RunState.get_slot(2).get("ammo", -1)), 30)
	_expect_int("pitchfork kept", RunState.get_item_count("pitchfork"), 1)
	_expect_int("watering can kept", RunState.get_item_count("watering_can"), 1)
	_expect_bool("pumpkin seed stays unlocked after rifle", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss seed still locked at end of loop", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_str("boss seed locked at end of loop", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_int("gold unchanged by locked boss seed at end", RunState.gold, 17)
	_expect_int("guide group stays 2 at end of loop", RunState.get_guide_group(), 2)
	_expect_bool("mushroom delivered flag kept at end", RunState.guide_mushroom_delivered, true)
	_expect_bool("base core flag kept at end", RunState.guide_base_core_obtained, true)
	_expect_bool("elite core flag false at end", RunState.guide_elite_core_obtained, false)
	_expect_bool("second rifle without core rejected", RunState.buy_item("rifle") == RIFLE_NEEDS_CORE, true)
	_expect_int("gold unchanged by second rifle rejection", RunState.gold, 17)
	_expect_int("rifle count stays 1", RunState.get_item_count("rifle"), 1)
	_expect_bool("loop ends unpaused", get_tree().paused, false)

	print("[m3_loop_test] pacing: mushrooms 60 - tools 40 - seeds (3 carrot 60 + 3 pumpkin 90) + carrots 45 + pumpkins 246 + cores sold 136 + top-up mushroom 20 - rifle 300 = %d 金（另消耗 1 个基础核心购买步枪）" % RunState.gold)


# ================================================================ 辅助

func _spawn_mushroom(pos: Vector3) -> Node3D:
	var mushroom := MUSHROOM_SCENE.instantiate() as Node3D
	add_child(mushroom)
	mushroom.global_position = pos
	return mushroom


## D-032：按正常玩家行为快进——进入成长时若随机生虫立即清掉，再推进剩余时间；
## 不自动浇水，也不绕过缺水/虫害暂停。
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


func _left_click() -> bool:
	return bool(_player_tool.call("debug_use_tool"))


func _e_interact() -> void:
	_interaction.call("try_interact")


## 移到阿豆 2.8m 内 → 选中 slot → F（PlayerTool.debug_deliver）→ 回原位；返回是否被处理
func _deliver_at_guide(slot_index: int) -> bool:
	RunState.select_slot(slot_index)
	_player.global_position = GUIDE_NEAR
	_clear_toast()
	var handled: bool = bool(_player_tool.call("debug_deliver"))
	_player.global_position = PLAYER_HOME
	return handled


func _wait_physics(frames: int) -> void:
	for index in range(frames):
		await get_tree().physics_frame


func _find_monster(plot: Node) -> Node:
	for node in get_tree().get_nodes_in_group("monsters"):
		if node.get("plot") == plot:
			return node
	return null


func _free_node(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.is_queued_for_deletion():
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()


func _toast() -> String:
	return str(_hud.get_node("Root/Toast").text)


func _clear_toast() -> void:
	_hud.get_node("Root/Toast").text = ""


func _cleanup() -> void:
	for group_name in ["monsters", "cores", "mushrooms"]:
		for node in get_tree().get_nodes_in_group(group_name):
			_free_node(node)
	_free_node(_plot)
	_plot = null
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
	print("[m3_loop_test] %s %s: state=%s expected=%s" % [
		"OK  " if ok else "FAIL",
		label,
		growth.get_state_label(),
		CropGrowth.State.keys()[expected],
	])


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
	print("[m3_loop_test] %s %s: \"%s\" (expected \"%s\")" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m3_loop_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])
