extends Node
## M4-S2 两阶段 BOSS 战斗回归测试（D-023：击败不弹结算 / 停表 / 阶段 4 标记；无 BossPlot 时安全）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m4_boss_test.tscn -Frames 600 -NoImport
##
## 用假玩家 + debug_step 同步推进状态机（不依赖真实物理帧），覆盖：
## 一阶段攻击命中玩家、核心暴露 ×3 伤害；二阶段触发、召唤 2 只萝卜怪、暴露窗口 1.8s；
## 击败：
##   - 无 BossPlot（setup(null)）：不抛错，不由 Boss 自己停表/置通关标记/弹结算；
##   - 由 BossPlot 拥有（setup(plot)）：BossPlot.on_boss_defeated() → boss_defeated=true、run_active=false、
##     boss_result_shown 仍 false、不打开 ResultPanel（不暂停）、新 toast 引导拾取霸主核心并回阿豆按 F 交付、
##     生成恰好 1 个 boss_core ItemPickup、地块复位。
## 交付/结算（拾取霸主核心后 F 交付）留给 m5_tutorial_test / m4_result_test。
## D-025：武器改为物品栏里的选中物品；本测试只驱动 Boss 状态机（伤害用 take_damage 直接注入），
## 额外验证初始 5 格空/无武器、击败不清空物品栏（Boss/数值/击败归属逻辑不变）。

const BOSS_SCENE := preload("res://Scenes/Props/Boss.tscn")
const BOSS_PLOT_SCENE := preload("res://Scenes/Props/BossPlot.tscn")
const RESULT_PANEL := preload("res://Scenes/UI/ResultPanel.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
const STUB_PLAYER := preload("res://Tests/boss_test_player.gd")

var _failed: bool = false
var _boss: Node = null
var _stub: CharacterBody3D = null
var _panel: Node = null
var _hud: Node = null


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
	# HUD 在击败归属子测试中才实例化：假玩家（boss_test_player）只用于 Boss 状态机，
	# 不提供 HUD 调试行需要的 is_sprinting；避免 HUD 在假玩家存活期间读取该属性（见 _test_defeat_with_plot）。
	_panel = RESULT_PANEL.instantiate()
	add_child(_panel)
	_boss = BOSS_SCENE.instantiate()
	add_child(_boss)
	_boss.call("setup", null)
	_boss.global_position = Vector3.ZERO
	_stub = CharacterBody3D.new()
	_stub.set_script(STUB_PLAYER)
	add_child(_stub)
	_stub.global_position = Vector3(0, 0.9, 4.0)

	_test_phase_one()
	_test_phase_two()
	_test_defeat_with_plot()
	# 清理：恢复暂停/鼠标并移除本测试创建的节点
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for node in [_boss, _panel, _hud]:
		if node != null and is_instance_valid(node):
			node.queue_free()
	print("[m4_boss_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


func _test_phase_one() -> void:
	var reached := false
	for index in range(1200):
		_boss.call("debug_step", 1.0 / 60.0)
		if bool(_boss.call("is_exposed")):
			reached = true
			break
	_expect_bool("phase1 exposed after attack", reached, true)
	_expect_bool("player took damage in phase1", int(_stub.get("damage_taken")) > 0, true)
	var hp_before: int = int(_boss.call("get_hp"))
	_boss.call("take_damage", 10)
	_expect_int("exposed damage x3", hp_before - int(_boss.call("get_hp")), 30)
	_expect_int("still phase one", int(_boss.call("get_phase")), 1)


func _test_phase_two() -> void:
	# 等一阶段暴露结束
	for index in range(1200):
		_boss.call("debug_step", 1.0 / 60.0)
		if not bool(_boss.call("is_exposed")):
			break
	_boss.set("hp", 1520)
	_boss.call("take_damage", 20)
	_expect_int("entered phase two", int(_boss.call("get_phase")), 2)
	var carrot_monster_count := 0
	var wrong_kind := 0
	for monster in get_tree().get_nodes_in_group("monsters"):
		carrot_monster_count += 1
		if str(monster.get("kind")) != "carrot_monster":
			wrong_kind += 1
	_expect_bool("summoned 2 carrot monsters", carrot_monster_count >= 2, true)
	_expect_int("summoned monsters kind carrot_monster", wrong_kind, 0)

	var reached := false
	for index in range(2400):
		_boss.call("debug_step", 1.0 / 60.0)
		if bool(_boss.call("is_exposed")):
			reached = true
			break
	_expect_bool("phase2 exposed after attack", reached, true)
	if reached:
		_expect_float("phase2 exposure window ~1.8s", float(_boss.call("get_exposure_duration")), 1.8, 0.15)
	_boss.call("take_damage", 9999)
	_expect_bool("boss defeated and queued free", _boss.is_queued_for_deletion(), true)
	# D-023：无 BossPlot（setup(null)）→ 安全击败；不由 Boss 自己停表/置通关标记/弹结算
	_expect_bool("no plot: boss_defeated stays false", RunState.boss_defeated, false)
	_expect_bool("no plot: run stays active", RunState.run_active, true)
	_expect_bool("no plot: boss_result_shown stays false", RunState.boss_result_shown, false)
	_expect_bool("no plot: result panel stays closed", bool(_panel.visible), false)
	_expect_bool("no plot: tree stays unpaused", bool(get_tree().paused), false)


## D-023 真实路径：Boss 由 BossPlot 拥有 → 击败只停表/置标记/引导回阿豆，不打开结算
func _test_defeat_with_plot() -> void:
	# 假玩家退场后再实例化 HUD（HUD 调试行读取真实玩家的 is_sprinting；假玩家不提供该属性）
	if _stub != null:
		_stub.remove_from_group("player")
		_stub.queue_free()
		_stub = null
	_hud = HUD_SCENE.instantiate()
	add_child(_hud)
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
	# D-026：击败生成恰好 1 个霸主核心 ItemPickup（无玩家时落在地块中心；不自动入包）
	var boss_core_pickups := 0
	var boss_core_prompt := ""
	for pickup in get_tree().get_nodes_in_group("item_pickups"):
		if pickup != null and pickup.has_method("get_item_id") and str(pickup.call("get_item_id")) == "boss_core":
			boss_core_pickups += 1
			boss_core_prompt = str(pickup.call("get_prompt", null))
			_expect_int("defeat boss_core pickup value -1", int(pickup.call("get_value")), -1)
			_expect_int("defeat boss_core pickup ammo -1", int(pickup.call("get_ammo")), -1)
	_expect_int("defeat spawns exactly one boss_core pickup", boss_core_pickups, 1)
	_expect_str("defeat boss_core pickup prompt", boss_core_prompt, "按 E 拾取 霸主核心")
	_expect_int("defeat boss_core not auto-picked", RunState.get_item_count("boss_core"), 0)
	_expect_contains("plot reset after defeat", str(plot.get_prompt(null)), "霸主种子")
	# D-025：击败不清空物品栏/不换选格（武器仍是物品栏里的选中物品）
	_expect_int("defeat: pistol kept in inventory", RunState.get_item_count("pistol"), 1)
	_expect_int("defeat: selected slot kept", RunState.get_selected_slot(), 0)
	_expect_str("defeat: selected item still pistol", RunState.get_selected_item_id(), "pistol")


func _empty_slot_count() -> int:
	var count := 0
	for index in range(RunState.INVENTORY_SIZE):
		if RunState.get_slot(index).is_empty():
			count += 1
	return count


func _toast_text() -> String:
	if _hud == null:
		return ""
	return str(_hud.get_node("Root/Toast").text)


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
	print("[m4_boss_test] %s %s: %.2f (expected %.2f +- %.2f)" % ["OK  " if ok else "FAIL", label, actual, expected, tolerance])


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m4_boss_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])
