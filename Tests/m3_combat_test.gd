extends Node
## M3 战斗基础回归测试（M3-S1）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m3_combat_test.tscn -Frames 300 -NoImport
##
## 覆盖：RunState 生命值（扣血/死亡钳制/回满）、萝卜怪 HP 与受击死亡、
## 地块变异生成萝卜怪实体（D-019：胡萝卜 20s）、击败后地块清空 + 掉落基础核心（内部 kind=normal）。

const MONSTER_SCENE := preload("res://Scenes/Props/Monster.tscn")
const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")

var _failed: bool = false


func _ready() -> void:
	RunState.reset_run()
	# M3 起初始库存为 0（自动售货机购买）；测试直接注入库存（D-023：不依赖对话面板/自动冒泡）
	RunState.seed_stock["carrot"] = 3
	RunState.selected_seed_id = "carrot"
	_test_weapon_stats()
	_test_run_state_health()
	_test_monster_stats()
	_test_plot_monster_kill()
	_test_aim_resolution()
	print("[m3_combat_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


## D-017：武器参数锁定（手枪 15/6 发点按；步枪 15/30 发 0.2s 可长按；草叉 10 伤害）
func _test_weapon_stats() -> void:
	var pistol: Dictionary = PlayerTool.WEAPONS["pistol"]
	var rifle: Dictionary = PlayerTool.WEAPONS["rifle"]
	_expect_int("pistol damage", int(pistol["damage"]), 15)
	_expect_int("pistol magazine", int(pistol["magazine"]), 6)
	_expect_bool("pistol semi-auto", bool(pistol.get("auto", true)), false)
	_expect_int("rifle damage", int(rifle["damage"]), 15)
	_expect_int("rifle magazine", int(rifle["magazine"]), 30)
	_expect_bool("rifle auto-fire", bool(rifle.get("auto", false)), true)
	_expect("rifle fire interval", float(rifle["cooldown"]), 0.2, 0.001)
	_expect_int("melee pitchfork damage", PlayerTool.MELEE_DAMAGE, 10)
	_expect_int("melee range (cm)", int(round(PlayerTool.MELEE_RANGE * 100.0)), 220)
	_expect_int("melee cooldown (ms)", int(round(PlayerTool.MELEE_COOLDOWN * 1000.0)), 600)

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


func _test_monster_stats() -> void:
	var carrot_monster := MONSTER_SCENE.instantiate()
	add_child(carrot_monster)
	carrot_monster.call("setup", "carrot_monster", 30, null)
	_expect_int("carrot monster hp", int(carrot_monster.call("get_hp")), 30)
	carrot_monster.call("take_damage", 10)
	_expect_int("carrot monster hp after 10", int(carrot_monster.call("get_hp")), 20)
	carrot_monster.call("take_damage", 20)
	_expect_bool("carrot monster dead -> queued free", carrot_monster.is_queued_for_deletion(), true)



func _test_plot_monster_kill() -> void:
	# D-019：胡萝卜；浇水后 5s 发芽 + 5s 成长 + 5s 窗口 + 5s 预警 = 20s 进入萝卜怪
	RunState.select_seed("carrot")
	var plot := PLOT_SCENE.instantiate()
	add_child(plot)
	plot.interact(null)
	plot.water_crop()
	plot.debug_advance(20.5)
	var prompt: String = str(plot.get_prompt(null))
	_expect_contains("monster prompt", prompt, "萝卜怪")

	var plot_monsters: Array = []
	for node in get_tree().get_nodes_in_group("monsters"):
		if node.get("plot") == plot:
			plot_monsters.append(node)
	_expect_int("monster spawned for plot", plot_monsters.size(), 1)
	if plot_monsters.size() > 0:
		plot_monsters[0].call("take_damage", 9999)
	var after: String = str(plot.get_prompt(null))
	_expect_contains("plot reset after kill", after, "按 E 种下")
	var cores := get_tree().get_nodes_in_group("cores")
	_expect_int("core dropped", cores.size(), 1)
	if cores.size() > 0:
		_expect_str("normal core kind", str(cores[0].get("kind")), "normal")


func _test_aim_resolution() -> void:
	# 回归：瞄准射线命中没有 plot_ref meta 的对象（回收核心/害虫）时不能报错
	var core := preload("res://Scenes/Props/CorePickup.tscn").instantiate()
	add_child(core)
	_expect_bool("core aim -> null", PlayerTool.resolve_aim_plot(core) == null, true)

	var plot := PLOT_SCENE.instantiate()
	add_child(plot)
	var aim_body: Node = null
	for child in plot.get_children():
		if child is StaticBody3D and child.has_meta("plot_ref"):
			aim_body = child
	_expect_bool("plot aim resolved", PlayerTool.resolve_aim_plot(aim_body) == plot, true)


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


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m3_combat_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])
func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_combat_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect(label: String, actual: float, expected: float, tolerance: float) -> void:
	var ok := absf(actual - expected) <= tolerance
	if not ok:
		_failed = true
	print("[m3_combat_test] %s %s: %.3f (expected %.3f +- %.3f)" % ["OK  " if ok else "FAIL", label, actual, expected, tolerance])
