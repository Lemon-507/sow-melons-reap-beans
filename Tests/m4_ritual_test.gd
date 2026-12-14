extends Node
## M4-S1 养育仪式回归测试（D-019：投喂物改为强化核心）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m4_ritual_test.tscn -Frames 300 -NoImport
##
## 覆盖：boss 地种霸主种子 → 浇水 → 施肥 → 投喂 1 个强化核心（普通核心不能顶替；顺序/消耗校验）→
## 5s 破土 → BOSS 实体生成（HP 3000）→ 击败后地块复位。

const BOSS_PLOT_SCENE := preload("res://Scenes/Props/BossPlot.tscn")
const RESULT_PANEL := preload("res://Scenes/UI/ResultPanel.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")

var _failed: bool = false
var _plot: Node = null
var _panel: Node = null
var _hud: Node = null


func _ready() -> void:
	RunState.reset_run()
	RunState.seed_stock = {"carrot": 0, "pumpkin": 0, "boss": 1}
	RunState.core_values.clear()
	RunState.elite_core_values.clear()
	RunState.add_core(150)  # 普通核心：不能用于仪式投喂
	RunState.gold = 150
	RunState.run_time = 123.0
	RunState.run_active = true
	_hud = HUD_SCENE.instantiate()
	add_child(_hud)
	_panel = RESULT_PANEL.instantiate()
	add_child(_panel)
	_plot = BOSS_PLOT_SCENE.instantiate()
	add_child(_plot)
	_test_ritual_steps()
	_test_water_before_plant()
	print("[m4_ritual_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


func _test_ritual_steps() -> void:
	_expect_contains("empty prompt", str(_plot.get_prompt(null)), "霸主种子")
	_plot.interact(null)
	_expect_int("boss seed consumed", RunState.seed_count("boss"), 0)
	_expect_contains("step1 prompt", str(_plot.get_prompt(null)), "浇水")
	# 顺序校验：未浇水就施肥应被拒绝
	_expect_contains("fertilize too early", str(_plot.fertilize_crop()), "先浇水")
	_expect_contains("water ok", str(_plot.water_crop()), "仪式 1/3")
	_expect_contains("step2 prompt", str(_plot.get_prompt(null)), "施肥")
	_expect_contains("water again no-op", str(_plot.water_crop()), "水已足够")
	_expect_contains("fertilize ok", str(_plot.fertilize_crop()), "仪式 2/3")
	_expect_contains("step3 prompt", str(_plot.get_prompt(null)), "投喂")
	_expect_contains("step3 prompt mentions elite core", str(_plot.get_prompt(null)), "强化核心")
	_expect_int("normal core before feed", RunState.core_count(), 1)
	_expect_int("elite cores before feed", RunState.elite_core_count(), 0)
	# 普通核心不能顶替强化核心
	_plot.interact(null)
	_expect_contains("feed without elite core toast", _toast_text(), "强化核心")
	_expect_int("normal core not consumed by ritual", RunState.core_count(), 1)
	_expect_int("elite cores still 0", RunState.elite_core_count(), 0)
	_expect_contains("still at step3 prompt", str(_plot.get_prompt(null)), "投喂")
	# 补 1 个强化核心后投喂成功
	RunState.add_elite_core(450)
	_expect_contains("step3 prompt with elite core", str(_plot.get_prompt(null)), "背包 1")
	_plot.interact(null)
	_expect_int("elite core consumed", RunState.elite_core_count(), 0)
	_expect_int("normal core kept after feed", RunState.core_count(), 1)
	_expect_contains("feed success toast", _toast_text(), "强化核心投喂完成")
	_expect_contains("waiting prompt", str(_plot.get_prompt(null)), "破土")

	_plot.debug_advance_ritual(5.1)
	var bosses := get_tree().get_nodes_in_group("boss")
	_expect_int("boss spawned", bosses.size(), 1)
	if bosses.size() > 0:
		var boss: Node = bosses[0]
		_expect_int("boss hp", int(boss.call("get_hp")), 3000)
		boss.call("take_damage", 2999)
		_expect_int("boss hp after damage", int(boss.call("get_hp")), 1)
		boss.call("take_damage", 1)
	_expect_contains("plot reset after boss die", str(_plot.get_prompt(null)), "霸主种子")
	_expect_int("normal core kept after boss", RunState.core_count(), 1)
	_expect_bool("result panel opened", bool(_panel.visible), true)
	_expect_bool("run timer stopped", RunState.run_active, false)
	_panel.call("close")


func _test_water_before_plant() -> void:
	# 击倒后地块复位，再验证空地上的浇水会被拒绝
	_expect_contains("water on empty", str(_plot.water_crop()), "先按 E 种下")


## 读取 HUD 的 toast 文本（用于断言提示文案）
func _toast_text() -> String:
	if _hud == null:
		return ""
	return str(_hud.get_node("Root/Toast").text)


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m4_ritual_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m4_ritual_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m4_ritual_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])
