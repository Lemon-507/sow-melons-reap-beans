extends Node
## D-025 战斗基础回归测试（M3）
##
## 运行（唯一日志）：
##   cmd /c "set APPDATA=%CD%\.engine_data&& tools\engine\godot.exe --headless --path . --quit-after 900 --scene res://Tests/m3_combat_test.tscn --log-file logs\owner_m3_combat_test.log"
##
## D-025 新口径：
## - 初始 5 格空、无草叉/喷壶/手枪/步枪；武器通过 add_item / select_slot 或商店购买（新购满弹）进入物品栏。
## - 武器参数（D-015/D-017 数值不变）：手枪 15 伤害 / 6 发 / 只能点按 / 换弹 1.2s；步枪 15 伤害 / 30 发 /
##   0.2s 可长按 / 换弹 1.6s；草叉 10 伤害 / 2.2m / 0.6s。
## - 玩家开火/弹药/换弹：新购满弹、开火扣弹、打空自动换弹、换弹后满弹、非选中枪不能开火、空槽无动作；
##   弹药存在槽位 item.ammo（RunState.set_slot_ammo）。
## - HP / 怪物 / 地块怪物击杀 / 核心掉落保留；核心不再自动入包：等待若干物理帧后仍在原地，需 E 交互拾取。
## - 瞄准解析安全保留（resolve_aim_plot 对核心/掉落物/无 meta 对象返回 null，对地块碰撞体返回地块）。

const MONSTER_SCENE := preload("res://Scenes/Props/Monster.tscn")
const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")
const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
const CORE_SCENE := preload("res://Scenes/Props/CorePickup.tscn")
const ITEM_PICKUP_SCENE := preload("res://Scenes/Props/ItemPickup.tscn")

const PLAYER_HOME := Vector3(0.0, 0.9, 0.0)
const PLOT_POS := Vector3(0.0, 0.0, 1.2)
const EMPTY_PROMPT := "空地：选中种子后按左键种植"

var _failed: bool = false
var _hud: Node = null
var _player: Node3D = null
var _player_tool: Node = null
var _interaction: Node = null
var _camera: Node3D = null
var _plots: Array[Node] = []


func _ready() -> void:
	_hud = HUD_SCENE.instantiate()
	add_child(_hud)
	_player = PLAYER_SCENE.instantiate() as Node3D
	add_child(_player)
	_player.global_position = PLAYER_HOME
	_player.set_physics_process(false)
	_player_tool = _player.get_node("PlayerTool")
	_interaction = _player.get_node("Interaction")
	_camera = _player.get_node("Head/Camera3D") as Node3D

	await _test_initial_no_weapons()
	_test_weapon_stats()
	_test_run_state_health()
	await _test_monster_stats()
	await _test_plot_monster_kill_and_core_e_pickup()
	await _test_weapon_inventory_and_ammo_reload()
	await _test_player_melee_and_shot_hit()
	_test_aim_resolution()

	_cleanup()
	print("[m3_combat_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


# ================================================================ 1) 初始无武器 / 空槽

func _test_initial_no_weapons() -> void:
	RunState.reset_run()
	_expect_int("initial gold", RunState.gold, 0)
	_expect_int("initial hp", RunState.hp, 100)
	_expect_int("initial selected slot", RunState.get_selected_slot(), 0)
	_expect_bool("initial selected item empty", RunState.get_selected_item_id() == "", true)
	var empty_slots := 0
	for index in range(RunState.INVENTORY_SIZE):
		if RunState.get_slot(index).is_empty():
			empty_slots += 1
	_expect_int("initial 5 empty slots", empty_slots, 5)
	_expect_bool("initial no weapons/tools", RunState.has_free_slot() and RunState.get_item_count("pitchfork") == 0 and RunState.get_item_count("watering_can") == 0 and RunState.get_item_count("pistol") == 0 and RunState.get_item_count("rifle") == 0, true)
	# 初始空槽：左键无动作、无提示、不消耗
	_clear_toast()
	await _wait_physics(1)
	var used: bool = bool(_player_tool.call("debug_use_tool"))
	_expect_bool("empty slot left click returns false", used, false)
	_expect_str("empty slot left click shows no toast", _toast(), "")
	_expect_str("initial ammo info hidden", str(_hud.get_node("Root/AmmoInfo").text), "")
	_expect_bool("initial ammo info not visible", bool(_hud.get_node("Root/AmmoInfo").visible), false)
	_expect_int("empty slot left click keeps gold", RunState.gold, 0)


# ================================================================ 2) 武器参数锁定

## D-017：武器参数锁定（手枪 15/6 发点按 1.2s 换弹；步枪 15/30 发 0.2s 可长按 1.6s 换弹；草叉 10 伤害）
func _test_weapon_stats() -> void:
	var pistol: Dictionary = PlayerTool.WEAPONS["pistol"]
	var rifle: Dictionary = PlayerTool.WEAPONS["rifle"]
	_expect_int("pistol damage", int(pistol["damage"]), 15)
	_expect_int("pistol magazine", int(pistol["magazine"]), 6)
	_expect_bool("pistol semi-auto", bool(pistol.get("auto", true)), false)
	_expect_float("pistol cooldown", float(pistol["cooldown"]), 0.18, 0.001)
	_expect_float("pistol reload 1.2s", float(pistol["reload"]), 1.2, 0.001)
	_expect_int("rifle damage", int(rifle["damage"]), 15)
	_expect_int("rifle magazine", int(rifle["magazine"]), 30)
	_expect_bool("rifle auto-fire", bool(rifle.get("auto", false)), true)
	_expect_float("rifle fire interval", float(rifle["cooldown"]), 0.2, 0.001)
	_expect_float("rifle reload 1.6s", float(rifle["reload"]), 1.6, 0.001)
	_expect_int("melee pitchfork damage", PlayerTool.MELEE_DAMAGE, 10)
	_expect_int("melee range (cm)", int(round(PlayerTool.MELEE_RANGE * 100.0)), 220)
	_expect_int("melee cooldown (ms)", int(round(PlayerTool.MELEE_COOLDOWN * 1000.0)), 600)
	# 物品栏弹药常量 / 商店价与数值一致
	_expect_int("magazine pistol slot default", int(RunState.WEAPON_MAGAZINES["pistol"]), 6)
	_expect_int("magazine rifle slot default", int(RunState.WEAPON_MAGAZINES["rifle"]), 30)
	_expect_int("pistol shop price", int(RunState.SHOP_ITEMS["pistol"]["price"]), 150)
	_expect_int("rifle shop price", int(RunState.SHOP_ITEMS["rifle"]["price"]), 300)
	_expect_contains("rifle shop price text base core", str(RunState.SHOP_ITEMS["rifle"].get("price_text", "")), "基础核心")
	_expect_bool("rifle shop desc no base core wording", not str(RunState.SHOP_ITEMS["rifle"]["desc"]).contains("基础核心"), true)


func _test_run_state_health() -> void:
	RunState.reset_health()
	_expect_int("hp initial", RunState.hp, 100)
	RunState.damage(30)
	_expect_int("hp after 30 damage", RunState.hp, 70)
	RunState.damage(999)
	_expect_int("hp clamped to 0", RunState.hp, 0)
	RunState.reset_health()
	_expect_int("hp reset", RunState.hp, 100)
	RunState.heal(30)
	_expect_int("heal capped", RunState.hp, 100)


# ================================================================ 3) 怪物数值 / 受击死亡

func _test_monster_stats() -> void:
	var carrot_monster := MONSTER_SCENE.instantiate()
	add_child(carrot_monster)
	carrot_monster.call("setup", "carrot_monster", 30, null)
	carrot_monster.set_physics_process(false)
	_expect_int("carrot monster hp", int(carrot_monster.call("get_hp")), 30)
	_expect_int("carrot monster max hp", int(carrot_monster.call("get_max_hp")), 30)
	carrot_monster.call("take_damage", 10)
	_expect_int("carrot monster hp after 10", int(carrot_monster.call("get_hp")), 20)
	carrot_monster.call("take_damage", 20)
	_expect_bool("carrot monster dead -> queued free", carrot_monster.is_queued_for_deletion(), true)

	var elite_monster := MONSTER_SCENE.instantiate()
	add_child(elite_monster)
	elite_monster.call("setup", "carrot_monster_elite", 200, null)
	elite_monster.set_physics_process(false)
	_expect_int("elite monster hp 200", int(elite_monster.call("get_hp")), 200)
	_expect_int("elite monster max hp 200", int(elite_monster.call("get_max_hp")), 200)
	elite_monster.call("take_damage", 50)
	_expect_int("elite monster hp after 50", int(elite_monster.call("get_hp")), 150)
	elite_monster.call("take_damage", 150)
	_expect_bool("elite monster dead -> queued free", elite_monster.is_queued_for_deletion(), true)

	# 怪物 AI 数值（D-019 红线，不改）
	var stats := _monster_stats()
	var normal_stats: Dictionary = stats.get("carrot_monster", {})
	var elite_stats: Dictionary = stats.get("carrot_monster_elite", {})
	_expect_int("normal stats damage 8", int(normal_stats.get("damage", -1)), 8)
	_expect_float("normal stats speed 3.5", float(normal_stats.get("speed", -1.0)), 3.5, 0.001)
	_expect_int("elite stats damage 20", int(elite_stats.get("damage", -1)), 20)
	_expect_float("elite stats speed 2.6", float(elite_stats.get("speed", -1.0)), 2.6, 0.001)
	await get_tree().process_frame


# ================================================================ 4) 地块怪物击杀 / 核心掉落（E 拾取，不自动入包）

func _test_plot_monster_kill_and_core_e_pickup() -> void:
	RunState.reset_run()
	RunState.add_item("carrot_seed")
	RunState.select_slot(0)
	var plot := PLOT_SCENE.instantiate()
	add_child(plot)
	plot.global_position = PLOT_POS
	_plots.append(plot)
	await _wait_physics(1)

	# D-025：左键/use_seed 种植（E 不再种植）；浇水后 5s 发芽 + 5s 成长 + 5s 窗口 + 5s 预警 = 20s 萝卜怪
	_expect_str("use_seed plants carrot", str(plot.use_seed("carrot_seed")), "种下 胡萝卜（10 秒成熟；5 秒窗口内可早收 45 金，否则变异）")
	plot.water_crop()
	_advance_clean(plot, 20.5)
	var prompt: String = str(plot.get_prompt(null))
	_expect_contains("monster prompt", prompt, "萝卜怪")
	_expect_contains("monster hp in prompt", prompt, "HP 30")

	var plot_monsters: Array = []
	for node in get_tree().get_nodes_in_group("monsters"):
		if node.get("plot") == plot:
			plot_monsters.append(node)
	_expect_int("monster spawned for plot", plot_monsters.size(), 1)
	if plot_monsters.size() > 0:
		plot_monsters[0].call("take_damage", 9999)
	var after: String = str(plot.get_prompt(null))
	_expect_str("plot reset after kill", after, EMPTY_PROMPT)
	_expect_bool("plot status empty after kill", str(plot.get_crop_status_text()).is_empty(), true)

	var cores := get_tree().get_nodes_in_group("cores")
	_expect_int("core dropped", cores.size(), 1)
	_expect_int("core not auto added to inventory", RunState.get_item_count("base_core"), 0)
	_expect_int("kill adds no direct gold", RunState.gold, 0)
	if cores.size() > 0:
		var core: Node = cores[0]
		_expect_str("normal core kind", str(core.get("kind")), "normal")
		_expect_int("normal core value care80 = 136", int(core.get("value")), 136)
		_expect_str("core prompt asks E pickup", str(core.call("get_prompt", _player)), "按 E 拾取 基础核心（价值 136 金）")
		# 等待物理帧：核心不再自动吸附/自动入包，实体留在原地
		await _wait_physics(4)
		_expect_bool("core stays in world (no auto pickup)", is_instance_valid(core) and core.is_in_group("cores"), true)
		_expect_int("core still not in inventory after frames", RunState.get_item_count("base_core"), 0)
		_expect_int("gold unchanged while core on ground", RunState.gold, 0)
		# E 交互（InteractionComponent 最近可交互对象 = 核心；核心 y 更高，比空地地块更近）
		_clear_toast()
		_interaction.call("try_interact")
		_expect_int("core picked via E interaction", RunState.get_item_count("base_core"), 1)
		_expect_bool("core leaves interactables immediately after pickup", core.is_in_group("interactables"), false)
		_expect_str("core pickup toast (D-025)", _toast(), "拾取 基础核心（价值 136 金）")
		_expect_int("picked core keeps value 136", int(RunState.get_slot(0).get("value", -1)), 136)
		_expect_str("picked core item id", str(RunState.get_slot(0).get("item_id", "")), "base_core")
		_expect_bool("base core sets guide flag", RunState.guide_base_core_obtained, true)
		_expect_int("guide group 2 after base core", RunState.get_guide_group(), 2)
		await _wait_physics(2)
		_expect_bool("core leaves world after pickup", is_instance_valid(core), false)
		_expect_int("cores group empty after pickup", get_tree().get_nodes_in_group("cores").size(), 0)
		_expect_int("pickup adds no gold", RunState.gold, 0)
	_free_plot(plot)


# ================================================================ 5) 物品栏武器：新购满弹 / 开火扣弹 / 打空换弹 / 换弹后满弹 / 非选中枪 / 空槽

func _test_weapon_inventory_and_ammo_reload() -> void:
	RunState.reset_run()
	RunState.add_gold(1000)
	RunState.add_item("base_core", 150)
	_expect_str("base core in slot0", str(RunState.get_slot(0).get("item_id", "")), "base_core")

	# 新购手枪：入栏并自动选中；新实例满弹 6
	_expect_str("buy pistol", RunState.buy_item("pistol"), "")
	_expect_int("gold after pistol", RunState.gold, 850)
	_expect_int("pistol auto selected slot", RunState.get_selected_slot(), 1)
	var pistol_slot: Dictionary = RunState.get_slot(1)
	_expect_str("pistol in inventory", str(pistol_slot.get("item_id", "")), "pistol")
	_expect_int("new pistol full ammo 6", int(pistol_slot.get("ammo", -1)), 6)
	# 新购步枪：消耗 1 个基础核心（slot0），入栏自动选中；新实例满弹 30
	_expect_str("buy rifle with base core", RunState.buy_item("rifle"), "")
	_expect_int("gold after rifle", RunState.gold, 550)
	_expect_int("rifle auto selected slot", RunState.get_selected_slot(), 0)
	var rifle_slot: Dictionary = RunState.get_slot(0)
	_expect_str("rifle in inventory", str(rifle_slot.get("item_id", "")), "rifle")
	_expect_int("new rifle full ammo 30", int(rifle_slot.get("ammo", -1)), 30)
	_expect_int("rifle consumed base core", RunState.get_item_count("base_core"), 0)
	_expect_int("pistol slot untouched by rifle purchase", int(RunState.get_slot(1).get("ammo", -1)), 6)

	# HUD AmmoInfo：选中步枪显示 30/30
	await _wait_physics(2)
	_expect_str("ammo info rifle 30/30", str(_hud.get_node("Root/AmmoInfo").text), "步枪 30/30")
	_expect_bool("ammo info visible for rifle", bool(_hud.get_node("Root/AmmoInfo").visible), true)

	# 非选中枪不能开火：步枪选中时请求手枪开火 → 拒绝，弹药都不变
	var wrong_fire: bool = bool(_player_tool.call("_fire_weapon", "pistol"))
	_expect_bool("non-selected pistol cannot fire", wrong_fire, false)
	_expect_int("non-selected pistol ammo unchanged", int(RunState.get_slot(1).get("ammo", -1)), 6)
	_expect_int("selected rifle ammo unchanged", int(RunState.get_slot(0).get("ammo", -1)), 30)

	# 空槽左键：无动作；非选中/空槽请求开火均拒绝；HUD AmmoInfo 隐藏
	RunState.select_slot(4)
	await _wait_physics(2)
	_expect_str("ammo info hidden on empty slot", str(_hud.get_node("Root/AmmoInfo").text), "")
	_expect_bool("ammo info not visible on empty slot", bool(_hud.get_node("Root/AmmoInfo").visible), false)
	_clear_toast()
	var empty_use: bool = bool(_player_tool.call("debug_use_tool"))
	_expect_bool("empty slot left click returns false", empty_use, false)
	_expect_str("empty slot left click shows no toast", _toast(), "")
	_expect_bool("empty slot cannot fire rifle", bool(_player_tool.call("_fire_weapon", "rifle")), false)
	_expect_bool("empty slot cannot fire pistol", bool(_player_tool.call("_fire_weapon", "pistol")), false)
	_expect_int("empty slot keeps rifle ammo", int(RunState.get_slot(0).get("ammo", -1)), 30)
	_expect_int("empty slot keeps pistol ammo", int(RunState.get_slot(1).get("ammo", -1)), 6)

	# 选中手枪：HUD 显示 6/6；点按开火 6 发 → 每发扣 1；打空后自动换弹
	RunState.select_slot(1)
	await _wait_physics(2)
	_expect_str("ammo info pistol 6/6", str(_hud.get_node("Root/AmmoInfo").text), "手枪 6/6")
	for shot in range(6):
		var handled: bool = bool(_player_tool.call("debug_use_tool"))
		_expect_bool("pistol shot %d handled" % (shot + 1), handled, true)
		_expect_int("pistol ammo after shot %d" % (shot + 1), int(RunState.get_slot(1).get("ammo", -1)), 5 - shot)
		if shot < 5:
			# 等过 0.18s 开火间隔（13 物理帧 ≈ 0.217s），否则会被冷却拒绝
			await _wait_physics(13)
	_expect_int("pistol empty after 6 shots", int(RunState.get_slot(1).get("ammo", -1)), 0)
	_expect_bool("pistol auto reload started", bool(_player_tool.get("_reloading")), true)
	await _wait_physics(2)
	_expect_str("ammo info pistol reloading", str(_hud.get_node("Root/AmmoInfo").text), "手枪 换弹中…")
	_expect_bool("ammo info visible while reloading", bool(_hud.get_node("Root/AmmoInfo").visible), true)
	# 换弹中开火被拒（弹药保持 0，不重复触发换弹）
	var reload_shot: bool = bool(_player_tool.call("_fire_weapon", "pistol"))
	_expect_bool("cannot fire while reloading", reload_shot, false)
	_expect_int("ammo stays 0 while reloading", int(RunState.get_slot(1).get("ammo", -1)), 0)
	# 换弹 1.2s ≈ 72 物理帧：等满后槽位弹药回到 6（满弹）
	await _wait_physics(75)
	_expect_bool("reload finished", bool(_player_tool.get("_reloading")), false)
	_expect_int("pistol full ammo after reload", int(RunState.get_slot(1).get("ammo", -1)), 6)
	await _wait_physics(1)
	_expect_str("ammo info pistol 6/6 after reload", str(_hud.get_node("Root/AmmoInfo").text), "手枪 6/6")
	# 换弹后可以再次开火
	var after_reload: bool = bool(_player_tool.call("debug_use_tool"))
	_expect_bool("pistol fires again after reload", after_reload, true)
	_expect_int("pistol ammo 5 after post-reload shot", int(RunState.get_slot(1).get("ammo", -1)), 5)

	# 选中非枪械/空槽时 AmmoInfo 隐藏
	RunState.add_item("fertilizer")
	RunState.select_slot(2)
	await _wait_physics(2)
	_expect_str("ammo info hidden on non-weapon", str(_hud.get_node("Root/AmmoInfo").text), "")
	_expect_bool("ammo info not visible on non-weapon", bool(_hud.get_node("Root/AmmoInfo").visible), false)


# ================================================================ 6) 玩家开火命中 / 草叉近战（伤害与冷却）

func _test_player_melee_and_shot_hit() -> void:
	# 手枪两发命中 30 HP 萝卜怪（15 伤害 ×2）
	RunState.reset_run()
	RunState.add_item("pistol")
	RunState.select_slot(0)
	# 等掉前一个用例残留的开火间隔（0.18s），避免首发出膛被冷却挡住
	await _wait_physics(15)
	_expect_int("new pistol full ammo", int(RunState.get_slot(0).get("ammo", -1)), 6)
	var target := _spawn_target_monster("carrot_monster", 30, 3.0)
	await _wait_physics(2)
	_expect_int("target monster hp 30", int(target.call("get_hp")), 30)
	var fired: bool = bool(_player_tool.call("debug_use_tool"))
	_expect_bool("pistol shot 1 handled", fired, true)
	_expect_int("pistol hit 15 damage", int(target.call("get_hp")), 15)
	_expect_int("pistol ammo 5 after hit", int(RunState.get_slot(0).get("ammo", -1)), 5)
	await _wait_physics(13)
	fired = bool(_player_tool.call("debug_use_tool"))
	_expect_bool("pistol shot 2 handled", fired, true)
	_expect_int("pistol shot 2 kills monster", int(target.call("get_hp")), 0)
	_expect_bool("shot monster queued free", target.is_queued_for_deletion(), true)
	_expect_int("pistol ammo 4 after kill", int(RunState.get_slot(0).get("ammo", -1)), 4)
	await _wait_physics(2)
	_expect_int("monsters group empty after shot kill", get_tree().get_nodes_in_group("monsters").size(), 0)

	# 草叉：1.5m 命中 10 伤害；0.6s 冷却内再按无效；冷却后再按；2.2m 外不命中
	RunState.reset_run()
	RunState.add_item("pitchfork")
	RunState.select_slot(0)
	await _wait_physics(2)
	var melee_target := _spawn_target_monster("carrot_monster", 30, 1.5)
	await _wait_physics(2)
	var melee_used: bool = bool(_player_tool.call("debug_use_tool"))
	_expect_bool("melee handled", melee_used, true)
	_expect_int("melee hits 10 damage", int(melee_target.call("get_hp")), 20)
	# 冷却内立即再按：不造成伤害
	melee_used = bool(_player_tool.call("debug_use_tool"))
	_expect_bool("melee during cooldown handled", melee_used, true)
	_expect_int("melee cooldown blocks second hit", int(melee_target.call("get_hp")), 20)
	# 等过 0.6s 冷却（40 物理帧 ≈ 0.667s）
	await _wait_physics(40)
	_player_tool.call("debug_use_tool")
	_expect_int("melee hits again after cooldown", int(melee_target.call("get_hp")), 10)
	await _wait_physics(40)
	_player_tool.call("debug_use_tool")
	_expect_int("melee third hit kills", int(melee_target.call("get_hp")), 0)
	_expect_bool("melee-killed monster queued free", melee_target.is_queued_for_deletion(), true)
	await _wait_physics(2)
	# 2.2m 外（中心 3.0m，胶囊正面 ≈2.6m > 2.2m）不命中
	var far_target := _spawn_target_monster("carrot_monster", 30, 3.0)
	await _wait_physics(2)
	await _wait_physics(40)
	_player_tool.call("debug_use_tool")
	_expect_int("melee out of range does not hit", int(far_target.call("get_hp")), 30)
	_free_node(far_target)
	await _wait_physics(2)


# ================================================================ 7) 瞄准解析安全

func _test_aim_resolution() -> void:
	# 回归：瞄准射线命中没有 plot_ref meta 的对象（核心/掉落物/害虫）时不能报错
	var core := CORE_SCENE.instantiate()
	add_child(core)
	_expect_bool("core aim -> null", PlayerTool.resolve_aim_plot(core) == null, true)
	var item_pickup := ITEM_PICKUP_SCENE.instantiate()
	add_child(item_pickup)
	item_pickup.call("setup", {"item_id": "mushroom", "name": "蘑菇", "value": 20, "ammo": -1})
	_expect_bool("item pickup aim -> null", PlayerTool.resolve_aim_plot(item_pickup) == null, true)
	_expect_bool("null collider aim -> null", PlayerTool.resolve_aim_plot(null) == null, true)
	_expect_bool("non-object aim -> null", PlayerTool.resolve_aim_plot("not-an-object") == null, true)

	var plot := PLOT_SCENE.instantiate()
	add_child(plot)
	_plots.append(plot)
	var aim_body: Node = null
	for child in plot.get_children():
		if child is StaticBody3D and child.has_meta("plot_ref"):
			aim_body = child
	_expect_bool("aim body found", aim_body != null, true)
	_expect_bool("plot aim resolved", PlayerTool.resolve_aim_plot(aim_body) == plot, true)
	_free_plot(plot)
	_free_node(core)
	_free_node(item_pickup)


# ================================================================ 辅助

func _spawn_target_monster(kind: String, hp: int, distance: float) -> Node:
	var monster := MONSTER_SCENE.instantiate()
	add_child(monster)
	monster.call("setup", kind, hp, null)
	monster.set_physics_process(false)
	monster.global_position = _camera.global_position + Vector3(0.0, 0.0, -distance)
	return monster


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


func _wait_physics(frames: int) -> void:
	for index in range(frames):
		await get_tree().physics_frame


func _free_plot(plot: Node) -> void:
	_plots.erase(plot)
	_free_node(plot)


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


func _monster_stats() -> Dictionary:
	var script := load("res://Scripts/world/Monster.gd") as GDScript
	if script == null:
		return {}
	var constants: Dictionary = script.get_script_constant_map()
	return constants.get("STATS", {})


func _cleanup() -> void:
	for plot in _plots:
		_free_node(plot)
	_plots.clear()
	for node in get_tree().get_nodes_in_group("monsters"):
		_free_node(node)
	for node in get_tree().get_nodes_in_group("cores"):
		_free_node(node)
	RunState.reset_run()
	get_tree().paused = false
	_free_node(_player)
	_free_node(_hud)


# ================================================================ 断言

func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_combat_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_combat_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_combat_test] %s %s: \"%s\" (expected \"%s\")" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m3_combat_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])


func _expect_float(label: String, actual: float, expected: float, tolerance: float) -> void:
	var ok := absf(actual - expected) <= tolerance
	if not ok:
		_failed = true
	print("[m3_combat_test] %s %s: %.4f (expected %.4f +- %.4f)" % ["OK  " if ok else "FAIL", label, actual, expected, tolerance])
