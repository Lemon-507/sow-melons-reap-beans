extends Node
## M4-S2 两阶段 BOSS 战斗回归测试
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m4_boss_test.tscn -Frames 600 -NoImport
##
## 用假玩家 + debug_step 同步推进状态机（不依赖真实物理帧），覆盖：
## 一阶段攻击命中玩家、核心暴露 ×3 伤害；二阶段触发、召唤 2 只萝卜怪、暴露窗口 1.8s；击败释放。

const BOSS_SCENE := preload("res://Scenes/Props/Boss.tscn")
const STUB_PLAYER := preload("res://Tests/boss_test_player.gd")

var _failed: bool = false
var _boss: Node = null
var _stub: CharacterBody3D = null


func _ready() -> void:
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
