extends Node
## D-023 阿豆气泡阶段对话 / 自动首显 / 阶段 4 延迟结算 / 自动售货机解锁 / 术语与清理 专项回归测试（15 个测试之一）
## D-024 适配：删除旧 RunState 种子信息文本 / HUD 种子信息标签断言，改查 HUD 操作行「Tab 物品栏」与无旧节点
## （种子栏/工具栏结构见 m5_hud_test；Tab 物品栏内容由 InventoryPanel 既有断言覆盖）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m5_tutorial_test.tscn -Frames 900 -NoImport
## 并行期间：powershell -ExecutionPolicy Bypass -File Tests/_tmp/d023_run_test.ps1 -Test m5_tutorial_test
##
## 对应 D-023 用户口径 §4 1)–7)：
## 1) 5 组数据：组数 5、组名、句数 3/3/3/3/1、越界行为、无占位符/无旧术语/无旧操作教学；
##    台词按用户 §2 口径“以组结构、触发行为、关键短语为主，不写死所有整句”：每句 3–6 个关键短语 +
##    句末标点 + 1 句标志性整句 + 几处首尾短语（含标点）；完整 13 句逐字一致由 Lead 一次性脚本核对。
##    旧主题菜单/开场/next_step/vars API 与“交付物品”动作已删除。
## 2) 组选择与 reset：sell_mushrooms / deliver_selected（≥1 朵蘑菇）→ 组 1；add_core → 组 2；
##    add_elite_core → 组 3；boss_defeated → 组 4；高组优先；卖核心不清阶段/解锁；reset_run 重置
##    阶段/已读/通关标记但保留 guide_met、guide_auto_shown；has_unread_guide_content 条件。
## 3) 气泡交互与自动首显：SpeechBubble 纯展示（3 个 Label、无按钮、mouse_filter IGNORE、layer 9）；
##    GuideNPC 配置（BubbleAnchor 2.3、范围 3.6、delay 0.75）；E 隐藏→显示当前（不前进）/
##    显示→下一句/末句→第 1 句循环；首次 E 才置 guide_met；离开范围/商店/物品栏/结算隐藏且进度保留；
##    Tab/F 照旧；不暂停、不改鼠标；「!」条件与气泡互斥；自动首显（headless 默认跳过、
##    allow_headless_auto_open 例外、不暂停、不置 guide_met、! 仍亮；默认/--shot 抑制、--tutorial 强制）；
##    组 0→1 交付面板关闭后自动首显 vs 不在范围只亮「!」；远程组变化（基础/强化核心）只亮「!」；
##    切组归 0；R 重开不自动冒泡、初始「!」不再亮。
## 4) 阶段 4 全流程：BossPlot 击败后不弹结算、boss_defeated、run_active=false 停表、「!」亮、toast 回阿豆；
##    E 显示最后一句（提示“按 E 结算 ▸”）→ 再按 E 打开 ResultPanel（boss_result_shown、「!」熄灭）；
##    ESC 关闭后可重复；死亡仍即时失败面板（失败不能 ESC 关闭）；DevTools --result 直开路径仍可用。
## 5) 自动售货机解锁：南瓜种子←基础核心、霸主种子←强化核心；锁定时 buy_item 拒绝且不扣钱；
##    ShopPanel 锁定按钮 disabled + 灰显 + 条件提示原文，解锁后恢复可买；卖核心不重锁；reset 重锁；
##    其它商品始终可买、步枪仍 300 金 + 1 基础核心；--boss-seed / --guide-group 调试授予。
## 6) 术语：基础核心 / 自动售货机 / 喷壶；生产脚本、现行文档无旧核心术语；非 Lead 脚本无旧“商店”；
##    面板/提示渲染文本核对（不写死整段台词；台词只按逐句关键短语 + 少量标志性整句/首尾短语校验）。
## 7) 清理与不回归：DialoguePanel 场景/脚本/uid 不存在、Level01 无引用、无 dialogue_panel 组、
##    无“交付物品”菜单；Level01 节点/位置红线；D-018 蘑菇提示含“按 E”与阿豆；InputMap（Tab/E/F/1-4）；
##    旧 RunState 结算 API 保留；GuideNPC.deliver 兼容（toast 用“基础核心”）；F 交付优先级与 Tab 打开物品栏；
##    F 仍唯一交付入口。
##
## 稳定性：全部测试自包含实例化 HUD / SpeechBubble / InventoryPanel / ResultPanel / ShopPanel，不依赖
## Level01 真实相机投影（headless 下内层投影恒隐藏，逻辑可见用 npc.is_bubble_visible()/bubble.visible）。
## 自动首显测试显式 allow_headless_auto_open=true + 短 delay；其余用例 headless 不自动显示。
## 旧核心术语用拼接构造（避免本测试源码自身出现旧称），扫描“生产脚本/现行文档”时排除历史文档。
## 随机性控制：只用固定核心价值（108/324 等）与真实 API 结算，不依赖随机掉落。
## 完整物品栏/选择性交付/战斗等细节见 m5_inventory_test / m3_* / m4_* 测试。

const TUTORIAL_SCRIPT := preload("res://Scripts/systems/TutorialDialogue.gd")
const GUIDE_SCENE := preload("res://Scenes/Props/GuideNPC.tscn")
const LEVEL_SCENE := preload("res://Scenes/World/Level01.tscn")
const MUSHROOM_SCENE := preload("res://Scenes/Props/Mushroom.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
const SHOP_SCENE := preload("res://Scenes/UI/ShopPanel.tscn")
const SHOP_TERMINAL_SCENE := preload("res://Scenes/Props/ShopTerminal.tscn")
const RESULT_SCENE := preload("res://Scenes/UI/ResultPanel.tscn")
const INVENTORY_SCENE := preload("res://Scenes/UI/InventoryPanel.tscn")
const BUBBLE_SCENE := preload("res://Scenes/UI/SpeechBubble.tscn")
const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")
const BOSS_PLOT_SCENE := preload("res://Scenes/Props/BossPlot.tscn")
const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")

## 旧核心术语：拼接构造，使本测试源码本身不出现该旧称（扫描旧术语时用它做禁用词）
const OLD_CORE := "普通" + "核心"
## 旧商店术语（仅用于守卫旧文案；不在测试注释里称“商店”为新术语）
const OLD_SHOP := "商店"
## 旧水壶术语
const OLD_WATERING := "水壶"

## 5 组组名（与 D-023 §2 一致）
const EXPECTED_GROUP_NAMES: Array = [
	"阶段 1「落地」· 初见",
	"阶段 1「落地」· 交付蘑菇后",
	"阶段 2「变异与套种」",
	"阶段 3「霸主计划」",
	"阶段 4「通关后」",
]

## 逐句关键短语（不写死全部整句）：KEY_PHRASES[组][句] = 该句必须包含的关键短语（每句 3–6 个）。
## 覆盖术语：自动售货机 / 喷壶 / 按 F 施肥 / 基础核心 / 强化核心 / 经费 / 蘑菇 / 胡萝卜种子 / 南瓜 /
## 霸主种子 / 科研计划 / 能源 / 回家 等；完整 13 句逐字一致由 Lead 一次性脚本核对，不放进常驻测试，
## 方便用户以后逐句改字（改字后只需同步本表关键短语，不会大段变红）。
const KEY_PHRASES: Array = [
	[
		["咳……船员！", "我是阿豆", "坠毁", "能源"],
		["科研计划", "变异", "不及时收割"],
		["蘑菇", "经费", "自动售货机", "换种子"],
	],
	[
		["自动售货机", "胡萝卜种子", "赶紧"],
		["胡萝卜种子", "喷壶", "按 F 施肥", "浇水"],
		["成熟", "收获", "变异", "击败"],
	],
	[
		["科研数据", "宝贵", "还不够"],
		["自动售货机", "南瓜种子", "解锁", "同一块地", "胡萝卜", "意想不到"],
		["核心", "升级", "武器"],
	],
	[
		["基础核心", "能量", "不够"],
		["霸主种子", "解锁", "不包含", "科研计划"],
		["霸主种子", "浇水", "施肥", "强化核心", "激活"],
	],
	[
		["干得漂亮", "能源够了", "回家"],
	],
]

## 现行文档（D-023 术语同步范围）；扫描“商店”旧称时只查这些文件（另排除 DECISIONS 旧条目与 docs/audits）
const CURRENT_DOC_PATHS: Array = [
	"res://README.md",
	"res://docs/TECH_SPEC.md",
	"res://docs/ARCH_LAYERS.md",
	"res://docs/HANDOFF.md",
	"res://docs/NEXT_SESSION_PROMPT.md",
	"res://docs/VS_PLAN.md",
	"res://docs/ASSET_LIST.md",
	"res://docs/ENVIRONMENT_SLOTS.md",
]

## Lead 所有的生产脚本（注释里允许保留“商店”等历史说明；术语扫描只对非 Lead 脚本查旧“商店”）
const LEAD_SCRIPTS: Array = [
	"res://Scripts/autoload/RunState.gd",
	"res://Scripts/autoload/DevTools.gd",
	"res://Scripts/systems/TutorialDialogue.gd",
	"res://Scripts/world/GuideNPC.gd",
	"res://Scripts/world/BossPlot.gd",
	"res://Scripts/ui/ResultPanel.gd",
	"res://Scripts/ui/SpeechBubble.gd",
]

var _failed: bool = false
var _hud: Node = null
var _bubble: Node = null
var _inventory: Node = null
var _result: Node = null
var _shop: Node = null


func _ready() -> void:
	# 自包含 UI 夹具（顺序：HUD → 气泡 → 物品栏 → 结算 → 自动售货机）
	_hud = HUD_SCENE.instantiate()
	add_child(_hud)
	_bubble = BUBBLE_SCENE.instantiate()
	add_child(_bubble)
	_inventory = INVENTORY_SCENE.instantiate()
	add_child(_inventory)
	_result = RESULT_SCENE.instantiate()
	add_child(_result)
	_shop = SHOP_SCENE.instantiate()
	add_child(_shop)
	await get_tree().process_frame

	_reset_state(false, false)
	_expect_bool("fixture: HUD in hud group", _hud.is_in_group("hud"), true)
	_expect_bool("fixture: bubble in speech_bubble group", _bubble.is_in_group("speech_bubble"), true)
	_expect_bool("fixture: inventory in inventory_panel group", _inventory.is_in_group("inventory_panel"), true)
	_expect_bool("fixture: result in result_panel group", _result.is_in_group("result_panel"), true)
	_expect_bool("fixture: shop in shop_panel group", _shop.is_in_group("shop_panel"), true)

	# 1) 数据
	_test_dialogue_data()
	# 2) 组选择 / 已读 / reset
	_test_group_selection_and_unread()
	# 3a) 气泡结构 + 只读 API
	_test_speech_bubble_structure()
	# 3b) DevTools 自动显示保护开关（纯逻辑）
	_test_devtools_flags()
	# 5) 调试授予参数 + 自动售货机解锁（状态 + UI）
	_test_devtools_debug_args()
	_test_shop_unlock()
	# 6) 术语
	_test_terms()
	# 7) 清理与 Level01 红线（先做静态部分；需要节点的部分在回归函数里）
	_test_cleanup_static()
	# 3c) 气泡交互 / 自动首显 / 组 1 自动首显
	await _test_bubble_interaction()
	await _test_auto_show()
	await _test_group1_auto_show()
	# 4) 阶段 4 全流程
	await _test_phase4_flow()
	# 7) 回归：旧 API / F / Tab / 蘑菇提示 / 蘑菇交付
	await _test_regression_and_legacy()
	await _test_f_priority()

	print("[m5_tutorial_test] frames_used=%d" % Engine.get_process_frames())
	print("[m5_tutorial_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


# ================================================================ 1) 5 组数据

func _test_dialogue_data() -> void:
	_expect_bool("TutorialDialogue preload is GDScript", TUTORIAL_SCRIPT is GDScript, true)
	_expect_str("guide name", TutorialDialogue.GUIDE_NAME, "阿豆")
	_expect_str("ship name", TutorialDialogue.SHIP_NAME, "瓜豆号")
	_expect_str("speaker title keeps ship name", TutorialDialogue.get_speaker_title(), "阿豆 · 货船「瓜豆号」")
	_expect_int("group count 5", TutorialDialogue.get_group_count(), 5)
	_expect_int("GROUP_NAMES size 5", TutorialDialogue.GROUP_NAMES.size(), 5)
	_expect_int("GROUP_LINES size 5", TutorialDialogue.GROUP_LINES.size(), 5)

	var expected_counts := [3, 3, 3, 3, 1]
	var all_lines := ""
	var seen_lines: Dictionary = {}
	for group in range(5):
		_expect_str("group name %d" % group, TutorialDialogue.get_group_name(group), str(EXPECTED_GROUP_NAMES[group]))
		_expect_int("sentence count group %d" % group, TutorialDialogue.get_sentence_count(group), int(expected_counts[group]))
		_expect_int("group sentences size %d" % group, TutorialDialogue.get_group_sentences(group).size(), int(expected_counts[group]))
		for index in range(int(expected_counts[group])):
			var line := TutorialDialogue.get_sentence(group, index)
			var line_label := "%d-%d" % [group, index + 1]
			_expect_bool("line %s non-empty single line" % line_label, line.strip_edges() != "" and not line.contains("\n"), true)
			_expect_bool("line %s ends with terminal punctuation" % line_label, line.ends_with("！") or line.ends_with("。") or line.ends_with("……"), true)
			for phrase in KEY_PHRASES[group][index]:
				_expect_contains("line %s key phrase" % line_label, line, str(phrase))
			seen_lines[line] = true
			all_lines += line + "\n"
		_expect_str("out-of-range sentence group %d" % group, TutorialDialogue.get_sentence(group, int(expected_counts[group])), "")
		_expect_str("negative sentence group %d" % group, TutorialDialogue.get_sentence(group, -1), "")
	_expect_int("13 distinct sentences", seen_lines.size(), 13)

	# 标志性整句仅 1 句 + 几处首尾短语（含标点）；其余按关键短语，不写死所有整句
	_expect_str("iconic closing line (group 4) exact", TutorialDialogue.get_sentence(4, 0), "干得漂亮，船员！能源够了，我们可以回家了！")
	var line_0_1 := TutorialDialogue.get_sentence(0, 0)
	_expect_bool("group 0 opening line starts with 咳……船员！我是阿豆。", line_0_1.begins_with("咳……船员！我是阿豆。"), true)
	_expect_bool("group 0 opening line ends with 才能启动飞船！", line_0_1.ends_with("才能启动飞船！"), true)
	var line_2_2 := TutorialDialogue.get_sentence(2, 1)
	_expect_bool("group 2 co-plant line ends with 意想不到的事情……", line_2_2.ends_with("意想不到的事情……"), true)
	var line_3_3 := TutorialDialogue.get_sentence(3, 2)
	_expect_bool("group 3 closing line ends with 用强化核心激活它吧！", line_3_3.ends_with("用强化核心激活它吧！"), true)
	var line_1_2 := TutorialDialogue.get_sentence(1, 1)
	_expect_bool("group 1 watering line starts with 种下胡萝卜种子后", line_1_2.begins_with("种下胡萝卜种子后"), true)

	# 越界 / 副本语义
	_expect_str("group -1 name empty", TutorialDialogue.get_group_name(-1), "")
	_expect_str("group 5 name empty", TutorialDialogue.get_group_name(5), "")
	_expect_int("sentence count -1 = 0", TutorialDialogue.get_sentence_count(-1), 0)
	_expect_int("sentence count 5 = 0", TutorialDialogue.get_sentence_count(5), 0)
	_expect_bool("group sentences -1 empty", TutorialDialogue.get_group_sentences(-1).is_empty(), true)
	_expect_bool("group sentences 5 empty", TutorialDialogue.get_group_sentences(5).is_empty(), true)
	_expect_str("sentence -1,0 empty", TutorialDialogue.get_sentence(-1, 0), "")
	_expect_str("sentence 5,0 empty", TutorialDialogue.get_sentence(5, 0), "")
	var copy := TutorialDialogue.get_group_sentences(0)
	copy.append("篡改")
	_expect_int("group sentences returns a copy", TutorialDialogue.get_sentence_count(0), 3)

	# 常量与 getter 一致
	var constants_ok := true
	for group in range(5):
		if TutorialDialogue.GROUP_NAMES[group] != TutorialDialogue.get_group_name(group):
			constants_ok = false
		for index in range(TutorialDialogue.get_sentence_count(group)):
			if str(TutorialDialogue.GROUP_LINES[group][index]) != TutorialDialogue.get_sentence(group, index):
				constants_ok = false
	_expect_bool("GROUP_NAMES/GROUP_LINES constants match getters", constants_ok, true)

	# 无占位符
	for token in ["{", "}", "%s", "%d", "TODO", "占位"]:
		_expect_bool("dialogue has no placeholder token " + token, not all_lines.contains(token), true)

	# 无基础操作教学（Q5：台词不含 WASD/E/Tab 等基础操作说明；按 F 施肥属玩法指令，保留）
	for forbidden in ["WASD", "Shift", "Space", "Tab", "物品栏", "左键", "右键", "ESC", "R 重开", "1-4", "按 E", "E 键", "F 键", "Q 键", "按 Q", "鼠标", "空格", "回车", "对话面板", "交付物品", "主题菜单", "下一页"]:
		_expect_bool("dialogue does not teach basic control: " + str(forbidden), not all_lines.contains(str(forbidden)), true)

	# 无旧术语 / 旧设定 / 菜单残留
	for old_term in [OLD_CORE, OLD_WATERING, OLD_SHOP, "回收站", "跃迁核心", "拽落", "吞了", "瓜豆号", "霸主南瓜", "再见"]:
		_expect_bool("dialogue avoids legacy term/setting: " + str(old_term), not all_lines.contains(str(old_term)), true)

	# 关键词（按组；只断言关键短语，不重复写死整段）
	var g0 := _join(TutorialDialogue.get_group_sentences(0))
	var g1 := _join(TutorialDialogue.get_group_sentences(1))
	var g2 := _join(TutorialDialogue.get_group_sentences(2))
	var g3 := _join(TutorialDialogue.get_group_sentences(3))
	var g4 := _join(TutorialDialogue.get_group_sentences(4))
	_expect_contains("group 0 names 阿豆", g0, "阿豆")
	_expect_contains("group 0 new setting: ship crash", g0, "坠毁")
	_expect_contains("group 0 goal: energy", g0, "能源")
	_expect_contains("group 0 mentions 科研计划", g0, "科研计划")
	_expect_contains("group 0 mentions 变异", g0, "变异")
	_expect_contains("group 0 mentions 蘑菇", g0, "蘑菇")
	_expect_contains("group 0 mentions 经费", g0, "经费")
	_expect_contains("group 0 mentions 自动售货机", g0, "自动售货机")
	_expect_contains("group 1 mentions 自动售货机", g1, "自动售货机")
	_expect_contains("group 1 mentions 胡萝卜种子", g1, "胡萝卜种子")
	_expect_contains("group 1 mentions 喷壶", g1, "喷壶")
	_expect_contains("group 1 mentions 按 F 施肥", g1, "按 F 施肥")
	_expect_contains("group 1 mentions 变异", g1, "变异")
	_expect_contains("group 2 mentions 科研数据", g2, "科研数据")
	_expect_contains("group 2 mentions 南瓜种子", g2, "南瓜种子")
	_expect_contains("group 2 mentions 解锁", g2, "解锁")
	_expect_contains("group 2 mentions 同一块地", g2, "同一块地")
	_expect_contains("group 2 mentions 武器", g2, "武器")
	_expect_contains("group 3 mentions 基础核心", g3, "基础核心")
	_expect_contains("group 3 mentions 强化核心", g3, "强化核心")
	_expect_contains("group 3 mentions 霸主种子解锁", g3, "霸主种子解锁")
	_expect_contains("group 3 mentions 不在科研计划", g3, "科研计划")
	_expect_contains("group 3 mentions 激活", g3, "激活")
	_expect_contains("group 4 mentions 能源够了", g4, "能源够了")
	_expect_contains("group 4 mentions 回家", g4, "回家")

	# 旧机制/API 已删除；无“交付物品”菜单
	var td_source := FileAccess.get_file_as_string("res://Scripts/systems/TutorialDialogue.gd")
	var stale_api: Array[String] = []
	for marker in ["func get_topic_ids", "func get_topic_title", "func get_pages", "func is_action_topic", "func has_topic", "func get_opening_pages", "func next_step_text", "func get_vars", "func select_topic", "func advance", "func back_to_menu"]:
		if td_source.contains(marker):
			stale_api.append(marker)
	_expect_bool("TutorialDialogue old topic/opening/next_step API removed", stale_api.is_empty(), true)
	for marker in stale_api:
		print("[m5_tutorial_test]   stale API: " + marker)
	_expect_bool("TutorialDialogue source has no 交付物品 menu text", td_source.contains("交付物品"), false)
	_expect_bool("group names/lines have no 交付物品", not _join(TutorialDialogue.GROUP_NAMES).contains("交付物品") and not all_lines.contains("交付物品"), true)


# ================================================================ 2) 组选择 / 已读 / reset 语义

func _test_group_selection_and_unread() -> void:
	_reset_state(false, false)
	# 初值
	_expect_int("fresh group 0", RunState.get_guide_group(), 0)
	_expect_bool("fresh guide_mushroom_delivered false", RunState.guide_mushroom_delivered, false)
	_expect_bool("fresh guide_base_core_obtained false", RunState.guide_base_core_obtained, false)
	_expect_bool("fresh guide_elite_core_obtained false", RunState.guide_elite_core_obtained, false)
	_expect_bool("fresh boss_defeated false", RunState.boss_defeated, false)
	_expect_bool("fresh boss_result_shown false", RunState.boss_result_shown, false)
	_expect_int("fresh guide_group_seen 0", RunState.guide_group_seen, 0)

	# 卖 0 朵蘑菇不触发组 1
	var result: Dictionary = RunState.sell_mushrooms()
	_expect_int("sell 0 mushrooms count", int(result.get("count", -1)), 0)
	_expect_bool("sell 0 mushrooms keeps flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("sell 0 mushrooms keeps group 0", RunState.get_guide_group(), 0)

	# deliver_selected 不卖蘑菇（即使背包有蘑菇）不触发；卖 1 朵才触发组 1
	RunState.add_mushroom(1)
	result = RunState.deliver_selected([], [], false)
	_expect_int("deliver_selected(no mushroom) sells 0", int(result.get("mushroom_count", -1)), 0)
	_expect_bool("deliver_selected(no mushroom) keeps flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("deliver_selected(no mushroom) keeps group 0", RunState.get_guide_group(), 0)
	_expect_int("mushroom kept after selecting none", RunState.mushroom_count, 1)
	result = RunState.deliver_selected([], [], true)
	_expect_int("deliver_selected sells 1 mushroom", int(result.get("mushroom_count", -1)), 1)
	_expect_bool("first sold mushroom sets flag", RunState.guide_mushroom_delivered, true)
	_expect_int("group 1 after selling 1 mushroom", RunState.get_guide_group(), 1)
	_expect_int("gold 20 after selling 1 mushroom", RunState.gold, 20)

	# sell_mushrooms 卖出 ≥1 朵也触发组 1
	_reset_state(false, false)
	RunState.add_mushroom(1)
	result = RunState.sell_mushrooms()
	_expect_int("sell_mushrooms sold 1", int(result.get("count", -1)), 1)
	_expect_bool("sell_mushrooms sets flag", RunState.guide_mushroom_delivered, true)
	_expect_int("sell_mushrooms group 1", RunState.get_guide_group(), 1)
	_expect_int("mushrooms cleared after sell", RunState.mushroom_count, 0)

	# 高组优先：基础核心 → 2；+强化核心 → 3；boss → 4；不倒退
	_reset_state(false, false)
	RunState.add_core(108)
	_expect_bool("add_core sets base flag", RunState.guide_base_core_obtained, true)
	_expect_int("add_core group 2 (even without mushrooms)", RunState.get_guide_group(), 2)
	RunState.add_elite_core(324)
	_expect_bool("add_elite_core sets elite flag", RunState.guide_elite_core_obtained, true)
	_expect_int("add_elite_core group 3", RunState.get_guide_group(), 3)
	RunState.boss_defeated = true
	_expect_int("boss_defeated group 4", RunState.get_guide_group(), 4)
	RunState.boss_defeated = false
	_expect_int("clearing boss_defeated does not lose group 3", RunState.get_guide_group(), 3)

	# 强化核心单独获得即组 3（不要求先有基础核心）；基础+蘑菇 → 2
	_reset_state(false, false)
	RunState.add_elite_core(324)
	_expect_int("elite core alone group 3", RunState.get_guide_group(), 3)
	_expect_bool("elite alone keeps base flag false", RunState.guide_base_core_obtained, false)
	_reset_state(false, false)
	RunState.guide_mushroom_delivered = true
	RunState.add_core(108)
	_expect_int("mushroom+base group 2 (higher wins)", RunState.get_guide_group(), 2)

	# 卖核心不清阶段/解锁；卖掉唯一强化核心不倒退、不产生兜底组
	_reset_state(false, false)
	RunState.add_core(108)
	RunState.add_elite_core(324)
	RunState.deliver_selected([0], [0], false)
	_expect_int("sold all cores (inventory empty)", RunState.core_count() + RunState.elite_core_count(), 0)
	_expect_bool("selling cores keeps base flag", RunState.guide_base_core_obtained, true)
	_expect_bool("selling cores keeps elite flag", RunState.guide_elite_core_obtained, true)
	_expect_int("selling cores keeps group 3", RunState.get_guide_group(), 3)
	_expect_int("no fallback group: group count still 5", TutorialDialogue.get_group_count(), 5)
	_expect_bool("group 3 sentence still present after selling elite core", TutorialDialogue.get_sentence(3, 0) != "", true)
	_reset_state(false, false)
	RunState.add_elite_core(360)
	RunState.recycle_elite_cores()
	_expect_bool("recycling only elite core keeps elite flag", RunState.guide_elite_core_obtained, true)
	_expect_int("recycling only elite core keeps group 3", RunState.get_guide_group(), 3)

	# 旧 API deliver_cores_and_mushrooms 委托新逻辑：卖蘑菇触发组 1
	_reset_state(false, false)
	RunState.add_mushroom(2)
	result = RunState.deliver_cores_and_mushrooms()
	_expect_int("old deliver API sells 2 mushrooms", int(result.get("mushroom_count", -1)), 2)
	_expect_bool("old deliver API sets mushroom flag", RunState.guide_mushroom_delivered, true)
	_expect_int("old deliver API group 1", RunState.get_guide_group(), 1)
	_expect_int("old deliver API gold 40", RunState.gold, 40)

	# has_unread_guide_content / mark_guide_group_seen
	_reset_state(false, false)
	_expect_bool("unread: fresh (not met) true", RunState.has_unread_guide_content(), true)
	RunState.mark_guide_group_seen()
	_expect_int("mark_guide_group_seen() at group 0 keeps 0", RunState.guide_group_seen, 0)
	_expect_bool("unread: still true while not met", RunState.has_unread_guide_content(), true)
	_reset_state(true, false)
	_expect_bool("unread: met + group 0 seen 0 => false", RunState.has_unread_guide_content(), false)
	RunState.guide_mushroom_delivered = true
	_expect_bool("unread: group 1 > seen 0 => true", RunState.has_unread_guide_content(), true)
	RunState.mark_guide_group_seen()
	_expect_int("mark_guide_group_seen() marks current group 1", RunState.guide_group_seen, 1)
	_expect_bool("unread: group 1 seen => false", RunState.has_unread_guide_content(), false)
	RunState.mark_guide_group_seen(0)
	_expect_int("mark_guide_group_seen(0) never decreases", RunState.guide_group_seen, 1)
	RunState.add_core(108)
	_expect_bool("unread: group 2 > seen 1 => true", RunState.has_unread_guide_content(), true)
	RunState.mark_guide_group_seen(2)
	_expect_bool("unread: group 2 seen => false", RunState.has_unread_guide_content(), false)
	RunState.add_elite_core(324)
	_expect_bool("unread: group 3 > seen 2 => true", RunState.has_unread_guide_content(), true)
	RunState.mark_guide_group_seen()
	_expect_bool("unread: group 3 seen => false", RunState.has_unread_guide_content(), false)
	RunState.boss_defeated = true
	_expect_bool("unread: group 4 > seen 3 => true", RunState.has_unread_guide_content(), true)
	RunState.mark_guide_group_seen()
	_expect_int("boss defeat marks group 4 seen", RunState.guide_group_seen, 4)
	_expect_bool("unread: boss_defeated & not result_shown stays true", RunState.has_unread_guide_content(), true)
	RunState.boss_result_shown = true
	_expect_bool("unread: boss result shown => false", RunState.has_unread_guide_content(), false)
	RunState.boss_result_shown = false
	_expect_bool("unread: phase 4 stays until result shown", RunState.has_unread_guide_content(), true)

	# reset_run：重置阶段/已读/解锁/通关标记；保留 guide_met / guide_auto_shown
	_reset_state(true, true)
	RunState.guide_mushroom_delivered = true
	RunState.guide_base_core_obtained = true
	RunState.guide_elite_core_obtained = true
	RunState.boss_defeated = true
	RunState.boss_result_shown = true
	RunState.guide_group_seen = 4
	RunState.reset_run()
	_expect_int("reset clears guide_group_seen", RunState.guide_group_seen, 0)
	_expect_bool("reset clears guide_mushroom_delivered", RunState.guide_mushroom_delivered, false)
	_expect_bool("reset clears guide_base_core_obtained", RunState.guide_base_core_obtained, false)
	_expect_bool("reset clears guide_elite_core_obtained", RunState.guide_elite_core_obtained, false)
	_expect_bool("reset clears boss_defeated", RunState.boss_defeated, false)
	_expect_bool("reset clears boss_result_shown", RunState.boss_result_shown, false)
	_expect_int("reset returns to group 0", RunState.get_guide_group(), 0)
	_expect_bool("reset keeps guide_met true", RunState.guide_met, true)
	_expect_bool("reset keeps guide_auto_shown true", RunState.guide_auto_shown, true)
	_expect_bool("reset: met true => unread false at group 0", RunState.has_unread_guide_content(), false)
	# 未聊过/未自动显示时 reset 也保持 false
	_reset_state(false, false)
	RunState.reset_run()
	_expect_bool("reset keeps guide_met false", RunState.guide_met, false)
	_expect_bool("reset keeps guide_auto_shown false", RunState.guide_auto_shown, false)
	_reset_state(true, false)
	RunState.reset_run()
	_expect_bool("reset keeps met=true/auto=false combination", RunState.guide_met and not RunState.guide_auto_shown, true)
	_reset_state(false, false)


# ================================================================ 3a) SpeechBubble 结构 / 纯展示

func _test_speech_bubble_structure() -> void:
	var bubble := _bubble
	_expect_bool("bubble is CanvasLayer", bubble is CanvasLayer, true)
	_expect_int("bubble layer 9", (bubble as CanvasLayer).layer, 9)
	_expect_int("HUD layer 10", (_hud as CanvasLayer).layer, 10)
	_expect_bool("bubble layer below HUD", (bubble as CanvasLayer).layer < (_hud as CanvasLayer).layer, true)
	_expect_int("bubble process_mode ALWAYS", bubble.process_mode, Node.PROCESS_MODE_ALWAYS)
	_expect_bool("bubble in speech_bubble group", bubble.is_in_group("speech_bubble"), true)
	_expect_bool("bubble starts hidden", bubble.visible, false)
	_expect_bool("bubble is_open false", bool(bubble.call("is_open")), false)
	_expect_bool("bubble projected hidden initially", bool(bubble.call("is_projected_visible")), false)

	var label_count := 0
	var button_count := 0
	var all_ignore := true
	for node in bubble.find_children("*", "Control", true, false):
		if node is Label:
			label_count += 1
		if node is BaseButton:
			button_count += 1
		if (node as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			all_ignore = false
	_expect_int("bubble has exactly 3 Labels", label_count, 3)
	_expect_int("bubble has no buttons", button_count, 0)
	_expect_int("bubble interactive control count 0", int(bubble.call("get_interactive_control_count")), 0)
	_expect_bool("all bubble controls mouse_filter IGNORE", all_ignore, true)
	_expect_bool("bubble root mouse_filter IGNORE", (bubble.get_node("Root") as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE, true)

	var texts: Array = bubble.call("get_label_texts")
	_expect_int("bubble has 3 label texts (speaker/body/hint)", texts.size(), 3)
	_expect_str("bubble speaker default 阿豆", str(texts[0]), "阿豆")
	_expect_str("bubble body default empty", str(texts[1]), "")
	_expect_str("bubble hint default 按 E 继续 ▸", str(texts[2]), "按 E 继续 ▸")
	var bubble_nodes: Array = bubble.find_children("*", "Label", true, false)
	var label_names: Array[String] = []
	for node in bubble_nodes:
		label_names.append(str(node.name))
	_expect_bool("bubble only Speaker/Body/Hint labels", label_names.has("Speaker") and label_names.has("Body") and label_names.has("Hint") and label_names.size() == 3, true)

	# 直接 API：show_bubble / hide_bubble 纯展示（不暂停、不改鼠标、无按钮）
	var target := Node3D.new()
	add_child(target)
	var mouse_before := int(Input.mouse_mode)
	bubble.call("show_bubble", "阿豆", "气泡正文测试", "按 E 结算 ▸", target)
	_expect_bool("show_bubble makes canvas visible", bubble.visible, true)
	_expect_bool("show_bubble is_open true", bool(bubble.call("is_open")), true)
	_expect_str("show_bubble sets speaker", str(bubble.call("get_speaker_text")), "阿豆")
	_expect_str("show_bubble sets body", str(bubble.call("get_body_text")), "气泡正文测试")
	_expect_str("show_bubble sets hint", str(bubble.call("get_hint_text")), "按 E 结算 ▸")
	_expect_bool("show_bubble does not pause tree", get_tree().paused, false)
	_expect_int("show_bubble does not change mouse", int(Input.mouse_mode), mouse_before)
	_expect_bool("bubble projected content hidden without projection (headless/no camera)", bool(bubble.call("is_projected_visible")), false)
	bubble.call("hide_bubble")
	_expect_bool("hide_bubble hides canvas", bubble.visible, false)
	_expect_bool("hide_bubble is_open false", bool(bubble.call("is_open")), false)
	_expect_bool("hide_bubble hides projected content", bool(bubble.call("is_projected_visible")), false)
	target.queue_free()


# ================================================================ 5a) DevTools：自动显示保护开关 + 调试授予

func _test_devtools_flags() -> void:
	var devtools := get_node_or_null("/root/DevTools")
	_expect_bool("devtools autoload exists", devtools != null, true)
	if devtools == null:
		return
	var saved_shot: String = str(devtools.get("_shot_path"))
	var saved_force: bool = bool(devtools.get("_force_tutorial"))
	devtools.set("_shot_path", "")
	devtools.set("_force_tutorial", false)
	_expect_bool("devtools normal run: not suppressed", bool(devtools.call("is_tutorial_suppressed")), false)
	_expect_bool("devtools normal run: not forced", bool(devtools.call("is_tutorial_forced")), false)
	devtools.set("_shot_path", "res://Tests/_tmp/dummy.png")
	_expect_bool("devtools --shot: suppresses auto bubble", bool(devtools.call("is_tutorial_suppressed")), true)
	_expect_bool("devtools --shot: not forced", bool(devtools.call("is_tutorial_forced")), false)
	devtools.set("_force_tutorial", true)
	_expect_bool("devtools --tutorial: forced", bool(devtools.call("is_tutorial_forced")), true)
	_expect_bool("devtools --tutorial overrides suppression", bool(devtools.call("is_tutorial_suppressed")), false)
	devtools.set("_force_tutorial", false)
	devtools.set("_shot_path", "")
	_expect_bool("devtools restored: not suppressed", bool(devtools.call("is_tutorial_suppressed")), false)
	devtools.set("_shot_path", saved_shot)
	devtools.set("_force_tutorial", saved_force)
	var guide_probe := GUIDE_SCENE.instantiate()
	_expect_bool("GuideNPC scene default allows no headless auto-open", bool(guide_probe.get("allow_headless_auto_open")), false)
	_expect("GuideNPC scene default auto_open_delay 0.75", float(guide_probe.get("auto_open_delay")), 0.75, 0.001)
	_expect("GuideNPC scene default bubble_visible_range 3.6", float(guide_probe.get("bubble_visible_range")), 3.6, 0.001)
	guide_probe.free()


func _test_devtools_debug_args() -> void:
	var devtools := get_node_or_null("/root/DevTools")
	if devtools == null:
		_expect_bool("devtools autoload exists for debug args", false, true)
		return
	_expect_bool("devtools current_scene available for override path", get_tree().current_scene != null, true)
	var saved_guide_group: int = int(devtools.get("_guide_group"))
	var saved_boss_seed: bool = bool(devtools.get("_give_boss_seed"))
	devtools.set("_give_boss_seed", false)

	# --guide-group=<0..4>：累积置阶段/解锁标记；不自动冒泡（不置 guide_auto_shown、不显示气泡）
	for group in range(0, 5):
		_reset_state(false, false)
		devtools.set("_guide_group", group)
		devtools.call("_apply_dev_overrides")
		_expect_int("--guide-group=%d yields group %d" % [group, group], RunState.get_guide_group(), group)
		_expect_bool("--guide-group=%d mushroom flag" % group, RunState.guide_mushroom_delivered == (group >= 1), true)
		_expect_bool("--guide-group=%d base flag" % group, RunState.guide_base_core_obtained == (group >= 2), true)
		_expect_bool("--guide-group=%d elite flag" % group, RunState.guide_elite_core_obtained == (group >= 3), true)
		_expect_bool("--guide-group=%d boss flag" % group, RunState.boss_defeated == (group >= 4), true)
		_expect_bool("--guide-group=%d run_active" % group, RunState.run_active == (group < 4), true)
		_expect_bool("--guide-group=%d unlocks pumpkin" % group, RunState.is_shop_item_unlocked("pumpkin_seed") == (group >= 2), true)
		_expect_bool("--guide-group=%d unlocks boss seed" % group, RunState.is_shop_item_unlocked("boss_seed") == (group >= 3), true)
		_expect_bool("--guide-group=%d does not auto-show bubble" % group, not _bubble.visible and not RunState.guide_auto_shown, true)
	devtools.set("_guide_group", saved_guide_group)

	# --boss-seed：授予 1 个霸主种子并置强化核心标记 → 解锁霸主种子
	_reset_state(false, true)
	devtools.set("_guide_group", -1)
	devtools.set("_give_boss_seed", true)
	devtools.call("_apply_dev_overrides")
	_expect_int("--boss-seed grants 1 boss seed", RunState.seed_count("boss"), 1)
	_expect_bool("--boss-seed sets elite core flag", RunState.guide_elite_core_obtained, true)
	_expect_bool("--boss-seed unlocks boss seed item", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("--boss-seed group 3", RunState.get_guide_group(), 3)
	devtools.set("_give_boss_seed", false)
	devtools.set("_guide_group", saved_guide_group)
	devtools.set("_give_boss_seed", saved_boss_seed)

	# --cores / --elite-cores 走 add_core / add_elite_core → 阶段标记与解锁同步
	var saved_demo_cores: int = int(devtools.get("_demo_cores"))
	var saved_elite_cores: int = int(devtools.get("_elite_cores"))
	_reset_state(false, false)
	devtools.set("_guide_group", -1)
	devtools.set("_give_boss_seed", false)
	devtools.set("_demo_cores", 1)
	devtools.set("_elite_cores", 1)
	devtools.call("_apply_dev_overrides")
	_expect_int("--cores grants 1 base core", RunState.core_count(), 1)
	_expect_int("--elite-cores grants 1 elite core", RunState.elite_core_count(), 1)
	_expect_bool("--cores sets base flag", RunState.guide_base_core_obtained, true)
	_expect_bool("--elite-cores sets elite flag", RunState.guide_elite_core_obtained, true)
	_expect_int("--cores/--elite-cores yield group 3", RunState.get_guide_group(), 3)
	_expect_bool("--cores unlocks pumpkin", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("--elite-cores unlocks boss seed", RunState.is_shop_item_unlocked("boss_seed"), true)
	devtools.set("_demo_cores", saved_demo_cores)
	devtools.set("_elite_cores", saved_elite_cores)
	_reset_state(false, false)


# ================================================================ 5b) 自动售货机解锁（状态 + UI）

func _test_shop_unlock() -> void:
	_reset_state(false, true)
	# 初始解锁表
	_expect_bool("carrot_seed always unlocked", RunState.is_shop_item_unlocked("carrot_seed"), true)
	_expect_bool("pistol always unlocked", RunState.is_shop_item_unlocked("pistol"), true)
	_expect_bool("rifle always unlocked", RunState.is_shop_item_unlocked("rifle"), true)
	_expect_bool("fertilizer always unlocked", RunState.is_shop_item_unlocked("fertilizer"), true)
	_expect_bool("medkit always unlocked", RunState.is_shop_item_unlocked("medkit"), true)
	_expect_bool("pumpkin_seed locked initially", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("boss_seed locked initially", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_bool("unknown item locked", RunState.is_shop_item_unlocked("not_an_item"), false)
	_expect_str("pumpkin lock hint text", RunState.get_shop_item_lock_hint("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("boss lock hint text", RunState.get_shop_item_lock_hint("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_str("carrot lock hint empty", RunState.get_shop_item_lock_hint("carrot_seed"), "")
	_expect_str("unknown lock hint empty", RunState.get_shop_item_lock_hint("not_an_item"), "")
	_expect_str("SHOP_ITEMS pumpkin lock_hint metadata", str(RunState.SHOP_ITEMS["pumpkin_seed"].get("lock_hint", "")), "未解锁：获得基础核心后解锁")
	_expect_str("SHOP_ITEMS boss lock_hint metadata", str(RunState.SHOP_ITEMS["boss_seed"].get("lock_hint", "")), "未解锁：获得强化核心后解锁")
	_expect_bool("SHOP_ITEMS carrot has no lock_hint", RunState.SHOP_ITEMS["carrot_seed"].has("lock_hint"), false)
	_expect_contains("rifle desc uses 基础核心", str(RunState.SHOP_ITEMS["rifle"].get("desc", "")), "基础核心")
	_expect_bool("SHOP_ITEMS texts have no old core term", _shop_items_text().contains(OLD_CORE), false)
	_expect_bool("SHOP_ITEMS texts have no old shop term", _shop_items_text().contains(OLD_SHOP), false)
	# D-024：旧 RunState 种子信息文本 / HUD 种子信息标签已删除（无残留）；Tab 提示改在 HUD 操作行（Controls）；
	# 种子栏/工具栏结构见 m5_hud_test；基础核心术语由 SHOP_ITEMS 文本与面板断言覆盖
	_expect_bool("old seed info text API removed", RunState.has_method("get_seed_info" + "_text"), false)
	_expect_bool("HUD has no old seed info label", _hud.get_node_or_null("Root/" + "Seed" + "Info") == null, true)
	_expect_contains("HUD controls keep Tab inventory hint", str(_hud.get_node("Root/Controls").text), "Tab 物品栏")
	_expect_bool("HUD controls drop old core term", not str(_hud.get_node("Root/Controls").text).contains(OLD_CORE), true)

	# 锁定时购买：拒绝并返回提示原文、不扣钱、不发种子
	_reset_state(false, true)
	RunState.gold = 1000
	var err := RunState.buy_item("pumpkin_seed")
	_expect_str("buy locked pumpkin returns lock hint", err, "未解锁：获得基础核心后解锁")
	_expect_int("buy locked pumpkin keeps gold", RunState.gold, 1000)
	_expect_int("buy locked pumpkin grants no seed", RunState.seed_count("pumpkin"), 0)
	err = RunState.buy_item("boss_seed")
	_expect_str("buy locked boss seed returns lock hint", err, "未解锁：获得强化核心后解锁")
	_expect_int("buy locked boss seed keeps gold", RunState.gold, 1000)
	_expect_int("buy locked boss seed grants no seed", RunState.seed_count("boss"), 0)
	err = RunState.buy_item("carrot_seed")
	_expect_str("carrot_seed still buyable while seeds locked", err, "")
	_expect_int("carrot_seed costs 20", RunState.gold, 980)
	_expect_int("carrot_seed stock 1", RunState.seed_count("carrot"), 1)

	# add_core → 解锁南瓜种子；可购买；霸主种子仍锁
	_reset_state(false, true)
	RunState.gold = 30
	RunState.add_core(100)
	_expect_bool("add_core unlocks pumpkin_seed", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("add_core keeps boss_seed locked", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_int("add_core yields group 2", RunState.get_guide_group(), 2)
	err = RunState.buy_item("pumpkin_seed")
	_expect_str("buy unlocked pumpkin ok", err, "")
	_expect_int("pumpkin purchase costs 30", RunState.gold, 0)
	_expect_int("pumpkin stock 1", RunState.seed_count("pumpkin"), 1)

	# add_elite_core → 解锁霸主种子；南瓜种子未解锁（无基础核心）
	_reset_state(false, true)
	RunState.gold = 250
	RunState.add_elite_core(324)
	_expect_bool("add_elite_core unlocks boss_seed", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_bool("add_elite_core keeps pumpkin_seed locked without base core", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_int("add_elite_core yields group 3", RunState.get_guide_group(), 3)
	err = RunState.buy_item("boss_seed")
	_expect_str("buy unlocked boss seed ok", err, "")
	_expect_int("boss seed purchase costs 250", RunState.gold, 0)
	_expect_int("boss seed stock 1", RunState.seed_count("boss"), 1)

	# 卖核心不重锁；解锁永久（曾获得过即可）
	_reset_state(false, true)
	RunState.gold = 500
	RunState.add_core(108)
	RunState.add_elite_core(324)
	RunState.deliver_selected([0], [0], false)
	_expect_int("sold all cores before relock check", RunState.core_count() + RunState.elite_core_count(), 0)
	_expect_bool("pumpkin stays unlocked after selling core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss stays unlocked after selling core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("group stays 3 after selling cores", RunState.get_guide_group(), 3)
	err = RunState.buy_item("pumpkin_seed")
	_expect_str("can still buy pumpkin after selling base core", err, "")
	_expect_int("pumpkin purchase after selling deducts 30", RunState.gold, 500 + 108 + 324 - 30)

	# reset_run 重锁
	RunState.reset_run()
	_expect_bool("reset relocks pumpkin_seed", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("reset relocks boss_seed", RunState.is_shop_item_unlocked("boss_seed"), false)
	RunState.gold = 1000
	err = RunState.buy_item("pumpkin_seed")
	_expect_str("buy pumpkin rejected after reset", err, "未解锁：获得基础核心后解锁")
	_expect_int("rejected after reset keeps gold", RunState.gold, 1000)

	# 步枪：仍 300 金 + 1 基础核心；其它商品不依赖解锁
	_reset_state(false, true)
	RunState.gold = 300
	err = RunState.buy_item("rifle")
	_expect_contains("rifle without base core rejected with 基础核心 hint", err, "基础核心")
	_expect_int("rifle rejected keeps gold", RunState.gold, 300)
	_expect_bool("rifle not owned on rejection", RunState.owned_tools.has("rifle"), false)
	RunState.add_core(108)
	_expect_int("add_core yields group 2 before rifle purchase", RunState.get_guide_group(), 2)
	err = RunState.buy_item("rifle")
	_expect_str("rifle with base core ok", err, "")
	_expect_bool("rifle owned", RunState.owned_tools.has("rifle"), true)
	_expect_int("rifle costs 300", RunState.gold, 0)
	_expect_int("rifle consumes 1 base core", RunState.core_count(), 0)
	_expect_bool("rifle purchase keeps pumpkin unlocked", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_reset_state(false, true)
	RunState.gold = 150 + 10 + 30
	RunState.damage(60)
	err = RunState.buy_item("pistol")
	_expect_str("pistol buy ok without unlocks", err, "")
	_expect_bool("pistol owned", RunState.owned_tools.has("pistol"), true)
	err = RunState.buy_item("fertilizer")
	_expect_str("fertilizer buy ok without unlocks", err, "")
	_expect_int("fertilizer stock 1", RunState.fertilizer_count, 1)
	err = RunState.buy_item("medkit")
	_expect_str("medkit buy ok without unlocks", err, "")
	_expect_int("medkit heals 50", RunState.hp, 90)
	_expect_int("always-buyable items spent all gold", RunState.gold, 0)

	# ---- ShopPanel UI：锁定禁用 + 条件提示 + 解锁刷新 ----
	_reset_state(false, true)
	RunState.gold = 100
	_shop.call("open")
	_expect_bool("shop open visible", _shop.visible, true)
	_expect_bool("shop open pauses tree", get_tree().paused, true)
	_expect_bool("shop open sets mouse visible", int(Input.mouse_mode) == Input.MOUSE_MODE_VISIBLE or DisplayServer.get_name() == "headless", true)
	var items_box := _shop.get_node("Root/Center/Panel/Margin/VBox/Items")
	var item_ids: Array = RunState.SHOP_ITEMS.keys()
	_expect_int("shop item button count = SHOP_ITEMS size", items_box.get_child_count(), item_ids.size())
	_expect_int("shop button count = items + close", _count_buttons(_shop), item_ids.size() + 1)
	_expect_int("shop get_item_buttons size", int((_shop.call("get_item_buttons") as Dictionary).size()), item_ids.size())
	var order_ok := true
	for index in range(item_ids.size()):
		var child_button := items_box.get_child(index) as Button
		if child_button == null or str(child_button.get_meta("item_id", "")) != str(item_ids[index]):
			order_ok = false
	_expect_bool("shop item buttons ordered by SHOP_ITEMS keys with item_id meta", order_ok, true)

	var state_p := _shop.call("get_item_state", "pumpkin_seed") as Dictionary
	_expect_bool("shop UI pumpkin locked flag", bool(state_p.get("locked", false)), true)
	_expect_bool("shop UI pumpkin unlocked false", bool(state_p.get("unlocked", true)), false)
	_expect_bool("shop UI pumpkin button disabled", bool(state_p.get("disabled", false)), true)
	_expect_contains("shop UI pumpkin text shows lock hint", str(state_p.get("text", "")), "未解锁：获得基础核心后解锁")
	_expect_contains("shop UI pumpkin text keeps name", str(state_p.get("text", "")), "南瓜种子")
	_expect_str("shop UI pumpkin lock_hint field", str(state_p.get("lock_hint", "")), "未解锁：获得基础核心后解锁")
	var pumpkin_btn := _shop.call("get_item_button", "pumpkin_seed") as Button
	_expect_bool("shop UI pumpkin button exists", pumpkin_btn != null, true)
	if pumpkin_btn != null:
		_expect_str("shop UI pumpkin tooltip = lock hint", pumpkin_btn.tooltip_text, "未解锁：获得基础核心后解锁")
		_expect_bool("shop UI locked button dimmed (modulate < 1)", pumpkin_btn.modulate.r < 0.99 and pumpkin_btn.modulate.g < 0.99, true)
	_expect_bool("shop UI is_item_locked pumpkin", bool(_shop.call("is_item_locked", "pumpkin_seed")), true)
	_expect_str("shop UI get_item_lock_hint pumpkin", str(_shop.call("get_item_lock_hint", "pumpkin_seed")), "未解锁：获得基础核心后解锁")
	var state_b := _shop.call("get_item_state", "boss_seed") as Dictionary
	_expect_bool("shop UI boss locked", bool(state_b.get("locked", false)), true)
	_expect_bool("shop UI boss button disabled", bool(state_b.get("disabled", false)), true)
	_expect_contains("shop UI boss text shows lock hint", str(state_b.get("text", "")), "未解锁：获得强化核心后解锁")
	var state_c := _shop.call("get_item_state", "carrot_seed") as Dictionary
	_expect_bool("shop UI carrot unlocked and enabled", bool(state_c.get("unlocked", false)) and not bool(state_c.get("disabled", true)), true)
	_expect_bool("shop UI carrot text has no lock hint", not str(state_c.get("text", "")).contains("未解锁"), true)
	_expect_str("shop UI carrot lock hint empty", str(_shop.call("get_item_lock_hint", "carrot_seed")), "")
	_expect_str("shop UI get_item_text matches button", str(_shop.call("get_item_text", "pumpkin_seed")), pumpkin_btn.text if pumpkin_btn != null else "")

	var shop_ui_text := _collect_ui_text(_shop)
	_expect_contains("shop UI title is 自动售货机", (_shop.get_node("Root/Center/Panel/Margin/VBox/Title") as Label).text, "自动售货机")
	_expect_bool("shop UI text has no old shop term", shop_ui_text.contains(OLD_SHOP), false)
	_expect_bool("shop UI text has no old core term", shop_ui_text.contains(OLD_CORE), false)
	_expect_contains("shop UI rifle desc uses 基础核心", shop_ui_text, "基础核心")

	# 锁定商品被点击（直接触发按钮信号/内部入口）：只提示解锁条件、不扣钱
	if pumpkin_btn != null:
		pumpkin_btn.emit_signal("pressed")
	_expect_bool("locked button press keeps button disabled", (_shop.call("get_item_button", "pumpkin_seed") as Button).disabled, true)
	_expect_contains("locked UI purchase message shows lock hint", (_shop.get_node("Root/Center/Panel/Margin/VBox/Message") as Label).text, "未解锁：获得基础核心后解锁")
	_expect_int("locked UI purchase keeps gold", RunState.gold, 100)
	_expect_int("locked UI purchase grants no seed", RunState.seed_count("pumpkin"), 0)

	# 面板打开期间获得基础核心 + refresh → 南瓜解锁可买；霸主仍锁
	RunState.add_core(108)
	_shop.call("refresh")
	var state_p2 := _shop.call("get_item_state", "pumpkin_seed") as Dictionary
	_expect_bool("refresh: pumpkin unlocked", bool(state_p2.get("unlocked", false)), true)
	_expect_bool("refresh: pumpkin button enabled", not bool(state_p2.get("disabled", true)), true)
	_expect_bool("refresh: pumpkin text drops lock hint", not str(state_p2.get("text", "")).contains("未解锁"), true)
	_expect_contains("refresh: pumpkin text keeps name", str(state_p2.get("text", "")), "南瓜种子")
	_expect_contains("refresh: pumpkin text keeps price 30", str(state_p2.get("text", "")), "30 金")
	_expect_str("refresh: pumpkin lock_hint empty", str(_shop.call("get_item_lock_hint", "pumpkin_seed")), "")
	_expect_bool("refresh: boss still locked", bool((_shop.call("get_item_state", "boss_seed") as Dictionary).get("locked", false)), true)
	var pumpkin_btn2 := _shop.call("get_item_button", "pumpkin_seed") as Button
	_expect_bool("refresh: pumpkin button not dimmed", pumpkin_btn2.modulate.r >= 0.99 and pumpkin_btn2.modulate.g >= 0.99, true)
	pumpkin_btn2.emit_signal("pressed")
	_expect_int("UI purchase pumpkin deducts 30", RunState.gold, 70)
	_expect_int("UI purchase pumpkin grants seed", RunState.seed_count("pumpkin"), 1)
	_expect_str("UI purchase pumpkin message", (_shop.get_node("Root/Center/Panel/Margin/VBox/Message") as Label).text, "已购买：南瓜种子")
	_shop.call("close")
	_expect_bool("shop close hides panel", _shop.visible, false)
	_expect_bool("shop close unpauses", get_tree().paused, false)

	# 关闭后获得强化核心 → 重新 open 反映最新解锁：霸主可买；金币不足提示；足够后购买成功
	RunState.add_elite_core(324)
	_shop.call("open")
	_expect_bool("shop reopen visible", _shop.visible, true)
	var state_b2 := _shop.call("get_item_state", "boss_seed") as Dictionary
	_expect_bool("reopen: boss unlocked", bool(state_b2.get("unlocked", false)), true)
	_expect_bool("reopen: boss button enabled", not bool(state_b2.get("disabled", true)), true)
	_expect_bool("reopen: boss text drops lock hint", not str(state_b2.get("text", "")).contains("未解锁"), true)
	var boss_btn := _shop.call("get_item_button", "boss_seed") as Button
	boss_btn.emit_signal("pressed")
	_expect_contains("boss insufficient gold message", (_shop.get_node("Root/Center/Panel/Margin/VBox/Message") as Label).text, "金币不足")
	_expect_int("boss insufficient keeps gold 70", RunState.gold, 70)
	_expect_int("boss insufficient grants no seed", RunState.seed_count("boss"), 0)
	RunState.gold = 250
	_shop.call("refresh")
	boss_btn.emit_signal("pressed")
	_expect_int("UI purchase boss seed deducts 250", RunState.gold, 0)
	_expect_int("UI purchase boss seed grants seed", RunState.seed_count("boss"), 1)
	_expect_str("UI purchase boss seed message", (_shop.get_node("Root/Center/Panel/Margin/VBox/Message") as Label).text, "已购买：霸主种子")
	_expect_bool("all unlocked: shop UI has no lock hint text", _collect_ui_text(_shop).contains("未解锁"), false)
	_expect_bool("all unlocked: shop UI still has no old terms", not _collect_ui_text(_shop).contains(OLD_SHOP) and not _collect_ui_text(_shop).contains(OLD_CORE), true)
	_shop.call("close")

	# ShopTerminal 提示术语
	var terminal := SHOP_TERMINAL_SCENE.instantiate()
	add_child(terminal)
	var prompt := str(terminal.call("get_prompt", null))
	_expect_contains("ShopTerminal prompt uses 自动售货机", prompt, "自动售货机")
	_expect_contains("ShopTerminal prompt has E", prompt, "按 E")
	_expect_bool("ShopTerminal prompt has no old shop term", prompt.contains(OLD_SHOP), false)
	terminal.queue_free()
	_reset_state(false, false)


# ================================================================ 6) 术语

func _test_terms() -> void:
	# a) 生产脚本：无旧核心术语/旧水壶
	var scripts := _collect_files("res://Scripts", ".gd")
	_expect_bool("scripts scan found files", scripts.size() >= 20, true)
	_expect_no_term("production scripts contain no old core term", scripts, OLD_CORE)
	_expect_no_term("production scripts contain no old watering-can term", scripts, OLD_WATERING)

	# b) 非 Lead 生产脚本：无旧“商店”术语（Lead 自己的注释可保留历史说明）
	var non_lead: Dictionary = {}
	for path in scripts.keys():
		if not LEAD_SCRIPTS.has(str(path)):
			non_lead[path] = scripts[path]
	_expect_bool("non-Lead scripts scan found files", non_lead.size() >= 15, true)
	_expect_no_term("non-Lead production scripts contain no old shop term", non_lead, OLD_SHOP)

	# c) 现行文档：README + docs/**/*.md（排除 DECISIONS 旧条目、docs/audits/**、ART_BIBLE/ART_PIPELINE）
	var docs := _collect_files("res://docs", ".md", ["audits"], ["DECISIONS.md", "ART_BIBLE.md", "ART_PIPELINE.md"])
	var readme_path := "res://README.md"
	if FileAccess.file_exists(readme_path):
		docs[readme_path] = FileAccess.get_file_as_string(readme_path)
	_expect_bool("current docs scan found README", docs.has(readme_path), true)
	_expect_no_term("current docs contain no old core term", docs, OLD_CORE)

	# d) 指定的现行文档：无旧“商店”术语
	var current_docs := _read_files(CURRENT_DOC_PATHS)
	_expect_int("all 8 current docs readable", current_docs.size(), CURRENT_DOC_PATHS.size())
	_expect_no_term("current docs contain no old shop term", current_docs, OLD_SHOP)

	# e) 面板/提示渲染文本：基础核心 / 自动售货机 / 喷壶
	_reset_state(false, true)
	RunState.add_core(108)
	RunState.add_elite_core(324)
	RunState.add_mushroom(1)
	_expect_bool("inventory view opens for term check", bool(_inventory.call("open_view")), true)
	var view_text := _collect_ui_text(_inventory)
	_expect_bool("inventory view has no old core term", view_text.contains(OLD_CORE), false)
	_expect_contains("inventory view uses 基础核心", view_text, "基础核心")
	_expect_contains("inventory view uses 强化核心", view_text, "强化核心")
	_expect_contains("inventory view title 物品栏", (_inventory.get_node("Root/Center/Panel/Margin/VBox/Header/Title") as Label).text, "物品栏")
	_inventory.call("close")
	_expect_bool("inventory view close unpauses", get_tree().paused, false)
	_expect_bool("inventory deliver opens for term check", bool(_inventory.call("open_deliver")), true)
	var deliver_text := _collect_ui_text(_inventory)
	_expect_bool("inventory deliver has no old core term", deliver_text.contains(OLD_CORE), false)
	_expect_contains("inventory deliver rows use 基础核心", deliver_text, "基础核心")
	_expect_contains("inventory deliver rows use 强化核心", deliver_text, "强化核心")
	_expect_contains("inventory deliver title mentions 阿豆", (_inventory.get_node("Root/Center/Panel/Margin/VBox/Header/Title") as Label).text, "阿豆")
	_expect_bool("inventory deliver UI has no old dialogue-menu wording", deliver_text.contains("对话"), false)
	_inventory.call("cancel")
	_expect_bool("inventory cancel unpauses", get_tree().paused, false)

	# 工具/浇水术语
	_expect_str("watering can tool name 喷壶", str(RunState.TOOL_NAMES.get("watering_can", "")), "喷壶")
	var player_tool_source := FileAccess.get_file_as_string("res://Scripts/player/PlayerTool.gd")
	_expect_bool("PlayerTool source uses 自动售货机", player_tool_source.contains("自动售货机"), true)
	_expect_bool("PlayerTool source has no old shop term", player_tool_source.contains(OLD_SHOP), false)
	_expect_bool("PlayerTool source has no old core term", player_tool_source.contains(OLD_CORE), false)
	_reset_state(false, false)


# ================================================================ 7a) 清理（静态：文件/引用/组/菜单）

func _test_cleanup_static() -> void:
	# DialoguePanel 彻底移除
	_expect_bool("DialoguePanel scene removed", ResourceLoader.exists("res://Scenes/UI/DialoguePanel.tscn"), false)
	_expect_bool("DialoguePanel script removed", ResourceLoader.exists("res://Scripts/ui/DialoguePanel.gd"), false)
	_expect_bool("DialoguePanel script uid removed", FileAccess.file_exists("res://Scripts/ui/DialoguePanel.gd.uid"), false)
	_expect_bool("no dialogue_panel nodes in test tree", get_tree().get_nodes_in_group("dialogue_panel").is_empty(), true)

	# 生产脚本/场景不再引用被删面板
	var scripts := _collect_files("res://Scripts", ".gd")
	var scenes := _collect_files("res://Scenes", ".tscn")
	_expect_no_term("scripts have no dialogue_panel group reference", scripts, "dialogue_panel")
	_expect_no_term("scripts have no DialoguePanel.tscn reference", scripts, "DialoguePanel.tscn")
	_expect_no_term("scripts have no DialoguePanel.gd reference", scripts, "DialoguePanel.gd")
	_expect_no_term("scenes have no DialoguePanel reference", scenes, "DialoguePanel")
	_expect_no_term("production scripts have no legacy delivery menu wording", scripts, "交付物品")

	# 旧对话菜单/面板的旧入口不再出现在 GuideNPC / TutorialDialogue（物品栏交付面板标题现为“交付给阿豆”，无旧“交付物品”菜单字样）
	var guide_source := FileAccess.get_file_as_string("res://Scripts/world/GuideNPC.gd")
	_expect_bool("GuideNPC has no old dialogue panel group/open call", not guide_source.contains("dialogue_panel") and not guide_source.contains("DialoguePanel.tscn"), true)
	_expect_bool("GuideNPC has no old topic-menu API calls", not guide_source.contains("get_topic") and not guide_source.contains("next_step_text"), true)
	_expect_bool("GuideNPC prompt mentions 交付核心/蘑菇", guide_source.contains("按 F 交付核心/蘑菇"), true)
	var td_source := FileAccess.get_file_as_string("res://Scripts/systems/TutorialDialogue.gd")
	_expect_bool("TutorialDialogue has no old delivery menu wording", td_source.contains("交付物品"), false)
	_expect_bool("GuideNPC has no old delivery menu wording", guide_source.contains("交付物品"), false)

	# 回收站（D-021 移除）不回归
	_expect_bool("RecycleStation scene removed", ResourceLoader.exists("res://Scenes/Props/RecycleStation.tscn"), false)
	_expect_bool("RecycleStation script removed", ResourceLoader.exists("res://Scripts/world/RecycleStation.gd"), false)


# ================================================================ 3c) 气泡交互（E 规则 / 范围 / 面板 / 「!」）

func _test_bubble_interaction() -> void:
	await _cleanup()
	_reset_state(false, false)  # 自动首显关闭（allow_headless=false 默认）；guide_met=false
	var player := _new_player_stub(Vector3(0, 0, 1.5))
	var npc := _new_npc(false, 0.75)
	await get_tree().process_frame
	npc.call("refresh_state")

	# --- GuideNPC 配置 / 只读接口 ---
	_expect_bool("guide in interactables group", npc.is_in_group("interactables"), true)
	_expect_bool("guide in guide_npc group", npc.is_in_group("guide_npc"), true)
	_expect_bool("guide is Interactable", npc is Interactable, true)
	_expect_int("guide process_mode ALWAYS", npc.process_mode, Node.PROCESS_MODE_ALWAYS)
	_expect("guide bubble_visible_range 3.6", float(npc.get("bubble_visible_range")), 3.6, 0.001)
	_expect("guide auto_open_delay 0.75", float(npc.get("auto_open_delay")), 0.75, 0.001)
	_expect_bool("guide allow_headless_auto_open false", bool(npc.get("allow_headless_auto_open")), false)
	var anchor := npc.get_node_or_null("BubbleAnchor") as Node3D
	_expect_bool("guide BubbleAnchor exists", anchor != null, true)
	if anchor != null:
		_expect("BubbleAnchor height 2.3", anchor.position.y, 2.3, 0.001)
	var marker := npc.get_node_or_null("Marker") as Label3D
	_expect_bool("guide Marker is Label3D", marker != null, true)
	if marker != null:
		_expect_str("Marker text is !", marker.text, "!")
	var missing_api: Array[String] = []
	for method_name in ["is_bubble_visible", "is_bubble_on_screen", "is_npc_in_camera_view", "is_marker_visible", "has_unread_guide_content", "get_current_group", "get_current_sentence_index", "get_current_sentence", "get_bubble_hint", "is_player_in_bubble_range", "refresh_state", "secondary_interact", "deliver", "is_bubble_range_configured"]:
		if not npc.has_method(str(method_name)):
			missing_api.append(str(method_name))
	_expect_bool("GuideNPC debug/test API complete", missing_api.is_empty(), true)
	for method_name in missing_api:
		print("[m5_tutorial_test]   missing guide API: " + method_name)
	_expect_bool("guide bubble range >= interaction range", bool(npc.call("is_bubble_range_configured")), true)
	_expect_bool("guide in camera view (headless)", bool(npc.call("is_npc_in_camera_view")), true)

	# --- 初始状态 ---
	_expect_bool("baseline: bubble hidden", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("baseline: bubble canvas hidden", _bubble.visible, false)
	_expect_bool("baseline: bubble not on screen", bool(npc.call("is_bubble_on_screen")), false)
	_expect_int("baseline: group 0", int(npc.call("get_current_group")), 0)
	_expect_int("baseline: index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("baseline: hint 继续", str(npc.call("get_bubble_hint")), "按 E 继续 ▸")
	_expect_str("baseline: prompt hidden", str(npc.call("get_prompt", player)), "按 E 与阿豆对话 · 按 F 交付核心/蘑菇")
	_expect_bool("baseline: guide_met false", RunState.guide_met, false)
	_expect_bool("baseline: unread true (not met)", RunState.has_unread_guide_content(), true)
	_expect_bool("baseline: marker visible (not met, bubble hidden)", bool(npc.call("is_marker_visible")), true)
	if marker != null:
		_expect_bool("baseline: Marker node visible", marker.visible, true)
	_expect_bool("baseline: not paused", get_tree().paused, false)
	_expect_bool("baseline: player in bubble range", bool(npc.call("is_player_in_bubble_range")), true)
	var mouse_before := int(Input.mouse_mode)

	# --- E1：隐藏 → 显示当前句（idx 0，不前进）；首次 E 置 guide_met；不暂停/不改鼠标 ---
	npc.call("interact", player)
	_expect_bool("E1 sets guide_met true", RunState.guide_met, true)
	_expect_bool("E1 bubble logical visible", bool(npc.call("is_bubble_visible")), true)
	_expect_bool("E1 bubble canvas visible", _bubble.visible, true)
	_expect_bool("E1 bubble on screen (headless)", bool(npc.call("is_bubble_on_screen")), true)
	_expect_int("E1 shows current sentence without advancing", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("E1 body = group 0 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 0))
	_expect_str("E1 current sentence getter", str(npc.call("get_current_sentence")), TutorialDialogue.get_sentence(0, 0))
	_expect_str("E1 speaker 阿豆", _bubble.get_speaker_text(), "阿豆")
	_expect_str("E1 hint 按 E 继续 ▸", _bubble.get_hint_text(), "按 E 继续 ▸")
	_expect_int("E1 group 0", int(npc.call("get_current_group")), 0)
	_expect_bool("E1 marker hidden while bubble shown", bool(npc.call("is_marker_visible")), false)
	if marker != null:
		_expect_bool("E1 Marker node hidden", marker.visible, false)
	_expect_bool("E1 unread false after showing", RunState.has_unread_guide_content(), false)
	_expect_int("E1 guide_group_seen stays 0", RunState.guide_group_seen, 0)
	_expect_str("E1 prompt continue", str(npc.call("get_prompt", player)), "按 E 继续 · 按 F 交付核心/蘑菇")
	_expect_bool("E1 does not pause", get_tree().paused, false)
	_expect_int("E1 does not change mouse mode", int(Input.mouse_mode), mouse_before)

	# --- E2/E3/E4：显示中 → 下一句；末句 → 第 1 句循环 ---
	npc.call("interact", player)
	_expect_int("E2 advances to index 1", int(npc.call("get_current_sentence_index")), 1)
	_expect_str("E2 body = group 0 sentence 2", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 1))
	npc.call("interact", player)
	_expect_int("E3 advances to index 2", int(npc.call("get_current_sentence_index")), 2)
	_expect_str("E3 body = group 0 sentence 3", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 2))
	npc.call("interact", player)
	_expect_int("E4 wraps last sentence back to index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("E4 body = group 0 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 0))
	_expect_bool("E4 bubble still visible", bool(npc.call("is_bubble_visible")), true)
	_expect_bool("E4 still not paused", get_tree().paused, false)
	_expect_int("E4 mouse still unchanged", int(Input.mouse_mode), mouse_before)

	# --- 离开范围：隐藏且进度保留；回来不自动恢复；按 E 显示当前句（不前进）---
	npc.call("interact", player)
	_expect_int("E5 advances to index 1", int(npc.call("get_current_sentence_index")), 1)
	player.position = Vector3(0, 0, 5.0)  # 距离 5m > 3.6m
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("leaving range hides bubble logically", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("leaving range hides bubble canvas", _bubble.visible, false)
	_expect_str("leaving range prompt returns normal", str(npc.call("get_prompt", player)), "按 E 与阿豆对话 · 按 F 交付核心/蘑菇")
	_expect_int("leaving range preserves sentence index 1", int(npc.call("get_current_sentence_index")), 1)
	_expect_bool("leaving range: met => marker hidden", bool(npc.call("is_marker_visible")), false)
	_expect_bool("leaving range does not pause", get_tree().paused, false)
	player.position = Vector3(0, 0, 1.5)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("returning in range does not auto reopen", bool(npc.call("is_bubble_visible")), false)
	_expect_int("returning in range preserves sentence index 1", int(npc.call("get_current_sentence_index")), 1)
	npc.call("interact", player)
	_expect_bool("E after return shows bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_int("E after return shows current sentence (no advance)", int(npc.call("get_current_sentence_index")), 1)
	_expect_str("E after return body = group 0 sentence 2", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 1))
	npc.call("interact", player)
	_expect_int("E then advances to index 2", int(npc.call("get_current_sentence_index")), 2)
	_expect_str("E then body = group 0 sentence 3", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 2))

	# --- Tab（真实 inventory 输入）打开物品栏：隐藏气泡、保留进度；关闭后不自动恢复 ---
	_inventory.call("_input", _action_event("inventory"))
	_expect_bool("Tab opens inventory view while bubble shown", _inventory.visible, true)
	_expect_str("Tab opens view mode", str(_inventory.call("get_mode")), "view")
	_expect_bool("Tab panel pauses tree", get_tree().paused, true)
	_expect_bool("Tab open hides bubble logically", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("Tab open hides bubble canvas", _bubble.visible, false)
	_expect_int("Tab open preserves sentence index 2", int(npc.call("get_current_sentence_index")), 2)
	await get_tree().process_frame  # 首帧输入保护
	_inventory.call("_input", _action_event("ui_cancel"))
	_expect_bool("ESC closes inventory view", _inventory.visible, false)
	_expect_bool("inventory close unpauses", get_tree().paused, false)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("bubble stays hidden after inventory close", bool(npc.call("is_bubble_visible")), false)
	_expect_int("index preserved after inventory panel", int(npc.call("get_current_sentence_index")), 2)
	_expect_bool("marker hidden after inventory close (met, no unread)", bool(npc.call("is_marker_visible")), false)

	# --- E 重新显示当前句 idx 2；再按 → 循环回 idx 0 ---
	npc.call("interact", player)
	_expect_bool("E after panel shows bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_int("E after panel shows current idx 2 (no advance)", int(npc.call("get_current_sentence_index")), 2)
	_expect_str("E after panel body = group 0 sentence 3", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 2))
	npc.call("interact", player)
	_expect_int("E wraps to index 0 from last sentence", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("E wraps body = group 0 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 0))

	# --- F（交付面板）与气泡并行：F 照旧打开交付；隐藏气泡、保留进度；取消后不推进组 ---
	RunState.add_mushroom(1)
	_expect_bool("F handled at guide while bubble shown", bool(npc.call("secondary_interact", player)), true)
	_expect_bool("F opens inventory in deliver mode", _inventory.visible and str(_inventory.call("get_mode")) == "deliver", true)
	_expect_bool("F delivery pauses tree", get_tree().paused, true)
	_expect_bool("F delivery hides bubble logically", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("F delivery hides bubble canvas", _bubble.visible, false)
	_expect_int("F delivery preserves index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_int("F delivery does not sell before confirm", RunState.gold, 0)
	_inventory.call("cancel")
	_expect_bool("cancel closes delivery panel", _inventory.visible, false)
	_expect_bool("cancel unpauses", get_tree().paused, false)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_int("cancel keeps group 0", RunState.get_guide_group(), 0)
	_expect_bool("bubble stays hidden after delivery cancel", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("marker stays hidden after cancel", bool(npc.call("is_marker_visible")), false)
	npc.call("interact", player)
	_expect_bool("E after F/cancel shows bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_int("E after F/cancel shows current idx 0", int(npc.call("get_current_sentence_index")), 0)

	# --- 自动售货机面板（暂停）打开：隐藏气泡、保留进度；关闭后不自动恢复 ---
	_shop.call("open")
	_expect_bool("shop opens", _shop.visible, true)
	_expect_bool("shop pauses tree", get_tree().paused, true)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("shop open hides bubble logically", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("shop open hides bubble canvas", _bubble.visible, false)
	_expect_int("shop open preserves index 0", int(npc.call("get_current_sentence_index")), 0)
	_shop.call("close")
	_expect_bool("shop close unpauses", get_tree().paused, false)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("bubble stays hidden after shop close", bool(npc.call("is_bubble_visible")), false)

	# --- 结算面板（暂停）打开：隐藏气泡、保留进度；关闭后不自动恢复 ---
	_result.call("open")
	_expect_bool("result open pauses tree", get_tree().paused, true)
	_expect_bool("result open sets boss_result_shown", RunState.boss_result_shown, true)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("result open hides bubble logically", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("result open hides bubble canvas", _bubble.visible, false)
	_expect_int("result open preserves index 0", int(npc.call("get_current_sentence_index")), 0)
	_result.call("_unhandled_input", _action_event("ui_cancel"))
	_expect_bool("ESC closes result panel", _result.visible, false)
	_expect_bool("result close unpauses", get_tree().paused, false)
	RunState.boss_result_shown = false
	RunState.run_active = true
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("bubble stays hidden after result close", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("marker hidden after result close (met, no unread)", bool(npc.call("is_marker_visible")), false)

	# --- 再次按 E 仍显示当前句；离开范围隐藏；首次聊过后「!」不再亮 ---
	npc.call("interact", player)
	_expect_bool("E after result shows bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_int("E after result shows current idx 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("E after result does not pause", get_tree().paused, false)
	player.position = Vector3(0, 0, 5.0)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("final leave hides bubble", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("after first talk marker stays hidden when leaving", bool(npc.call("is_marker_visible")), false)
	_expect_bool("after first talk unread stays false", RunState.has_unread_guide_content(), false)
	_expect_bool("final state not paused", get_tree().paused, false)

	await _cleanup([npc, player])
	_reset_state(false, false)


# ================================================================ 3d) 首次自动显示

func _test_auto_show() -> void:
	await _cleanup()
	var devtools := get_node("/root/DevTools")
	var saved_shot: String = str(devtools.get("_shot_path"))
	var saved_force: bool = bool(devtools.get("_force_tutorial"))

	# a) headless 默认跳过：普通 headless 用例不自动显示、不暂停、不置 auto_shown、初始「!」亮
	_reset_state(false, false)
	var player := _new_player_stub(Vector3(0, 0, 1.5))
	var npc := _new_npc(false, 0.05)
	await get_tree().create_timer(0.15).timeout
	npc.call("refresh_state")
	_expect_bool("headless default: no auto bubble", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("headless default: bubble canvas hidden", _bubble.visible, false)
	_expect_bool("headless default: guide_auto_shown stays false", RunState.guide_auto_shown, false)
	_expect_bool("headless default: guide_met stays false", RunState.guide_met, false)
	_expect_bool("headless default: marker visible (not met)", bool(npc.call("is_marker_visible")), true)
	_expect_bool("headless default: not paused", get_tree().paused, false)
	await _cleanup([npc, player])

	# b) allow_headless_auto_open=true + 短 delay：自动首显组 0 第 1 句；不暂停、不置 guide_met；「!」逻辑
	_reset_state(false, false)
	player = _new_player_stub(Vector3(0, 0, 1.5))
	npc = _new_npc(true, 0.04)
	var mouse_before := int(Input.mouse_mode)
	await get_tree().create_timer(0.22).timeout
	npc.call("refresh_state")
	_expect_bool("auto show: bubble logical visible", bool(npc.call("is_bubble_visible")), true)
	_expect_bool("auto show: bubble canvas visible", _bubble.visible, true)
	_expect_bool("auto show: bubble on screen (headless)", bool(npc.call("is_bubble_on_screen")), true)
	_expect_str("auto show: body = group 0 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 0))
	_expect_str("auto show: speaker 阿豆", _bubble.get_speaker_text(), "阿豆")
	_expect_str("auto show: hint 按 E 继续 ▸", _bubble.get_hint_text(), "按 E 继续 ▸")
	_expect_int("auto show: group 0", int(npc.call("get_current_group")), 0)
	_expect_int("auto show: sentence index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("auto show: guide_auto_shown true", RunState.guide_auto_shown, true)
	_expect_bool("auto show: guide_met still false", RunState.guide_met, false)
	_expect_bool("auto show: unread still true (not met)", RunState.has_unread_guide_content(), true)
	_expect_bool("auto show: marker hidden while bubble shown", bool(npc.call("is_marker_visible")), false)
	_expect_int("auto show: group seen stays 0", RunState.guide_group_seen, 0)
	_expect_bool("auto show: not paused", get_tree().paused, false)
	_expect_int("auto show: mouse mode unchanged", int(Input.mouse_mode), mouse_before)
	_expect_str("auto show: prompt continue", str(npc.call("get_prompt", player)), "按 E 继续 · 按 F 交付核心/蘑菇")

	# 自动首显后被暂停面板隐藏：仍不算聊过；气泡收起后「!」重新亮起，直到首次 E
	_expect_bool("auto show: inventory view opens", bool(_inventory.call("open_view")), true)
	_expect_bool("auto show: panel pauses tree", get_tree().paused, true)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("auto show: panel open hides bubble", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("auto show: marker returns while panel open (not met)", bool(npc.call("is_marker_visible")), true)
	_expect_bool("auto show: still not met after panel open", RunState.guide_met, false)
	_expect_bool("auto show: auto_shown stays true after panel open", RunState.guide_auto_shown, true)
	_inventory.call("close")
	_expect_bool("auto show: panel close unpauses", get_tree().paused, false)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("auto show: bubble stays hidden after panel close", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("auto show: marker still visible after panel close", bool(npc.call("is_marker_visible")), true)
	_expect_int("auto show: index still 0 after panel", int(npc.call("get_current_sentence_index")), 0)

	# 走开：气泡收起；因为还没聊过，「!」重新亮起；进度保留
	player.position = Vector3(0, 0, 6.0)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("auto show: leaving range hides bubble", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("auto show: leaving range hides canvas", _bubble.visible, false)
	_expect_bool("auto show: marker returns after leaving (not met)", bool(npc.call("is_marker_visible")), true)
	_expect_bool("auto show: unread true after leaving", RunState.has_unread_guide_content(), true)
	_expect_bool("auto show: guide_met still false after leaving", RunState.guide_met, false)
	_expect_int("auto show: index preserved 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("auto show: prompt normal when hidden", str(npc.call("get_prompt", player)), "按 E 与阿豆对话 · 按 F 交付核心/蘑菇")
	_expect_bool("auto show: leaving does not pause", get_tree().paused, false)

	# 回来：不自动恢复；按 E 显示当前句（不前进）并首次置 guide_met；再按才前进
	player.position = Vector3(0, 0, 1.5)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("auto show: returning does not auto reopen", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("auto show: marker still visible before first E", bool(npc.call("is_marker_visible")), true)
	npc.call("interact", player)
	_expect_bool("auto show: first E sets guide_met true", RunState.guide_met, true)
	_expect_bool("auto show: first E shows bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_int("auto show: first E shows current sentence (no advance)", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("auto show: first E body = sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 0))
	_expect_bool("auto show: marker hidden after first E", bool(npc.call("is_marker_visible")), false)
	_expect_bool("auto show: unread false after first E", RunState.has_unread_guide_content(), false)
	_expect_bool("auto show: first E does not pause", get_tree().paused, false)
	_expect_int("auto show: first E mouse unchanged", int(Input.mouse_mode), mouse_before)
	npc.call("interact", player)
	_expect_int("auto show: next E advances to index 1", int(npc.call("get_current_sentence_index")), 1)
	_expect_str("auto show: next E body = sentence 2", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 1))
	# 走开：已聊过 => 不再自动显示，「!」保持熄灭
	player.position = Vector3(0, 0, 6.0)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("auto show: bubble hidden after second leave", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("auto show: marker hidden after first talk", bool(npc.call("is_marker_visible")), false)
	_expect_int("auto show: index preserved 1", int(npc.call("get_current_sentence_index")), 1)
	await _cleanup([npc, player])

	# b2) 自动显示只发生一次：guide_auto_shown=true 后，即使还没按过 E（met=false），新 NPC 也不再自动显示
	_reset_state(false, true)
	player = _new_player_stub(Vector3(0, 0, 1.5))
	npc = _new_npc(true, 0.02)
	await get_tree().create_timer(0.15).timeout
	npc.call("refresh_state")
	_expect_bool("auto once: no bubble when auto_shown already true", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("auto once: bubble canvas hidden", _bubble.visible, false)
	_expect_bool("auto once: guide_auto_shown stays true", RunState.guide_auto_shown, true)
	_expect_bool("auto once: guide_met still false", RunState.guide_met, false)
	_expect_bool("auto once: marker visible (not met, no bubble)", bool(npc.call("is_marker_visible")), true)
	_expect_bool("auto once: not paused", get_tree().paused, false)
	await _cleanup([npc, player])

	# c) R 重开：保留 guide_met/guide_auto_shown → 不自动冒泡、初始「!」不再亮
	_reset_state(true, true)
	RunState.guide_mushroom_delivered = true
	RunState.guide_group_seen = 3
	RunState.reset_run()
	_expect_bool("R restart keeps guide_met", RunState.guide_met, true)
	_expect_bool("R restart keeps guide_auto_shown", RunState.guide_auto_shown, true)
	_expect_int("R restart clears guide_group_seen", RunState.guide_group_seen, 0)
	_expect_int("R restart clears group", RunState.get_guide_group(), 0)
	_expect_bool("R restart: unread false (met, no new group)", RunState.has_unread_guide_content(), false)
	player = _new_player_stub(Vector3(0, 0, 1.5))
	npc = _new_npc(true, 0.04)
	await get_tree().create_timer(0.2).timeout
	npc.call("refresh_state")
	_expect_bool("R restart: no auto bubble even with allow_headless", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("R restart: bubble canvas hidden", _bubble.visible, false)
	_expect_bool("R restart: guide_auto_shown stays true", RunState.guide_auto_shown, true)
	_expect_bool("R restart: guide_met stays true", RunState.guide_met, true)
	_expect_bool("R restart: initial marker hidden", bool(npc.call("is_marker_visible")), false)
	_expect_bool("R restart: not paused", get_tree().paused, false)
	await _cleanup([npc, player])

	# d) 自动首显被暂停面板阻挡 → 等待；面板关闭后自动显示
	_reset_state(false, false)
	player = _new_player_stub(Vector3(0, 0, 1.5))
	RunState.add_mushroom(1)
	_expect_bool("auto show blocked: inventory view opens", bool(_inventory.call("open_view")), true)
	_expect_bool("auto show blocked: tree paused by panel", get_tree().paused, true)
	npc = _new_npc(true, 0.02)
	await get_tree().create_timer(0.15).timeout
	npc.call("refresh_state")
	_expect_bool("auto show blocked: no bubble while panel open", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("auto show blocked: guide_auto_shown still false", RunState.guide_auto_shown, false)
	_expect_bool("auto show blocked: guide_met still false", RunState.guide_met, false)
	_inventory.call("close")
	_expect_bool("auto show blocked: panel close unpauses", get_tree().paused, false)
	await get_tree().create_timer(0.4).timeout
	npc.call("refresh_state")
	_expect_bool("auto show blocked: shows once panel closes", bool(npc.call("is_bubble_visible")), true)
	_expect_str("auto show blocked: body = group 0 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 0))
	_expect_bool("auto show blocked: guide_auto_shown true", RunState.guide_auto_shown, true)
	_expect_bool("auto show blocked: guide_met still false", RunState.guide_met, false)
	_expect_bool("auto show blocked: marker hidden while bubble shown", bool(npc.call("is_marker_visible")), false)
	_expect_int("auto show blocked: index 0", int(npc.call("get_current_sentence_index")), 0)
	await _cleanup([npc, player])

	# e) 到点前组已变化 → 放弃自动显示（不消耗 auto_shown；只亮「!」）
	_reset_state(false, false)
	player = _new_player_stub(Vector3(0, 0, 1.5))
	npc = _new_npc(true, 0.12)
	await get_tree().create_timer(0.03).timeout
	RunState.add_mushroom(1)
	RunState.sell_mushrooms()
	_expect_int("auto show abandoned: group becomes 1 before delay", RunState.get_guide_group(), 1)
	await get_tree().create_timer(0.3).timeout
	npc.call("refresh_state")
	_expect_bool("auto show abandoned: no bubble", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("auto show abandoned: bubble canvas hidden", _bubble.visible, false)
	_expect_bool("auto show abandoned: guide_auto_shown stays false", RunState.guide_auto_shown, false)
	_expect_bool("auto show abandoned: guide_met stays false", RunState.guide_met, false)
	_expect_int("auto show abandoned: npc current group 1", int(npc.call("get_current_group")), 1)
	_expect_int("auto show abandoned: index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("auto show abandoned: marker visible for new group (not met)", bool(npc.call("is_marker_visible")), true)
	_expect_int("auto show abandoned: group seen stays 0", RunState.guide_group_seen, 0)
	await _cleanup([npc, player])

	# f) 自动化保护：--shot 抑制自动显示；--tutorial 强制（忽略 delay）
	_reset_state(false, false)
	devtools.set("_shot_path", "res://Tests/_tmp/dummy.png")
	devtools.set("_force_tutorial", false)
	player = _new_player_stub(Vector3(0, 0, 1.5))
	npc = _new_npc(true, 0.02)
	await get_tree().create_timer(0.15).timeout
	npc.call("refresh_state")
	_expect_bool("--shot suppresses auto bubble even with allow_headless", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("--shot keeps guide_auto_shown false", RunState.guide_auto_shown, false)
	_expect_bool("--shot keeps guide_met false", RunState.guide_met, false)
	await _cleanup([npc, player])

	_reset_state(false, false)
	devtools.set("_shot_path", "res://Tests/_tmp/dummy.png")
	devtools.set("_force_tutorial", true)
	player = _new_player_stub(Vector3(0, 0, 1.5))
	npc = _new_npc(true, 0.5)  # 长 delay：--tutorial 应忽略 delay 立即显示
	await get_tree().create_timer(0.15).timeout
	npc.call("refresh_state")
	_expect_bool("--tutorial forces auto bubble despite long delay", bool(npc.call("is_bubble_visible")), true)
	_expect_str("--tutorial shows group 0 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 0))
	_expect_bool("--tutorial sets guide_auto_shown", RunState.guide_auto_shown, true)
	_expect_bool("--tutorial keeps guide_met false", RunState.guide_met, false)
	_dev_restore(devtools, saved_shot, saved_force)
	await _cleanup([npc, player])
	_reset_state(false, false)


# ================================================================ 3e) 组 1 自动首显 / 远程组变化只亮「!」

func _test_group1_auto_show() -> void:
	await _cleanup()
	# a) 交付面板打开→关闭（组 0→1）且在阿豆旁 → 自动显示组 1 第 1 句
	_reset_state(true, true)
	var player := _new_player_stub(Vector3(0, 0, 1.5))
	var npc := _new_npc(false, 0.75)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("Q7 setup: bubble hidden", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("Q7 setup: marker hidden (met, group 0 seen)", bool(npc.call("is_marker_visible")), false)
	RunState.add_mushroom(3)
	_expect_bool("Q7: F delivery handled", bool(npc.call("secondary_interact", player)), true)
	_expect_bool("Q7: inventory visible in deliver mode", _inventory.visible and str(_inventory.call("get_mode")) == "deliver", true)
	_expect_bool("Q7: delivery pauses tree", get_tree().paused, true)
	_expect_int("Q7: group stays 0 while panel open", RunState.get_guide_group(), 0)
	_expect_bool("Q7: bubble hidden while panel open", bool(npc.call("is_bubble_visible")), false)
	await get_tree().process_frame
	_inventory.call("select_all")
	_expect_int("Q7: selected total 60", int(_inventory.call("get_total_gold")), 60)
	_expect_bool("Q7: confirm succeeds", bool(_inventory.call("confirm")), true)
	_expect_bool("Q7: inventory closed after confirm", _inventory.visible, false)
	_expect_bool("Q7: tree unpaused after confirm", get_tree().paused, false)
	_expect_int("Q7: group becomes 1", RunState.get_guide_group(), 1)
	_expect_bool("Q7: mushroom delivered flag set", RunState.guide_mushroom_delivered, true)
	_expect_int("Q7: gold 60", RunState.gold, 60)
	_expect_int("Q7: npc current group 1", int(npc.call("get_current_group")), 1)
	_expect_int("Q7: sentence index reset 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("Q7: bubble auto shown (logical)", bool(npc.call("is_bubble_visible")), true)
	_expect_bool("Q7: bubble canvas visible", _bubble.visible, true)
	_expect_str("Q7: body = group 1 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(1, 0))
	_expect_str("Q7: speaker 阿豆", _bubble.get_speaker_text(), "阿豆")
	_expect_str("Q7: hint 按 E 继续 ▸", _bubble.get_hint_text(), "按 E 继续 ▸")
	_expect_int("Q7: group 1 marked seen on auto show", RunState.guide_group_seen, 1)
	_expect_bool("Q7: marker hidden while bubble shown", bool(npc.call("is_marker_visible")), false)
	_expect_bool("Q7: auto show does not pause", get_tree().paused, false)
	_expect_str("Q7: prompt continue", str(npc.call("get_prompt", player)), "按 E 继续 · 按 F 交付核心/蘑菇")
	npc.call("interact", player)
	_expect_int("Q7: E advances to group 1 sentence 2", int(npc.call("get_current_sentence_index")), 1)
	_expect_str("Q7: E body = group 1 sentence 2", _bubble.get_body_text(), TutorialDialogue.get_sentence(1, 1))
	await _cleanup([npc, player])

	# b) 交付确认后玩家不在范围 → 不显示，只亮「!」；走回范围也不自动显示；按 E 才显示组 1 第 1 句
	_reset_state(true, true)
	player = _new_player_stub(Vector3(0, 0, 1.5))
	npc = _new_npc(false, 0.75)
	await get_tree().process_frame
	npc.call("refresh_state")
	RunState.add_mushroom(1)
	_expect_bool("Q7 far: F delivery handled", bool(npc.call("secondary_interact", player)), true)
	await get_tree().process_frame
	player.position = Vector3(0, 0, 6.0)  # 确认前把玩家强移出范围
	_inventory.call("select_all")
	_expect_bool("Q7 far: confirm succeeds", bool(_inventory.call("confirm")), true)
	_expect_bool("Q7 far: inventory closed", _inventory.visible, false)
	_expect_bool("Q7 far: unpaused", get_tree().paused, false)
	_expect_int("Q7 far: group becomes 1", RunState.get_guide_group(), 1)
	_expect_int("Q7 far: npc group 1", int(npc.call("get_current_group")), 1)
	_expect_int("Q7 far: index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("Q7 far: bubble NOT auto shown out of range", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("Q7 far: bubble canvas hidden", _bubble.visible, false)
	_expect_bool("Q7 far: marker visible (unread group 1)", bool(npc.call("is_marker_visible")), true)
	_expect_bool("Q7 far: unread true", RunState.has_unread_guide_content(), true)
	_expect_int("Q7 far: group 1 not seen yet", RunState.guide_group_seen, 0)
	# 走回范围：不自动显示，「!」仍亮
	player.position = Vector3(0, 0, 1.5)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("Q7 far: walking back does not auto show", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("Q7 far: marker still visible before E", bool(npc.call("is_marker_visible")), true)
	_expect_int("Q7 far: index still 0", int(npc.call("get_current_sentence_index")), 0)
	# 按 E：显示组 1 第 1 句（不前进）；「!」熄灭；seen=1
	npc.call("interact", player)
	_expect_bool("Q7 far: E shows bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_int("Q7 far: E shows current idx 0 (no advance)", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("Q7 far: E body = group 1 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(1, 0))
	_expect_int("Q7 far: showing group 1 marks seen 1", RunState.guide_group_seen, 1)
	_expect_bool("Q7 far: marker hidden after showing group 1", bool(npc.call("is_marker_visible")), false)
	_expect_bool("Q7 far: unread false after showing group 1", RunState.has_unread_guide_content(), false)
	await _cleanup([npc, player])

	# c) 远程组变化（基础核心/强化核心）：不自动显示，只亮「!」；切组句子进度归 0；显示新组后「!」熄灭
	_reset_state(true, true)
	player = _new_player_stub(Vector3(0, 0, 1.5))
	npc = _new_npc(false, 0.75)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("remote: baseline marker hidden", bool(npc.call("is_marker_visible")), false)
	npc.call("interact", player)
	_expect_int("remote: E shows group 0 idx 0", int(npc.call("get_current_sentence_index")), 0)
	npc.call("interact", player)
	_expect_int("remote: E advances group 0 idx 1", int(npc.call("get_current_sentence_index")), 1)
	# 远程获得基础核心 → 组 2
	RunState.add_core(108)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_int("remote: add_core -> npc group 2", int(npc.call("get_current_group")), 2)
	_expect_int("remote: add_core resets sentence index to 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("remote: add_core hides bubble (no auto show)", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("remote: add_core hides canvas", _bubble.visible, false)
	_expect_bool("remote: add_core lights marker", bool(npc.call("is_marker_visible")), true)
	_expect_bool("remote: add_core unread true", RunState.has_unread_guide_content(), true)
	_expect_int("remote: add_core keeps seen 0", RunState.guide_group_seen, 0)
	npc.call("interact", player)
	_expect_bool("remote: E shows group 2 bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_str("remote: group 2 body = sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(2, 0))
	_expect_int("remote: showing group 2 marks seen 2", RunState.guide_group_seen, 2)
	_expect_bool("remote: marker hidden after showing group 2", bool(npc.call("is_marker_visible")), false)
	npc.call("interact", player)
	_expect_int("remote: group 2 advances to idx 1", int(npc.call("get_current_sentence_index")), 1)
	# 远程获得强化核心 → 组 3（气泡显示中被收起、进度归 0、只亮「!」）
	RunState.add_elite_core(324)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_int("remote: add_elite_core -> npc group 3", int(npc.call("get_current_group")), 3)
	_expect_int("remote: group change resets index to 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("remote: group change hides bubble", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("remote: group change hides canvas", _bubble.visible, false)
	_expect_bool("remote: group 3 lights marker", bool(npc.call("is_marker_visible")), true)
	_expect_bool("remote: group 3 unread true", RunState.has_unread_guide_content(), true)
	_expect_int("remote: group 3 keeps seen 2", RunState.guide_group_seen, 2)
	npc.call("interact", player)
	_expect_bool("remote: E shows group 3 bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_str("remote: group 3 body = sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(3, 0))
	_expect_str("remote: group 3 hint still 继续", str(npc.call("get_bubble_hint")), "按 E 继续 ▸")
	_expect_int("remote: showing group 3 marks seen 3", RunState.guide_group_seen, 3)
	_expect_bool("remote: marker hidden after showing group 3", bool(npc.call("is_marker_visible")), false)
	await _cleanup([npc, player])
	_reset_state(false, false)


# ================================================================ 4) 阶段 4 全流程

func _test_phase4_flow() -> void:
	await _cleanup()
	_reset_state(true, true)
	RunState.guide_met = true
	RunState.run_active = true
	RunState.run_time = 100.0
	var player := _new_player_stub(Vector3(0, 0, 1.5))
	var npc := _new_npc(false, 0.75)
	var boss_plot := BOSS_PLOT_SCENE.instantiate()
	boss_plot.position = Vector3(4, 0, 0)
	add_child(boss_plot)
	await get_tree().process_frame
	npc.call("refresh_state")
	var title := _result.get_node("Root/Center/Panel/Margin/VBox/Title") as Label
	var time_label := _result.get_node("Root/Center/Panel/Margin/VBox/TimeLabel") as Label
	var rating_label := _result.get_node("Root/Center/Panel/Margin/VBox/RatingLabel") as Label
	var hint := _result.get_node("Root/Center/Panel/Margin/VBox/Hint") as Label

	# 基线
	_expect_int("phase4 baseline: group 0", int(npc.call("get_current_group")), 0)
	_expect_bool("phase4 baseline: bubble hidden", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("phase4 baseline: marker hidden (met, no new group)", bool(npc.call("is_marker_visible")), false)
	_expect_bool("phase4 baseline: result hidden", _result.visible, false)
	_expect_bool("phase4 baseline: boss_defeated false", RunState.boss_defeated, false)
	_expect_bool("phase4 baseline: run_active true", RunState.run_active, true)
	# 计时：击败前 HUD 计时在走
	await get_tree().create_timer(0.1).timeout
	_expect_bool("phase4: HUD timer runs before boss defeat", RunState.run_time > 100.05, true)

	# 击败霸主南瓜：BossPlot.on_boss_defeated() 不打开结算；停表；只置 boss_defeated；toast 回阿豆
	RunState.run_time = 123.0
	_clear_toast()
	boss_plot.call("on_boss_defeated")
	var stopped_time := RunState.run_time
	_expect_bool("boss defeat sets boss_defeated", RunState.boss_defeated, true)
	_expect_bool("boss defeat stops run timer (run_active false)", RunState.run_active, false)
	_expect_bool("boss defeat does NOT open ResultPanel", _result.visible, false)
	_expect_bool("boss defeat does not pause tree", get_tree().paused, false)
	_expect_bool("boss defeat does not set boss_result_shown", RunState.boss_result_shown, false)
	_expect_int("boss defeat sets guide group 4", RunState.get_guide_group(), 4)
	var defeat_toast := _toast_text()
	_expect_contains("boss defeat toast mentions 霸主南瓜被击败", defeat_toast, "霸主南瓜被击败")
	_expect_contains("boss defeat toast points back to 阿豆", defeat_toast, "阿豆")
	_expect_contains("boss defeat toast mentions E", defeat_toast, "按 E")
	_expect_contains("boss defeat toast mentions 结算", defeat_toast, "结算")
	_expect_bool("boss plot ritual reset after defeat", str(boss_plot.call("get_prompt", null)).contains("种下霸主种子"), true)
	await get_tree().create_timer(0.15).timeout
	_expect("boss defeat stops HUD timer", RunState.run_time, stopped_time, 0.001)
	npc.call("refresh_state")
	_expect_int("boss defeat: npc group 4", int(npc.call("get_current_group")), 4)
	_expect_int("boss defeat: sentence index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("boss defeat: bubble hidden (no auto show)", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("boss defeat: marker visible for phase 4", bool(npc.call("is_marker_visible")), true)
	_expect_bool("boss defeat: unread true", RunState.has_unread_guide_content(), true)

	# ① 回阿豆按 E：显示阶段 4 的唯一一句（最后一句）；提示“按 E 结算 ▸”；不打开结算；「!」隐藏但 unread 仍 true
	npc.call("interact", player)
	_expect_bool("phase4 E1: bubble shown", bool(npc.call("is_bubble_visible")), true)
	_expect_bool("phase4 E1: bubble canvas shown", _bubble.visible, true)
	_expect_str("phase4 E1: body = phase 4 line 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(4, 0))
	_expect_str("phase4 E1: hint 按 E 结算 ▸", _bubble.get_hint_text(), "按 E 结算 ▸")
	_expect_str("phase4 E1: get_bubble_hint settle", str(npc.call("get_bubble_hint")), "按 E 结算 ▸")
	_expect_str("phase4 E1: prompt settle", str(npc.call("get_prompt", player)), "按 E 结算 · 按 F 交付核心/蘑菇")
	_expect_int("phase4 E1: index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_int("phase4 E1: marks group 4 seen", RunState.guide_group_seen, 4)
	_expect_bool("phase4 E1: marker hidden while bubble shown", bool(npc.call("is_marker_visible")), false)
	_expect_bool("phase4 E1: unread still true (result not shown)", RunState.has_unread_guide_content(), true)
	_expect_bool("phase4 E1: result still hidden", _result.visible, false)
	_expect_bool("phase4 E1: boss_result_shown still false", RunState.boss_result_shown, false)
	_expect_bool("phase4 E1: not paused", get_tree().paused, false)

	# 走开再回来：「!」重新亮（阶段 4 保持到结算打开）；回来不自动恢复；E 显示最后一句（不前进）
	player.position = Vector3(0, 0, 6.0)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("phase4 leave: bubble hidden", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("phase4 leave: marker returns (boss defeated, result not shown)", bool(npc.call("is_marker_visible")), true)
	_expect_int("phase4 leave: index preserved 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("phase4 leave: result still hidden", _result.visible, false)
	player.position = Vector3(0, 0, 1.5)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("phase4 return: bubble stays hidden", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("phase4 return: marker still visible before E", bool(npc.call("is_marker_visible")), true)
	npc.call("interact", player)
	_expect_bool("phase4 E2: bubble shown again", bool(npc.call("is_bubble_visible")), true)
	_expect_str("phase4 E2: body = phase 4 line 1 again (no advance)", _bubble.get_body_text(), TutorialDialogue.get_sentence(4, 0))
	_expect_int("phase4 E2: index stays 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("phase4 E2: result still hidden", _result.visible, false)
	_expect_bool("phase4 E2: boss_result_shown still false", RunState.boss_result_shown, false)

	# ② 气泡显示中再按 E：隐藏气泡并打开通关结算（ResultPanel.open → boss_result_shown、「!」熄灭）
	npc.call("interact", player)
	_expect_bool("phase4 E3: result opens", _result.visible, true)
	_expect_bool("phase4 E3: tree paused by result", get_tree().paused, true)
	_expect_bool("phase4 E3: bubble hidden logically", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("phase4 E3: bubble canvas hidden", _bubble.visible, false)
	_expect_bool("phase4 E3: ResultPanel.open sets boss_result_shown", RunState.boss_result_shown, true)
	_expect_bool("phase4 E3: run_active stays false", RunState.run_active, false)
	_expect_bool("phase4 E3: marker hidden after result shown", bool(npc.call("is_marker_visible")), false)
	_expect_bool("phase4 E3: unread false after result shown", RunState.has_unread_guide_content(), false)
	_expect_int("phase4 E3: group seen 4", RunState.guide_group_seen, 4)
	_expect_str("phase4 E3: result title 通关！", title.text, "通关！")
	_expect_str("phase4 E3: result time uses stopped run_time", time_label.text, "用时：02:03")
	_expect_str("phase4 E3: result rating S for 123s", rating_label.text, "评级：S")
	_expect_contains("phase4 E3: result hint has restart", hint.text, "按 R 重开整局")
	_expect_contains("phase4 E3: result hint has ESC close", hint.text, "ESC 暂时关闭")

	# ③ ESC 关闭结算：可继续走；可重复（E 显示最后一句 → E 再开结算）
	_result.call("_unhandled_input", _action_event("ui_cancel"))
	_expect_bool("phase4 ESC: result closes", _result.visible, false)
	_expect_bool("phase4 ESC: tree unpaused", get_tree().paused, false)
	_expect_bool("phase4 ESC: run_active stays false", RunState.run_active, false)
	_expect_bool("phase4 ESC: boss_result_shown stays true", RunState.boss_result_shown, true)
	_expect_bool("phase4 ESC: bubble stays hidden", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("phase4 ESC: marker stays hidden (already settled)", bool(npc.call("is_marker_visible")), false)
	_expect_bool("phase4 ESC: unread stays false", RunState.has_unread_guide_content(), false)
	npc.call("interact", player)
	_expect_bool("phase4 repeat: E shows last sentence again", bool(npc.call("is_bubble_visible")), true)
	_expect_str("phase4 repeat: body = phase 4 line 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(4, 0))
	_expect_str("phase4 repeat: hint 按 E 结算 ▸", _bubble.get_hint_text(), "按 E 结算 ▸")
	_expect_bool("phase4 repeat: result still hidden", _result.visible, false)
	_expect_bool("phase4 repeat: not paused", get_tree().paused, false)
	npc.call("interact", player)
	_expect_bool("phase4 repeat: second E reopens result", _result.visible, true)
	_expect_bool("phase4 repeat: paused again", get_tree().paused, true)
	_expect_bool("phase4 repeat: boss_result_shown still true", RunState.boss_result_shown, true)
	_expect_str("phase4 repeat: result title 通关！", title.text, "通关！")
	_result.call("_unhandled_input", _action_event("ui_cancel"))
	_expect_bool("phase4 repeat: ESC closes again", _result.visible, false)
	_expect_bool("phase4 repeat: unpaused again", get_tree().paused, false)

	# 清理阶段 4 场景
	await _cleanup([npc, player, boss_plot])
	_result.call("close")
	_reset_state(false, true)

	# ④ 死亡仍即时失败面板（不因延迟结算改动）；失败面板不能 ESC 关闭
	RunState.reset_run()
	RunState.guide_met = true
	get_tree().paused = false
	_expect_bool("death setup: result hidden", _result.visible, false)
	var real_player := PLAYER_SCENE.instantiate()
	add_child(real_player)
	real_player.set_physics_process(false)
	real_player.set_process(false)
	real_player.global_position = Vector3(0, 0, 0)
	await get_tree().process_frame
	_expect_bool("death setup: full HP", RunState.hp == RunState.MAX_HP, true)
	_expect_bool("death setup: run_active true", RunState.run_active, true)
	real_player.call("take_damage", 999)
	_expect_int("death: HP 0", RunState.hp, 0)
	_expect_bool("death: run_active false", RunState.run_active, false)
	_expect_bool("death: failure panel opens immediately", _result.visible, true)
	_expect_bool("death: tree paused", get_tree().paused, true)
	_expect_bool("death: failure does not set boss_result_shown", RunState.boss_result_shown, false)
	_expect_str("death: title 失败", title.text, "失败")
	_expect_str("death: hint 按 R 重开整局", hint.text, "按 R 重开整局")
	_expect_str("death: rating label 本局结束", rating_label.text, "本局结束")
	_result.call("_unhandled_input", _action_event("ui_cancel"))
	_expect_bool("death: failure panel ignores ESC", _result.visible, true)
	_expect_bool("death: still paused after ESC attempt", get_tree().paused, true)
	_result.call("close")
	_expect_bool("death cleanup: close unpauses", get_tree().paused, false)
	await _cleanup([real_player])
	RunState.reset_run()
	RunState.reset_health()
	RunState.guide_met = true

	# ⑤ DevTools --result 直开路径保留（模拟 --result 第 18 帧分支）
	var devtools := get_node_or_null("/root/DevTools")
	_expect_bool("devtools exists for --result check", devtools != null, true)
	if devtools != null:
		var saved_show := bool(devtools.get("_show_result"))
		var saved_frame := int(devtools.get("_frame_count"))
		var saved_capture := int(devtools.get("_capture_frame"))
		_expect_bool("devtools capture frame safe for manual process", saved_capture > 18, true)
		devtools.set("_show_result", true)
		devtools.set("_frame_count", 17)
		devtools.call("_process", 0.0)
		_expect_bool("DevTools --result: flag consumed", bool(devtools.get("_show_result")), false)
		_expect_bool("DevTools --result: opens ResultPanel directly", _result.visible, true)
		_expect_bool("DevTools --result: pauses tree", get_tree().paused, true)
		_expect_bool("DevTools --result: sets boss_result_shown", RunState.boss_result_shown, true)
		_expect_str("DevTools --result: title 通关！", title.text, "通关！")
		_expect_str("DevTools --result: sets sample time 02:03", time_label.text, "用时：02:03")
		_expect_str("DevTools --result: rating S", rating_label.text, "评级：S")
		_result.call("close")
		_expect_bool("DevTools --result: close unpauses", get_tree().paused, false)
		devtools.set("_show_result", saved_show)
		devtools.set("_frame_count", saved_frame)
		devtools.set("_capture_frame", saved_capture)
	_reset_state(false, true)
	_expect_bool("phase4 tests leave result hidden", _result.visible, false)


# ================================================================ 7b) 回归：Level01 / 蘑菇提示 / InputMap / 旧 API / legacy deliver

func _test_regression_and_legacy() -> void:
	await _cleanup()
	_reset_state(false, true)

	# --- Level01 红线：无 DialoguePanel、有 SpeechBubble；既有节点/坐标不变 ---
	var level: Node = LEVEL_SCENE.instantiate()
	_expect_bool("Level01 has no DialoguePanel node", level.get_node_or_null("DialoguePanel") == null and level.find_child("DialoguePanel", true, false) == null, true)
	_expect_bool("Level01 has SpeechBubble", level.get_node_or_null("SpeechBubble") != null, true)
	_expect_bool("Level01 SpeechBubble is CanvasLayer", level.get_node_or_null("SpeechBubble") is CanvasLayer, true)
	if level.get_node_or_null("SpeechBubble") is CanvasLayer:
		_expect_int("Level01 SpeechBubble layer 9", (level.get_node("SpeechBubble") as CanvasLayer).layer, 9)
	_expect_bool("Level01 has HUD/ShopPanel/ResultPanel/InventoryPanel", level.get_node_or_null("HUD") != null and level.get_node_or_null("ShopPanel") != null and level.get_node_or_null("ResultPanel") != null and level.get_node_or_null("InventoryPanel") != null, true)
	_expect_bool("Level01 has GuideNPC/ShopTerminal/CrashedShip/BossPlot", level.get_node_or_null("Props/GuideNPC") != null and level.get_node_or_null("Props/ShopTerminal") != null and level.get_node_or_null("Props/CrashedShip") != null and level.get_node_or_null("Props/BossPlot") != null, true)
	_expect_bool("Level01 has no RecycleStation node", level.find_child("RecycleStation", true, false) == null, true)
	_expect_bool("Level01 Player spawn unchanged", (level.get_node("Player") as Node3D).position.is_equal_approx(Vector3(0, 1.05, 13)), true)
	_expect_bool("Level01 ShopTerminal position unchanged", (level.get_node("Props/ShopTerminal") as Node3D).position.is_equal_approx(Vector3(2, 0, 12)), true)
	_expect_bool("Level01 Plot01 position unchanged", (level.get_node("Props/Plot01") as Node3D).position.is_equal_approx(Vector3(-10, 0, -3)), true)
	_expect_bool("Level01 BossPlot position unchanged", (level.get_node("Props/BossPlot") as Node3D).position.is_equal_approx(Vector3(4, 0, 0)), true)
	_expect_bool("Level01 CrashedShip position unchanged", (level.get_node("Props/CrashedShip") as Node3D).position.is_equal_approx(Vector3(-5.8, 0, 13)), true)
	_expect_bool("Level01 GuideNPC position unchanged", (level.get_node("Props/GuideNPC") as Node3D).position.is_equal_approx(Vector3(-1.8, 0, 11.9)), true)
	_expect_bool("GuideNPC far enough from ShopTerminal", (level.get_node("Props/GuideNPC") as Node3D).position.distance_to((level.get_node("Props/ShopTerminal") as Node3D).position) >= 3.0, true)
	var level_guide: Node = level.get_node("Props/GuideNPC")
	_expect_bool("Level01 GuideNPC allow_headless_auto_open false", bool(level_guide.get("allow_headless_auto_open")), false)
	_expect("Level01 GuideNPC bubble range 3.6", float(level_guide.get("bubble_visible_range")), 3.6, 0.001)
	_expect("Level01 GuideNPC auto delay 0.75", float(level_guide.get("auto_open_delay")), 0.75, 0.001)
	var level_anchor := level_guide.get_node_or_null("BubbleAnchor") as Node3D
	_expect_bool("Level01 GuideNPC BubbleAnchor exists", level_anchor != null, true)
	if level_anchor != null:
		_expect("Level01 BubbleAnchor height 2.3", level_anchor.position.y, 2.3, 0.001)
	_expect_bool("Level01 GuideNPC Marker is Label3D with !", level_guide.get_node_or_null("Marker") is Label3D and (level_guide.get_node("Marker") as Label3D).text == "!", true)
	var level_source := FileAccess.get_file_as_string("res://Scenes/World/Level01.tscn")
	_expect_bool("Level01.tscn source has no DialoguePanel", level_source.contains("DialoguePanel"), false)
	_expect_bool("Level01.tscn source has SpeechBubble", level_source.contains("SpeechBubble"), true)
	level.free()

	# --- D-018 蘑菇提示：含按 E、阿豆、价格；无旧回收站字眼 ---
	_reset_state(false, true)
	var mushroom := MUSHROOM_SCENE.instantiate()
	add_child(mushroom)
	await get_tree().process_frame
	var prompt := str(mushroom.call("get_prompt", null))
	_expect_contains("mushroom prompt has 按 E", prompt, "按 E")
	_expect_contains("mushroom prompt mentions 阿豆", prompt, "阿豆")
	_expect_contains("mushroom prompt keeps price", prompt, str(RunState.MUSHROOM_PRICE))
	_expect_bool("mushroom prompt has no old recycle station", prompt.contains("回收站"), false)
	await _cleanup([mushroom])

	# --- InputMap：Tab 物品栏 / E 交互 / F 施肥 / 1-4 切槽仍保留 ---
	_expect_bool("InputMap has inventory action", InputMap.has_action("inventory"), true)
	_expect_bool("inventory bound to Tab", _action_has_key(InputMap.action_get_events("inventory"), KEY_TAB), true)
	_expect_bool("interact bound to E", _action_has_key(InputMap.action_get_events("interact"), KEY_E), true)
	_expect_bool("fertilize bound to F", _action_has_key(InputMap.action_get_events("fertilize"), KEY_F), true)
	_expect_bool("hotbar_1..4 actions exist", InputMap.has_action("hotbar_1") and InputMap.has_action("hotbar_2") and InputMap.has_action("hotbar_3") and InputMap.has_action("hotbar_4"), true)
	_expect_bool("hotbar_1 still key 1", _action_has_key(InputMap.action_get_events("hotbar_1"), KEY_1), true)

	# --- RunState 旧 API 保留（D-024：旧种子信息文本 API 已删除，不再属于保留 API） ---
	for method_name in ["recycle_cores", "recycle_elite_cores", "sell_mushrooms", "deliver_cores_and_mushrooms", "deliver_selected", "add_core", "add_elite_core"]:
		_expect_bool("RunState keeps " + str(method_name), RunState.has_method(str(method_name)), true)
	_expect_bool("old seed info text API removed", RunState.has_method("get_seed_info" + "_text"), false)
	# D-024：HUD 旧种子信息标签删除；操作行含「Tab 物品栏」、无旧 M1 占位文案 / 旧核心术语；
	# 种子栏/工具栏结构见 m5_hud_test；Tab 物品栏内容由 InventoryPanel 既有断言覆盖
	_reset_state(false, true)
	var controls_text := str(_hud.get_node("Root/Controls").text)
	_expect_contains("HUD controls mention Tab inventory", controls_text, "Tab 物品栏")
	_expect_bool("HUD controls drop old M1 placeholder text", not controls_text.contains("M1 " + "灰盒"), true)
	_expect_bool("HUD controls no old core term", not controls_text.contains(OLD_CORE), true)
	_expect_bool("HUD has no old seed info node", _hud.get_node_or_null("Root/" + "Seed" + "Info") == null, true)
	# deliver_cores_and_mushrooms 旧 API 语义
	var empty: Dictionary = RunState.deliver_cores_and_mushrooms()
	_expect_int("old deliver empty normal", int(empty.get("normal_count", -1)), 0)
	_expect_int("old deliver empty elite", int(empty.get("elite_count", -1)), 0)
	_expect_int("old deliver empty mushroom", int(empty.get("mushroom_count", -1)), 0)
	_expect_int("old deliver empty gold", int(empty.get("gold", -1)), 0)
	RunState.add_core(108)
	RunState.add_elite_core(324)
	RunState.add_mushroom(2)
	var delivered: Dictionary = RunState.deliver_cores_and_mushrooms()
	_expect_int("old deliver normal_count", int(delivered.get("normal_count", -1)), 1)
	_expect_int("old deliver elite_count", int(delivered.get("elite_count", -1)), 1)
	_expect_int("old deliver mushroom_count", int(delivered.get("mushroom_count", -1)), 2)
	_expect_int("old deliver gold sum", int(delivered.get("gold", -1)), 108 + 324 + 40)
	_expect_int("old deliver gold_after", int(delivered.get("gold_after", -1)), 472)
	_expect_int("old deliver clears cores", RunState.core_count() + RunState.elite_core_count(), 0)
	_expect_int("old deliver clears mushrooms", RunState.mushroom_count, 0)
	_expect_bool("old deliver sets mushroom flag", RunState.guide_mushroom_delivered, true)
	_expect_int("old deliver keeps group 3", RunState.get_guide_group(), 3)

	# --- GuideNPC.deliver() 旧兼容入口：toast 用“基础核心”；组切换只亮「!」，按 E 显示新组 ---
	_reset_state(true, true)
	var player := _new_player_stub(Vector3(0, 0, 1.5))
	var npc := _new_npc(false, 0.75)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("legacy setup: bubble hidden", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("legacy setup: marker hidden", bool(npc.call("is_marker_visible")), false)
	RunState.add_core(108)
	RunState.add_elite_core(324)
	RunState.add_mushroom(2)
	npc.call("refresh_state")
	_expect_int("legacy setup: npc group 3 after remote gains", int(npc.call("get_current_group")), 3)
	_expect_bool("legacy setup: bubble hidden for remote gains", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("legacy setup: marker visible for group 3", bool(npc.call("is_marker_visible")), true)
	_clear_toast()
	var legacy: Dictionary = npc.call("deliver", player)
	_expect_int("legacy deliver normal_count", int(legacy.get("normal_count", -1)), 1)
	_expect_int("legacy deliver elite_count", int(legacy.get("elite_count", -1)), 1)
	_expect_int("legacy deliver mushroom_count", int(legacy.get("mushroom_count", -1)), 2)
	_expect_int("legacy deliver gold", int(legacy.get("gold", -1)), 108 + 324 + 40)
	_expect_int("legacy deliver gold after", RunState.gold, 472)
	_expect_int("legacy deliver clears inventory", RunState.core_count() + RunState.elite_core_count() + RunState.mushroom_count, 0)
	var legacy_toast := _toast_text()
	_expect_contains("legacy deliver toast uses 基础核心", legacy_toast, "基础核心")
	_expect_contains("legacy deliver toast uses 强化核心", legacy_toast, "强化核心")
	_expect_contains("legacy deliver toast mentions 蘑菇", legacy_toast, "蘑菇")
	_expect_contains("legacy deliver toast shows gold", legacy_toast, "+472 金")
	_expect_contains("legacy deliver toast shows current gold", legacy_toast, "当前金币 472")
	_expect_bool("legacy deliver toast no old core term", legacy_toast.contains(OLD_CORE), false)
	_expect_bool("legacy deliver sets mushroom flag", RunState.guide_mushroom_delivered, true)
	_expect_int("legacy deliver keeps group 3", RunState.get_guide_group(), 3)
	_expect_bool("legacy deliver does not auto show bubble", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("legacy deliver keeps marker visible", bool(npc.call("is_marker_visible")), true)
	npc.call("interact", player)
	_expect_bool("E after legacy deliver shows bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_int("E after legacy deliver group 3", int(npc.call("get_current_group")), 3)
	_expect_int("E after legacy deliver index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("E after legacy deliver body = group 3 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(3, 0))
	_expect_int("showing group 3 marks seen 3", RunState.guide_group_seen, 3)
	_expect_bool("marker hidden after group 3 shown", bool(npc.call("is_marker_visible")), false)
	# 无可卖物时旧 deliver：toast 提示、不改数据
	RunState.reset_run()
	RunState.guide_met = true
	await get_tree().process_frame
	npc.call("refresh_state")
	_clear_toast()
	var empty_legacy: Dictionary = npc.call("deliver", player)
	_expect_int("legacy deliver empty gold 0", int(empty_legacy.get("gold", -1)), 0)
	_expect_contains("legacy deliver empty toast", _toast_text(), "没有核心或蘑菇")
	_expect_bool("legacy deliver empty does not pause", get_tree().paused, false)
	# 无可卖物时 F：不打开面板、toast 提示、不暂停、不施肥
	_clear_toast()
	_expect_bool("F no goods still handled", bool(npc.call("secondary_interact", player)), true)
	_expect_bool("F no goods opens no panel", _inventory.visible, false)
	_expect_bool("F no goods does not pause", get_tree().paused, false)
	_expect_contains("F no goods toast", _toast_text(), "没有核心或蘑菇")
	await _cleanup([npc, player])
	_reset_state(false, false)


# ================================================================ 7c) F 键优先级（真实 Player + PlayerTool）：交付 vs 施肥

func _test_f_priority() -> void:
	await _cleanup()
	_reset_state(false, true)
	RunState.guide_met = true
	RunState.fertilizer_count = 3
	RunState.add_core(136)
	RunState.add_elite_core(450)
	var npc := _new_npc(false, 0.75)
	npc.position = Vector3(0, 0, 1.0)
	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	player.set_physics_process(false)
	player.set_process(false)
	player.global_position = Vector3(0, 0, 0)
	var tool := player.get_node("PlayerTool")
	await get_tree().process_frame
	await get_tree().physics_frame

	# 阿豆旁按 F：打开交付面板（不直接卖、不施肥、不弹“靠近作物”错误）
	_clear_toast()
	tool.call("_unhandled_input", _action_event("fertilize"))
	_expect_bool("F at guide opens delivery panel", _inventory.visible, true)
	_expect_str("F at guide opens deliver mode", str(_inventory.call("get_mode")), "deliver")
	_expect_bool("F at guide pauses tree", get_tree().paused, true)
	_expect_int("F at guide does not sell yet", RunState.gold, 0)
	_expect_int("F at guide does not consume fertilizer", RunState.fertilizer_count, 3)
	_expect_bool("F at guide no fertilize error toast", not _toast_text().contains("才能施肥"), true)
	_expect_int("F at guide keeps inventory until confirm", RunState.core_count() + RunState.elite_core_count(), 2)
	_expect_bool("F at guide keeps default unchecked", int(_inventory.call("get_selected_count")) == 0, true)
	_inventory.call("cancel")
	_expect_bool("F at guide cancel closes panel", _inventory.visible, false)
	_expect_bool("F at guide cancel unpauses", get_tree().paused, false)

	# 阿豆旁按 F（无可卖物）：toast 提示、不打开面板、不暂停、不施肥
	RunState.reset_run()
	RunState.guide_met = true
	RunState.fertilizer_count = 3
	player.global_position = Vector3(0, 0, 0)
	await get_tree().physics_frame
	_clear_toast()
	tool.call("_unhandled_input", _action_event("fertilize"))
	_expect_bool("F at guide (nothing to sell) opens no panel", _inventory.visible, false)
	_expect_bool("F at guide (nothing to sell) not paused", get_tree().paused, false)
	_expect_contains("F at guide (nothing to sell) toast", _toast_text(), "没有核心或蘑菇")
	_expect_int("F at guide (nothing to sell) keeps fertilizer", RunState.fertilizer_count, 3)
	_expect_bool("F at guide (nothing to sell) no fertilize error", not _toast_text().contains("才能施肥"), true)

	# 地块旁按 F：仍正常施肥（不触发交付/物品栏、不放水）
	RunState.reset_run()
	RunState.guide_met = true
	RunState.gold = 3
	RunState.seed_stock["carrot"] = 1
	RunState.fertilizer_count = 3
	var plot := PLOT_SCENE.instantiate()
	add_child(plot)
	plot.position = Vector3(10, 0, 0.6)
	plot.call("interact", null)  # 种下胡萝卜（消耗 1 种子）
	_expect_int("plot setup: carrot seed consumed", RunState.seed_count("carrot"), 0)
	player.global_position = Vector3(10, 0, 0)
	await get_tree().physics_frame
	_clear_toast()
	tool.call("_unhandled_input", _action_event("fertilize"))
	_expect_int("F at plot consumes fertilizer", RunState.fertilizer_count, 2)
	_expect_int("F at plot keeps gold", RunState.gold, 3)
	_expect_contains("F at plot fertilizes crop", str(plot.call("get_crop_status_text")), "肥 1/2")
	var toast := _toast_text()
	_expect_contains("F at plot shows fertilize toast", toast, "施肥")
	_expect_bool("F at plot no delivery toast", not toast.contains("交付"), true)
	_expect_bool("F at plot no near-crop error", not toast.contains("靠近作物"), true)
	_expect_bool("F at plot does not open inventory", _inventory.visible, false)

	# 同一次 F 不会既打开交付/出售又施肥：回阿豆旁按 F 只打开面板、不耗肥料
	RunState.add_core(100)
	RunState.fertilizer_count = 2
	player.global_position = Vector3(0, 0, 0)
	await get_tree().physics_frame
	_clear_toast()
	tool.call("_unhandled_input", _action_event("fertilize"))
	_expect_bool("F at guide (2nd time) opens delivery panel", _inventory.visible, true)
	_expect_str("F at guide (2nd time) opens deliver mode", str(_inventory.call("get_mode")), "deliver")
	_expect_int("F at guide (2nd time) does not sell", RunState.gold, 3)
	_expect_int("F at guide (2nd time) keeps base core", RunState.core_count(), 1)
	_expect_int("F at guide (2nd time) keeps fertilizer", RunState.fertilizer_count, 2)
	_expect_bool("F at guide (2nd time) no fertilize error", not _toast_text().contains("才能施肥"), true)
	_inventory.call("cancel")
	_expect_bool("F at guide (2nd time) cancel closes panel", _inventory.visible, false)
	_expect_bool("F at guide (2nd time) cancel unpauses", get_tree().paused, false)

	await _cleanup([player, npc, plot])
	_reset_state(false, false)


# ================================================================ 工具

func _reset_state(met: bool = false, auto_shown: bool = true) -> void:
	_hide_all_panels()
	RunState.reset_run()
	RunState.reset_health()
	RunState.guide_met = met
	RunState.guide_auto_shown = auto_shown


func _hide_all_panels() -> void:
	get_tree().paused = false
	if _inventory != null and is_instance_valid(_inventory) and _inventory.visible:
		_inventory.call("close")
	if _shop != null and is_instance_valid(_shop) and _shop.visible:
		_shop.call("close")
	if _result != null and is_instance_valid(_result) and _result.visible:
		_result.call("close")
	if _bubble != null and is_instance_valid(_bubble):
		_bubble.call("hide_bubble")
	get_tree().paused = false


func _cleanup(nodes: Array = []) -> void:
	for node in nodes:
		if is_instance_valid(node):
			node.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	_hide_all_panels()


func _new_player_stub(pos: Vector3 = Vector3(0, 0, 1.5)) -> Node3D:
	var stub := Node3D.new()
	add_child(stub)
	stub.add_to_group("player")
	stub.position = pos
	return stub


func _new_npc(allow_headless: bool = false, delay: float = 0.75, pos: Vector3 = Vector3.ZERO) -> Node:
	var npc := GUIDE_SCENE.instantiate()
	npc.set("allow_headless_auto_open", allow_headless)
	npc.set("auto_open_delay", delay)
	npc.position = pos
	add_child(npc)
	return npc


func _dev_restore(devtools: Node, shot: String, force: bool) -> void:
	devtools.set("_shot_path", shot)
	devtools.set("_force_tutorial", force)


func _clear_toast() -> void:
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("show_toast"):
		_hud.call("show_toast", "")


func _toast_text() -> String:
	return str(_hud.get_node("Root/Toast").text)


func _join(parts: Array) -> String:
	var out: Array[String] = []
	for part in parts:
		out.append(str(part))
	return "\n".join(out)


func _shop_items_text() -> String:
	var parts: Array[String] = []
	for item_id in RunState.SHOP_ITEMS.keys():
		var item: Dictionary = RunState.SHOP_ITEMS[item_id]
		parts.append(str(item.get("name", "")))
		parts.append(str(item.get("desc", "")))
		parts.append(str(item.get("lock_hint", "")))
	return "\n".join(parts)


func _collect_ui_text(root: Node) -> String:
	var parts: Array[String] = []
	for node in root.find_children("*", "Control", true, false):
		if node is Label:
			parts.append((node as Label).text)
		elif node is Button:
			parts.append((node as Button).text)
	return "\n".join(parts)


func _count_buttons(root: Node) -> int:
	var count := 0
	for node in root.find_children("*", "Control", true, false):
		if node is BaseButton:
			count += 1
	return count


func _read_files(paths: Array) -> Dictionary:
	var files: Dictionary = {}
	for path in paths:
		if FileAccess.file_exists(str(path)):
			files[str(path)] = FileAccess.get_file_as_string(str(path))
	return files


func _collect_files(root_dir: String, ext: String, skip_dirs: Array = [], skip_files: Array = []) -> Dictionary:
	var out: Dictionary = {}
	_walk_dir(root_dir, ext, skip_dirs, skip_files, out)
	return out


func _walk_dir(dir_path: String, ext: String, skip_dirs: Array, skip_files: Array, out: Dictionary) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if dir.current_is_dir():
			if not skip_dirs.has(entry) and not entry.begins_with("."):
				_walk_dir(dir_path.path_join(entry), ext, skip_dirs, skip_files, out)
		elif entry.ends_with(ext) and not skip_files.has(entry):
			var path := dir_path.path_join(entry)
			out[path] = FileAccess.get_file_as_string(path)
		entry = dir.get_next()
	dir.list_dir_end()


func _expect_no_term(label: String, files: Dictionary, term: String) -> void:
	var offenders: Array[String] = []
	for path in files.keys():
		var text := str(files[path])
		if text.contains(term):
			for line in text.split("\n"):
				if line.contains(term):
					offenders.append("%s: %s" % [str(path), line.strip_edges()])
	_expect_bool(label, offenders.is_empty(), true)
	for offender in offenders:
		print("[m5_tutorial_test]   offender: " + offender)


func _action_has_key(events: Array, key: Key) -> bool:
	for ev in events:
		if ev is InputEventKey and ((ev as InputEventKey).physical_keycode == key or (ev as InputEventKey).keycode == key):
			return true
	return false


func _action_event(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m5_tutorial_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m5_tutorial_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m5_tutorial_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m5_tutorial_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])


func _expect(label: String, actual: float, expected: float, tolerance: float) -> void:
	var ok := absf(actual - expected) <= tolerance
	if not ok:
		_failed = true
	print("[m5_tutorial_test] %s %s: %.3f (expected %.3f +- %.3f)" % ["OK  " if ok else "FAIL", label, actual, expected, tolerance])
