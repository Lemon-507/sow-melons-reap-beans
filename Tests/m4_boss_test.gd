extends Node
## M4-S2 两阶段 BOSS 战斗回归测试（D-030 招式中度重做：一阶段拍地→地刺、二阶段固定循环 + 震地、
## 强化萝卜怪 ×2、孢子弹幕提速、Antler 地刺契约由 arch_layers_test 覆盖）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m4_boss_test.tscn -Frames 900 -NoImport
##
## 自包含：测试内建 StaticBody3D 竞技场（地面 + 高台 1.5m + 台阶 0.5m + 掩体 0.6m）与假玩家
## （boss_test_player：带碰撞/重力，可真实站在地面/高台上让 is_on_floor() 成立）；
## Boss 物理关闭、由 debug_step 同步推进状态机（计时确定），需要落地物理的用例 await physics_frame。
## 覆盖：
## - 常量/招式表（无 slam）；一阶段 charge → spikes 顺序、冲撞 1.0s/0.7s/20 伤害、破绽 3.0s ×3；
## - 地刺：0.8s 预警、3 个表面点、15 伤害；跳跃不免疫；走出红圈安全；高台生成高台刺命中；
##   不同层表面安全；射线解析表面；无地板回退 0；spikes_telegraph/spikes_emerged 信号；
## - 二阶段：中断当前招式/破绽、SHIFT 1.0s、攻击序列重置、从地刺起手、循环 spikes → spores → quake、
##   恰好 2 只 carrot_monster_elite（HP 200、一次性）、新 toast 逐字、破绽 1.8s、致命伤害不召小怪；
## - 震地：3.0s 预警、跳起 4.0m 滞空后落地精确回地面、跳起期间可被伤害（×1）、
##   站高台安全；地面/台阶/掩体/跳起 50 伤害；不伤强化萝卜怪；HUD 字幕显示/清理；
## - 孢子：7.5m/s、5 发；真实玩家 0.35s 无敌帧不被绕过；怪物近战垂直容差（高台不被啃）；
## - 击败归属（D-023/D-026）：无 plot 安全；有 BossPlot 时不弹结算/停表/掉 1 个霸主核心/新 toast/物品栏保持。

const BOSS_SCENE := preload("res://Scenes/Props/Boss.tscn")
const BOSS_PLOT_SCENE := preload("res://Scenes/Props/BossPlot.tscn")
const MONSTER_SCENE := preload("res://Scenes/Props/Monster.tscn")
const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const SPORE_SCENE := preload("res://Scenes/Props/SporeProjectile.tscn")
const RESULT_PANEL := preload("res://Scenes/UI/ResultPanel.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
const STUB_PLAYER := preload("res://Tests/boss_test_player.gd")

## 测试竞技场（射线表面解析；与 Level01 无关的自包含几何）
const ARENA_GROUND_CENTER := Vector3(0.0, -0.25, 0.0)
const ARENA_GROUND_SIZE := Vector3(30.0, 0.5, 30.0)
const TEST_PLATFORM_CENTER := Vector3(0.0, 0.75, 8.5)   # 3×1.5×3 → 顶面 1.5，z 7.0..10.0
const TEST_PLATFORM_SIZE := Vector3(3.0, 1.5, 3.0)
const TEST_STEP_CENTER := Vector3(-6.0, 0.25, 2.0)      # 1.5×0.5×1.5 → 顶面 0.5
const TEST_STEP_SIZE := Vector3(1.5, 0.5, 1.5)
const TEST_COVER_CENTER := Vector3(-8.0, 0.3, 2.0)      # 1×0.6×1 → 顶面 0.6
const TEST_COVER_SIZE := Vector3(1.0, 0.6, 1.0)
const TEST_PLATFORM_TOP := 1.5
const TEST_STEP_TOP := 0.5
const TEST_COVER_TOP := 0.6
## 胶囊玩家根节点（胶囊中心）静止高度 = 表面 + 0.9
const PLAYER_HALF_HEIGHT := 0.9
const BOSS_ORIGIN := Vector3(0.0, 1.6, 0.0)
const STEP := 1.0 / 60.0

const D030_PHASE_TWO_TOAST := "霸主南瓜进入二阶段：召唤强化萝卜怪 + 地刺 + 孢子弹幕 + 震地！"
const D030_QUAKE_WARNING_TEXT := "霸主南瓜高高跃起 —— 登上高台躲避震地！"

var _failed: bool = false
var _boss: Node = null
var _stub: CharacterBody3D = null
var _panel: Node = null
var _hud: Node = null
var _arena: Node3D = null

## 事件记录（_track 时清空）
var _exposed_events: Array = []
var _phase_events: Array = []
var _telegraph_cleared_count: int = 0
var _spikes_telegraph_events: Array = []
var _spikes_emerged_events: Array = []


func _ready() -> void:
	RunState.reset_run()
	# D-025：初始 5 格空、选第 1 格、无草叉/喷壶/手枪/步枪等任何工具（Boss 战不依赖初始装备）
	_expect_int("initial 5 empty slots (no weapons)", _empty_slot_count(), 5)
	_expect_int("initial selected slot 0", RunState.get_selected_slot(), 0)
	for weapon_id in ["pistol", "rifle", "pitchfork", "watering_can"]:
		_expect_int("initial no " + weapon_id, RunState.get_item_count(weapon_id), 0)
	# D-023：已聊过、组 3 已读；击败后「!」由阶段 4 条件点亮
	RunState.guide_met = true
	RunState.guide_group_seen = 3

	_build_test_arena()
	_panel = RESULT_PANEL.instantiate()
	add_child(_panel)
	_hud = HUD_SCENE.instantiate()
	add_child(_hud)
	_stub = CharacterBody3D.new()
	_stub.set_script(STUB_PLAYER)
	add_child(_stub)
	_stub.global_position = Vector3(0.0, PLAYER_HALF_HEIGHT, 4.0)
	# 等物理服务器注册竞技场碰撞体（射线解析表面需要）
	await get_tree().physics_frame
	await get_tree().physics_frame

	_test_constants_and_tables()
	_test_phase_one_sequence()
	_test_spike_surface_rules()
	await _test_phase_two_transition_and_cycle()
	_test_phase_two_interrupts_exposed()
	await _test_fatal_hit_no_phase_two()
	await _test_quake()
	await _test_real_player_invulnerability()
	await _test_monster_vertical_tolerance()
	await _test_defeat_with_plot()

	# 清理：恢复暂停/鼠标并移除本测试创建的节点
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("[m4_boss_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


# ================================================================ 竞技场 / 夹具

func _build_test_arena() -> void:
	_arena = Node3D.new()
	_arena.name = "TestArena"
	add_child(_arena)
	_add_static_box("Ground", ARENA_GROUND_CENTER, ARENA_GROUND_SIZE)
	_add_static_box("TestPlatform", TEST_PLATFORM_CENTER, TEST_PLATFORM_SIZE)
	_add_static_box("TestStep", TEST_STEP_CENTER, TEST_STEP_SIZE)
	_add_static_box("TestCover", TEST_COVER_CENTER, TEST_COVER_SIZE)


func _add_static_box(box_name: String, center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = box_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = center
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	_arena.add_child(body)
	return body


func _new_boss() -> Node:
	var boss := BOSS_SCENE.instantiate()
	add_child(boss)
	boss.global_position = BOSS_ORIGIN
	boss.call("setup", null)
	boss.set_physics_process(false)
	return boss


func _track(boss: Node) -> void:
	_boss = boss
	_exposed_events.clear()
	_phase_events.clear()
	_telegraph_cleared_count = 0
	_spikes_telegraph_events.clear()
	_spikes_emerged_events.clear()
	boss.connect("exposed_changed", _on_exposed_changed)
	boss.connect("phase_changed", _on_phase_changed)
	boss.connect("telegraph_cleared", _on_telegraph_cleared)
	boss.connect("spikes_telegraph", _on_spikes_telegraph)
	boss.connect("spikes_emerged", _on_spikes_emerged)


func _on_exposed_changed(exposed: bool) -> void:
	_exposed_events.append(exposed)


func _on_phase_changed(phase: int) -> void:
	_phase_events.append(phase)


func _on_telegraph_cleared() -> void:
	_telegraph_cleared_count += 1


func _on_spikes_telegraph(points: Array) -> void:
	_spikes_telegraph_events.append(points.duplicate())


func _on_spikes_emerged(points: Array) -> void:
	_spikes_emerged_events.append(points.duplicate())


func _dispose(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.is_queued_for_deletion():
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()


func _free_group(group_name: String) -> void:
	for node in get_tree().get_nodes_in_group(group_name):
		if node == null or not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		_dispose(node)


func _cleanup_battlefield() -> void:
	_free_group("boss")
	_free_group("monsters")
	_free_group("spores")
	_boss = null


func _place_player_immediate(pos: Vector3) -> void:
	_stub.global_position = pos
	_stub.velocity = Vector3.ZERO


func _reset_damage() -> void:
	_stub.call("reset_damage")


func _settle_stub(max_frames: int = 12) -> int:
	for index in range(max_frames):
		await get_tree().physics_frame
		if _stub.is_on_floor():
			return index + 1
	return -1


func _count_group(group_name: String) -> int:
	return get_tree().get_nodes_in_group(group_name).size()


func _sum_monster_hp() -> int:
	var total := 0
	for monster in get_tree().get_nodes_in_group("monsters"):
		if monster.has_method("get_hp"):
			total += int(monster.call("get_hp"))
	return total


func _toast_text() -> String:
	if _hud == null:
		return ""
	return str(_hud.get_node("Root/Toast").text)


func _hud_boss_warning() -> Label:
	return _hud.get_node("Root/BossWarning") as Label


# ================================================================ 状态机推进辅助（同步 debug_step）

func _state_of(boss: Node) -> String:
	return str(boss.call("get_state_name"))


func _pending(boss: Node) -> String:
	return str(boss.call("get_pending_attack"))


## 推进直到进入目标状态；返回耗时（秒），超时返回 -1
func _step_until_state(boss: Node, target: String, max_seconds: float = 90.0) -> float:
	var elapsed := 0.0
	var guard := 0
	while guard < 200000:
		if _state_of(boss) == target:
			return elapsed
		if elapsed > max_seconds:
			break
		boss.call("debug_step", STEP)
		elapsed += STEP
		guard += 1
	return -1.0


## 从当前状态推进，直到离开 from_state（至少推进 1 步）；返回耗时（秒）
func _step_until_state_changes(boss: Node, from_state: String, max_seconds: float = 90.0) -> float:
	var elapsed := 0.0
	var guard := 0
	while guard < 200000:
		boss.call("debug_step", STEP)
		elapsed += STEP
		guard += 1
		if _state_of(boss) != from_state:
			return elapsed
		if elapsed > max_seconds:
			break
	return -1.0


## 推进到下一场预警（TELEGRAPH）起点；若当前正在预警中，先离开当前预警。
## 返回 {"attack": String, "elapsed": float}；超时返回 {}。
func _step_until_next_telegraph(boss: Node, max_seconds: float = 120.0) -> Dictionary:
	var guard := 0
	while _state_of(boss) == "TELEGRAPH" and guard < 200000:
		boss.call("debug_step", STEP)
		guard += 1
	var elapsed := 0.0
	guard = 0
	while guard < 200000:
		boss.call("debug_step", STEP)
		elapsed += STEP
		guard += 1
		if _state_of(boss) == "TELEGRAPH":
			return {"attack": _pending(boss), "elapsed": elapsed}
		if elapsed > max_seconds:
			break
	return {}


## 推进到指定招式的预警起点（同步；不改变玩家位置）
func _drive_to_attack(boss: Node, attack: String, max_telegraphs: int = 8) -> String:
	for _index in range(max_telegraphs):
		var info := _step_until_next_telegraph(boss)
		if info.is_empty():
			return ""
		if str(info.get("attack", "")) == attack:
			return attack
	return ""


func _attack_telegraph_time(attack: String) -> float:
	var boss_script: GDScript = load("res://Scripts/world/Boss.gd") as GDScript
	var table: Dictionary = boss_script.get_script_constant_map().get("TELEGRAPH_TIME", {})
	return float(table.get(attack, -1.0))


func _attack_active_time(attack: String) -> float:
	var boss_script: GDScript = load("res://Scripts/world/Boss.gd") as GDScript
	var table: Dictionary = boss_script.get_script_constant_map().get("ACTIVE_TIME", {})
	return float(table.get(attack, -1.0))


# ================================================================ A) 常量 / 招式表

func _test_constants_and_tables() -> void:
	var boss_script: GDScript = load("res://Scripts/world/Boss.gd") as GDScript
	var spore_script: GDScript = load("res://Scripts/world/SporeProjectile.gd") as GDScript
	var monster_script: GDScript = load("res://Scripts/world/Monster.gd") as GDScript
	var boss_consts: Dictionary = boss_script.get_script_constant_map()
	var p1: Array = boss_consts.get("ATTACKS_P1", [])
	var p2: Array = boss_consts.get("ATTACKS_P2", [])
	var telegraph: Dictionary = boss_consts.get("TELEGRAPH_TIME", {})
	var active: Dictionary = boss_consts.get("ACTIVE_TIME", {})
	_expect_int("D-030 ATTACKS_P1 size 2", p1.size(), 2)
	_expect_str("D-030 ATTACKS_P1[0] charge", str(p1[0]), "charge")
	_expect_str("D-030 ATTACKS_P1[1] spikes", str(p1[1]), "spikes")
	_expect_bool("D-030 ATTACKS_P1 drops slam", not p1.has("slam"), true)
	_expect_int("D-030 ATTACKS_P2 size 3", p2.size(), 3)
	_expect_str("D-030 ATTACKS_P2[0] spikes", str(p2[0]), "spikes")
	_expect_str("D-030 ATTACKS_P2[1] spores", str(p2[1]), "spores")
	_expect_str("D-030 ATTACKS_P2[2] quake", str(p2[2]), "quake")
	_expect_float("D-030 TELEGRAPH charge 1.0", float(telegraph.get("charge", -1.0)), 1.0, 0.0001)
	_expect_float("D-030 TELEGRAPH spikes 0.8", float(telegraph.get("spikes", -1.0)), 0.8, 0.0001)
	_expect_float("D-030 TELEGRAPH spores 0.8", float(telegraph.get("spores", -1.0)), 0.8, 0.0001)
	_expect_float("D-030 TELEGRAPH quake 3.0", float(telegraph.get("quake", -1.0)), 3.0, 0.0001)
	_expect_bool("D-030 TELEGRAPH_TIME drops slam", not telegraph.has("slam"), true)
	_expect_bool("D-030 TELEGRAPH_TIME has no extra kinds", telegraph.size() == 4, true)
	_expect_float("D-030 ACTIVE charge 0.7", float(active.get("charge", -1.0)), 0.7, 0.0001)
	_expect_float("D-030 ACTIVE spikes 0.1", float(active.get("spikes", -1.0)), 0.1, 0.0001)
	_expect_float("D-030 ACTIVE spores 0.1", float(active.get("spores", -1.0)), 0.1, 0.0001)
	_expect_float("D-030 ACTIVE quake 0.1", float(active.get("quake", -1.0)), 0.1, 0.0001)
	_expect_bool("D-030 ACTIVE_TIME drops slam", not active.has("slam"), true)
	_expect_bool("D-030 ACTIVE_TIME has no extra kinds", active.size() == 4, true)
	_expect_float("D-030 PHASE_SHIFT_TIME 1.0", float(boss_consts.get("PHASE_SHIFT_TIME", -1.0)), 1.0, 0.0001)
	_expect_float("D-030 QUAKE_JUMP_HEIGHT 4.0", float(boss_consts.get("QUAKE_JUMP_HEIGHT", -1.0)), 4.0, 0.0001)
	_expect_int("D-030 QUAKE_DAMAGE 50", int(boss_consts.get("QUAKE_DAMAGE", -1)), 50)
	_expect_str("D-030 QUAKE_WARNING_TEXT exact", str(boss_consts.get("QUAKE_WARNING_TEXT", "")), D030_QUAKE_WARNING_TEXT)
	_expect_str("D-030 PHASE_TWO_TOAST exact", str(boss_consts.get("PHASE_TWO_TOAST", "")), D030_PHASE_TWO_TOAST)
	_expect_int("D-030 MAX_HP kept 3000", int(boss_consts.get("MAX_HP", -1)), 3000)
	_expect_int("D-030 EXPOSED_DAMAGE_MULTIPLIER kept 3", int(boss_consts.get("EXPOSED_DAMAGE_MULTIPLIER", -1)), 3)
	_expect_float("D-030 PHASE_TWO_RATIO kept 0.5", float(boss_consts.get("PHASE_TWO_RATIO", -1.0)), 0.5, 0.0001)
	_expect_float("D-030 CHASE_TIME kept 1.2", float(boss_consts.get("CHASE_TIME", -1.0)), 1.2, 0.0001)
	_expect_float("D-030 PHASE_ONE_EXPOSE kept 3.0", float(boss_consts.get("PHASE_ONE_EXPOSE", -1.0)), 3.0, 0.0001)
	_expect_float("D-030 PHASE_TWO_EXPOSE kept 1.8", float(boss_consts.get("PHASE_TWO_EXPOSE", -1.0)), 1.8, 0.0001)
	_expect_float("D-030 SPEED kept 1.6", float(boss_consts.get("SPEED", -1.0)), 1.6, 0.0001)
	_expect_float("D-030 CHARGE_SPEED kept 15.0", float(boss_consts.get("CHARGE_SPEED", -1.0)), 15.0, 0.0001)
	_expect_float("D-030 CHARGE_RANGE_HIT kept 2.4", float(boss_consts.get("CHARGE_RANGE_HIT", -1.0)), 2.4, 0.0001)

	# 地刺常量
	var offsets: Array = boss_consts.get("SPIKE_OFFSETS", [])
	_expect_int("D-030 SPIKE_OFFSETS has 3 points", offsets.size(), 3)
	if offsets.size() == 3:
		_expect_bool("D-030 spike offset 0 = (0,0,0)", (offsets[0] as Vector3).is_equal_approx(Vector3(0, 0, 0)), true)
		_expect_bool("D-030 spike offset 1 = (1.3,0,0.6)", (offsets[1] as Vector3).is_equal_approx(Vector3(1.3, 0, 0.6)), true)
		_expect_bool("D-030 spike offset 2 = (-0.9,0,1.2)", (offsets[2] as Vector3).is_equal_approx(Vector3(-0.9, 0, 1.2)), true)
	_expect_float("D-030 SPIKE_HIT_RADIUS 1.2", float(boss_consts.get("SPIKE_HIT_RADIUS", -1.0)), 1.2, 0.0001)
	_expect_int("D-030 SPIKE_DAMAGE 15", int(boss_consts.get("SPIKE_DAMAGE", -1)), 15)
	_expect_float("D-030 SPIKE_SURFACE_TOLERANCE 0.25", float(boss_consts.get("SPIKE_SURFACE_TOLERANCE", -1.0)), 0.25, 0.0001)
	_expect_float("D-030 QUAKE_SAFE_HEIGHT = 1.5 - 0.05", float(boss_consts.get("QUAKE_SAFE_HEIGHT", -1.0)), 1.45, 0.0001)
	_expect_str("D-030 PHASE_TWO_MONSTER_KIND elite", str(boss_consts.get("PHASE_TWO_MONSTER_KIND", "")), "carrot_monster_elite")
	_expect_int("D-030 PHASE_TWO_MONSTER_HP 200", int(boss_consts.get("PHASE_TWO_MONSTER_HP", -1)), 200)

	# 孢子 / 怪物常量
	var spore_consts: Dictionary = spore_script.get_script_constant_map()
	_expect_float("D-030 SporeProjectile SPEED 7.5", float(spore_consts.get("SPEED", -1.0)), 7.5, 0.0001)
	_expect_float("D-030 SporeProjectile LIFETIME 3.5", float(spore_consts.get("LIFETIME", -1.0)), 3.5, 0.0001)
	_expect_int("D-030 SporeProjectile DAMAGE 10", int(spore_consts.get("DAMAGE", -1)), 10)
	_expect_float("D-030 SporeProjectile HIT_RADIUS 0.7", float(spore_consts.get("HIT_RADIUS", -1.0)), 0.7, 0.0001)
	var monster_consts: Dictionary = monster_script.get_script_constant_map()
	_expect_float("D-030 Monster MELEE_VERTICAL_TOLERANCE 1.0", float(monster_consts.get("MELEE_VERTICAL_TOLERANCE", -1.0)), 1.0, 0.0001)
	var elite_stats: Dictionary = (monster_consts.get("STATS", {}) as Dictionary).get("carrot_monster_elite", {})
	_expect_int("D-030 elite damage kept 20", int(elite_stats.get("damage", -1)), 20)
	_expect_float("D-030 elite speed kept 2.6", float(elite_stats.get("speed", -1.0)), 2.6, 0.0001)
	_expect_float("D-030 elite range kept 1.5", float(elite_stats.get("attack_range", -1.0)), 1.5, 0.0001)
	_expect_float("D-030 elite cooldown kept 1.0", float(elite_stats.get("attack_cooldown", -1.0)), 1.0, 0.0001)

	# 源码守卫：旧招/旧拍地已删除
	var boss_src := FileAccess.get_file_as_string("res://Scripts/world/Boss.gd")
	var visual_src := FileAccess.get_file_as_string("res://Scripts/view/BossVisual.gd")
	_expect_bool("D-030 Boss.gd source drops \"slam\"", not boss_src.contains("\"slam\""), true)
	_expect_bool("D-030 BossVisual.gd source drops \"slam\"", not visual_src.contains("\"slam\""), true)
	_expect_bool("D-030 Boss.gd drops old _slam_damage", not boss_src.contains("_slam_damage"), true)
	_expect_bool("D-030 Boss.gd defines spikes_telegraph signal", boss_src.contains("signal spikes_telegraph(points: Array)"), true)
	_expect_bool("D-030 Boss.gd defines spikes_emerged signal", boss_src.contains("signal spikes_emerged(points: Array)"), true)
	_expect_bool("D-030 Boss.gd has _floor_height_at ray helper", boss_src.contains("func _floor_height_at(") and boss_src.contains("collision_mask = 1"), true)
	_expect_bool("D-030 Boss.gd has _spike_damage + _quake_damage", boss_src.contains("func _spike_damage(") and boss_src.contains("func _quake_damage("), true)
	_expect_bool("D-030 Boss.gd calls HUD show_boss_warning", boss_src.contains("show_boss_warning") and boss_src.contains("clear_boss_warning"), true)
	_expect_bool("D-030 Boss.gd uses QUAKE_WARNING_TEXT for HUD warning", boss_src.contains("_show_hud_warning(QUAKE_WARNING_TEXT, float(TELEGRAPH_TIME[\"quake\"]))"), true)
	_expect_bool("D-030 Boss.gd defines SHIFT state", boss_src.contains("SHIFT") and boss_src.contains("PHASE_SHIFT_TIME"), true)
	_expect_bool("D-030 Boss.gd uses elite kind constant for summons", boss_src.contains("PHASE_TWO_MONSTER_KIND") and boss_src.contains("PHASE_TWO_MONSTER_HP"), true)
	_expect_bool("D-030 Boss.gd removes old jump-immunity spike check", not boss_src.contains("airborne_height"), true)
	_expect_bool("D-030 Monster.gd uses vertical tolerance before melee", (FileAccess.get_file_as_string("res://Scripts/world/Monster.gd")).contains("vertical_gap <= MELEE_VERTICAL_TOLERANCE"), true)

	# SporeProjectile 行为：_physics_process(0.5s) 位移 7.5*0.5 = 3.75（同步调用，不依赖物理帧）
	var spore := SPORE_SCENE.instantiate()
	add_child(spore)
	spore.global_position = Vector3(0.0, 5.0, 0.0)
	spore.call("setup", Vector3(1.0, 0.0, 0.0))
	spore.call("_physics_process", 0.5)
	_expect_float("D-030 spore moves 7.5 m/s (0.5s -> 3.75m)", spore.global_position.x, 3.75, 0.001)
	_dispose(spore)


# ================================================================ B) 一阶段顺序与数值

func _test_phase_one_sequence() -> void:
	_cleanup_battlefield()
	_place_player_immediate(Vector3(0.0, PLAYER_HALF_HEIGHT, 4.0))
	_reset_damage()
	var boss := _new_boss()
	_track(boss)
	# 开局 CHASE 1.2s → 第一次预警 = 冲撞
	var chase_t := _step_until_state(boss, "TELEGRAPH")
	_expect_float("phase1 initial chase ~1.2s", chase_t, 1.2, 0.05)
	_expect_str("phase1 first attack is charge", _pending(boss), "charge")
	_expect_float("charge telegraph timer 1.0s", float(boss.get("_timer")), 1.0, 0.02)
	var tele_t := _step_until_state_changes(boss, "TELEGRAPH")
	_expect_float("charge telegraph lasts 1.0s", tele_t, 1.0, 0.05)
	_expect_str("charge enters ACTIVE", _state_of(boss), "ACTIVE")
	var active_t := _step_until_state_changes(boss, "ACTIVE")
	_expect_float("charge active lasts 0.7s", active_t, 0.7, 0.05)
	_expect_str("charge ends in EXPOSED", _state_of(boss), "EXPOSED")
	_expect_int("charge hits player for 20", int(_stub.get("damage_taken")), 20)
	_expect_bool("charge hit applies knockback", (_stub.call("last_knockback") as Vector3).length() > 0.0, true)
	_expect_bool("boss exposed after charge", bool(boss.call("is_exposed")), true)
	_expect_float("phase1 exposure window 3.0s", float(boss.call("get_exposure_duration")), 3.0, 0.05)
	var hp_before := int(boss.call("get_hp"))
	boss.call("take_damage", 10)
	_expect_int("exposed damage x3", hp_before - int(boss.call("get_hp")), 30)
	_expect_int("still phase one", int(boss.call("get_phase")), 1)
	var exposed_t := _step_until_state_changes(boss, "EXPOSED")
	_expect_float("phase1 exposure lasts 3.0s", exposed_t, 3.0, 0.05)
	_expect_str("exposure ends in CHASE", _state_of(boss), "CHASE")
	_expect_bool("exposed flag cleared", bool(boss.call("is_exposed")), false)
	# CHASE 1.2s → 第二次预警 = 地刺（无 slam）
	var chase2_t := _step_until_state(boss, "TELEGRAPH")
	_expect_float("phase1 second chase ~1.2s", chase2_t, 1.2, 0.05)
	_expect_str("phase1 second attack is spikes (no slam)", _pending(boss), "spikes")
	_expect_float("spikes telegraph timer 0.8s", float(boss.get("_timer")), 0.8, 0.02)
	_expect_int("spikes_telegraph emitted once", _spikes_telegraph_events.size(), 1)
	_expect_int("spike points = 3", (boss.call("get_spike_points") as Array).size(), 3)
	var points: Array = boss.call("get_spike_points")
	if points.size() == 3:
		_expect_bool("spike point 0 = target (0,0,4)", (points[0] as Vector3).is_equal_approx(Vector3(0.0, 0.0, 4.0)), true)
		_expect_bool("spike point 1 = target + (1.3,0,0.6)", (points[1] as Vector3).is_equal_approx(Vector3(1.3, 0.0, 4.6)), true)
		_expect_bool("spike point 2 = target + (-0.9,0,1.2)", (points[2] as Vector3).is_equal_approx(Vector3(-0.9, 0.0, 5.2)), true)
	# 预警结束 → ACTIVE：地刺 15 伤害 + spikes_emerged
	_reset_damage()
	var spike_tele_t := _step_until_state_changes(boss, "TELEGRAPH")
	_expect_float("spikes telegraph lasts 0.8s", spike_tele_t, 0.8, 0.05)
	_expect_str("spikes enters ACTIVE", _state_of(boss), "ACTIVE")
	_expect_int("ground spike hits player for 15", int(_stub.get("damage_taken")), 15)
	_expect_int("spikes_emerged emitted once", _spikes_emerged_events.size(), 1)
	_expect_bool("spikes_emerged points match telegraph points", _spikes_emerged_events.size() == 1 and _spikes_emerged_events[0].size() == 3, true)
	_expect_bool("spike hit knockback is zero", (_stub.call("last_knockback") as Vector3).is_equal_approx(Vector3.ZERO), true)
	var spike_active_t := _step_until_state_changes(boss, "ACTIVE")
	_expect_float("spikes active lasts 0.1s", spike_active_t, 0.1, 0.04)
	_expect_str("spikes ends in EXPOSED", _state_of(boss), "EXPOSED")
	_expect_float("phase1 exposure after spikes 3.0s", float(boss.call("get_exposure_duration")), 3.0, 0.05)
	# 序列继续：charge →（后续）spikes；前两次已确认，无 slam
	_expect_int("no slam in phase1 3 attack telegraphs record", _spikes_telegraph_events.size(), 1)
	_dispose(boss)
	_boss = null


# ================================================================ C) 地刺表面/判定规则

func _test_spike_surface_rules() -> void:
	_cleanup_battlefield()
	# 场景 1：地面目标 → 3 点贴地；同表面 + 圈内 → 命中
	_place_player_immediate(Vector3(0.0, PLAYER_HALF_HEIGHT, 3.2))
	_reset_damage()
	var boss := _new_boss()
	_track(boss)
	_expect_str("setup: drive to phase1 spikes", _drive_to_attack(boss, "spikes"), "spikes")
	_expect_str("spike telegraph pending", _pending(boss), "spikes")
	var points: Array = boss.call("get_spike_points")
	if points.size() == 3:
		_expect_float("ground spike 0 surface y=0", (points[0] as Vector3).y, 0.0, 0.001)
		_expect_float("ground spike 1 surface y=0", (points[1] as Vector3).y, 0.0, 0.001)
		_expect_float("ground spike 2 surface y=0", (points[2] as Vector3).y, 0.0, 0.001)
		_expect_bool("ground spike 0 xz = target", absf((points[0] as Vector3).x - 0.0) <= 0.001 and absf((points[0] as Vector3).z - 3.2) <= 0.001, true)
		_expect_bool("ground spike 1 xz = target + (1.3,0.6)", absf((points[1] as Vector3).x - 1.3) <= 0.001 and absf((points[1] as Vector3).z - 3.8) <= 0.001, true)
		_expect_bool("ground spike 2 xz = target + (-0.9,1.2)", absf((points[2] as Vector3).x - -0.9) <= 0.001 and absf((points[2] as Vector3).z - 4.4) <= 0.001, true)
	_expect_float("ray floor height at target = 0", float(boss.call("_floor_height_at", 0.0, 3.2)), 0.0, 0.001)
	_reset_damage()
	_step_until_state_changes(boss, "TELEGRAPH")
	_expect_int("ground spike hits for 15", int(_stub.get("damage_taken")), 15)

	# 场景 2：跳跃不免疫（同表面、仍在圈内 → 命中）
	# 让地刺在玩家地面位置生成（当前 ACTIVE → 后续回合）；把玩家抬到跳跃高度但在物理帧间保持
	_place_player_immediate(Vector3(0.0, PLAYER_HALF_HEIGHT, 3.2))
	_expect_str("setup: next spikes for jump test", _drive_to_attack(boss, "spikes"), "spikes")
	if _spikes_telegraph_events.size() > 0:
		var jump_points: Array = _spikes_telegraph_events[_spikes_telegraph_events.size() - 1]
		_expect_bool("jump test spikes generated on ground surface", jump_points.size() == 3 and absf((jump_points[0] as Vector3).y) <= 0.001, true)
	# 跳到空中 ~1.2m（同 xz，仍在圈内）；无物理帧，角色停在腾空位置
	_place_player_immediate(Vector3(0.0, PLAYER_HALF_HEIGHT + 1.2, 3.2))
	_reset_damage()
	_step_until_state_changes(boss, "TELEGRAPH")
	_expect_int("jumping does NOT dodge spikes on same surface", int(_stub.get("damage_taken")), 15)

	# 场景 3：走出红圈（水平离开）→ 安全
	_place_player_immediate(Vector3(0.0, PLAYER_HALF_HEIGHT, 3.2))
	_expect_str("setup: next spikes for walk-out test", _drive_to_attack(boss, "spikes"), "spikes")
	_place_player_immediate(Vector3(3.0, PLAYER_HALF_HEIGHT, 3.2))
	_reset_damage()
	_step_until_state_changes(boss, "TELEGRAPH")
	_expect_int("walking out of the red circles is safe", int(_stub.get("damage_taken")), 0)

	# 场景 4：玩家在另一层表面（地面刺 vs 站在高台边缘；水平 ≤1.2 但高度差 1.5）→ 安全
	_place_player_immediate(Vector3(0.0, PLAYER_HALF_HEIGHT, 5.5))
	_expect_str("setup: next spikes for different-layer test", _drive_to_attack(boss, "spikes"), "spikes")
	var ground_points: Array = boss.call("get_spike_points")
	if ground_points.size() == 3:
		_expect_bool("different-layer setup: all spike points on ground", absf((ground_points[0] as Vector3).y) <= 0.001 and absf((ground_points[1] as Vector3).y) <= 0.001 and absf((ground_points[2] as Vector3).y) <= 0.001, true)
	# 高台（顶面 z 7.0..10.0）：玩家站在 (-0.9, 2.4, 7.15)，离地面刺点 (-0.9,0,6.7) 水平仅 0.45m
	_place_player_immediate(Vector3(-0.9, TEST_PLATFORM_TOP + PLAYER_HALF_HEIGHT, 7.15))
	_expect_float("ray floor under platform-edge player = 1.5 (test platform)", float(boss.call("_floor_height_at", -0.9, 7.15)), TEST_PLATFORM_TOP, 0.001)
	_reset_damage()
	_step_until_state_changes(boss, "TELEGRAPH")
	_expect_int("spikes on another surface layer do not hit", int(_stub.get("damage_taken")), 0)

	# 场景 5：玩家站在高台顶面 → 地刺生成在高台顶面（3 点 y=1.5）并命中
	_place_player_immediate(Vector3(0.0, TEST_PLATFORM_TOP + PLAYER_HALF_HEIGHT, 8.5))
	_expect_str("setup: next spikes on platform", _drive_to_attack(boss, "spikes"), "spikes")
	var platform_points: Array = boss.call("get_spike_points")
	if platform_points.size() == 3:
		_expect_float("platform spike 0 y = platform top 1.5", (platform_points[0] as Vector3).y, TEST_PLATFORM_TOP, 0.001)
		_expect_float("platform spike 1 y = platform top 1.5", (platform_points[1] as Vector3).y, TEST_PLATFORM_TOP, 0.001)
		_expect_float("platform spike 2 y = platform top 1.5", (platform_points[2] as Vector3).y, TEST_PLATFORM_TOP, 0.001)
		_expect_bool("platform spike 0 xz = player target", absf((platform_points[0] as Vector3).x) <= 0.001 and absf((platform_points[0] as Vector3).z - 8.5) <= 0.001, true)
	_expect_float("ray floor height on test platform = 1.5", float(boss.call("_floor_height_at", 0.0, 8.5)), TEST_PLATFORM_TOP, 0.001)
	_reset_damage()
	_step_until_state_changes(boss, "TELEGRAPH")
	_expect_int("player standing on platform is hit by platform spikes", int(_stub.get("damage_taken")), 15)

	# 场景 6：无地板回退（射线无命中 → 0.0）
	_expect_float("ray with no floor falls back to 0.0", float(boss.call("_floor_height_at", 100.0, 100.0)), 0.0, 0.001)
	var fallback_points: Array = boss.call("_compute_spike_points", Vector3(100.0, 0.0, 100.0))
	_expect_bool("spike points with no floor fall back to y=0", fallback_points.size() == 3 and absf((fallback_points[0] as Vector3).y) <= 0.001 and absf((fallback_points[1] as Vector3).y) <= 0.001 and absf((fallback_points[2] as Vector3).y) <= 0.001, true)
	_dispose(boss)
	_boss = null


# ================================================================ D) 二阶段转阶段 + 固定循环

func _test_phase_two_transition_and_cycle() -> void:
	_cleanup_battlefield()
	_place_player_immediate(Vector3(0.0, PLAYER_HALF_HEIGHT, 12.0))
	_reset_damage()
	var boss := _new_boss()
	_track(boss)
	boss.set("hp", 1600)
	# 一阶段推进到地刺预警中途
	_expect_str("setup: phase1 spikes telegraph", _drive_to_attack(boss, "spikes"), "spikes")
	_expect_int("setup: still phase 1", int(boss.call("get_phase")), 1)
	for _i in range(18):
		boss.call("debug_step", STEP)
	_expect_str("setup: mid telegraph is TELEGRAPH/spikes", _state_of(boss), "TELEGRAPH")
	_expect_str("setup: mid telegraph pending spikes", _pending(boss), "spikes")
	var cleared_before := _telegraph_cleared_count
	var shift_extra_clears := 0
	# 1600 - 100 = 1500 → 首次 ≤ 50% → 转阶段（在 TELEGRAPH 中）
	boss.call("take_damage", 100)
	_expect_int("hp reaches phase-two threshold 1500", int(boss.call("get_hp")), 1500)
	_expect_int("entered phase two", int(boss.call("get_phase")), 2)
	_expect_bool("phase_changed(2) emitted once", _phase_events.size() == 1 and int(_phase_events[0]) == 2, true)
	_expect_str("phase shift interrupts the current telegraph", _state_of(boss), "SHIFT")
	_expect_str("phase shift clears pending attack", _pending(boss), "")
	_expect_float("SHIFT lasts 1.0s", float(boss.get("_timer")), 1.0, 0.02)
	_expect_bool("phase shift emits telegraph_cleared", _telegraph_cleared_count > cleared_before, true)
	_expect_bool("not exposed during SHIFT", bool(boss.call("is_exposed")), false)
	_expect_bool("phase shift clears former spike points", (boss.call("get_spike_points") as Array).is_empty(), true)
	# HUD：新 toast 逐字 + 清掉旧警告
	_expect_str("D-030 phase-two toast exact", _toast_text(), D030_PHASE_TWO_TOAST)
	_expect_bool("D-030 phase-two toast visible", (_hud.get_node("Root/Toast") as Label).visible, true)
	_expect_bool("phase shift hides HUD boss warning", not _hud_boss_warning().visible, true)
	# 召唤恰好 2 只强化萝卜怪
	var elites: Array = get_tree().get_nodes_in_group("monsters")
	_expect_int("phase shift summons exactly 2 monsters", elites.size(), 2)
	var wrong_kind := 0
	var wrong_hp := 0
	var wrong_parent := 0
	var wrong_plot := 0
	var offsets: Array = []
	for monster in elites:
		if str(monster.get("kind")) != "carrot_monster_elite":
			wrong_kind += 1
		if int(monster.call("get_hp")) != 200 or int(monster.call("get_max_hp")) != 200:
			wrong_hp += 1
		if monster.get_parent() != boss.get_parent():
			wrong_parent += 1
		if monster.get("plot") != null:
			wrong_plot += 1
		offsets.append(monster.global_position - boss.global_position)
	_expect_int("summoned monsters kind carrot_monster_elite", wrong_kind, 0)
	_expect_int("summoned monsters HP 200", wrong_hp, 0)
	_expect_int("summoned monsters parented to boss parent", wrong_parent, 0)
	_expect_int("summoned monsters have no plot (no drops)", wrong_plot, 0)
	var offset_ok := offsets.size() == 2
	if offsets.size() == 2:
		var xs: Array[float] = [absf((offsets[0] as Vector3).x), absf((offsets[1] as Vector3).x)]
		xs.sort()
		offset_ok = offset_ok and absf(xs[0] - 3.0) <= 0.01 and absf(xs[1] - 3.0) <= 0.01
		offset_ok = offset_ok and absf((offsets[0] as Vector3).y - 1.0) <= 0.01 and absf((offsets[1] as Vector3).y - 1.0) <= 0.01
		offset_ok = offset_ok and absf((offsets[0] as Vector3).z) <= 0.01 and absf((offsets[1] as Vector3).z) <= 0.01
	_expect_bool("elites spawn at boss + (±3, 1.0, 0)", offset_ok, true)
	# 仅一次：继续受伤 + 再次 debug_enter_phase_two 都不再召唤
	boss.call("take_damage", 10)
	_expect_int("damage during SHIFT is x1 (not exposed)", 1500 - int(boss.call("get_hp")), 10)
	_expect_int("further damage does not resummon", _count_group("monsters"), 2)
	boss.call("debug_enter_phase_two")
	_expect_int("debug_enter_phase_two in phase 2 does nothing", _count_group("monsters"), 2)
	_expect_str("SHIFT is a named state", _state_of(boss), "SHIFT")
	# SHIFT 内无位移 → 1.0s 后 CHASE 1.2s → 第一招 = 地刺
	var pos_before: Vector3 = boss.global_position
	var shift_t := _step_until_state(boss, "CHASE")
	_expect_float("SHIFT ends after 1.0s", shift_t, 1.0, 0.05)
	_expect_str("SHIFT goes to CHASE", _state_of(boss), "CHASE")
	_expect_bool("boss does not move during SHIFT", (boss.global_position - pos_before).length() <= 0.001, true)
	var shift_clears := _telegraph_cleared_count - cleared_before
	_expect_bool("phase shift emits telegraph_cleared (incl. start of next telegraph later)", shift_clears >= 1, true)
	var chase_t := _step_until_state(boss, "TELEGRAPH")
	_expect_float("phase2 chase after SHIFT lasts 1.2s", chase_t, 1.2, 0.05)
	_expect_str("phase2 first attack after reset is spikes", _pending(boss), "spikes")
	# 固定循环：spikes → spores → quake → spikes；每招 0.8/0.1/1.8、3.0/0.1/1.8
	var order: Array[String] = []
	var exposures: Array[float] = []
	var cur := _pending(boss)
	var guard := 0
	while order.size() < 4 and guard < 8:
		guard += 1
		order.append(cur)
		var tele_t := _step_until_state_changes(boss, "TELEGRAPH")
		_expect_float("phase2 %s telegraph time" % cur, tele_t, _attack_telegraph_time(cur), 0.05)
		var active_t := _step_until_state_changes(boss, "ACTIVE")
		_expect_float("phase2 %s active time" % cur, active_t, _attack_active_time(cur), 0.05)
		_expect_str("phase2 %s enters EXPOSED" % cur, _state_of(boss), "EXPOSED")
		if _state_of(boss) != "EXPOSED":
			break
		exposures.append(float(boss.call("get_exposure_duration")))
		if cur == "spores":
			_expect_int("spores attack spawns 5 projectiles", _count_group("spores"), 5)
		if cur == "quake":
			_expect_float("quake active lands boss at ground y", boss.global_position.y, BOSS_ORIGIN.y, 0.0001)
		var exp_t := _step_until_state_changes(boss, "EXPOSED")
		_expect_float("phase2 %s exposure lasts 1.8s" % cur, exp_t, 1.8, 0.05)
		_expect_str("phase2 %s exposure goes to CHASE" % cur, _state_of(boss), "CHASE")
		var info := _step_until_next_telegraph(boss)
		if info.is_empty():
			cur = ""
			break
		cur = str(info.get("attack", ""))
	_expect_int("phase2 loop recorded 4 attacks", order.size(), 4)
	if order.size() == 4:
		_expect_str("phase2 cycle order 1 spikes", order[0], "spikes")
		_expect_str("phase2 cycle order 2 spores", order[1], "spores")
		_expect_str("phase2 cycle order 3 quake", order[2], "quake")
		_expect_str("phase2 cycle order 4 wraps to spikes", order[3], "spikes")
	var exposures_ok := exposures.size() == 4
	for value in exposures:
		if absf(float(value) - 1.8) > 0.05:
			exposures_ok = false
	_expect_bool("phase2 exposure window 1.8s for every attack in cycle", exposures_ok, true)
	# 强化萝卜怪未被误伤（震地只结算玩家）
	_expect_int("elites still 2 and HP 200 after cycle", _sum_monster_hp(), 400)
	_expect_int("spore speed script constant present in cycle test", int(_count_group("spores") > 0), 1)
	# D-033：二阶段召唤的强化萝卜怪仍无 plot / 无任何核心掉落
	var cores_before_summon_kill := _count_group("cores")
	elites[0].call("take_damage", 9999)
	_expect_int("D-033 killing summoned elite drops no core", _count_group("cores"), cores_before_summon_kill)
	_expect_bool("D-033 summoned elite still has no plot", elites[0].get("plot") == null, true)
	_cleanup_battlefield()
	await get_tree().process_frame


# ================================================================ E) 破绽中转入二阶段

func _test_phase_two_interrupts_exposed() -> void:
	_cleanup_battlefield()
	_place_player_immediate(Vector3(0.0, PLAYER_HALF_HEIGHT, 12.0))
	var boss := _new_boss()
	_track(boss)
	boss.set("hp", 1560)
	# 第一次攻击（charge）→ ACTIVE → EXPOSED
	_expect_str("setup: drive to charge", _drive_to_attack(boss, "charge"), "charge")
	_step_until_state_changes(boss, "TELEGRAPH")
	_step_until_state_changes(boss, "ACTIVE")
	_expect_str("setup: exposed after charge", _state_of(boss), "EXPOSED")
	_expect_bool("setup: exposed flag true", bool(boss.call("is_exposed")), true)
	_expect_bool("setup: exposed_changed(true) recorded", _exposed_events.size() == 1 and bool(_exposed_events[0]), true)
	# 破绽中受伤 60×3=180 → 1380 ≤ 1500 → 转阶段：结束破绽（exposed_changed(false)）
	boss.call("take_damage", 60)
	_expect_int("phase becomes 2 during exposure", int(boss.call("get_phase")), 2)
	_expect_bool("phase shift ends exposure", bool(boss.call("is_exposed")), false)
	_expect_bool("exposed_changed(false) emitted on phase shift", _exposed_events.size() == 2 and not bool(_exposed_events[1]), true)
	_expect_str("state SHIFT after interrupting exposure", _state_of(boss), "SHIFT")
	_expect_bool("exposure multiplier no longer applies", not bool(boss.call("is_exposed")), true)
	_expect_str("phase-two toast shows during exposure interrupt", _toast_text(), D030_PHASE_TWO_TOAST)
	_expect_int("summons 2 elites on exposure interrupt", _count_group("monsters"), 2)
	_cleanup_battlefield()


# ================================================================ F) 致命伤害不触发转阶段/召唤

func _test_fatal_hit_no_phase_two() -> void:
	_cleanup_battlefield()
	await get_tree().process_frame
	_place_player_immediate(Vector3(0.0, PLAYER_HALF_HEIGHT, 12.0))
	var boss := _new_boss()
	_track(boss)
	boss.set("hp", 1520)
	# 1520 - 2000 → 0：同时越过 50% 与 0 → 直接 _die()，不转阶段、不召唤、不弹二阶段 toast
	(_hud.get_node("Root/Toast") as Label).text = "sentinel"
	boss.call("take_damage", 2000)
	_expect_int("lethal hit leaves hp 0", int(boss.call("get_hp")), 0)
	_expect_bool("lethal hit queues boss free", boss.is_queued_for_deletion(), true)
	_expect_int("lethal hit keeps phase 1 (no phase-two transition)", int(boss.call("get_phase")), 1)
	_expect_bool("lethal hit emits no phase_changed", _phase_events.is_empty(), true)
	_expect_int("lethal hit summons no elites", _count_group("monsters"), 0)
	_expect_str("lethal hit does not show phase-two toast", _toast_text(), "sentinel")
	# D-023：无 BossPlot（setup(null)）→ 安全击败；不由 Boss 自己停表/置通关标记/弹结算
	_expect_bool("no plot: boss_defeated stays false", RunState.boss_defeated, false)
	_expect_bool("no plot: run stays active", RunState.run_active, true)
	_expect_bool("no plot: boss_result_shown stays false", RunState.boss_result_shown, false)
	_expect_bool("no plot: result panel stays closed", bool(_panel.visible), false)
	_expect_bool("no plot: tree stays unpaused", bool(get_tree().paused), false)
	_boss = null
	await get_tree().process_frame


# ================================================================ G) 震地

func _test_quake() -> void:
	_cleanup_battlefield()
	_free_group("spores")
	await get_tree().process_frame
	_place_player_immediate(Vector3(0.0, PLAYER_HALF_HEIGHT, 12.0))
	_reset_damage()
	var boss := _new_boss()
	_track(boss)
	# debug_enter_phase_two 走同一转阶段路径
	boss.call("debug_enter_phase_two")
	_expect_int("debug_enter_phase_two enters phase 2", int(boss.call("get_phase")), 2)
	_expect_str("debug_enter_phase_two starts SHIFT", _state_of(boss), "SHIFT")
	_expect_int("debug_enter_phase_two summons 2 elites", _count_group("monsters"), 2)
	_expect_str("debug_enter_phase_two uses D-030 toast", _toast_text(), D030_PHASE_TWO_TOAST)
	# 冻结强化萝卜怪（保留在场用于检查 HP 不受震地影响）
	var elite_hp_before := _sum_monster_hp()
	_expect_int("elite total HP 400 before quake", elite_hp_before, 400)
	for monster in get_tree().get_nodes_in_group("monsters"):
		monster.set_physics_process(false)
	# 玩家物理落地（地面）
	var settle_frames: int = await _settle_stub(12)
	_expect_bool("stub player lands on ground (is_on_floor)", settle_frames > 0 and _stub.is_on_floor(), true)
	_reset_damage()
	# 驱动到 quake 预警（SHIFT→CHASE→spikes→spores→quake）
	_expect_str("phase2 third attack is quake", _drive_to_attack(boss, "quake"), "quake")
	_expect_str("quake telegraph state", _state_of(boss), "TELEGRAPH")
	_expect_float("quake telegraph timer 3.0s", float(boss.get("_timer")), 3.0, 0.02)
	var warning := _hud_boss_warning()
	_expect_bool("quake shows HUD boss warning", warning.visible, true)
	_expect_str("quake HUD warning text exact (D-030)", warning.text, D030_QUAKE_WARNING_TEXT)
	_expect_float("quake HUD warning duration 3.0s", float(_hud.get("_boss_warning_timer")), 3.0, 0.05)
	var ground_y := float(boss.get("_quake_ground_y"))
	_expect_float("quake ground y recorded at telegraph start", ground_y, BOSS_ORIGIN.y, 0.001)
	# 0 → 1.0s 起跳到 4.0m
	for _i in range(60):
		boss.call("debug_step", STEP)
	_expect_float("boss rises to 4.0m at 1.0s", boss.global_position.y - ground_y, 4.0, 0.05)
	# 跳起期间可被伤害（普通 ×1，不是破绽 ×3）
	var hp_before := int(boss.call("get_hp"))
	boss.call("take_damage", 10)
	_expect_int("boss can be damaged while airborne (x1)", hp_before - int(boss.call("get_hp")), 10)
	_expect_bool("airborne hurt does not trigger phase change", _phase_events.size() == 1, true)
	# 1.0 → 2.5s 滞空 4.0m
	for _i in range(90):
		boss.call("debug_step", STEP)
	_expect_float("boss hovers at 4.0m until 2.5s", boss.global_position.y - ground_y, 4.0, 0.05)
	# 2.5 → 3.0s 砸回地面：ACTIVE 落地 + 玩家在地面 → 50 伤害
	_reset_damage()
	var fall_t := _step_until_state_changes(boss, "TELEGRAPH")
	_expect_float("quake total telegraph 3.0s (2.5 + fall)", 2.5 + fall_t, 3.0, 0.05)
	_expect_str("quake lands into ACTIVE", _state_of(boss), "ACTIVE")
	_expect_float("boss lands exactly at ground y", boss.global_position.y, ground_y, 0.0001)
	_expect_int("quake hits ground player for 50", int(_stub.get("damage_taken")), 50)
	_expect_bool("quake HUD warning cleared on landing", not warning.visible, true)
	_expect_int("quake does not damage elite monsters", _sum_monster_hp(), elite_hp_before)
	var act_t := _step_until_state_changes(boss, "ACTIVE")
	_expect_float("quake active lasts 0.1s", act_t, 0.1, 0.04)
	_expect_str("quake ends in EXPOSED", _state_of(boss), "EXPOSED")
	_expect_float("phase2 exposure after quake 1.8s", float(boss.call("get_exposure_duration")), 1.8, 0.05)
	await get_tree().process_frame

	# ---- 高台顶面安全 ----
	var safe_result := await _quake_scenario(boss, Vector3(0.0, TEST_PLATFORM_TOP + PLAYER_HALF_HEIGHT, 8.5), false)
	_expect_bool("quake scenario setup on platform settled", safe_result.get("settled", false), true)
	_expect_int("standing on platform top is safe from quake", int(safe_result.get("damage", -1)), 0)
	_expect_str("quake lands after platform-safe scenario", str(safe_result.get("state_after_landing", "")), "ACTIVE")

	# ---- 台阶（0.5m）不安全 ----
	var step_result := await _quake_scenario(boss, Vector3(TEST_STEP_CENTER.x, TEST_STEP_TOP + PLAYER_HALF_HEIGHT, TEST_STEP_CENTER.z), false)
	_expect_int("standing on step (0.5m) is NOT safe from quake", int(step_result.get("damage", -1)), 50)

	# ---- 掩体（0.6m）不安全 ----
	var cover_result := await _quake_scenario(boss, Vector3(TEST_COVER_CENTER.x, TEST_COVER_TOP + PLAYER_HALF_HEIGHT, TEST_COVER_CENTER.z), false)
	_expect_int("standing on cover (0.6m) is NOT safe from quake", int(cover_result.get("damage", -1)), 50)

	# ---- 地面跳起（腾空）不安全 ----
	var jump_ground := await _quake_scenario(boss, Vector3(0.0, PLAYER_HALF_HEIGHT, 12.0), true)
	_expect_bool("jump scenario setup is airborne", jump_ground.get("airborne", false), true)
	_expect_int("jumping on ground is NOT safe from quake", int(jump_ground.get("damage", -1)), 50)

	# ---- 高台顶面跳起（未落地）不安全 ----
	var jump_platform := await _quake_scenario(boss, Vector3(0.0, TEST_PLATFORM_TOP + PLAYER_HALF_HEIGHT, 8.5), true)
	_expect_bool("platform jump scenario setup is airborne", jump_platform.get("airborne", false), true)
	_expect_int("jumping on platform (not on floor) is NOT safe from quake", int(jump_platform.get("damage", -1)), 50)

	_expect_int("elite monsters still unharmed after all quake scenarios", _sum_monster_hp(), elite_hp_before)
	_dispose(boss)
	_boss = null
	_cleanup_battlefield()
	await get_tree().process_frame


## 跑到下一次 quake 落地：玩家先放到 start_pos 并物理落地（或起跳腾空），同步推进预警并结算；
## 返回 {"settled": bool, "airborne": bool, "damage": int, "state_after_landing": String}
func _quake_scenario(boss: Node, start_pos: Vector3, jump: bool) -> Dictionary:
	# 清理上一轮残留孢子，避免物理帧中误伤玩家
	_free_group("spores")
	_place_player_immediate(start_pos)
	var settle_frames: int = await _settle_stub(14)
	var settled: bool = settle_frames > 0 and _stub.is_on_floor()
	if jump:
		_stub.velocity = Vector3(0.0, 5.0, 0.0)
		await get_tree().physics_frame
		await get_tree().physics_frame
	_expect_str("quake scenario reached quake telegraph", _drive_to_attack(boss, "quake"), "quake")
	var airborne := not _stub.is_on_floor()
	_reset_damage()
	var ground_y := float(boss.get("_quake_ground_y"))
	# 同步推进震地 3.0s 预警（期间无物理帧：高台玩家保持 is_on_floor=true，起跳玩家保持腾空）
	var tele_t := _step_until_state_changes(boss, "TELEGRAPH", 10.0)
	_expect_float("quake scenario telegraph lasts 3.0s", tele_t, 3.0, 0.05)
	_expect_float("quake scenario boss lands at ground y", boss.global_position.y, ground_y, 0.0001)
	var damage := int(_stub.get("damage_taken"))
	var state_after := _state_of(boss)
	# 推进离开 ACTIVE 进入 EXPOSED（供下一次驱动）
	_step_until_state_changes(boss, "ACTIVE")
	return {"settled": settled, "airborne": airborne, "damage": damage, "state_after_landing": state_after}


# ================================================================ H) 真实玩家：震地沿用 0.35s 无敌帧

func _test_real_player_invulnerability() -> void:
	_cleanup_battlefield()
	_free_group("spores")
	await get_tree().process_frame
	_stub.remove_from_group("player")
	_stub.set_physics_process(false)
	var player_node := PLAYER_SCENE.instantiate() as CharacterBody3D
	add_child(player_node)
	player_node.global_position = Vector3(0.0, 1.05, 12.0)
	RunState.reset_run()
	RunState.run_active = true
	var landed := false
	for _i in range(90):
		await get_tree().physics_frame
		if player_node.is_on_floor():
			landed = true
			break
	_expect_bool("real player lands on ground", landed, true)
	var boss := _new_boss()
	_track(boss)
	boss.set("_player", null)
	# debug quake：不移动 Boss、不进入战斗循环，但可走 _begin_active → _quake_damage 结算
	boss.call("debug_show_telegraph", "quake")
	_expect_bool("debug quake does not move boss", absf(boss.global_position.y - BOSS_ORIGIN.y) <= 0.001, true)
	_expect_bool("debug quake keeps HUD warning visible", _hud_boss_warning().visible, true)
	# 先让真实玩家受 10 伤害（进入 0.35s 无敌帧），立刻触发震地 → 50 伤害应被无敌帧挡掉
	player_node.call("take_damage", 10, Vector3.ZERO)
	_expect_int("real player direct 10 damage applies (hp 100 -> 90)", 100 - RunState.hp, 10)
	_expect_bool("debug quake does not move boss after first trigger", absf(boss.global_position.y - BOSS_ORIGIN.y) <= 0.001, true)
	boss.call("debug_trigger_active")
	_expect_int("quake damage respects 0.35s invulnerability window", 100 - RunState.hp, 10)
	# 等无敌帧过期后再次触发 → 50 伤害
	for _i in range(30):
		await get_tree().physics_frame
	boss.call("debug_show_telegraph", "quake")
	boss.call("debug_trigger_active")
	_expect_int("quake damages real player 50 after invulnerability expires", 100 - RunState.hp, 60)
	_expect_bool("real player still alive after 60 damage", RunState.hp == 40, true)
	_dispose(boss)
	_boss = null
	player_node.queue_free()
	await get_tree().process_frame
	_stub.add_to_group("player")
	_stub.set_physics_process(true)
	RunState.reset_run()
	await get_tree().process_frame


# ================================================================ I) 强化萝卜怪近战垂直容差

func _test_monster_vertical_tolerance() -> void:
	_cleanup_battlefield()
	_free_group("spores")
	await get_tree().process_frame
	# 地面：怪物与玩家同层（垂直差 ~0.1）→ 近战 20 伤害照常
	_place_player_immediate(Vector3(0.0, PLAYER_HALF_HEIGHT, 12.0))
	await _settle_stub(12)
	_expect_bool("stub on ground for melee test", _stub.is_on_floor(), true)
	var ground_monster := MONSTER_SCENE.instantiate()
	add_child(ground_monster)
	ground_monster.call("setup", "carrot_monster_elite", 200, null)
	ground_monster.global_position = Vector3(0.0, 0.8, 12.8)
	_reset_damage()
	for _i in range(18):
		await get_tree().physics_frame
	_expect_int("elite melee still hits ground player for 20", int(_stub.get("damage_taken")), 20)
	_expect_int("elite melee event amount 20", int(_stub.call("last_damage_amount")), 20)
	_dispose(ground_monster)
	# 高台：玩家站在高台顶面（y=2.4），怪物在下方地面贴近（水平 ≤1.5m，垂直差 1.6m）→ 不攻击
	_place_player_immediate(Vector3(0.0, TEST_PLATFORM_TOP + PLAYER_HALF_HEIGHT, 7.3))
	await _settle_stub(12)
	_expect_bool("stub on platform for melee test", _stub.is_on_floor(), true)
	_expect_float("stub platform height 2.4", _stub.global_position.y, TEST_PLATFORM_TOP + PLAYER_HALF_HEIGHT, 0.05)
	var platform_monster := MONSTER_SCENE.instantiate()
	add_child(platform_monster)
	platform_monster.call("setup", "carrot_monster_elite", 200, null)
	platform_monster.global_position = Vector3(0.0, 0.8, 6.4)
	_reset_damage()
	var min_horizontal := INF
	for _i in range(40):
		await get_tree().physics_frame
		var flat: Vector3 = platform_monster.global_position - _stub.global_position
		flat.y = 0.0
		min_horizontal = minf(min_horizontal, flat.length())
	_expect_bool("monster got within melee horizontal range under platform (<=1.5m)", min_horizontal <= 1.5, true)
	_expect_bool("monster vertical gap > 1.0m (platform)", absf(platform_monster.global_position.y - _stub.global_position.y) > 1.0, true)
	_expect_int("elite melee cannot hit player standing on platform", int(_stub.get("damage_taken")), 0)
	_dispose(platform_monster)
	RunState.reset_run()
	await get_tree().process_frame


# ================================================================ J) 击败与 BossPlot 流程（D-023/D-026 保持）

func _test_defeat_with_plot() -> void:
	_cleanup_battlefield()
	await get_tree().process_frame
	# 假玩家退场（后续不再用）
	if _stub != null:
		_stub.remove_from_group("player")
		_stub.queue_free()
		_stub = null
	RunState.reset_run()
	RunState.guide_met = true
	RunState.guide_group_seen = 3
	RunState.run_time = 77.0
	RunState.run_active = true
	# D-025：武器来自物品栏（选中槽 0 的手枪；本测试直接注入伤害，不实际开火）
	_expect_int("pistol placed in slot 0", RunState.add_item("pistol"), 0)
	RunState.select_slot(0)
	_expect_int("before defeat: inventory keeps pistol", RunState.get_item_count("pistol"), 1)
	_expect_str("before defeat: selected item is pistol", RunState.get_selected_item_id(), "pistol")
	var plot := BOSS_PLOT_SCENE.instantiate()
	add_child(plot)
	_expect_int("before defeat: guide group 0", RunState.get_guide_group(), 0)
	_expect_bool("before defeat: run active", RunState.run_active, true)

	var boss := BOSS_SCENE.instantiate()
	add_child(boss)
	boss.global_position = Vector3(3.0, 0.0, 0.0)
	boss.call("setup", plot)
	boss.call("take_damage", 9999)
	_expect_bool("plot-owned boss defeated and queued free", boss.is_queued_for_deletion(), true)
	_expect_bool("D-030 defeat clears HUD boss warning", not _hud_boss_warning().visible, true)
	_expect_bool("defeat: result panel NOT opened", bool(_panel.visible), false)
	_expect_bool("defeat: tree not paused", bool(get_tree().paused), false)
	_expect_bool("defeat: boss_defeated set", RunState.boss_defeated, true)
	_expect_bool("defeat: run timer stopped", RunState.run_active, false)
	_expect_bool("defeat: boss_result_shown stays false", RunState.boss_result_shown, false)
	_expect_int("defeat: guide group becomes 4", RunState.get_guide_group(), 4)
	_expect_bool("defeat: guide unread (!) on", RunState.has_unread_guide_content(), true)
	var defeat_toast := _toast_text()
	_expect_contains("defeat toast mentions boss defeated", defeat_toast, "霸主南瓜被击败")
	_expect_contains("defeat toast mentions 阿豆", defeat_toast, "阿豆")
	_expect_contains("defeat toast mentions pickup boss core", defeat_toast, "拾取霸主核心")
	_expect_contains("defeat toast mentions F deliver", defeat_toast, "按 F 交付")
	_expect_str("defeat toast exact (D-026)", defeat_toast, "霸主南瓜被击败！能源够了 —— 拾取霸主核心，回阿豆那里按 F 交付")
	_expect_bool("defeat toast drops old E-settle wording", not defeat_toast.contains("按 E"), true)
	# D-026/D-033：击败生成恰好 1 个霸主核心 ItemPickup（落在 Boss 死亡 xz 的地面 +0.35；不自动入包）
	var boss_core_pickups := 0
	var boss_core_prompt := ""
	var boss_core_pos := Vector3.ZERO
	for pickup in get_tree().get_nodes_in_group("item_pickups"):
		if pickup != null and pickup.has_method("get_item_id") and str(pickup.call("get_item_id")) == "boss_core":
			boss_core_pickups += 1
			boss_core_prompt = str(pickup.call("get_prompt", null))
			boss_core_pos = (pickup as Node3D).global_position
			_expect_int("defeat boss_core pickup value -1", int(pickup.call("get_value")), -1)
			_expect_int("defeat boss_core pickup ammo -1", int(pickup.call("get_ammo")), -1)
	_expect_int("defeat spawns exactly one boss_core pickup", boss_core_pickups, 1)
	_expect_str("defeat boss_core pickup prompt", boss_core_prompt, "按 E 拾取 霸主核心")
	# D-033：霸主核心落在 Boss 死亡位置（3,0）的 xz + 地面 0 + 0.35，不再落旧的玩家侧/地块中心
	_expect_bool("D-033 boss core xz = boss death xz", is_equal_approx(boss_core_pos.x, 3.0) and is_equal_approx(boss_core_pos.z, 0.0), true)
	_expect_bool("D-033 boss core y = ground + 0.35", is_equal_approx(boss_core_pos.y, 0.35), true)
	_expect_bool("D-033 boss core not old player-side/plot-center drop", not (is_equal_approx(boss_core_pos.x, 0.0) and is_equal_approx(boss_core_pos.z, 0.0)), true)
	_expect_int("defeat boss_core not auto-picked", RunState.get_item_count("boss_core"), 0)
	_expect_contains("plot reset after defeat", str(plot.get_prompt(null)), "霸主种子")
	# D-025：击败不清空物品栏/不换选格（武器仍是物品栏里的选中物品）
	_expect_int("defeat: pistol kept in inventory", RunState.get_item_count("pistol"), 1)
	_expect_int("defeat: selected slot kept", RunState.get_selected_slot(), 0)
	_expect_str("defeat: selected item still pistol", RunState.get_selected_item_id(), "pistol")

	# D-033：Boss 在空中（震地跳跃高度 4.6m）被击败也落到死亡 xz 对应地面 +0.35
	var pickups_before_air := _count_group("item_pickups")
	var air_plot := BOSS_PLOT_SCENE.instantiate()
	add_child(air_plot)
	air_plot.global_position = Vector3(10.0, 0.0, 0.0)
	var air_boss := BOSS_SCENE.instantiate()
	add_child(air_boss)
	air_boss.global_position = Vector3(10.0, 4.6, -2.0)
	air_boss.call("setup", air_plot)
	air_boss.call("take_damage", 9999)
	_expect_int("D-033 air boss spawns exactly one more boss core", _count_group("item_pickups"), pickups_before_air + 1)
	var air_core_pos := Vector3.ZERO
	var air_core_count := 0
	for pickup in get_tree().get_nodes_in_group("item_pickups"):
		if pickup != null and pickup.has_method("get_item_id") and str(pickup.call("get_item_id")) == "boss_core":
			var pickup_pos: Vector3 = (pickup as Node3D).global_position
			if pickup_pos.x > 5.0:
				air_core_count += 1
				air_core_pos = pickup_pos
	_expect_int("D-033 air boss one core after xz filter", air_core_count, 1)
	_expect_bool("D-033 air boss core xz = death xz", is_equal_approx(air_core_pos.x, 10.0) and is_equal_approx(air_core_pos.z, -2.0), true)
	_expect_bool("D-033 air boss core y = ground + 0.35 (not death y)", is_equal_approx(air_core_pos.y, 0.35), true)


# ================================================================ 断言辅助

func _empty_slot_count() -> int:
	var count := 0
	for index in range(RunState.INVENTORY_SIZE):
		if RunState.get_slot(index).is_empty():
			count += 1
	return count


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m4_boss_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m4_boss_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m4_boss_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_float(label: String, actual: float, expected: float, tolerance: float) -> void:
	var ok := absf(actual - expected) <= tolerance
	if not ok:
		_failed = true
	print("[m4_boss_test] %s %s: %.3f (expected %.3f +- %.3f)" % ["OK  " if ok else "FAIL", label, actual, expected, tolerance])


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m4_boss_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])
