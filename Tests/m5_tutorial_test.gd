extends Node
## D-021 新手教程 / NPC 阿豆 / NPC 接管回收站 专项回归测试（新增第 13 个测试；D-022 适配物品栏/选择性交付）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m5_tutorial_test.tscn -Frames 900 -NoImport
##
## 覆盖：
## 1) TutorialDialogue 数据/纯逻辑：主题数 8（含动作项“交付物品”）、每文字主题标题+页数、开场 3 页、关键词、
##    价格/时间/数值与当前数据一致（动态读取）、next_step_text 各状态分支（D-022 表述）。
## 2) DialoguePanel：open/close 的可见/暂停/鼠标/guide_met；ESC 关闭；翻页；数字键/按钮选题；
##    首帧输入保护（开对话的 E 不翻页）；Backspace 返回菜单；与商店/结算面板互斥；无可卖物时选“交付物品”留在菜单并 toast。
## 3) 自动开场：GuideNPC 首次（not guide_met）自动打开、已 met 不弹；headless 默认跳过（测试显式允许）；
##    结算面板打开时不弹；DevTools 的 --shot 抑制 / --tutorial 强制逻辑。
## 4) GuideNPC：interactables 组、提示含按 E/按 F、E 打开对话（首次开场、之后菜单）；
##    D-022：F 打开 InventoryPanel 交付模式（不再直接卖光），无货 toast 不打开；确认后金币/toast 正确；旧 deliver API 仍保留。
## 5) 次级交互与 F 优先级：InteractionComponent.try_secondary_interact（NPC=true、地块=false、用最新目标）；
##    PlayerTool 在阿豆旁按 F 打开交付面板/无货 toast、不施肥；地块旁 F 仍正常施肥；不会同帧双触发。
## 6) 回收站移除：RecycleStation 场景/脚本不存在、Level01 无该节点、ShopTerminal/玩家/地块坐标未动；
##    Level01 含 DialoguePanel / InventoryPanel；D-021 允许范围。
## 7) D-018 蘑菇提示改为“交给阿豆”且仍含“按 E”；RunState 旧结算 API 保留。
## 随机性控制：交付/金币断言用固定核心价值；next_step 分支只断言关键词与动态数值，不锁整句文案。
## 完整物品栏/选择性交付细节见 m5_inventory_test（第 14 个测试）。

const TUTORIAL_SCRIPT := preload("res://Scripts/systems/TutorialDialogue.gd")
const DIALOGUE_SCENE := preload("res://Scenes/UI/DialoguePanel.tscn")
const GUIDE_SCENE := preload("res://Scenes/Props/GuideNPC.tscn")
const LEVEL_SCENE := preload("res://Scenes/World/Level01.tscn")
const MUSHROOM_SCENE := preload("res://Scenes/Props/Mushroom.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
const SHOP_SCENE := preload("res://Scenes/UI/ShopPanel.tscn")
const RESULT_SCENE := preload("res://Scenes/UI/ResultPanel.tscn")
const INVENTORY_SCENE := preload("res://Scenes/UI/InventoryPanel.tscn")
const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")
const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const INTERACTION_SCRIPT := preload("res://Scripts/player/InteractionComponent.gd")

var _failed: bool = false
var _hud: Node = null
var _inventory: Node = null


func _ready() -> void:
	_hud = HUD_SCENE.instantiate()
	add_child(_hud)
	_inventory = INVENTORY_SCENE.instantiate()
	add_child(_inventory)
	_expect_bool("guide_met starts false on fresh run", RunState.guide_met, false)

	_test_dialogue_data()
	_test_next_step_branches()
	_test_devtools_tutorial_flags()
	_test_recycle_removed_and_level01_scope()
	_test_mushroom_prompt()
	_test_runstate_deliver_api()
	await _test_dialogue_panel_pages()
	await _test_dialogue_panel_inputs()
	await _test_dialogue_panel_mutex()
	await _test_guide_npc()
	await _test_auto_open()
	await _test_interaction_secondary()
	await _test_f_priority()

	print("[m5_tutorial_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


# ================================================================ 1) 数据模块

func _test_dialogue_data() -> void:
	_expect_str("guide name", TutorialDialogue.GUIDE_NAME, "阿豆")
	_expect_str("ship name", TutorialDialogue.SHIP_NAME, "瓜豆号")
	var ids := TutorialDialogue.get_topic_ids()
	_expect_bool("topic count >= 8", ids.size() >= 8, true)
	_expect_int("topic count 8", ids.size(), 8)
	for required_id in ["controls", "farming", "coplant", "cores_weapons", "boss", "next_step", "deliver", "bye"]:
		_expect_bool("topic has " + required_id, ids.has(required_id), true)
	# 顺序：交付物品在“现在该做什么”后、“再见”前
	_expect_int("deliver topic position 6", ids.find("deliver"), 6)
	_expect_int("bye topic position 7", ids.find("bye"), 7)
	_expect_bool("deliver is action topic", TutorialDialogue.is_action_topic("deliver"), true)
	_expect_bool("boss is not action topic", TutorialDialogue.is_action_topic("boss"), false)
	_expect_bool("has_topic deliver", TutorialDialogue.has_topic("deliver"), true)
	_expect_contains("deliver title", TutorialDialogue.get_topic_title("deliver"), "交付物品")
	var opening := TutorialDialogue.get_opening_pages()
	_expect_int("opening pages 3", opening.size(), 3)
	var opening_text := _join(opening)
	_expect_contains("opening mentions guide", opening_text, "阿豆")
	_expect_contains("opening mentions ship", opening_text, "瓜豆号")
	_expect_contains("opening mentions boss name", opening_text, "霸主南瓜")
	_expect_contains("opening mentions warp core", opening_text, "跃迁核心")

	var all_texts := opening_text
	for topic_id in ids:
		var title := TutorialDialogue.get_topic_title(topic_id)
		_expect_bool("topic title non-empty " + topic_id, title.strip_edges() != "", true)
		var pages := TutorialDialogue.get_pages(topic_id)
		if TutorialDialogue.is_action_topic(topic_id):
			_expect_bool("action topic has no pages " + topic_id, pages.is_empty(), true)
		else:
			_expect_bool("topic pages 1-3 " + topic_id, pages.size() >= 1 and pages.size() <= 3, true)
			for page in pages:
				_expect_bool("page non-empty " + topic_id, page.strip_edges() != "", true)
			var joined := _join(pages)
			_expect_bool("no unresolved placeholder " + topic_id, not joined.contains("{") and not joined.contains("}"), true)
			all_texts += "\n" + joined
		all_texts += "\n" + title

	for keyword in [
		"胡萝卜", "南瓜", "套种", "强化萝卜怪", "普通核心", "强化核心", "霸主南瓜", "按 E", "按 F",
		"萝卜怪", "蘑菇", "手枪", "步枪", "医疗包", "评级", "R 重开", "Q 切种子", "WASD", "Shift",
		"Space", "1-4", "ESC", "F 施肥", "Boss 地", "霸主种子", "跃迁核心",
		"Tab", "物品栏", "交付面板", "勾选", "默认都不勾", "交付物品", "整组",
	]:
		_expect_contains("all tutorial texts contain " + keyword, all_texts, keyword)
	# D-022：不再有“一次卖光/交给我会卖光”式一键全卖文案
	_expect_bool("no one-click sell-all text", not all_texts.contains("一次卖光") and not all_texts.contains("交给我会卖光"), true)
	_expect_bool("no old F sell-all wording", not all_texts.contains("按 F 交给我能卖"), true)

	# 动态数值：vars 与当前游戏数据一致
	var v: Dictionary = TutorialDialogue.get_vars()
	_expect_int("vars carrot_price = shop", int(v["carrot_price"]), int(RunState.SHOP_ITEMS["carrot_seed"]["price"]))
	_expect_int("vars pumpkin_price = shop", int(v["pumpkin_price"]), int(RunState.SHOP_ITEMS["pumpkin_seed"]["price"]))
	_expect_int("vars pistol_price = shop", int(v["pistol_price"]), int(RunState.SHOP_ITEMS["pistol"]["price"]))
	_expect_int("vars rifle_price = shop", int(v["rifle_price"]), int(RunState.SHOP_ITEMS["rifle"]["price"]))
	_expect_int("vars fert_price = shop", int(v["fert_price"]), int(RunState.SHOP_ITEMS["fertilizer"]["price"]))
	_expect_int("vars medkit_price = shop", int(v["medkit_price"]), int(RunState.SHOP_ITEMS["medkit"]["price"]))
	_expect_int("vars boss_seed_price = shop", int(v["boss_seed_price"]), int(RunState.SHOP_ITEMS["boss_seed"]["price"]))
	_expect_int("vars mushroom_price = RunState", int(v["mushroom_price"]), RunState.MUSHROOM_PRICE)
	_expect_int("vars carrot price 20", int(v["carrot_price"]), 20)
	_expect_int("vars pumpkin price 30", int(v["pumpkin_price"]), 30)
	_expect_int("vars fert bonus 15", int(v["fert_bonus"]), CropGrowth.FERTILIZE_BONUS)
	_expect_int("vars fert bonus 15 data", int(v["fert_bonus"]), 15)
	_expect_int("vars fert max 2", int(v["fert_max"]), 2)
	_expect_int("vars carrot time 10", int(v["carrot_time"]), 10)
	_expect_int("vars pumpkin time 15", int(v["pumpkin_time"]), 15)
	_expect_int("vars mature window 5", int(v["mature_window"]), int(CropData.MATURE_WINDOW))
	_expect_int("vars mutation warning 5", int(v["mutation_warning"]), int(CropData.MUTATION_WARNING))
	_expect_int("vars carrot early 45", int(v["carrot_early"]), 45)
	_expect_int("vars pumpkin base 60", int(v["pumpkin_base"]), 60)
	_expect_int("vars pumpkin min 65", int(v["pumpkin_min"]), 65)
	_expect_int("vars pumpkin max 90", int(v["pumpkin_max"]), 90)
	_expect_int("vars normal core base 100", int(v["normal_core_base"]), 100)
	_expect_int("vars normal core min 108", int(v["normal_core_min"]), 108)
	_expect_int("vars normal core max 150", int(v["normal_core_max"]), 150)
	_expect_int("vars elite core base 300", int(v["elite_core_base"]), 300)
	_expect_int("vars elite core min 324", int(v["elite_core_min"]), 324)
	_expect_int("vars elite core max 450", int(v["elite_core_max"]), 450)
	_expect_int("vars elite hp 200", int(v["elite_hp"]), 200)
	_expect_int("vars elite damage 20", int(v["elite_damage"]), 20)
	_expect("vars elite speed 2.6", float(v["elite_speed"]), 2.6, 0.001)
	_expect_int("vars elite hp = data", int(v["elite_hp"]), int(RunState.CROPS["pumpkin"].co_plant_monster_hp))
	_expect_int("vars pistol damage 15", int(v["pistol_damage"]), 15)
	_expect_int("vars pistol mag 6", int(v["pistol_mag"]), 6)
	_expect("vars pistol reload 1.2", float(v["pistol_reload"]), 1.2, 0.001)
	_expect_int("vars rifle damage 15", int(v["rifle_damage"]), 15)
	_expect_int("vars rifle mag 30", int(v["rifle_mag"]), 30)
	_expect("vars rifle reload 1.6", float(v["rifle_reload"]), 1.6, 0.001)
	_expect_int("vars pistol mag 6 data", 6, int(PlayerTool.WEAPONS["pistol"]["magazine"]))
	_expect_int("vars boss hp 3000", int(v["boss_hp"]), 3000)
	_expect_int("vars expose mult 3", int(v["expose_mult"]), 3)

	# 文案里的动态数字来自 vars（按当前数据渲染）
	var farming := _join(TutorialDialogue.get_pages("farming"))
	_expect_contains("farming carrot price dynamic", farming, "胡萝卜 %d 金" % int(v["carrot_price"]))
	_expect_contains("farming pumpkin price dynamic", farming, "南瓜 %d 金" % int(v["pumpkin_price"]))
	_expect_contains("farming carrot time dynamic", farming, "胡萝卜 %d 秒成熟" % int(v["carrot_time"]))
	_expect_contains("farming early price dynamic", farming, "早收 %d 金" % int(v["carrot_early"]))
	_expect_contains("farming pumpkin time dynamic", farming, "南瓜 %d 秒成熟" % int(v["pumpkin_time"]))
	_expect_contains("farming pumpkin range dynamic", farming, "约 %d–%d 金" % [int(v["pumpkin_min"]), int(v["pumpkin_max"])])
	_expect_contains("farming fertilizer dynamic", farming, "%d 金" % int(v["fert_price"]))
	_expect_contains("farming fert bonus dynamic", farming, "+%d 品质" % int(v["fert_bonus"]))
	_expect_contains("farming mushroom dynamic", farming, "每朵 %d 金" % int(v["mushroom_price"]))
	_expect_contains("farming water method", farming, "喷壶")
	_expect_contains("farming mutation", farming, "萝卜怪")
	_expect_contains("farming mushroom panel", farming, "按 F 打开交付面板")
	_expect_contains("farming mushroom choose", farming, "可选择卖哪些")

	var coplant := _join(TutorialDialogue.get_pages("coplant"))
	_expect_contains("coplant elite hp dynamic", coplant, "HP %d" % int(v["elite_hp"]))
	_expect_contains("coplant elite damage dynamic", coplant, "伤害 %d" % int(v["elite_damage"]))
	_expect_contains("coplant elite speed dynamic", coplant, "移速 %s" % str(v["elite_speed"]))
	_expect_contains("coplant elite core base dynamic", coplant, "基础 %d 金" % int(v["elite_core_base"]))
	_expect_contains("coplant order rule", coplant, "南瓜→胡萝卜")
	_expect_contains("coplant warning cannot harvest", coplant, "不能采收")
	_expect_contains("coplant normal carrot still early harvest", coplant, "预警期仍可按 E 早收")
	_expect_contains("coplant both disappear", coplant, "两株一起消失")
	_expect_contains("coplant pumpkin disabled after mature", coplant, "南瓜成熟后不能套种")

	var cores := _join(TutorialDialogue.get_pages("cores_weapons"))
	_expect_contains("cores normal base dynamic", cores, "基础 %d 金" % int(v["normal_core_base"]))
	_expect_contains("cores elite base dynamic", cores, "基础 %d 金" % int(v["elite_core_base"]))
	_expect_contains("cores normal range dynamic", cores, "%d–%d 金" % [int(v["normal_core_min"]), int(v["normal_core_max"])])
	_expect_contains("cores elite range dynamic", cores, "%d–%d 金" % [int(v["elite_core_min"]), int(v["elite_core_max"])])
	_expect_contains("cores rifle fee", cores, "买步枪的启动费")
	_expect_contains("cores pistol price dynamic", cores, "手枪 %d 金" % int(v["pistol_price"]))
	_expect_contains("cores rifle price dynamic", cores, "步枪 %d 金" % int(v["rifle_price"]))
	_expect_contains("cores rifle normal core cost", cores, "+ 1 个普通核心")
	_expect_contains("cores medkit price dynamic", cores, "医疗包 %d 金" % int(v["medkit_price"]))
	_expect_contains("cores medkit heal dynamic", cores, "+%d HP" % int(v["medkit_heal"]))
	_expect_contains("cores pistol stats", cores, "%d 伤害" % int(v["pistol_damage"]))
	_expect_contains("cores rifle mag", cores, "%d 发" % int(v["rifle_mag"]))
	# D-022：交付面板勾选（默认都不勾）、Tab 查价值、留核心、蘑菇整组
	_expect_contains("cores F opens delivery panel", cores, "按 F 打开交付面板")
	_expect_contains("cores default unchecked", cores, "默认都不勾")
	_expect_contains("cores Tab shows values", cores, "Tab 可看背包里每个核心的价值")
	_expect_contains("cores keep normal core for rifle", cores, "留 1 个普通核心买步枪")
	_expect_contains("cores keep elite core for ritual", cores, "留 1 个强化核心做仪式")
	_expect_contains("cores mushroom group sell", cores, "蘑菇一行整组卖/不卖")
	_expect_bool("cores no one-click sell text", not cores.contains("一次卖光"), true)

	var boss := _join(TutorialDialogue.get_pages("boss"))
	_expect_contains("boss seed price dynamic", boss, "霸主种子（%d 金）" % int(v["boss_seed_price"]))
	_expect_contains("boss hp dynamic", boss, "HP %d" % int(v["boss_hp"]))
	_expect_contains("boss expose multiplier dynamic", boss, "×%d" % int(v["expose_mult"]))
	_expect_contains("boss ritual elite core", boss, "投喂 1 个强化核心")
	_expect_contains("boss two phases", boss, "两阶段")
	_expect_contains("boss telegraphed attacks", boss, "预警")
	_expect_contains("boss result ranking", boss, "S/A/B/C")
	_expect_contains("boss failure panel", boss, "失败面板")
	_expect_contains("boss restart", boss, "R 重开整局")
	_expect_contains("boss co-plant hint", boss, "套种南瓜+胡萝卜")

	var controls := _join(TutorialDialogue.get_pages("controls"))
	for key in ["WASD", "Shift", "Space", "左键", "按 E", "Q", "F", "1-4", "草叉", "喷壶", "手枪", "步枪", "ESC", "R 重开", "Tab", "物品栏", "交付面板", "勾选", "默认都不勾"]:
		_expect_contains("controls mentions " + key, controls, key)
	_expect_contains("controls F fertilize", controls, "F 对作物施肥")
	_expect_bool("controls no one-click deliver text", not controls.contains("交付核心和蘑菇"), true)

	var next_step_pages := TutorialDialogue.get_pages("next_step")
	_expect_contains("next_step page2 F panel", _join(next_step_pages), "按 F")

	# 各主题页数在 1–3；"再见" 1 页；"现在该做什么" 2 页
	_expect_int("controls pages", TutorialDialogue.get_pages("controls").size(), 3)
	_expect_int("farming pages", TutorialDialogue.get_pages("farming").size(), 3)
	_expect_int("coplant pages", TutorialDialogue.get_pages("coplant").size(), 3)
	_expect_int("cores pages", TutorialDialogue.get_pages("cores_weapons").size(), 3)
	_expect_int("boss pages", TutorialDialogue.get_pages("boss").size(), 3)
	_expect_int("next_step pages", TutorialDialogue.get_pages("next_step").size(), 2)
	_expect_int("bye pages", TutorialDialogue.get_pages("bye").size(), 1)
	_expect_int("deliver action topic pages", TutorialDialogue.get_pages("deliver").size(), 0)
	_expect_contains("next_step page1 is dynamic", TutorialDialogue.get_pages("next_step")[0], TutorialDialogue.next_step_text())
	_expect_bool("unknown topic has no pages", TutorialDialogue.get_pages("not_a_topic").is_empty(), true)
	# 再见不再暗示一键全卖
	var bye_text := _join(TutorialDialogue.get_pages("bye"))
	_expect_contains("bye mentions delivery panel", bye_text, "按 F 打开交付面板")
	_expect_bool("bye no one-click sell hint", not bye_text.contains("一次") and not bye_text.contains("卖光"), true)


# ================================================================ 2) next_step 分支

func _test_next_step_branches() -> void:
	var v: Dictionary = TutorialDialogue.get_vars()
	var carrot_price := int(v["carrot_price"])
	var pistol_price := int(v["pistol_price"])
	var rifle_price := int(v["rifle_price"])
	var boss_seed_price := int(v["boss_seed_price"])

	# a) 全新开局：无种子无钱 → 采蘑菇 → F 交阿豆 → 商店买种
	_state(0, 0, 0, 0)
	var text := TutorialDialogue.next_step_text()
	_expect_bool("next_step fresh non-empty", text.strip_edges() != "", true)
	_expect_contains("next_step fresh mentions E gather", text, "按 E")
	_expect_contains("next_step fresh mentions F deliver", text, "按 F")
	_expect_contains("next_step fresh mentions delivery panel", text, "交付面板")
	_expect_contains("next_step fresh mentions guide", text, "阿豆")
	_expect_contains("next_step fresh mentions shop", text, "商店")
	_expect_contains("next_step fresh mentions carrot seed price", text, "胡萝卜种子（%d 金）" % carrot_price)

	# b) 无种子、背包有蘑菇：先 F 交给阿豆换钱
	_state(0, 0, 0, 0)
	RunState.add_mushroom(2)
	text = TutorialDialogue.next_step_text()
	_expect_contains("next_step mushrooms F guide", text, "按 F")
	_expect_contains("next_step mushrooms delivery panel", text, "交付面板")
	_expect_contains("next_step mushrooms mentions guide", text, "阿豆")
	_expect_contains("next_step mushrooms mentions shop", text, "商店")
	_expect_contains("next_step mushrooms mentions seed", text, "胡萝卜种子")

	# c) 无种子但金币够：直接去商店买种
	_state(carrot_price + 5, 0, 0, 0)
	text = TutorialDialogue.next_step_text()
	_expect_contains("next_step gold enough shop", text, "商店")
	_expect_contains("next_step gold enough buy seed", text, "买胡萝卜种子")
	_expect_contains("next_step gold enough plant E", text, "按 E 种下")

	# d) 有种子未买手枪、钱不够：种地 → 浇水 → 攒钱买手枪
	_state(0, 1, 0, 0)
	text = TutorialDialogue.next_step_text()
	_expect_contains("next_step seeds plant", text, "按 E 种下")
	_expect_contains("next_step seeds water", text, "浇水")
	_expect_contains("next_step seeds save pistol", text, "攒够 %d 金" % pistol_price)
	_expect_contains("next_step seeds mentions pistol", text, "手枪")

	# e) 有种子未买手枪、钱够：直接买手枪
	_state(pistol_price, 1, 0, 0)
	text = TutorialDialogue.next_step_text()
	_expect_contains("next_step buy pistol", text, "买手枪")
	_expect_contains("next_step buy pistol price", text, "%d 金" % pistol_price)

	# f) 已有手枪但无普通核心：种胡萝卜 → 变异 → 打萝卜怪
	_state(0, 1, 0, 0)
	RunState.owned_tools.append("pistol")
	text = TutorialDialogue.next_step_text()
	_expect_contains("next_step no core mentions normal core", text, "普通核心")
	_expect_contains("next_step no core mentions carrot", text, "胡萝卜")
	_expect_contains("next_step no core mentions monster", text, "萝卜怪")

	# g) 有普通核心、未买步枪、钱不够：留着核心 + 攒 300
	_state(0, 1, 0, 0)
	RunState.owned_tools.append("pistol")
	RunState.add_core(136)
	text = TutorialDialogue.next_step_text()
	_expect_contains("next_step core keep (unchecked on F)", text, "按 F 交付时别勾选")
	_expect_contains("next_step core keep wording", text, "要留的核心")
	_expect_contains("next_step core mentions rifle", text, "步枪")
	_expect_contains("next_step core rifle price", text, "%d 金" % rifle_price)
	_expect_contains("next_step core mentions normal core", text, "普通核心")

	# h) 有普通核心、未买步枪、钱够：去商店买步枪
	_state(rifle_price, 1, 0, 0)
	RunState.owned_tools.append("pistol")
	RunState.add_core(136)
	text = TutorialDialogue.next_step_text()
	_expect_contains("next_step buy rifle", text, "去商店买步枪")
	_expect_contains("next_step buy rifle cost", text, "1 个普通核心")

	# i) 已有步枪但无强化核心：套种 → 强化萝卜怪
	_state(0, 1, 0, 0)
	RunState.owned_tools.append("pistol")
	RunState.owned_tools.append("rifle")
	text = TutorialDialogue.next_step_text()
	_expect_contains("next_step elite via co-plant", text, "套种")
	_expect_contains("next_step elite mentions elite monster", text, "强化萝卜怪")
	_expect_contains("next_step elite mentions elite core", text, "强化核心")
	_expect_contains("next_step elite mentions pumpkin", text, "南瓜")

	# j) 有强化核心、无霸主种子、钱不够：攒 250；强化核心别按 F 卖
	_state(0, 1, 0, 0)
	RunState.owned_tools.append("pistol")
	RunState.owned_tools.append("rifle")
	RunState.add_elite_core(450)
	text = TutorialDialogue.next_step_text()
	_expect_contains("next_step save boss seed", text, "攒 %d 金" % boss_seed_price)
	_expect_contains("next_step save boss seed mentions boss seed", text, "霸主种子")
	_expect_contains("next_step save boss seed mentions elite core", text, "强化核心")
	_expect_contains("next_step save boss seed warns F sell", text, "按 F 交付时别勾选")

	# k) 有强化核心 + 钱够：直接买霸主种子
	_state(boss_seed_price, 1, 0, 0)
	RunState.owned_tools.append("pistol")
	RunState.owned_tools.append("rifle")
	RunState.add_elite_core(450)
	text = TutorialDialogue.next_step_text()
	_expect_contains("next_step buy boss seed", text, "买霸主种子")
	_expect_contains("next_step buy boss seed price", text, "%d 金" % boss_seed_price)
	_expect_contains("next_step buy boss seed boss plot", text, "Boss 地")

	# l) 强化核心 + 霸主种子齐全：去 Boss 地仪式
	_state(0, 1, 0, 1)
	RunState.owned_tools.append("pistol")
	RunState.owned_tools.append("rifle")
	RunState.add_elite_core(450)
	text = TutorialDialogue.next_step_text()
	_expect_contains("next_step ritual boss plot", text, "Boss 地")
	_expect_contains("next_step ritual boss name", text, "霸主南瓜")
	_expect_contains("next_step ritual E plant", text, "按 E 种下霸主种子")
	_expect_contains("next_step ritual F fertilize", text, "F 施肥")
	_expect_contains("next_step ritual elite core", text, "投喂 1 个强化核心")

	# m) 组合边界：有霸主种子但无强化核心 → 仍先提示拿强化核心（不误报“都齐了”）
	_state(0, 1, 0, 1)
	RunState.owned_tools.append("pistol")
	RunState.owned_tools.append("rifle")
	text = TutorialDialogue.next_step_text()
	_expect_contains("next_step boss seed without elite -> elite hint", text, "强化萝卜怪")
	_expect_bool("next_step boss seed without elite not all-ready", not text.contains("都齐了"), true)


# ================================================================ 3) DevTools --tutorial 抑制/强制

func _test_devtools_tutorial_flags() -> void:
	var devtools := get_node_or_null("/root/DevTools")
	_expect_bool("devtools autoload exists", devtools != null, true)
	if devtools == null:
		return
	var saved_shot: String = str(devtools.get("_shot_path"))
	var saved_force: bool = bool(devtools.get("_force_tutorial"))
	devtools.set("_shot_path", "")
	devtools.set("_force_tutorial", false)
	_expect_bool("devtools no-shot: tutorial not suppressed", bool(devtools.call("is_tutorial_suppressed")), false)
	devtools.set("_shot_path", "res://Tests/_tmp/dummy.png")
	_expect_bool("devtools shot mode suppresses tutorial", bool(devtools.call("is_tutorial_suppressed")), true)
	_expect_bool("devtools shot mode not forced", bool(devtools.call("is_tutorial_forced")), false)
	devtools.set("_force_tutorial", true)
	_expect_bool("devtools --tutorial forces", bool(devtools.call("is_tutorial_forced")), true)
	_expect_bool("devtools --tutorial not suppressed", bool(devtools.call("is_tutorial_suppressed")), false)
	devtools.set("_shot_path", saved_shot)
	devtools.set("_force_tutorial", saved_force)


# ================================================================ 4) 回收站移除 / Level01 范围

func _test_recycle_removed_and_level01_scope() -> void:
	_expect_bool("RecycleStation scene removed", ResourceLoader.exists("res://Scenes/Props/RecycleStation.tscn"), false)
	_expect_bool("RecycleStation script removed", ResourceLoader.exists("res://Scripts/world/RecycleStation.gd"), false)
	_expect_bool("GuideNPC scene exists", ResourceLoader.exists("res://Scenes/Props/GuideNPC.tscn"), true)
	_expect_bool("CrashedShip scene exists", ResourceLoader.exists("res://Scenes/Props/CrashedShip.tscn"), true)
	_expect_bool("DialoguePanel scene exists", ResourceLoader.exists("res://Scenes/UI/DialoguePanel.tscn"), true)

	var level: Node = LEVEL_SCENE.instantiate()
	_expect_bool("Level01 has no RecycleStation node", level.find_child("RecycleStation", true, false) == null, true)
	_expect_bool("Level01 keeps ShopTerminal", level.get_node_or_null("Props/ShopTerminal") != null, true)
	_expect_bool("Level01 has GuideNPC", level.get_node_or_null("Props/GuideNPC") != null, true)
	_expect_bool("Level01 has CrashedShip", level.get_node_or_null("Props/CrashedShip") != null, true)
	_expect_bool("Level01 has DialoguePanel", level.get_node_or_null("DialoguePanel") != null, true)
	_expect_bool("Level01 has InventoryPanel", level.get_node_or_null("InventoryPanel") != null, true)
	_expect_bool("Level01 has HUD/ShopPanel/ResultPanel", level.get_node_or_null("HUD") != null and level.get_node_or_null("ShopPanel") != null and level.get_node_or_null("ResultPanel") != null, true)
	# D-022：InputMap 新增 inventory → Tab（与其它键位并存，不改 1-4 等）
	_expect_bool("InputMap has inventory action", InputMap.has_action("inventory"), true)
	var inventory_has_tab := false
	if InputMap.has_action("inventory"):
		for ev in InputMap.action_get_events("inventory"):
			if ev is InputEventKey and (ev as InputEventKey).physical_keycode == KEY_TAB:
				inventory_has_tab = true
	_expect_bool("inventory action bound to Tab", inventory_has_tab, true)
	_expect_bool("hotbar actions still exist", InputMap.has_action("hotbar_1") and InputMap.has_action("hotbar_2") and InputMap.has_action("hotbar_3") and InputMap.has_action("hotbar_4"), true)
	_expect_bool("hotbar_1 still key 1", _action_has_key(InputMap.action_get_events("hotbar_1"), KEY_1), true)
	# 只做 D-021 允许的增删：其他对象/坐标/地块不变（D-009 用户布局前的默认值）
	_expect_bool("Level01 Player spawn unchanged", (level.get_node("Player") as Node3D).position.is_equal_approx(Vector3(0, 1.05, 13)), true)
	_expect_bool("Level01 ShopTerminal position unchanged", (level.get_node("Props/ShopTerminal") as Node3D).position.is_equal_approx(Vector3(2, 0, 12)), true)
	_expect_bool("Level01 Plot01 position unchanged", (level.get_node("Props/Plot01") as Node3D).position.is_equal_approx(Vector3(-10, 0, -3)), true)
	_expect_bool("Level01 BossPlot position unchanged", (level.get_node("Props/BossPlot") as Node3D).position.is_equal_approx(Vector3(4, 0, 0)), true)
	_expect_bool("Level01 CrashedShip near old recycle area", (level.get_node("Props/CrashedShip") as Node3D).position.is_equal_approx(Vector3(-5.8, 0, 13)), true)
	_expect_bool("Level01 GuideNPC near old recycle area", (level.get_node("Props/GuideNPC") as Node3D).position.is_equal_approx(Vector3(-1.8, 0, 11.9)), true)
	# NPC 与商店终端保持足够间距（不抢 E/F 目标）
	var shop_pos := (level.get_node("Props/ShopTerminal") as Node3D).position
	var guide_pos := (level.get_node("Props/GuideNPC") as Node3D).position
	_expect_bool("GuideNPC far enough from ShopTerminal", guide_pos.distance_to(shop_pos) >= 3.0, true)
	level.free()


# ================================================================ 5) D-018 蘑菇提示

func _test_mushroom_prompt() -> void:
	var mushroom := MUSHROOM_SCENE.instantiate()
	add_child(mushroom)
	var prompt := str(mushroom.call("get_prompt", null))
	_expect_contains("mushroom prompt still has E", prompt, "按 E")
	_expect_contains("mushroom prompt mentions guide", prompt, "阿豆")
	_expect_contains("mushroom prompt keeps price", prompt, str(RunState.MUSHROOM_PRICE))
	_expect_bool("mushroom prompt no old recycle station", not prompt.contains("回收站"), true)
	mushroom.queue_free()


# ================================================================ 6) RunState 交付 API

func _test_runstate_deliver_api() -> void:
	RunState.reset_run()
	_expect_bool("RunState keeps recycle_cores", RunState.has_method("recycle_cores"), true)
	_expect_bool("RunState keeps recycle_elite_cores", RunState.has_method("recycle_elite_cores"), true)
	_expect_bool("RunState keeps sell_mushrooms", RunState.has_method("sell_mushrooms"), true)
	_expect_bool("RunState has deliver_cores_and_mushrooms", RunState.has_method("deliver_cores_and_mushrooms"), true)
	_expect_bool("RunState has deliver_selected (D-022)", RunState.has_method("deliver_selected"), true)
	_expect_contains("HUD seed info has Tab inventory hint", RunState.get_seed_info_text(), "[Tab] 物品栏")
	var empty: Dictionary = RunState.deliver_cores_and_mushrooms()
	_expect_int("deliver empty normal", int(empty.get("normal_count", -1)), 0)
	_expect_int("deliver empty elite", int(empty.get("elite_count", -1)), 0)
	_expect_int("deliver empty mushroom", int(empty.get("mushroom_count", -1)), 0)
	_expect_int("deliver empty gold", int(empty.get("gold", -1)), 0)
	_expect_int("deliver empty gold after", int(empty.get("gold_after", -1)), 0)
	RunState.add_core(108)
	RunState.add_elite_core(324)
	RunState.add_mushroom(2)
	var result: Dictionary = RunState.deliver_cores_and_mushrooms()
	_expect_int("deliver normal count", int(result.get("normal_count", -1)), 1)
	_expect_int("deliver elite count", int(result.get("elite_count", -1)), 1)
	_expect_int("deliver mushroom count", int(result.get("mushroom_count", -1)), 2)
	_expect_int("deliver gold sum", int(result.get("gold", -1)), 108 + 324 + 40)
	_expect_int("deliver gold after", int(result.get("gold_after", -1)), 472)
	_expect_int("deliver clears normal cores", RunState.core_count(), 0)
	_expect_int("deliver clears elite cores", RunState.elite_core_count(), 0)
	_expect_int("deliver clears mushrooms", RunState.mushroom_count, 0)


# ================================================================ 7) DialoguePanel：开场/菜单/翻页/关闭

func _test_dialogue_panel_pages() -> void:
	RunState.guide_met = false
	var panel := _new_panel()
	_expect_bool("panel starts hidden", panel.visible, false)
	_expect_bool("panel in dialogue_panel group", panel.is_in_group("dialogue_panel"), true)
	_expect_int("panel process_mode ALWAYS", panel.process_mode, Node.PROCESS_MODE_ALWAYS)
	_expect_bool("panel is CanvasLayer", panel is CanvasLayer, true)
	_expect_bool("panel speaker uses guide/ship", (panel.get_node("Root/Center/Panel/Margin/VBox/Header/Speaker") as Label).text.contains("阿豆") and (panel.get_node("Root/Center/Panel/Margin/VBox/Header/Speaker") as Label).text.contains("瓜豆号"), true)

	var opened_ok := bool(panel.call("open", true))
	_expect_bool("panel open returns true", opened_ok, true)
	_expect_bool("panel visible after open", panel.visible, true)
	_expect_bool("panel pauses tree", get_tree().paused, true)
	_expect_mouse_mode("open shows mouse", panel, Input.MOUSE_MODE_VISIBLE)
	_expect_bool("open sets guide_met", RunState.guide_met, true)
	_expect_str("mode opening", str(panel.call("get_mode")), "opening")
	_expect_int("opening page count 3", int(panel.call("get_page_count")), 3)
	_expect_int("opening page index 0", int(panel.call("get_page_index")), 0)
	var body := panel.get_node("Root/Center/Panel/Margin/VBox/Body") as Label
	var page_info := panel.get_node("Root/Center/Panel/Margin/VBox/Header/PageInfo") as Label
	var menu := panel.get_node("Root/Center/Panel/Margin/VBox/Menu") as VBoxContainer
	var items := panel.get_node("Root/Center/Panel/Margin/VBox/Menu/Items") as VBoxContainer
	var suggest := panel.get_node("Root/Center/Panel/Margin/VBox/Menu/Suggest") as Label
	_expect_str("opening page 1 text", body.text, TutorialDialogue.get_opening_pages()[0])
	_expect_contains("opening page info 1/3", page_info.text, "1/3")
	_expect_bool("menu hidden in opening", menu.visible, false)

	# 对话暂停期间计时/怪物停止（与商店一致）：run_time 应保持不变
	RunState.run_time = 5.0
	RunState.run_active = true
	await get_tree().create_timer(0.15).timeout
	_expect("dialogue pauses run timer", RunState.run_time, 5.0, 0.001)

	panel.call("advance")
	_expect_int("opening now page 2", int(panel.call("get_page_index")), 1)
	_expect_str("opening page 2 text", body.text, TutorialDialogue.get_opening_pages()[1])
	panel.call("advance")
	_expect_str("opening page 3 text", body.text, TutorialDialogue.get_opening_pages()[2])
	panel.call("advance")
	_expect_str("opening done -> menu", str(panel.call("get_mode")), "menu")
	_expect_bool("menu visible", menu.visible, true)
	_expect_bool("body hidden in menu", body.visible, false)
	_expect_int("menu has 8 options", items.get_child_count(), 8)
	_expect_contains("menu first option title", (items.get_child(0) as Button).text, "怎么操作")
	_expect_bool("menu option numbered", (items.get_child(0) as Button).text.begins_with("1."), true)
	_expect_contains("menu deliver option", (items.get_child(6) as Button).text, "交付物品")
	_expect_bool("menu deliver option numbered 7", (items.get_child(6) as Button).text.begins_with("7."), true)
	_expect_contains("menu bye option", (items.get_child(7) as Button).text, "再见")
	_expect_bool("menu bye option numbered 8", (items.get_child(7) as Button).text.begins_with("8."), true)
	_expect_contains("menu suggestion mentions guide", suggest.text, "阿豆")
	_expect_contains("menu suggestion is dynamic", suggest.text, TutorialDialogue.next_step_text())
	_expect_bool("open while visible returns false", bool(panel.call("open", false)), false)

	_expect_bool("select coplant topic", bool(panel.call("select_topic", "coplant")), true)
	_expect_str("mode page", str(panel.call("get_mode")), "page")
	_expect_str("topic id", str(panel.call("get_topic_id")), "coplant")
	_expect_str("page title coplant", (panel.get_node("Root/Center/Panel/Margin/VBox/Title") as Label).text, "套种")
	_expect_str("topic page 1 text", body.text, TutorialDialogue.get_pages("coplant")[0])
	panel.call("advance")
	panel.call("advance")
	_expect_str("topic last page", body.text, TutorialDialogue.get_pages("coplant")[2])
	panel.call("advance")
	_expect_str("topic done -> menu", str(panel.call("get_mode")), "menu")

	# 菜单按钮 → 选主题
	var items2 := panel.get_node("Root/Center/Panel/Margin/VBox/Menu/Items") as VBoxContainer
	(items2.get_child(4) as Button).emit_signal("pressed")
	_expect_str("menu button selects boss topic", str(panel.call("get_topic_id")), "boss")
	_expect_str("boss page title", (panel.get_node("Root/Center/Panel/Margin/VBox/Title") as Label).text, "霸主南瓜")
	panel.call("back_to_menu")
	_expect_str("back_to_menu -> menu", str(panel.call("get_mode")), "menu")

	# D-022：无可卖物时选「交付物品」→ 不关对话、不打开面板、留在菜单并 toast
	_state(0, 0, 0, 0)
	_expect_bool("select deliver with no sellable returns false", bool(panel.call("select_topic", "deliver")), false)
	_expect_bool("dialogue stays visible after empty deliver action", panel.visible, true)
	_expect_str("still menu after empty deliver action", str(panel.call("get_mode")), "menu")
	_expect_bool("inventory not opened by empty deliver action", bool(_inventory.get("visible")), false)
	_expect_contains("empty deliver action toast", _toast_text(), "没有核心或蘑菇")
	_expect_bool("tree still paused by dialogue", get_tree().paused, true)

	# 再见：读完关闭
	_expect_bool("select bye", bool(panel.call("select_topic", "bye")), true)
	panel.call("advance")
	_expect_bool("bye closes panel", panel.visible, false)
	_expect_bool("close unpauses", get_tree().paused, false)
	_expect_mouse_mode("close recaptures mouse", panel, Input.MOUSE_MODE_CAPTURED)
	_expect_bool("guide_met stays true after close", RunState.guide_met, true)

	# 重开整局不重置 guide_met
	RunState.reset_run()
	_expect_bool("reset_run keeps guide_met", RunState.guide_met, true)

	# 重读：直接进菜单
	_expect_bool("reopen in menu mode", bool(panel.call("open", false)), true)
	_expect_str("reopen mode menu", str(panel.call("get_mode")), "menu")
	panel.call("close")
	_expect_bool("closed after second open", panel.visible, false)
	_expect_bool("unpaused after second close", get_tree().paused, false)
	panel.queue_free()
	await get_tree().process_frame


# ================================================================ 8) DialoguePanel：键盘/鼠标输入（含首帧保护）

func _test_dialogue_panel_inputs() -> void:
	RunState.guide_met = false
	_state(0, 0, 0, 0)
	var panel := _new_panel()
	panel.call("open", true)
	var body := panel.get_node("Root/Center/Panel/Margin/VBox/Body") as Label
	var page_info := panel.get_node("Root/Center/Panel/Margin/VBox/Header/PageInfo") as Label

	# 打开对话的同一帧：E 不能被当成“下一页”
	panel.call("_unhandled_input", _action_event("interact"))
	_expect_int("same-frame E ignored (input guard)", int(panel.call("get_page_index")), 0)
	_expect_bool("still opening page 1 after same-frame E", body.text == TutorialDialogue.get_opening_pages()[0], true)
	await get_tree().process_frame

	panel.call("_unhandled_input", _action_event("interact"))
	_expect_int("next-frame E advances to page 2", int(panel.call("get_page_index")), 1)
	panel.call("_unhandled_input", _action_event("ui_accept"))
	_expect_int("space/enter (ui_accept) advances to page 3", int(panel.call("get_page_index")), 2)
	_expect_contains("page info 3/3", page_info.text, "3/3")
	panel.call("_unhandled_input", _mouse_left_event())
	_expect_str("left click after last opening page -> menu", str(panel.call("get_mode")), "menu")

	# 菜单：数字键 3 → 套种
	panel.call("_unhandled_input", _key_event(KEY_3))
	_expect_str("digit 3 selects coplant", str(panel.call("get_topic_id")), "coplant")
	_expect_str("digit 3 mode page", str(panel.call("get_mode")), "page")

	# Backspace → 返回菜单
	panel.call("_unhandled_input", _key_event(KEY_BACKSPACE))
	_expect_str("backspace returns to menu", str(panel.call("get_mode")), "menu")

	# 菜单：数字键 7 → 交付物品（无可卖物：toast 并留在菜单，不打开面板）
	panel.call("_unhandled_input", _key_event(KEY_7))
	_expect_str("digit 7 empty deliver keeps menu", str(panel.call("get_mode")), "menu")
	_expect_bool("digit 7 empty deliver keeps dialogue open", panel.visible, true)
	_expect_bool("digit 7 empty deliver opens no inventory", bool(_inventory.get("visible")), false)
	_expect_contains("digit 7 empty deliver toast", _toast_text(), "没有核心或蘑菇")

	# 菜单：数字键 8 → 再见；读完自动关闭
	panel.call("_unhandled_input", _key_event(KEY_8))
	_expect_str("digit 8 selects bye", str(panel.call("get_topic_id")), "bye")
	await get_tree().process_frame
	panel.call("_unhandled_input", _action_event("interact"))
	_expect_bool("bye closed via E", panel.visible, false)
	_expect_bool("bye E closed unpauses", get_tree().paused, false)

	# ESC 关闭（重新打开后）
	panel.call("open", false)
	await get_tree().process_frame
	panel.call("_unhandled_input", _action_event("ui_cancel"))
	_expect_bool("ESC closes dialogue", panel.visible, false)
	_expect_bool("ESC close unpauses", get_tree().paused, false)
	_expect_mouse_mode("ESC close recaptures mouse", panel, Input.MOUSE_MODE_CAPTURED)
	panel.queue_free()
	await get_tree().process_frame


# ================================================================ 9) 与商店/结算面板互斥

func _test_dialogue_panel_mutex() -> void:
	RunState.guide_met = true
	RunState.run_active = true
	var panel := _new_panel()
	var shop := SHOP_SCENE.instantiate()
	add_child(shop)
	var result := RESULT_SCENE.instantiate()
	add_child(result)

	shop.call("open")
	_expect_bool("shop open pauses", get_tree().paused, true)
	_expect_bool("dialogue opens over shop", bool(panel.call("open", false)), true)
	_expect_bool("shop closed by dialogue", shop.visible, false)
	_expect_bool("dialogue visible over shop", panel.visible, true)
	_expect_bool("still paused with dialogue", get_tree().paused, true)
	panel.call("close")
	_expect_bool("closed after shop takeover", get_tree().paused, false)

	result.call("open")
	_expect_bool("result panel open pauses", get_tree().paused, true)
	_expect_bool("dialogue refuses while result open", bool(panel.call("open", true)), false)
	_expect_bool("dialogue stays hidden while result open", panel.visible, false)
	_expect_bool("guide_met unchanged when refused", RunState.guide_met, true)
	result.call("close")
	RunState.run_active = true
	_expect_bool("result closed unpauses", get_tree().paused, false)

	# D-022：物品栏可见时对话不叠开（互斥）
	_expect_bool("inventory opens for mutex check", bool(_inventory.call("open_view")), true)
	_expect_bool("dialogue refuses while inventory open", bool(panel.call("open", false)), false)
	_expect_bool("dialogue stays hidden while inventory open", panel.visible, false)
	_expect_bool("still paused by inventory", get_tree().paused, true)
	_inventory.call("close")
	_expect_bool("inventory close unpauses", get_tree().paused, false)

	panel.queue_free()
	shop.queue_free()
	result.queue_free()
	await get_tree().process_frame


# ================================================================ 10) GuideNPC 交互与交付

func _test_guide_npc() -> void:
	RunState.guide_met = false
	RunState.reset_run()
	var panel := _new_panel()
	var npc := _new_npc()
	_expect_bool("guide in interactables group", npc.is_in_group("interactables"), true)
	_expect_bool("guide is Interactable", npc is Interactable, true)
	_expect_bool("guide prompt has E", str(npc.call("get_prompt", null)).contains("按 E"), true)
	_expect_bool("guide prompt has F", str(npc.call("get_prompt", null)).contains("按 F"), true)
	_expect_bool("guide prompt mentions name", str(npc.call("get_prompt", null)).contains("阿豆"), true)
	_expect_bool("guide secondary_interact exists", npc.has_method("secondary_interact"), true)
	_expect_bool("legacy guide deliver exists", npc.has_method("deliver"), true)

	# E：首次 → 开场；之后 → 主题菜单
	npc.call("interact", null)
	_expect_bool("guide interact opens dialogue", panel.visible, true)
	_expect_str("guide first interact opening", str(panel.call("get_mode")), "opening")
	_expect_bool("guide interact sets met", RunState.guide_met, true)
	panel.call("close")
	npc.call("interact", null)
	_expect_bool("guide second interact opens dialogue", panel.visible, true)
	_expect_str("guide second interact menu", str(panel.call("get_mode")), "menu")
	panel.call("close")

	# F（D-022）：打开 InventoryPanel 交付模式（不直接卖光）；确认后才结算
	_state(0, 0, 0, 0)
	RunState.add_core(136)
	RunState.add_elite_core(450)
	RunState.add_mushroom(2)
	_expect_bool("inventory starts hidden", bool(_inventory.get("visible")), false)
	var handled := bool(npc.call("secondary_interact", null))
	_expect_bool("secondary_interact returns true", handled, true)
	_expect_bool("F opens inventory delivery panel", bool(_inventory.get("visible")), true)
	_expect_str("F opens delivery mode", str(_inventory.call("get_mode")), "deliver")
	_expect_int("F does not sell before confirm", RunState.gold, 0)
	_expect_int("F keeps normal cores before confirm", RunState.core_count(), 1)
	_expect_int("F keeps elite cores before confirm", RunState.elite_core_count(), 1)
	_expect_int("F keeps mushrooms before confirm", RunState.mushroom_count, 2)
	_expect_int("F delivery default unchecked count", int(_inventory.call("get_selected_count")), 0)
	_expect_int("F delivery initial total 0", int(_inventory.call("get_total_gold")), 0)
	# 取消不改变数据
	_inventory.call("cancel")
	_expect_bool("cancel closes delivery panel", bool(_inventory.get("visible")), false)
	_expect_int("cancel keeps gold 0", RunState.gold, 0)
	_expect_int("cancel keeps inventory items", RunState.core_count() + RunState.elite_core_count() + RunState.mushroom_count, 4)
	# 再次 F → 全选 → 确认
	npc.call("secondary_interact", null)
	_inventory.call("select_all")
	_expect_int("select all total", int(_inventory.call("get_total_gold")), 136 + 450 + 40)
	var confirmed := bool(_inventory.call("confirm"))
	_expect_bool("confirm returns true", confirmed, true)
	_expect_bool("confirm closes inventory", bool(_inventory.get("visible")), false)
	_expect_bool("confirm unpauses", get_tree().paused, false)
	_expect_int("deliver total gold", RunState.gold, 136 + 450 + 40)
	_expect_int("deliver clears normal cores", RunState.core_count(), 0)
	_expect_int("deliver clears elite cores", RunState.elite_core_count(), 0)
	_expect_int("deliver clears mushrooms", RunState.mushroom_count, 0)
	var toast := _toast_text()
	_expect_contains("deliver toast normal", toast, "普通核心")
	_expect_contains("deliver toast elite", toast, "强化核心")
	_expect_contains("deliver toast mushroom", toast, "蘑菇")
	_expect_contains("deliver toast gold", toast, "+%d 金" % (136 + 450 + 40))
	_expect_contains("deliver toast current gold", toast, "当前金币 %d" % (136 + 450 + 40))
	_expect_contains("deliver toast names guide", toast, "交付")

	# 无货：F 不打开面板、不报错、不改变金币，toast 关键词
	_state(0, 0, 0, 0)
	var before_gold := RunState.gold
	var empty := bool(npc.call("secondary_interact", null))
	_expect_bool("no-sellable F still handled (no fertilize)", empty, true)
	_expect_bool("no-sellable F does not open inventory", bool(_inventory.get("visible")), false)
	_expect_bool("no-sellable F does not pause", get_tree().paused, false)
	_expect_int("no-sellable F keeps gold", RunState.gold, before_gold)
	toast = _toast_text()
	_expect_contains("empty F toast mentions no goods", toast, "没有核心或蘑菇")
	_expect_contains("empty F toast hints monsters/mushrooms", toast, "打怪掉核心")

	# 只有蘑菇：F 打开交付面板，蘑菇整组一行
	RunState.add_mushroom(3)
	_expect_bool("mushroom-only F handled", bool(npc.call("secondary_interact", null)), true)
	_expect_bool("mushroom-only F opens delivery", bool(_inventory.get("visible")), true)
	_expect_int("mushroom-only row count", int(_inventory.call("get_row_count")), 1)
	_expect_contains("mushroom row text", str((_inventory.call("get_row_info", 0) as Dictionary).get("text", "")), "蘑菇 ×3")
	_inventory.call("select_all")
	_inventory.call("confirm")
	_expect_int("mushroom-only deliver gold", RunState.gold, before_gold + 3 * RunState.MUSHROOM_PRICE)
	_expect_int("mushroom-only deliver clears mushrooms", RunState.mushroom_count, 0)
	_expect_bool("mushroom-only confirm closes inventory", bool(_inventory.get("visible")), false)

	# 头顶「!」：guide_met=false 显示；首次打开后隐藏
	RunState.guide_met = false
	await get_tree().process_frame
	var marker := npc.get_node_or_null("Marker") as Label3D
	_expect_bool("marker exists (Label3D)", marker != null, true)
	if marker != null:
		_expect_bool("marker visible before first talk", marker.visible, true)
	panel.call("open", false)
	await get_tree().process_frame
	if marker != null:
		_expect_bool("marker hidden after opening dialogue", marker.visible, false)
	panel.call("close")

	npc.queue_free()
	panel.queue_free()
	await get_tree().process_frame


# ================================================================ 11) 自动开场

func _test_auto_open() -> void:
	# a) headless 默认跳过（dev.ps1 check / 现有测试不被自动弹窗暂停）
	RunState.guide_met = false
	var panel_skip := _new_panel()
	var npc_skip := _new_npc()
	await get_tree().create_timer(0.25).timeout
	_expect_bool("headless default skips auto-open", panel_skip.visible, false)
	_expect_bool("headless skip keeps guide_met false", RunState.guide_met, false)
	npc_skip.queue_free()
	panel_skip.queue_free()
	await get_tree().process_frame

	# b) 首次进入：not guide_met → 自动打开开场
	RunState.guide_met = false
	var panel := _new_panel()
	var npc := _new_npc(true, 0.05)
	await get_tree().create_timer(0.3).timeout
	_expect_bool("auto-open shows dialogue", panel.visible, true)
	_expect_str("auto-open opens opening pages", str(panel.call("get_mode")), "opening")
	_expect_bool("auto-open sets guide_met", RunState.guide_met, true)
	_expect_int("auto-open starts at page 0", int(panel.call("get_page_index")), 0)
	panel.call("close")
	npc.queue_free()
	panel.queue_free()
	await get_tree().process_frame

	# c) 已 met → 不自动弹
	var panel_met := _new_panel()
	var npc_met := _new_npc(true, 0.05)
	await get_tree().create_timer(0.25).timeout
	_expect_bool("met does not auto-open", panel_met.visible, false)
	_expect_bool("tree not paused after no auto-open", get_tree().paused, false)
	npc_met.queue_free()
	panel_met.queue_free()
	await get_tree().process_frame

	# d) 结算面板打开时不要自动弹对话
	RunState.guide_met = false
	RunState.run_active = true
	var result := RESULT_SCENE.instantiate()
	add_child(result)
	result.call("open")
	var panel_result := _new_panel()
	var npc_result := _new_npc(true, 0.05)
	await get_tree().create_timer(0.35).timeout
	_expect_bool("result panel blocks auto-open", panel_result.visible, false)
	_expect_bool("result panel keeps guide_met false", RunState.guide_met, false)
	npc_result.queue_free()
	panel_result.queue_free()
	await get_tree().process_frame
	result.call("close")
	RunState.run_active = true
	result.queue_free()
	await get_tree().process_frame


# ================================================================ 12) 次级交互目标判断

func _test_interaction_secondary() -> void:
	RunState.guide_met = true
	var stub := Node3D.new()
	add_child(stub)
	stub.add_to_group("player")
	stub.global_position = Vector3(0, 0, 0)
	var npc := _new_npc()
	npc.position = Vector3(0, 0, 0.9)
	var interaction: Node = INTERACTION_SCRIPT.new()
	interaction.set("player", stub)
	add_child(interaction)

	_state(0, 0, 0, 0)
	RunState.add_core(136)
	RunState.add_elite_core(450)
	RunState.add_mushroom(2)
	# 未等待物理帧也应使用最新目标（刚刚添加的 NPC）；D-022：F 只打开交付面板，不直接卖
	var handled := bool(interaction.call("try_secondary_interact"))
	_expect_bool("secondary interact handled at NPC (fresh target)", handled, true)
	_expect_bool("secondary interact opens delivery panel", bool(_inventory.get("visible")), true)
	_expect_str("secondary interact opens delivery mode", str(_inventory.call("get_mode")), "deliver")
	_expect_int("secondary interact does not sell immediately", RunState.gold, 0)
	_expect_int("secondary interact keeps inventory until confirm", RunState.core_count() + RunState.elite_core_count() + RunState.mushroom_count, 4)
	_inventory.call("cancel")
	_expect_bool("cancel after secondary interact closes inventory", bool(_inventory.get("visible")), false)

	# 站在地块旁：没有 secondary_interact → false（交给 PlayerTool 继续施肥）
	var plot := PLOT_SCENE.instantiate()
	add_child(plot)
	plot.position = Vector3(10, 0, 0.6)
	stub.global_position = Vector3(10, 0, 0)
	var plot_handled := bool(interaction.call("try_secondary_interact"))
	_expect_bool("secondary interact returns false at plot", plot_handled, false)

	# 无任何可交互对象 → false
	stub.global_position = Vector3(40, 0, 0)
	var far_handled := bool(interaction.call("try_secondary_interact"))
	_expect_bool("secondary interact returns false when nothing near", far_handled, false)

	# 对话打开（树暂停）时 E 交互不生效：蘑菇不会被采
	RunState.guide_met = true
	RunState.reset_run()
	var stub2 := Node3D.new()
	add_child(stub2)
	stub2.add_to_group("player")
	stub2.global_position = Vector3(20, 0, 0)
	var mushroom := MUSHROOM_SCENE.instantiate()
	add_child(mushroom)
	mushroom.position = Vector3(20, 0, 0.5)
	var interaction2: Node = INTERACTION_SCRIPT.new()
	interaction2.set("player", stub2)
	add_child(interaction2)
	var panel := _new_panel()
	panel.call("open", false)
	interaction2.call("try_interact")
	_expect_int("E interact blocked while dialogue open", RunState.mushroom_count, 0)
	_expect_bool("mushroom not collected while dialogue open", is_instance_valid(mushroom) and not mushroom.is_queued_for_deletion(), true)
	panel.call("close")
	interaction2.queue_free()
	stub2.queue_free()
	mushroom.queue_free()
	panel.queue_free()
	interaction.queue_free()
	stub.queue_free()
	npc.queue_free()
	plot.queue_free()
	await get_tree().process_frame


# ================================================================ 13) F 键优先级（交付 vs 施肥）

func _test_f_priority() -> void:
	RunState.guide_met = true
	_state(0, 0, 0, 0)
	_set_fertilizer_count(3)
	RunState.add_core(136)
	RunState.add_elite_core(450)
	var npc := _new_npc()
	npc.position = Vector3(0, 0, 1.0)
	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector3(0, 0, 0)
	var tool := player.get_node("PlayerTool")
	await get_tree().physics_frame

	# 阿豆旁按 F（D-022）：打开交付面板，不直接卖、不施肥、不弹“靠近作物才能施肥”
	tool.call("_unhandled_input", _action_event("fertilize"))
	_expect_bool("F at guide opens delivery panel", bool(_inventory.get("visible")), true)
	_expect_str("F at guide opens delivery mode", str(_inventory.call("get_mode")), "deliver")
	_expect_int("F at guide does not sell yet", RunState.gold, 0)
	_expect_int("F at guide does not consume fertilizer", RunState.fertilizer_count, 3)
	_expect_bool("F at guide no fertilize error", not _toast_text().contains("才能施肥"), true)
	_expect_int("F at guide keeps inventory until confirm", RunState.core_count() + RunState.elite_core_count(), 2)
	_inventory.call("cancel")
	_expect_bool("F at guide cancel closes panel", bool(_inventory.get("visible")), false)

	# 阿豆旁按 F（无可卖物）：toast 提示、不打开面板、不施肥
	_state(0, 0, 0, 0)
	_set_fertilizer_count(3)
	player.global_position = Vector3(0, 0, 0)
	await get_tree().physics_frame
	tool.call("_unhandled_input", _action_event("fertilize"))
	_expect_bool("F at guide (nothing to sell) opens no panel", bool(_inventory.get("visible")), false)
	_expect_bool("F at guide (nothing to sell) not paused", get_tree().paused, false)
	_expect_contains("F at guide (nothing to sell) toast", _toast_text(), "没有核心或蘑菇")
	_expect_int("F at guide (nothing to sell) keeps fertilizer", RunState.fertilizer_count, 3)

	# 地块旁按 F：仍正常施肥（不触发交付/物品栏）
	_state(3, 1, 0, 0)
	_set_fertilizer_count(3)
	var plot := PLOT_SCENE.instantiate()
	add_child(plot)
	plot.position = Vector3(10, 0, 0.6)
	plot.call("interact", null)  # 种下胡萝卜（消耗 1 种子）
	player.global_position = Vector3(10, 0, 0)
	await get_tree().physics_frame
	tool.call("_unhandled_input", _action_event("fertilize"))
	_expect_int("F at plot consumes fertilizer", RunState.fertilizer_count, 2)
	_expect_int("F at plot does not deliver/sell", RunState.gold, 3)
	var status := str(plot.call("get_crop_status_text"))
	_expect_contains("F at plot fertilizes crop", status, "肥 1/2")
	var toast := _toast_text()
	_expect_contains("F at plot shows fertilize toast", toast, "施肥")
	_expect_bool("F at plot does not show deliver toast", not toast.contains("交付"), true)
	_expect_bool("F at plot no near-crop error", not toast.contains("靠近作物"), true)

	# 同一次 F 不会既打开交付/出售又施肥：再把玩家放回阿豆旁，F 只打开面板、不耗肥料
	RunState.add_core(100)
	RunState.fertilizer_count = 2
	player.global_position = Vector3(0, 0, 0)
	await get_tree().physics_frame
	tool.call("_unhandled_input", _action_event("fertilize"))
	_expect_bool("F at guide (2nd time) opens delivery panel", bool(_inventory.get("visible")), true)
	_expect_int("F at guide (2nd time) does not sell yet", RunState.gold, 3)
	_expect_int("F at guide (2nd time) keeps normal core", RunState.core_count(), 1)
	_expect_int("F at guide (2nd time) keeps fertilizer", RunState.fertilizer_count, 2)
	_expect_bool("F at guide (2nd time) no fertilize error", not _toast_text().contains("才能施肥"), true)
	_inventory.call("cancel")
	_expect_bool("F at guide (2nd time) cancel closes panel", bool(_inventory.get("visible")), false)

	player.queue_free()
	npc.queue_free()
	plot.queue_free()
	await get_tree().process_frame


# ================================================================ 工具

func _state(gold: int = 0, carrot_seeds: int = 0, pumpkin_seeds: int = 0, boss_seeds: int = 0) -> void:
	RunState.reset_run()
	RunState.gold = gold
	RunState.seed_stock["carrot"] = carrot_seeds
	RunState.seed_stock["pumpkin"] = pumpkin_seeds
	RunState.seed_stock["boss"] = boss_seeds


func _set_fertilizer_count(count: int) -> void:
	RunState.fertilizer_count = count


func _new_panel() -> Node:
	var panel := DIALOGUE_SCENE.instantiate()
	add_child(panel)
	return panel


func _new_npc(allow_headless: bool = false, delay: float = 0.75) -> Node:
	var npc := GUIDE_SCENE.instantiate()
	npc.set("allow_headless_auto_open", allow_headless)
	npc.set("auto_open_delay", delay)
	add_child(npc)
	return npc


func _join(pages: Array) -> String:
	var parts: Array[String] = []
	for page in pages:
		parts.append(str(page))
	return "\n".join(parts)


func _toast_text() -> String:
	return str(_hud.get_node("Root/Toast").text)


func _action_has_key(events: Array, key: Key) -> bool:
	for ev in events:
		if ev is InputEventKey and ((ev as InputEventKey).physical_keycode == key or (ev as InputEventKey).keycode == key):
			return true
	return false


## headless 下 Input.mouse_mode 的赋值不可观测：同时断言面板记录的“最近请求模式”，
## 非 headless 时再校验 Input.mouse_mode 实际值。
func _expect_mouse_mode(label: String, panel: Node, expected: int) -> void:
	_expect_int(label + " (requested)", int(panel.get("last_mouse_mode")), expected)
	if DisplayServer.get_name() != "headless":
		_expect_int(label + " (Input.mouse_mode)", Input.mouse_mode, expected)


func _action_event(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _key_event(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event


func _mouse_left_event() -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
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
