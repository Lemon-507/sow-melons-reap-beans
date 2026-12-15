extends Node
## M4-S1 养育仪式回归测试（D-025：选中物品 + 左键仪式；E 只提示不推进；击败后延后结算）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m4_ritual_test.tscn -Frames 300 -NoImport
##
## 覆盖（D-025 新规则）：
## - 仪式四步全部走 PlayerTool 左键入口（选中对应物品再按左键）：
##   选中霸主种子 → 选中喷壶 → 选中肥料 → 选中强化核心（只消耗选中的那一枚）；
##   喷壶/草叉不消耗；基础核心不能投喂（左键只提示、直接调 BossPlot 也拒绝）。
## - E（Plot.interact）绝不推进仪式、不消耗；空地/已种下/待投喂三种阶段都验证。
## - 顺序/阶段文案：未浇水先施肥、未施肥先投喂、重复浇水、空场地浇水、未选对物品。
## - 5s 破土（4.9s 不出、再 0.2s 破土）；BOSS HP 3000；击败后地块复位。
## - D-026：击败后**不打开 ResultPanel**（不暂停）、boss_defeated=true、run_active=false（停表）、
##   boss_result_shown 仍为 false、阶段 4 的「!」亮、新 toast 引导拾取霸主核心并回阿豆按 F 交付；
##   同时生成恰好 1 个 boss_core ItemPickup（value=-1/ammo=-1、不自动入包）；交付结算留给 m5_tutorial_test。
## 每段开始前 RunState.reset_run() 并显式设置 guide 标记/选中物品；结束恢复 paused/mouse 并清理节点。

const BOSS_PLOT_SCENE := preload("res://Scenes/Props/BossPlot.tscn")
const RESULT_PANEL := preload("res://Scenes/UI/ResultPanel.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")

## 逐字文案（与 Tests/_tmp/D025_CONTRACT.md §4/§6 一致）
const EMPTY_PROMPT := "霸主南瓜地：选中霸主种子按左键种下"
const PLANTED_PROMPT := "养育仪式 1/3：选中喷壶按左键浇水"
const WATERED_PROMPT := "养育仪式 2/3：选中肥料按左键施肥"
const FERTILIZED_PROMPT := "养育仪式 3/3：选中强化核心按左键投喂"
const ORDER_HINT := "现在不需要投喂强化核心（仪式顺序：霸主种子 → 浇水 → 施肥 → 强化核心）"
const BASE_CORE_HINT := "基础核心：可购买步枪 / 交给阿豆（F）；霸主仪式需要强化核心"

var _failed: bool = false
var _hud: Node = null
var _panel: Node = null
var _player: CharacterBody3D = null
var _tool: Node = null
var _plot: Node = null


func _ready() -> void:
	_hud = HUD_SCENE.instantiate()
	add_child(_hud)
	_panel = RESULT_PANEL.instantiate()
	add_child(_panel)
	_player = PLAYER_SCENE.instantiate()
	add_child(_player)
	_player.global_position = Vector3(0.0, 0.0, 1.5)
	_tool = _player.get_node("PlayerTool")

	_test_ritual_steps()
	await _test_defeat_stays_unsettled()
	_test_water_before_plant()

	# 清理：恢复暂停/鼠标并移除本测试创建的节点
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for node in [_plot, _player, _hud, _panel]:
		if node != null and is_instance_valid(node):
			node.queue_free()
	print("[m4_ritual_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


## 每段开始：重置单局状态（5 格空/金币 0/HP 100/标记归 0，保留 guide_met/auto_shown）→
## 显式设置 guide 标记 → 新 BossPlot + 玩家站位 → 按顺序放入本次仪式所需物品。
func _begin_run(items: Array) -> void:
	RunState.reset_run()
	RunState.guide_met = true
	RunState.run_time = 123.0
	RunState.run_active = true
	_new_plot()
	_player.global_position = Vector3(0.0, 0.0, 1.5)
	for entry in items:
		var value := -1
		if entry.size() > 1:
			value = int(entry[1])
		RunState.add_item(str(entry[0]), value)


func _new_plot() -> Node:
	if _plot != null and is_instance_valid(_plot):
		if _plot.get_parent() != null:
			_plot.get_parent().remove_child(_plot)
		_plot.queue_free()
	_plot = BOSS_PLOT_SCENE.instantiate()
	add_child(_plot)
	_plot.global_position = Vector3.ZERO
	return _plot


func _test_ritual_steps() -> void:
	# 5 格：[0] 霸主种子 [1] 喷壶 [2] 肥料 [3] 基础核心(150) [4] 强化核心(450)
	# guide 标记：add_item(base_core) → 组 2；add_item(elite_core) → 组 3
	_begin_run([
		["boss_seed"], ["watering_can"], ["fertilizer"], ["base_core", 150], ["elite_core", 450],
	])
	_expect_str("selected default slot 0 is boss_seed", RunState.get_selected_item_id(), "boss_seed")
	_expect_int("inventory full with 5 ritual items", _empty_slot_count(), 0)
	_expect_int("guide group 3 before ritual (elite core in inventory)", RunState.get_guide_group(), 3)

	# ---------------- 空地：E 不种植/不消耗；未选霸主种子直接调用也不消耗 ----------------
	_expect_str("empty prompt", str(_plot.get_prompt(null)), EMPTY_PROMPT)
	_plot.interact(_player)
	_expect_str("E on empty: prompt unchanged", str(_plot.get_prompt(null)), EMPTY_PROMPT)
	_expect_int("E on empty: boss seed kept", RunState.get_item_count("boss_seed"), 1)
	_expect_str("E on empty: toast is current prompt", _toast_text(), EMPTY_PROMPT)
	_expect_bool("E on empty: no inventory change", RunState.get_selected_slot() == 0 and _empty_slot_count() == 0, true)

	RunState.select_slot(1)  # 选中喷壶（不是霸主种子）
	_expect_str("plant_boss_seed without boss_seed selected", str(_plot.call("plant_boss_seed")), "先选中霸主种子按左键种下")
	_expect_int("plant without selection: boss seed kept", RunState.get_item_count("boss_seed"), 1)
	_expect_str("still empty prompt after rejected plant", str(_plot.get_prompt(null)), EMPTY_PROMPT)

	# 空场地选中喷壶按左键：提示先种下，不改状态、不消耗喷壶
	_expect_bool("left-click watering can on empty plot", bool(_tool.call("debug_use_tool")), true)
	_expect_str("water on empty toast", _toast_text(), "先选中霸主种子按左键种下")
	_expect_str("water on empty: still empty prompt", str(_plot.get_prompt(null)), EMPTY_PROMPT)
	_expect_int("water on empty: watering can kept", RunState.get_item_count("watering_can"), 1)

	# ---------------- 第 1 步：选中霸主种子按左键 → 消耗选中的 1 个、仪式 1/3 ----------------
	RunState.select_slot(0)
	_expect_bool("left-click boss seed", bool(_tool.call("debug_use_tool")), true)
	_expect_str("plant toast", _toast_text(), "种下霸主种子（仪式 1/3：浇水）")
	_expect_int("boss seed consumed", RunState.get_item_count("boss_seed"), 0)
	_expect_str("step1 prompt", str(_plot.get_prompt(null)), PLANTED_PROMPT)
	_expect_int("auto-select next non-empty after plant", RunState.get_selected_slot(), 1)
	# 非空阶段再次调用 plant_boss_seed 不消耗、不推进
	_expect_str("plant again while PLANTED", str(_plot.call("plant_boss_seed")), "现在不需要种下霸主种子")
	_expect_int("plant again: no extra consumption", _empty_slot_count(), 1)

	# E 在 PLANTED 不推进、不消耗
	_plot.interact(_player)
	_expect_str("E at PLANTED does not advance", str(_plot.get_prompt(null)), PLANTED_PROMPT)
	_expect_int("E at PLANTED: watering can kept", RunState.get_item_count("watering_can"), 1)
	_expect_str("E at PLANTED: toast is step1 prompt", _toast_text(), PLANTED_PROMPT)

	# 顺序校验：未浇水先施肥（选中肥料按左键）→ 只提示、不消耗、不推进
	RunState.select_slot(2)
	_expect_bool("left-click fertilizer at PLANTED", bool(_tool.call("debug_use_tool")), true)
	_expect_str("fertilize too early toast", _toast_text(), "先浇水（选中喷壶按左键）")
	_expect_int("fertilize too early: fertilizer kept", RunState.get_item_count("fertilizer"), 1)
	_expect_str("fertilize too early: still step1", str(_plot.get_prompt(null)), PLANTED_PROMPT)

	# ---------------- 第 2 步：选中喷壶按左键 → 仪式 1/3 完成（喷壶不消耗） ----------------
	RunState.select_slot(1)
	_expect_bool("left-click watering can", bool(_tool.call("debug_use_tool")), true)
	_expect_str("water ok toast", _toast_text(), "仪式 1/3 完成：已浇水")
	_expect_str("step2 prompt", str(_plot.get_prompt(null)), WATERED_PROMPT)
	_expect_int("watering can not consumed", RunState.get_item_count("watering_can"), 1)
	_expect_int("watering can still selected", RunState.get_selected_slot(), 1)
	# 重复浇水：不推进
	_expect_bool("left-click watering can again", bool(_tool.call("debug_use_tool")), true)
	_expect_str("water again no-op", _toast_text(), "水已足够")
	_expect_str("water again: still step2", str(_plot.get_prompt(null)), WATERED_PROMPT)

	# 顺序校验：未施肥先投喂强化核心（选中强化核心按左键）→ 只提示顺序、不消耗
	RunState.select_slot(4)
	_expect_bool("left-click elite core at WATERED", bool(_tool.call("debug_use_tool")), true)
	_expect_str("feed too early toast", _toast_text(), ORDER_HINT)
	_expect_int("feed too early: elite core kept", RunState.get_item_count("elite_core"), 1)
	_expect_str("feed too early: still step2", str(_plot.get_prompt(null)), WATERED_PROMPT)
	_expect_str("direct feed at WATERED", str(_plot.call("feed_elite_core")), ORDER_HINT)
	_expect_int("direct feed at WATERED: elite core kept", RunState.get_item_count("elite_core"), 1)

	# ---------------- 第 3 步：选中肥料按左键 → 消耗选中的 1 个肥料、仪式 3/3 ----------------
	RunState.select_slot(2)
	_expect_bool("left-click fertilizer", bool(_tool.call("debug_use_tool")), true)
	_expect_str("fertilize ok toast", _toast_text(), "仪式 2/3 完成：已施肥")
	_expect_int("fertilizer consumed", RunState.get_item_count("fertilizer"), 0)
	_expect_str("step3 prompt", str(_plot.get_prompt(null)), FERTILIZED_PROMPT)
	_expect_int("auto-select next non-empty after fertilize", RunState.get_selected_slot(), 3)
	_expect_str("selected auto moves to base_core", RunState.get_selected_item_id(), "base_core")

	# ---------------- 基础核心不能投喂（左键只提示；直接调 BossPlot 也拒绝） ----------------
	_expect_bool("left-click base core at step3", bool(_tool.call("debug_use_tool")), true)
	_expect_str("base core hint toast", _toast_text(), BASE_CORE_HINT)
	_expect_int("base core not consumed (left-click)", RunState.get_item_count("base_core"), 1)
	_expect_int("elite core kept (left-click base)", RunState.get_item_count("elite_core"), 1)
	_expect_str("still step3 after base core", str(_plot.get_prompt(null)), FERTILIZED_PROMPT)
	_expect_str("direct feed with base_core selected", str(_plot.call("feed_elite_core")), "先选中强化核心按左键投喂")
	_expect_int("base core not consumed (direct feed)", RunState.get_item_count("base_core"), 1)
	_expect_int("elite core kept (direct feed)", RunState.get_item_count("elite_core"), 1)
	_expect_str("still step3 after direct feed", str(_plot.get_prompt(null)), FERTILIZED_PROMPT)

	# E 在 FERTILIZED 不推进、不消耗强化核心
	_plot.interact(_player)
	_expect_str("E at FERTILIZED does not advance", str(_plot.get_prompt(null)), FERTILIZED_PROMPT)
	_expect_int("E at FERTILIZED: elite core kept", RunState.get_item_count("elite_core"), 1)
	_expect_str("E at FERTILIZED: toast is step3 prompt", _toast_text(), FERTILIZED_PROMPT)

	# ---------------- 第 4 步：选中强化核心按左键 → 只消耗选中的那 1 枚、进入 WAITING（5s） ----------------
	RunState.select_slot(4)
	_expect_bool("left-click elite core", bool(_tool.call("debug_use_tool")), true)
	_expect_str("feed success toast", _toast_text(), "强化核心投喂完成！霸主南瓜将在 5 秒后破土")
	_expect_int("elite core consumed", RunState.get_item_count("elite_core"), 0)
	_expect_int("base core kept after feed", RunState.get_item_count("base_core"), 1)
	_expect_str("waiting prompt", str(_plot.get_prompt(null)), "仪式完成！霸主南瓜 5.0 秒后破土…")
	# 投喂后 E 也不改等待状态
	_plot.interact(_player)
	_expect_str("E at WAITING does not advance", str(_plot.get_prompt(null)), "仪式完成！霸主南瓜 5.0 秒后破土…")

	# D-023：投喂强化核心后组 3 已读 → 击败前「!」暂熄（对照击败后阶段 4 重新点亮）
	RunState.mark_guide_group_seen()
	_expect_int("guide group 3 before boss", RunState.get_guide_group(), 3)
	_expect_bool("guide unread off before boss (group 3 seen)", RunState.has_unread_guide_content(), false)

	# ---------------- 5s 破土：4.9s 不出、再 0.2s 破土；HP 3000 ----------------
	_plot.call("debug_advance_ritual", 4.9)
	_expect_int("no boss before 5s (4.9s)", get_tree().get_nodes_in_group("boss").size(), 0)
	_expect_str("waiting prompt after 4.9s", str(_plot.get_prompt(null)), "仪式完成！霸主南瓜 0.1 秒后破土…")
	_plot.call("debug_advance_ritual", 0.2)
	var bosses := get_tree().get_nodes_in_group("boss")
	_expect_int("boss spawned after 5s", bosses.size(), 1)
	var boss_death_position := Vector3.ZERO
	if bosses.size() > 0:
		var boss: Node = bosses[0]
		_expect_int("boss hp", int(boss.call("get_hp")), 3000)
		_expect_int("boss max hp", int(boss.call("get_max_hp")), 3000)
		_expect_str("prompt during boss fight", str(_plot.get_prompt(null)), "霸主南瓜战进行中（HP 3000/3000）")
		boss.call("take_damage", 2999)
		_expect_int("boss hp after damage", int(boss.call("get_hp")), 1)
		boss_death_position = (boss as Node3D).global_position
		boss.call("take_damage", 1)
	_expect_contains("plot reset after boss die", str(_plot.get_prompt(null)), "霸主种子")
	_expect_int("base core kept after boss", RunState.get_item_count("base_core"), 1)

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
	_expect_contains("defeat toast: pickup boss core", defeat_toast, "拾取霸主核心")
	_expect_contains("defeat toast: press F at 阿豆", defeat_toast, "按 F 交付")
	_expect_str("defeat toast exact (D-026)", defeat_toast, "霸主南瓜被击败！能源够了 —— 拾取霸主核心，回阿豆那里按 F 交付")
	_expect_bool("defeat toast drops old E-settle wording", not defeat_toast.contains("按 E"), true)
	# D-026：击败生成恰好 1 个霸主核心掉落物（不自动拾取、不折金币）
	var boss_core_pickups := 0
	var picked_boss_visual_mode := ""
	var picked_boss_position := Vector3.ZERO
	for pickup in get_tree().get_nodes_in_group("item_pickups"):
		if pickup != null and pickup.has_method("get_item_id") and str(pickup.call("get_item_id")) == "boss_core":
			boss_core_pickups += 1
			_expect_str("defeat boss_core pickup prompt", str(pickup.call("get_prompt", _player)), "按 E 拾取 霸主核心")
			_expect_int("defeat boss_core pickup value -1", int(pickup.call("get_value")), -1)
			_expect_int("defeat boss_core pickup ammo -1", int(pickup.call("get_ammo")), -1)
			picked_boss_visual_mode = str(pickup.call("get_visual_mode"))
			picked_boss_position = (pickup as Node3D).global_position
	_expect_int("defeat spawns exactly one boss_core pickup", boss_core_pickups, 1)
	_expect_str("defeat boss_core pickup uses Jewel model", picked_boss_visual_mode, "model")
	# D-033：霸主核心 xz = Boss 死亡 xz；无地面（本测试无地板）时 y = 死亡 y + 0.35
	_expect_bool("D-033 boss core xz = boss death xz", is_equal_approx(picked_boss_position.x, boss_death_position.x) and is_equal_approx(picked_boss_position.z, boss_death_position.z), true)
	_expect_bool("D-033 boss core no-ground fallback y = death y + 0.35", is_equal_approx(picked_boss_position.y, boss_death_position.y + 0.35), true)
	_expect_int("defeat boss_core not auto-picked", RunState.get_item_count("boss_core"), 0)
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


## 新的一段：reset 后空场地（重新给喷壶）——选中喷壶按左键只提示，不改状态、不消耗
func _test_water_before_plant() -> void:
	_begin_run([["watering_can"]])
	_expect_str("empty prompt after reset", str(_plot.get_prompt(null)), EMPTY_PROMPT)
	_expect_int("selected slot 0 is watering_can after reset", RunState.get_selected_slot(), 0)
	_expect_str("selected item is watering_can", RunState.get_selected_item_id(), "watering_can")
	_expect_bool("left-click watering can on empty (new run)", bool(_tool.call("debug_use_tool")), true)
	_expect_str("water on empty toast (new run)", _toast_text(), "先选中霸主种子按左键种下")
	_expect_int("water on empty: watering can kept (new run)", RunState.get_item_count("watering_can"), 1)
	_expect_str("empty prompt unchanged after water attempt", str(_plot.get_prompt(null)), EMPTY_PROMPT)


## 读取 HUD 的 toast 文本（用于断言提示文案）
func _toast_text() -> String:
	if _hud == null:
		return ""
	return str(_hud.get_node("Root/Toast").text)


func _empty_slot_count() -> int:
	var count := 0
	for index in range(RunState.INVENTORY_SIZE):
		if RunState.get_slot(index).is_empty():
			count += 1
	return count


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m4_ritual_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m4_ritual_test] %s %s: \"%s\" (expected \"%s\")" % ["OK  " if ok else "FAIL", label, actual, expected])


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
