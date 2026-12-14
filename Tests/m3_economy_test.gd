extends Node
## M3 经济与自动售货机回归测试（D-015 改版 + D-019 南瓜/套种/核心拆分 + D-023 解锁/术语 + D-024 旧种子信息断言清理）
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m3_economy_test.tscn -Frames 300 -NoImport
##
## 覆盖：核心价值公式（基础 100 / 强化 300，统一品质倍率）、蘑菇出售（每朵 20 金；首次卖出 → 引导组 1）、
## 交付/回收结算（基础核心 / 强化核心分开；RunState 旧 API 名，D-021 起由阿豆代收）、
## 自动售货机购买（D-019 价格：胡萝卜种子 20 / 南瓜种子 30 / 肥料 10 / 手枪 150 / 步枪 300 + 基础核心且消耗 /
## 霸主种子 250 / 医疗包 30；描述与真实数值一致；强化核心不能买步枪）、
## D-023 解锁：南瓜种子←首次获得基础核心；霸主种子←首次获得强化核心；锁定拒绝且不扣钱（返回 lock_hint 原文）；
## 解锁后购买成功；卖核心仍解锁、阶段不倒退；reset_run 重锁；术语“基础核心 / 自动售货机”；
## D-018 蘑菇 E 键采集（不再自动拾取）与刷新避障（不刷入场景障碍 / 靠近地块等）。

const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const MUSHROOM_SCENE := preload("res://Scenes/Props/Mushroom.tscn")
const LEVEL_SCENE := preload("res://Scenes/World/Level01.tscn")
## 独立几何校验时允许的蘑菇本体半径余量（m）
const MUSHROOM_FOOTPRINT_MARGIN := 0.2

var _failed: bool = false


func _ready() -> void:
	_test_core_value()
	_test_mushrooms()
	_test_recycle()
	_test_shop_unlock()
	_test_shop()
	await _test_mushroom_pickup()
	await _test_mushroom_spawn_avoidance()
	print("[m3_economy_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


func _test_core_value() -> void:
	# 品质倍率统一：0.8 + clamp(care,0,100)/100 × 0.7；核心价值 = round(基础价 × 倍率)
	_expect_bool("quality multiplier 0.8 at care 0", is_equal_approx(CropGrowth.quality_multiplier(0), 0.8), true)
	_expect_bool("quality multiplier 1.5 at care 100", is_equal_approx(CropGrowth.quality_multiplier(100), 1.5), true)
	_expect_bool("quality multiplier shared", is_equal_approx(RunState.quality_multiplier(80), CropGrowth.quality_multiplier(80)), true)
	_expect_int("value 100@care100", RunState.core_value(100, 100), 150)
	_expect_int("value 100@care40", RunState.core_value(100, 40), 108)
	_expect_int("value 100@care80", RunState.core_value(100, 80), 136)
	_expect_int("elite value 300@care100", RunState.core_value(300, 100), 450)
	_expect_int("elite value 300@care40", RunState.core_value(300, 40), 324)
	_expect_int("elite value 300@care80", RunState.core_value(300, 80), 408)
	_expect_int("value 220@care100", RunState.core_value(220, 100), 330)
	_expect_int("value 220@care40", RunState.core_value(220, 40), 238)


func _test_mushrooms() -> void:
	RunState.reset_run()
	_expect_int("initial gold (D-015)", RunState.gold, 0)
	_expect_int("initial mushrooms", RunState.mushroom_count, 0)
	_expect_bool("mushroom delivered flag false at start", RunState.guide_mushroom_delivered, false)
	_expect_int("guide group 0 at start", RunState.get_guide_group(), 0)
	RunState.add_mushroom(3)
	_expect_int("mushroom count", RunState.mushroom_count, 3)
	_expect_int("mushroom total gold", RunState.mushroom_total_gold(), 60)
	var sold := RunState.sell_mushrooms()
	_expect_int("mushroom sell count", int(sold["count"]), 3)
	_expect_int("mushroom sell gold", int(sold["gold"]), 60)
	_expect_int("gold after mushroom sale", RunState.gold, 60)
	_expect_int("mushrooms cleared", RunState.mushroom_count, 0)
	# D-023：首次成功卖出 ≥1 朵蘑菇 → 蘑菇标记 / 引导组 1（卖核心不走这条）
	_expect_bool("mushroom sale marks delivered (D-023)", RunState.guide_mushroom_delivered, true)
	_expect_int("guide group 1 after mushroom sale", RunState.get_guide_group(), 1)
	var empty := RunState.sell_mushrooms()
	_expect_int("empty mushroom sell count", int(empty["count"]), 0)
	_expect_int("empty mushroom sell gold", int(empty["gold"]), 0)
	_expect_bool("empty mushroom sale keeps delivered flag", RunState.guide_mushroom_delivered, true)
	_expect_int("empty mushroom sale keeps group 1", RunState.get_guide_group(), 1)

	# 空出售不置标记：reset 后直接 sell_mushrooms（0 朵）→ 标记仍 false、组仍 0
	RunState.reset_run()
	_expect_bool("reset clears mushroom delivered flag", RunState.guide_mushroom_delivered, false)
	var empty_after_reset := RunState.sell_mushrooms()
	_expect_int("empty sale after reset count", int(empty_after_reset["count"]), 0)
	_expect_bool("empty sale after reset keeps flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("empty sale after reset keeps group 0", RunState.get_guide_group(), 0)


func _test_recycle() -> void:
	RunState.reset_run()
	_expect_bool("base core flag false at start", RunState.guide_base_core_obtained, false)
	_expect_bool("pumpkin seed locked at start", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	RunState.add_core(150)
	RunState.add_core(108)
	# D-023：入包即置阶段标记/解锁（获得 ≠ 持有；之后卖掉不影响）
	_expect_bool("add_core sets base core flag", RunState.guide_base_core_obtained, true)
	_expect_int("group 2 after base core obtained", RunState.get_guide_group(), 2)
	_expect_bool("pumpkin seed unlocked by base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss seed still locked with base core only", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_int("core count", RunState.core_count(), 2)
	_expect_int("core total", RunState.core_total_gold(), 258)
	var result := RunState.recycle_cores()
	_expect_int("recycle count", int(result["count"]), 2)
	_expect_int("recycle gold", int(result["gold"]), 258)
	_expect_int("gold after recycle", RunState.gold, 258)
	_expect_int("cores cleared", RunState.core_count(), 0)
	# 卖核心：解锁不撤销、阶段不倒退
	_expect_bool("selling base cores keeps base core flag", RunState.guide_base_core_obtained, true)
	_expect_int("selling base cores keeps group 2", RunState.get_guide_group(), 2)
	_expect_bool("selling base cores keeps pumpkin seed unlocked", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	var empty := RunState.recycle_cores()
	_expect_int("empty recycle count", int(empty["count"]), 0)

	# D-019：强化核心库存独立，交付结算分开（D-021 起由阿豆代收）
	_expect_bool("elite core flag false before elite", RunState.guide_elite_core_obtained, false)
	_expect_bool("boss seed locked before elite core", RunState.is_shop_item_unlocked("boss_seed"), false)
	RunState.add_elite_core(450)
	RunState.add_elite_core(324)
	_expect_bool("add_elite_core sets elite core flag", RunState.guide_elite_core_obtained, true)
	_expect_int("group 3 after elite core obtained", RunState.get_guide_group(), 3)
	_expect_bool("boss seed unlocked by elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("elite core count", RunState.elite_core_count(), 2)
	_expect_int("elite core total", RunState.elite_core_total_gold(), 774)
	_expect_int("base core count unaffected by elite", RunState.core_count(), 0)
	var elite_result := RunState.recycle_elite_cores()
	_expect_int("elite recycle count", int(elite_result["count"]), 2)
	_expect_int("elite recycle gold", int(elite_result["gold"]), 774)
	_expect_int("gold after elite recycle", RunState.gold, 258 + 774)
	_expect_int("elite cores cleared", RunState.elite_core_count(), 0)
	# 卖强化核心：解锁不撤销、阶段不倒退
	_expect_bool("selling elite cores keeps elite core flag", RunState.guide_elite_core_obtained, true)
	_expect_int("selling elite cores keeps group 3", RunState.get_guide_group(), 3)
	_expect_bool("selling elite cores keeps boss seed unlocked", RunState.is_shop_item_unlocked("boss_seed"), true)
	var empty_elite := RunState.recycle_elite_cores()
	_expect_int("empty elite recycle count", int(empty_elite["count"]), 0)
	_expect_int("empty elite recycle gold", int(empty_elite["gold"]), 0)


## D-023：自动售货机解锁规则（南瓜种子←首次获得基础核心；霸主种子←首次获得强化核心）
## 锁定拒绝不扣钱并返回 lock_hint 原文；解锁后购买成功；卖核心仍解锁；reset_run 重锁。
func _test_shop_unlock() -> void:
	RunState.reset_run()
	# 初始：两种种子锁定，其余商品始终可买
	_expect_bool("pumpkin seed locked at start", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("boss seed locked at start", RunState.is_shop_item_unlocked("boss_seed"), false)
	for item_id in ["carrot_seed", "pistol", "rifle", "fertilizer", "medkit"]:
		_expect_bool("always unlocked: " + item_id, RunState.is_shop_item_unlocked(item_id), true)
	_expect_bool("unknown item not unlocked", RunState.is_shop_item_unlocked("unknown_item"), false)

	# lock_hint 原文（API 与 SHOP_ITEMS 元数据一致；用于 UI 灰显提示）
	_expect_str("pumpkin lock hint", RunState.get_shop_item_lock_hint("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("boss lock hint", RunState.get_shop_item_lock_hint("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_str("carrot lock hint empty", RunState.get_shop_item_lock_hint("carrot_seed"), "")
	_expect_str("rifle lock hint empty", RunState.get_shop_item_lock_hint("rifle"), "")
	_expect_str("unknown lock hint empty", RunState.get_shop_item_lock_hint("unknown_item"), "")
	_expect_str("pumpkin SHOP_ITEMS lock_hint", str(RunState.SHOP_ITEMS["pumpkin_seed"].get("lock_hint", "")), "未解锁：获得基础核心后解锁")
	_expect_str("boss SHOP_ITEMS lock_hint", str(RunState.SHOP_ITEMS["boss_seed"].get("lock_hint", "")), "未解锁：获得强化核心后解锁")
	_expect_bool("always-unlocked items have no lock_hint", not RunState.SHOP_ITEMS["carrot_seed"].has("lock_hint") and not RunState.SHOP_ITEMS["rifle"].has("lock_hint"), true)

	# 锁定拒绝：金币充足也不扣钱、不发种子；返回原因原文（先于“金币不足”判断）
	RunState.add_gold(1000)
	_expect_str("buy locked pumpkin rejected with hint", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("buy locked boss rejected with hint", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_int("locked buys keep gold", RunState.gold, 1000)
	_expect_int("locked buys keep pumpkin stock", RunState.seed_count("pumpkin"), 0)
	_expect_int("locked buys keep boss stock", RunState.seed_count("boss"), 0)
	_expect_int("locked buys keep guide group 0", RunState.get_guide_group(), 0)

	# 获得基础核心 → 南瓜种子解锁可买；霸主种子仍锁定
	RunState.add_core(108)
	_expect_bool("base core flag set", RunState.guide_base_core_obtained, true)
	_expect_bool("pumpkin unlocked by base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("buy pumpkin after unlock", RunState.buy_item("pumpkin_seed").is_empty(), true)
	_expect_int("gold after pumpkin seed", RunState.gold, 970)
	_expect_int("pumpkin stock after buy", RunState.seed_count("pumpkin"), 1)
	_expect_str("boss still locked with base core only", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_int("boss locked keeps gold", RunState.gold, 970)
	_expect_int("boss stock still 0", RunState.seed_count("boss"), 0)

	# 卖掉基础核心：解锁不撤销、阶段不倒退，仍可购买南瓜种子
	var base_recycle := RunState.recycle_cores()
	_expect_int("base recycle count", int(base_recycle["count"]), 1)
	_expect_int("base recycle gold", int(base_recycle["gold"]), 108)
	_expect_int("gold after base recycle", RunState.gold, 1078)
	_expect_bool("pumpkin stays unlocked after selling base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("base core flag kept after selling", RunState.guide_base_core_obtained, true)
	_expect_int("guide group stays 2 after selling base core", RunState.get_guide_group(), 2)
	_expect_bool("buy pumpkin again after selling base core", RunState.buy_item("pumpkin_seed").is_empty(), true)
	_expect_int("pumpkin stock 2", RunState.seed_count("pumpkin"), 2)
	_expect_int("gold after second pumpkin seed", RunState.gold, 1048)

	# 获得强化核心 → 霸主种子解锁可买；卖掉强化核心后仍解锁
	RunState.add_elite_core(450)
	_expect_bool("elite core flag set", RunState.guide_elite_core_obtained, true)
	_expect_bool("boss unlocked by elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_bool("buy boss after unlock", RunState.buy_item("boss_seed").is_empty(), true)
	_expect_int("gold after boss seed", RunState.gold, 798)
	_expect_int("boss stock after buy", RunState.seed_count("boss"), 1)
	var elite_recycle := RunState.recycle_elite_cores()
	_expect_int("elite recycle count", int(elite_recycle["count"]), 1)
	_expect_int("elite recycle gold", int(elite_recycle["gold"]), 450)
	_expect_int("gold after elite recycle", RunState.gold, 1248)
	_expect_bool("boss stays unlocked after selling elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_bool("elite core flag kept after selling", RunState.guide_elite_core_obtained, true)
	_expect_int("guide group stays 3 after selling elite core", RunState.get_guide_group(), 3)
	_expect_bool("buy boss again after selling elite core", RunState.buy_item("boss_seed").is_empty(), true)
	_expect_int("boss stock 2", RunState.seed_count("boss"), 2)
	_expect_int("gold after second boss seed", RunState.gold, 998)

	# reset_run：阶段/解锁全部重置（重锁），库存清空；重新购买必须再次满足前置
	RunState.reset_run()
	_expect_bool("reset relocks pumpkin seed", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("reset relocks boss seed", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_bool("reset clears base core flag", RunState.guide_base_core_obtained, false)
	_expect_bool("reset clears elite core flag", RunState.guide_elite_core_obtained, false)
	_expect_int("reset guide group 0", RunState.get_guide_group(), 0)
	_expect_int("reset clears pumpkin stock", RunState.seed_count("pumpkin"), 0)
	_expect_int("reset clears boss stock", RunState.seed_count("boss"), 0)
	_expect_str("relocked pumpkin buy rejected after reset", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("relocked boss buy rejected after reset", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")


func _test_shop() -> void:
	RunState.reset_run()
	_expect_int("shop initial gold", RunState.gold, 0)
	_expect_int("shop initial carrot stock", RunState.seed_count("carrot"), 0)
	_expect_int("shop initial pumpkin stock", RunState.seed_count("pumpkin"), 0)
	_expect_int("shop initial boss stock", RunState.seed_count("boss"), 0)
	_expect_str("shop initial selected seed", RunState.selected_seed_id, "carrot")
	_expect_bool("initial tools pitchfork+watering", RunState.owned_tools == ["pitchfork", "watering_can"], true)
	_expect_str("initial tool pitchfork", RunState.current_tool_id, "pitchfork")
	_expect_bool("no shotgun item", not RunState.SHOP_ITEMS.has("shotgun"), true)
	_expect_bool("no old bean seed item", not RunState.SHOP_ITEMS.has("bean_seed"), true)
	_expect_bool("no melon seed item", not RunState.SHOP_ITEMS.has("melon_seed"), true)
	_expect_bool("no old bean crop", RunState.get_crop("bean") == null, true)
	_expect_bool("carrot and pumpkin crops present", RunState.get_crop("carrot") != null and RunState.get_crop("pumpkin") != null, true)

	# D-019 价格（D-023 不变；只新增解锁条件）
	_expect_int("carrot seed price", int(RunState.SHOP_ITEMS["carrot_seed"]["price"]), 20)
	_expect_int("pumpkin seed price", int(RunState.SHOP_ITEMS["pumpkin_seed"]["price"]), 30)
	_expect_int("boss seed price", int(RunState.SHOP_ITEMS["boss_seed"]["price"]), 250)
	_expect_int("pistol price", int(RunState.SHOP_ITEMS["pistol"]["price"]), 150)
	_expect_int("rifle price", int(RunState.SHOP_ITEMS["rifle"]["price"]), 300)
	_expect_int("fertilizer price", int(RunState.SHOP_ITEMS["fertilizer"]["price"]), 10)
	_expect_int("medkit price", int(RunState.SHOP_ITEMS["medkit"]["price"]), 30)

	# 商品描述必须与真实数值一致（修正 D-017 遗留旧文案）；D-023 术语统一：基础核心 / 自动售货机
	_expect_contains("pistol desc 15 damage", str(RunState.SHOP_ITEMS["pistol"]["desc"]), "15 伤害")
	_expect_contains("pistol desc 6 rounds", str(RunState.SHOP_ITEMS["pistol"]["desc"]), "6 发")
	_expect_contains("pistol desc semi-only", str(RunState.SHOP_ITEMS["pistol"]["desc"]), "只能点按")
	_expect_contains("pistol desc reload 1.2s", str(RunState.SHOP_ITEMS["pistol"]["desc"]), "换弹 1.2s")
	_expect_contains("rifle desc 15 damage", str(RunState.SHOP_ITEMS["rifle"]["desc"]), "15 伤害")
	_expect_contains("rifle desc 30 rounds", str(RunState.SHOP_ITEMS["rifle"]["desc"]), "30 发")
	_expect_contains("rifle desc auto-fire", str(RunState.SHOP_ITEMS["rifle"]["desc"]), "可长按连发")
	_expect_contains("rifle desc reload 1.6s", str(RunState.SHOP_ITEMS["rifle"]["desc"]), "换弹 1.6s")
	_expect_contains("rifle desc base core cost", str(RunState.SHOP_ITEMS["rifle"]["desc"]), "基础核心")
	_expect_contains("rifle desc still 1 base core", str(RunState.SHOP_ITEMS["rifle"]["desc"]), "1 个基础核心（购买消耗）")
	_expect_contains("carrot desc 10 seconds", str(RunState.SHOP_ITEMS["carrot_seed"]["desc"]), "10 秒")
	_expect_contains("carrot desc early 45", str(RunState.SHOP_ITEMS["carrot_seed"]["desc"]), "45")
	_expect_contains("pumpkin desc never mutates", str(RunState.SHOP_ITEMS["pumpkin_seed"]["desc"]), "永不异变")
	_expect_contains("pumpkin desc quality price", str(RunState.SHOP_ITEMS["pumpkin_seed"]["desc"]), "60 金")
	_expect_contains("pumpkin desc co-plant", str(RunState.SHOP_ITEMS["pumpkin_seed"]["desc"]), "套种胡萝卜")
	_expect_contains("boss seed desc elite core", str(RunState.SHOP_ITEMS["boss_seed"]["desc"]), "强化核心")
	_expect_contains("fertilizer desc +15", str(RunState.SHOP_ITEMS["fertilizer"]["desc"]), "+15")
	# 旧术语清理：现行商品文案/面板不再出现“普通核心 / 商店”
	for item_id in RunState.SHOP_ITEMS.keys():
		var item: Dictionary = RunState.SHOP_ITEMS[item_id]
		var text := "%s %s %s" % [str(item.get("name", "")), str(item.get("desc", "")), str(item.get("lock_hint", ""))]
		_expect_bool("shop item %s drops old term 普通核心" % item_id, not text.contains("普通核心"), true)
		_expect_bool("shop item %s drops old term 商店" % item_id, not text.contains("商店"), true)

	# 0 金买不了任何武器
	_expect_bool("pistol unaffordable at 0", RunState.buy_item("pistol").contains("金币不足"), true)

	# ---- 启动资金与解锁前拒绝 ----
	# 采蘑菇换启动资金：30 朵 = 600 金；首次卖出 ≥1 朵 → 引导组 1
	RunState.add_mushroom(30)
	var sold := RunState.sell_mushrooms()
	_expect_int("sold mushrooms", int(sold["count"]), 30)
	_expect_int("gold after mushrooms", RunState.gold, 600)
	_expect_bool("mushroom sale marks delivered", RunState.guide_mushroom_delivered, true)
	_expect_int("guide group 1 after mushroom sale", RunState.get_guide_group(), 1)
	# 卖蘑菇不解锁种子（解锁只看核心）
	_expect_bool("mushroom sale does not unlock pumpkin seed", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("mushroom sale does not unlock boss seed", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_bool("buy carrot seed ok", RunState.buy_item("carrot_seed").is_empty(), true)
	_expect_int("gold after carrot seed", RunState.gold, 580)
	_expect_int("carrot stock after buy", RunState.seed_count("carrot"), 1)
	# 南瓜种子尚未解锁：即使金币足够也拒绝、不扣钱、不发种子
	_expect_str("pumpkin seed locked before base core", RunState.buy_item("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_int("gold unchanged by locked pumpkin", RunState.gold, 580)
	_expect_int("pumpkin stock unchanged by locked buy", RunState.seed_count("pumpkin"), 0)
	# 获得基础核心（入包）→ 南瓜种子解锁可买；引导组 2
	RunState.add_core(108)
	_expect_int("guide group 2 after base core", RunState.get_guide_group(), 2)
	_expect_bool("pumpkin seed unlocked after base core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("buy pumpkin seed after unlock", RunState.buy_item("pumpkin_seed").is_empty(), true)
	_expect_int("gold after pumpkin seed", RunState.gold, 550)
	_expect_int("pumpkin stock after buy", RunState.seed_count("pumpkin"), 1)
	_expect_bool("buy fertilizer ok", RunState.buy_item("fertilizer").is_empty(), true)
	_expect_int("fertilizer count", RunState.fertilizer_count, 1)
	_expect_int("gold after fertilizer", RunState.gold, 540)

	# Q 键在胡萝卜 / 南瓜之间循环（boss 种子不参与）
	_expect_bool("select carrot", RunState.select_seed("carrot"), true)
	RunState.cycle_seed()
	_expect_str("Q cycles to pumpkin", RunState.selected_seed_id, "pumpkin")
	RunState.cycle_seed()
	_expect_str("Q cycles back to carrot", RunState.selected_seed_id, "carrot")

	# ---- 步枪门槛 / 手枪 / 医疗包 / 霸主种子（新开一局，金币充足）----
	RunState.reset_run()
	RunState.add_mushroom(30)
	RunState.sell_mushrooms()
	_expect_int("gold for weapons", RunState.gold, 600)

	# 步枪门槛：必须持有基础核心（即使金币充足也先提示基础核心；强化核心不能顶替）
	_expect_contains("rifle requires base core", RunState.buy_item("rifle"), "基础核心")
	_expect_int("gold unchanged by rejected rifle", RunState.gold, 600)
	_expect_int("base cores unchanged by rejected rifle", RunState.core_count(), 0)
	# 霸主种子尚未解锁（未获得强化核心）：即使 600 金也拒绝、不扣钱
	_expect_str("boss seed locked before elite core", RunState.buy_item("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_int("gold unchanged by locked boss seed", RunState.gold, 600)
	_expect_int("boss stock unchanged by locked buy", RunState.seed_count("boss"), 0)
	RunState.add_elite_core(450)
	_expect_bool("boss seed unlocked after elite core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("guide group 3 after elite core", RunState.get_guide_group(), 3)
	_expect_contains("elite core cannot buy rifle", RunState.buy_item("rifle"), "基础核心")
	_expect_int("gold unchanged by rejected rifle with elite", RunState.gold, 600)
	_expect_int("base cores unchanged by rejected rifle with elite", RunState.core_count(), 0)
	_expect_int("elite core still held", RunState.elite_core_count(), 1)

	# 手枪购买与重复购买
	_expect_bool("buy pistol", RunState.buy_item("pistol").is_empty(), true)
	_expect_int("gold after pistol", RunState.gold, 450)
	_expect_bool("pistol owned", RunState.owned_tools.has("pistol"), true)
	_expect_str("pistol auto selected", RunState.current_tool_id, "pistol")
	_expect_bool("pistol twice rejected", RunState.buy_item("pistol").contains("已拥有"), true)

	# 步枪：加 1 个基础核心 → 购买成功并消耗基础核心（强化核心保留）
	RunState.add_core(108)
	_expect_bool("buy rifle", RunState.buy_item("rifle").is_empty(), true)
	_expect_int("gold after rifle", RunState.gold, 150)
	_expect_bool("rifle owned", RunState.owned_tools.has("rifle"), true)
	_expect_str("rifle auto selected", RunState.current_tool_id, "rifle")
	_expect_int("rifle consumed base core", RunState.core_count(), 0)
	_expect_int("rifle did not consume elite core", RunState.elite_core_count(), 1)
	_expect_bool("rifle twice rejected", RunState.buy_item("rifle").contains("已拥有"), true)
	_expect_bool("pumpkin seed stays unlocked after rifle consumes core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)

	# 其它商品
	RunState.hp = 50
	_expect_bool("buy medkit", RunState.buy_item("medkit").is_empty(), true)
	_expect_int("hp after medkit", RunState.hp, 100)
	_expect_int("gold after medkit", RunState.gold, 120)
	RunState.add_gold(1000)
	_expect_bool("boss seed unlocked before purchase", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_bool("buy boss seed", RunState.buy_item("boss_seed").is_empty(), true)
	_expect_int("boss seed stock", RunState.seed_count("boss"), 1)
	_expect_int("gold after boss seed", RunState.gold, 870)
	_expect_int("boss seed does not consume elite core", RunState.elite_core_count(), 1)

	# D-024：旧 RunState 种子信息文本（曾同时显示核心数量）已删除；HUD 改由工具栏/种子栏/操作行呈现
	# （结构、新旧文本清理见 m5_hud_test）；购买武器/切工具改由 tools_changed 通知 HUD，这里只守卫接口存在
	_expect_bool("old seed info text API removed", RunState.has_method("get_seed_info" + "_text"), false)
	_expect_bool("RunState exposes tools_changed signal", RunState.has_signal("tools_changed"), true)
	_expect_bool("RunState keeps seed_changed signal", RunState.has_signal("seed_changed"), true)


## D-018：蘑菇改为靠近后按 E 采集（不再靠近自动拾取）；距离外按 E 无效
func _test_mushroom_pickup() -> void:
	RunState.reset_run()
	_expect_int("pickup test start mushrooms", RunState.mushroom_count, 0)
	var player := PLAYER_SCENE.instantiate() as Node3D
	add_child(player)
	player.position = Vector3.ZERO
	# 只测交互：关掉角色移动/重力，玩家保持原地（Interaction/PlayerTool 仍各自运行）
	player.set_physics_process(false)
	var mushroom := MUSHROOM_SCENE.instantiate() as Node3D
	add_child(mushroom)
	mushroom.position = Vector3(0.0, 0.05, 1.0)
	for frame in range(4):
		await get_tree().physics_frame

	_expect_bool("mushroom in mushrooms group", mushroom.is_in_group("mushrooms"), true)
	_expect_bool("mushroom in interactables group (D-018)", mushroom.is_in_group("interactables"), true)
	_expect_bool("mushroom is Interactable (D-018)", mushroom is Interactable, true)
	_expect_bool("mushroom prompt asks E", str(mushroom.call("get_prompt", player)).contains("按 E"), true)
	_expect_bool("mushroom prompt shows price 20", str(mushroom.call("get_prompt", player)).contains("20"), true)
	# 靠近但不按 E：不得自动采集（D-015 自动拾取已取消）
	_expect_int("no auto pickup while near", RunState.mushroom_count, 0)
	_expect_bool("mushroom remains before E", is_instance_valid(mushroom), true)

	var interaction := player.get_node_or_null("Interaction")
	_expect_bool("player has Interaction component", interaction != null, true)
	if interaction == null:
		player.queue_free()
		return
	interaction.call("try_interact")
	_expect_int("E pickup adds one mushroom", RunState.mushroom_count, 1)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_expect_bool("picked mushroom freed", not is_instance_valid(mushroom), true)
	_expect_int("mushrooms group empty after pickup", get_tree().get_nodes_in_group("mushrooms").size(), 0)

	# 距离外的蘑菇按 E 不应被拾取（交互距离 2.0m；测试点 6m）
	var far := MUSHROOM_SCENE.instantiate() as Node3D
	add_child(far)
	far.position = Vector3(0.0, 0.05, 6.0)
	for frame in range(3):
		await get_tree().physics_frame
	interaction.call("try_interact")
	_expect_int("E does not pick far mushroom", RunState.mushroom_count, 1)
	_expect_bool("far mushroom still on ground", is_instance_valid(far), true)
	far.queue_free()
	player.queue_free()
	await get_tree().physics_frame


## D-018：刷新避障——批量生成后逐朵校验不在障碍/越界/贴近地块或玩家，障碍中心必被拒
func _test_mushroom_spawn_avoidance() -> void:
	RunState.reset_run()
	var level := LEVEL_SCENE.instantiate() as Node3D
	add_child(level)
	for frame in range(4):
		await get_tree().physics_frame

	var spawner := level.get_node_or_null("MushroomSpawner")
	_expect_bool("Level01 has MushroomSpawner", spawner != null, true)
	if spawner == null:
		level.queue_free()
		return
	var spawn_y := float(spawner.get("spawn_y"))
	var avoid_radius := float(spawner.get("avoid_radius"))
	var player_radius := float(spawner.get("player_avoid_radius"))

	# 开局 3 朵：延迟 2 个物理帧后在物理空间就绪时生成
	_expect_int("initial mushrooms spawned (D-015: 3)", get_tree().get_nodes_in_group("mushrooms").size(), 3)

	# 1) 收集 Geometry 中高出地面的静态障碍 AABB（地面顶面 y=0 不计）
	var obstacle_boxes: Array[AABB] = []
	var geometry := level.get_node_or_null("Geometry")
	if geometry != null:
		for body in geometry.get_children():
			if not (body is StaticBody3D):
				continue
			var box := _body_world_aabb(body as Node3D)
			if box.size.length() <= 0.0:
				continue
			if box.position.y + box.size.y > spawn_y + 0.001:
				obstacle_boxes.append(box)
	_expect_bool("geometry obstacles found (>=4)", obstacle_boxes.size() >= 4, true)

	# 2) 每个障碍中心都必须判定为不可生成（掩体 / 高台 / 台阶 / 围墙）
	var blocked_ok := 0
	for box in obstacle_boxes:
		var probe := Vector3(box.get_center().x, spawn_y, box.get_center().z)
		if bool(spawner.call("is_spawn_position_blocked", probe)):
			blocked_ok += 1
	_expect_int("obstacle centers all blocked", blocked_ok, obstacle_boxes.size())

	# 3) 仍有足够空地可刷（过滤不能过严导致刷不出蘑菇）
	var open_spots := 0
	for ix in range(-13, 14, 2):
		for iz in range(-13, 14, 2):
			if bool(spawner.call("is_spawn_position_free", Vector3(ix, spawn_y, iz))):
				open_spots += 1
	_expect_bool("open spawn spots available (>40)", open_spots > 40, true)

	# 4) 批量随机生成 12 朵后逐朵校验
	var before := get_tree().get_nodes_in_group("mushrooms").size()
	spawner.call("debug_spawn", 12)
	var spawned := get_tree().get_nodes_in_group("mushrooms")
	_expect_int("debug_spawn added 12 mushrooms", spawned.size() - before, 12)

	var inside_obstacle := 0
	var probe_blocked := 0
	var out_of_bounds := 0
	var near_plot := 0
	var near_player := 0
	var player := get_tree().get_first_node_in_group("player") as Node3D
	for node in spawned:
		var mushroom := node as Node3D
		if mushroom == null:
			continue
		var pos := mushroom.global_position
		if absf(pos.x) > 13.001 or absf(pos.z) > 13.001:
			out_of_bounds += 1
		if absf(pos.y - spawn_y) > 0.001:
			out_of_bounds += 1
		if bool(spawner.call("is_spawn_position_blocked", pos)):
			probe_blocked += 1
		for box in obstacle_boxes:
			if _point_inside_expanded_box(pos, box, MUSHROOM_FOOTPRINT_MARGIN):
				inside_obstacle += 1
				break
		for plot in get_tree().get_nodes_in_group("plots"):
			var plot3d := plot as Node3D
			if plot3d == null:
				continue
			var d := Vector2(pos.x - plot3d.global_position.x, pos.z - plot3d.global_position.z).length()
			if d < avoid_radius - 0.01:
				near_plot += 1
				break
		if player != null:
			var dp := Vector2(pos.x - player.global_position.x, pos.z - player.global_position.z).length()
			if dp < player_radius - 0.01:
				near_player += 1
	_expect_int("mushrooms inside any obstacle AABB", inside_obstacle, 0)
	_expect_int("mushrooms blocked by physics probe", probe_blocked, 0)
	_expect_int("mushrooms outside spawn bounds / wrong height", out_of_bounds, 0)
	_expect_int("mushrooms too close to plots", near_plot, 0)
	_expect_int("mushrooms too close to player", near_player, 0)

	# 5) 蘑菇彼此间也满足 avoid_radius 间距
	var too_close_pairs := 0
	for i in range(spawned.size()):
		var a := spawned[i] as Node3D
		if a == null:
			continue
		for j in range(i + 1, spawned.size()):
			var b := spawned[j] as Node3D
			if b == null:
				continue
			var d := Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()
			if d < avoid_radius - 0.01:
				too_close_pairs += 1
	_expect_int("mushroom pairs closer than avoid_radius", too_close_pairs, 0)

	# 6) 玩家所在位置本身不可生成（不刷在玩家脚下）
	if player != null:
		var player_ground := Vector3(player.global_position.x, spawn_y, player.global_position.z)
		_expect_bool("player position blocked for spawning", bool(spawner.call("is_spawn_position_blocked", player_ground)), true)
	else:
		_expect_bool("Level01 player present", false, true)

	level.queue_free()
	await get_tree().physics_frame


## 静态体下所有 CollisionShape3D 的世界空间 AABB 并集
func _body_world_aabb(body: Node3D) -> AABB:
	var result := AABB()
	var has_box := false
	for child in body.get_children():
		if not (child is CollisionShape3D):
			continue
		var collision := child as CollisionShape3D
		if collision.shape == null:
			continue
		var local_aabb := _shape_local_aabb(collision.shape)
		if local_aabb.size.length() <= 0.0:
			continue
		var world_aabb: AABB = collision.global_transform * local_aabb
		if not has_box:
			result = world_aabb
			has_box = true
		else:
			result = result.merge(world_aabb)
	return result


func _shape_local_aabb(shape: Shape3D) -> AABB:
	var box := shape as BoxShape3D
	if box != null:
		return AABB(-box.size * 0.5, box.size)
	var mesh := shape.get_debug_mesh()
	if mesh == null:
		return AABB()
	return mesh.get_aabb()


## 点（蘑菇，y=spawn_y，本体近似高 0.4m）是否落入障碍 AABB 的水平外扩范围
func _point_inside_expanded_box(point: Vector3, box: AABB, margin: float) -> bool:
	var box_top := box.position.y + box.size.y
	if point.y + 0.4 < box.position.y or point.y - 0.05 > box_top:
		return false
	return (
		point.x >= box.position.x - margin
		and point.x <= box.position.x + box.size.x + margin
		and point.z >= box.position.z - margin
		and point.z <= box.position.z + box.size.z + margin
	)


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_economy_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_economy_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m3_economy_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m3_economy_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])
