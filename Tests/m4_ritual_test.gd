extends Node
## M4-S1 养育仪式回归测试（D-019：投喂物改为强化核心；D-023：击败后不弹结算、延后回阿豆结算）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m4_ritual_test.tscn -Frames 300 -NoImport
##
## 覆盖：boss 地种霸主种子 → 浇水 → 施肥 → 投喂 1 个强化核心（基础核心不能顶替；顺序/消耗校验）→
## 5s 破土 → BOSS 实体生成（HP 3000）→ 击败后地块复位。
## D-023：击败后**不打开 ResultPanel**（不暂停）、boss_defeated=true、run_active=false（停表）、
## boss_result_shown 仍为 false、阶段 4 的「!」逻辑亮（组 4 已读后仍亮到结算打开）、toast 提示回阿豆；
## 第二次按 E 打开结算的交互留给 m5_tutorial_test。

const BOSS_PLOT_SCENE := preload("res://Scenes/Props/BossPlot.tscn")
const RESULT_PANEL := preload("res://Scenes/UI/ResultPanel.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")

var _failed: bool = false
var _plot: Node = null
var _panel: Node = null
var _hud: Node = null


func _ready() -> void:
	RunState.reset_run()
	# D-023：击败前已聊过（guide_met=true）且阵前组 3 已读；击败后「!」只应由阶段 4 条件点亮
	RunState.guide_met = true
	RunState.seed_stock = {"carrot": 0, "pumpkin": 0, "boss": 1}
	RunState.core_values.clear()
	RunState.elite_core_values.clear()
	RunState.add_core(150)  # 基础核心：不能用于仪式投喂（同时置 guide_base_core_obtained → 组 2）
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
	await _test_defeat_stays_unsettled()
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
	_expect_int("base core before feed", RunState.core_count(), 1)
	_expect_int("elite cores before feed", RunState.elite_core_count(), 0)
	# 基础核心不能顶替强化核心
	_plot.interact(null)
	_expect_contains("feed without elite core toast", _toast_text(), "强化核心")
	_expect_int("base core not consumed by ritual", RunState.core_count(), 1)
	_expect_int("elite cores still 0", RunState.elite_core_count(), 0)
	_expect_contains("still at step3 prompt", str(_plot.get_prompt(null)), "投喂")
	# 补 1 个强化核心后投喂成功
	RunState.add_elite_core(450)
	_expect_contains("step3 prompt with elite core", str(_plot.get_prompt(null)), "背包 1")
	_plot.interact(null)
	_expect_int("elite core consumed", RunState.elite_core_count(), 0)
	_expect_int("base core kept after feed", RunState.core_count(), 1)
	_expect_contains("feed success toast", _toast_text(), "强化核心投喂完成")
	_expect_contains("waiting prompt", str(_plot.get_prompt(null)), "破土")
	# D-023：投喂强化核心后组 3 已读 → 击败前「!」暂熄（对照击败后阶段 4 重新点亮）
	RunState.mark_guide_group_seen()
	_expect_int("guide group 3 before boss", RunState.get_guide_group(), 3)
	_expect_bool("guide unread off before boss (group 3 seen)", RunState.has_unread_guide_content(), false)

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
	_expect_int("base core kept after boss", RunState.core_count(), 1)
	# ---------------- D-023：击败 ≠ 结算 ----------------
	# 旧规则“击败即弹 ResultPanel”作废：击败只置标记/停表/提示回阿豆，不打开结算、不暂停
	_expect_bool("defeat: result panel NOT opened", bool(_panel.visible), false)
	_expect_bool("defeat: tree not paused", bool(get_tree().paused), false)
	_expect_bool("defeat: boss_defeated set", RunState.boss_defeated, true)
	_expect_bool("defeat: run timer stopped", RunState.run_active, false)
	_expect_bool("defeat: boss_result_shown still false", RunState.boss_result_shown, false)
	_expect_bool("defeat: guide_met kept true", RunState.guide_met, true)
	_expect_int("defeat: guide group becomes 4", RunState.get_guide_group(), 4)
	_expect_bool("defeat: guide unread (!) on", RunState.has_unread_guide_content(), true)
	var defeat_toast := _toast_text()
	_expect_contains("defeat toast: boss defeated", defeat_toast, "霸主南瓜被击败")
	_expect_contains("defeat toast: back to guide (阿豆)", defeat_toast, "阿豆")
	_expect_contains("defeat toast: press E to settle", defeat_toast, "按 E")
	# 阶段 4 最后一句被显示（组 4 记为已读）后「!」仍亮：boss_defeated 且尚未打开结算
	RunState.mark_guide_group_seen()
	_expect_int("guide group seen becomes 4", RunState.guide_group_seen, 4)
	_expect_bool("guide unread (!) stays on until result shown", RunState.has_unread_guide_content(), true)


## 多跑几帧：确认停表（run_active=false → HUD 不再累加 run_time）且结算面板不会延迟弹出
func _test_defeat_stays_unsettled() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("run_time frozen after defeat (timer stopped)", absf(RunState.run_time - 123.0) < 0.0001, true)
	_expect_bool("defeat: result panel still closed after frames", bool(_panel.visible), false)
	_expect_bool("defeat: tree still unpaused after frames", bool(get_tree().paused), false)
	_expect_bool("defeat: boss_result_shown still false after frames", RunState.boss_result_shown, false)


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
