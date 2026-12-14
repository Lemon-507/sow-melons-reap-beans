extends Node
## M2 地块集成测试：实例 Plot.tscn，走「种植 → 浇水/施肥 → 成熟 → 提前收割 → 变异萝卜怪」全流程。
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m2_plot_test.tscn -Frames 300 -NoImport
##
## 与 m2_growth_test 的分工：那个测纯状态机，这个测地块节点与 RunState 的集成
## （种子消耗、金币入账、HUD 文本、变异怪物提示）。D-019：胡萝卜 10s 成熟 / 20s 萝卜怪 / 施肥 +15。

const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")

var _failed: bool = false
var _plot: Node = null
var _gold_before_harvest: int = 0


func _ready() -> void:
	RunState.reset_run()
	# M3 起初始库存为 0（自动售货机购买）；测试直接注入库存（D-023：不依赖对话面板/自动冒泡）
	RunState.seed_stock["carrot"] = 3
	RunState.selected_seed_id = "carrot"
	RunState.fertilizer_count = 5
	_plot = PLOT_SCENE.instantiate()
	add_child(_plot)

	_test_plant_and_care()
	_test_harvest_settlement()
	_test_monster_placeholder()

	print("[m2_plot_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


func _test_plant_and_care() -> void:
	RunState.select_seed("carrot")
	var seeds_before := RunState.seed_count("carrot")
	var prompt_empty: String = str(_plot.get_prompt(null))
	_expect_contains("empty plot prompt", prompt_empty, "按 E 种下")

	_plot.interact(null)
	_expect_int("seed consumed", RunState.seed_count("carrot"), seeds_before - 1)
	_expect_contains("planted prompt", _plot.get_prompt(null), "胡萝卜")

	_expect_bool("water first", _plot.water_crop() == "浇水 +1 格（1/1）", true)
	_expect_bool("water capped", _plot.water_crop() == "水量已够（1/1）", true)
	_expect_true("fertilize 1", _plot.fertilize_crop().begins_with("施肥 +15"))
	_expect_true("fertilize 2", _plot.fertilize_crop().begins_with("施肥 +15"))
	_expect_true("fertilize capped", _plot.fertilize_crop().begins_with("施肥已达上限"))

	var status: String = str(_plot.get_crop_status_text())
	_expect_contains("status water", status, "水 1/1")
	_expect_contains("status fert", status, "肥 2/2")

	# D-019：胡萝卜 10s 成熟 + 5s 变异窗口：推到 11s 落在成熟窗口内
	_plot.debug_advance(11.0)
	_expect_contains("mature prompt", _plot.get_prompt(null), "提前收割")
	_expect_contains("mature status", _plot.get_crop_status_text(), "成熟")


func _test_harvest_settlement() -> void:
	_gold_before_harvest = RunState.gold
	_plot.interact(null)
	var gained := RunState.gold - _gold_before_harvest
	_expect_int("harvest gold", gained, RunState.get_crop("carrot").early_harvest_price)
	_expect_contains("plot cleared", _plot.get_prompt(null), "按 E 种下")
	_expect_bool("status cleared", _plot.get_crop_status_text().is_empty(), true)


func _test_monster_placeholder() -> void:
	# D-019：胡萝卜；浇水后 5s 发芽 + 5s 成长 + 5s 窗口 + 5s 预警 = 20s 进入萝卜怪
	RunState.select_seed("carrot")
	_plot.interact(null)
	_plot.water_crop()
	_plot.debug_advance(20.5)
	var prompt: String = str(_plot.get_prompt(null))
	_expect_contains("monster prompt", prompt, "萝卜怪")
	_expect_contains("monster hp in prompt", prompt, "HP 30")
	_expect_contains("monster status", _plot.get_crop_status_text(), "萝卜怪")
	_plot.interact(null)


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m2_plot_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_true(label: String, actual: bool) -> void:
	_expect_bool(label, actual, true)


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m2_plot_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m2_plot_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])
