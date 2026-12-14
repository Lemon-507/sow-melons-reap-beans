class_name TutorialDialogue
extends RefCounted
## D-021 新手教程对话数据与纯逻辑（D-022 更新物品栏/选择性交付文案；文案为草案，用户之后可逐句修改；全部集中在本文件）。
##
## 名称 / 价格 / 时间 / 数值动态引用 RunState、CropData、CropGrowth、PlayerTool、Monster、Boss 的当前数据，
## 不写死旧数值；模板占位符用 {name}，由 get_vars() 填充。
## 结构：开场 3 页 → 主题菜单；主题顺序见 TOPIC_ORDER（① 怎么操作 ② 怎么种地 ③ 套种
##       ④ 核心、钱和武器 ⑤ 霸主南瓜 ⑥ 现在该做什么（动态） ⑦ 交付物品（动作项，打开 InventoryPanel 交付模式）
##       ⑧ 再见）；文字主题每主题 1–3 页；"交付物品" 不是文字页（get_pages 返回空）。
## 修改文案只需改本文件的 const 字符串（保持 {占位符} 与主题 id 不变即可）。

const GUIDE_NAME := "阿豆"
const SHIP_NAME := "瓜豆号"

const OPENING_PAGES: Array[String] = [
	"咳……咳……{guide} 呼叫船员！我是 {guide}，你还活着真是太好了。",
	"我们的货船「{ship}」被霸主南瓜从跃迁里拽了下来，跃迁核心也被它吞了。",
	"想回家，就得种地、打怪、攒装备，再把霸主南瓜引出来揍一顿，拿回跃迁核心。有什么不懂的，尽管问我。",
]

const TOPIC_ORDER: Array[String] = [
	"controls",
	"farming",
	"coplant",
	"cores_weapons",
	"boss",
	"next_step",
	"deliver",
	"bye",
]

## 动作项：不是文字页，选中后执行动作（打开交付面板 / 无可卖物时 toast 并留在菜单）
const ACTION_TOPICS: Array[String] = ["deliver"]

const TOPIC_TITLES := {
	"controls": "怎么操作",
	"farming": "怎么种地",
	"coplant": "套种",
	"cores_weapons": "核心、钱和武器",
	"boss": "霸主南瓜",
	"next_step": "现在该做什么",
	"deliver": "交付物品",
	"bye": "再见",
}

const TOPIC_PAGES := {
	"controls": [
		"移动 WASD，冲刺 Shift，跳跃 Space，鼠标看方向。",
		"左键用当前工具；按 E 交互（对话、种植、收获、采蘑菇、开商店、仪式）；Q 切种子；F 对作物施肥；在 {guide} 旁边按 F 打开交付面板，勾选要卖的（默认都不勾）。",
		"Tab 打开物品栏；快捷栏 1-4：草叉 / 喷壶 / 手枪 / 步枪；ESC 关面板；R 重开整局（重置状态并重载关卡）。",
	],
	"farming": [
		"先到商店买种子：胡萝卜 {carrot_price} 金，南瓜 {pumpkin_price} 金。对空地按 E 种下；按 2 切喷壶，靠近 2 米内按左键浇水；按 F 施肥（{fert_price} 金，每次 +{fert_bonus} 品质，每株最多 {fert_max} 次）。",
		"胡萝卜 {carrot_time} 秒成熟，{mature_window} 秒窗口内按 E 早收 {carrot_early} 金，错过就 {mutation_warning} 秒预警后变成萝卜怪。南瓜 {pumpkin_time} 秒成熟、永不变异，随时按 E 收获（{pumpkin_base} 金 × 品质倍率，约 {pumpkin_min}–{pumpkin_max} 金）。",
		"地上有蘑菇：按 E 采，靠近我按 F 打开交付面板（可选择卖哪些），每朵 {mushroom_price} 金。",
	],
	"coplant": [
		"先种南瓜；南瓜还没成熟（发芽/成长中）时，按 Q 选中胡萝卜，对着同一块地按 E 套种。",
		"混种后两株一起长，到 {pumpkin_time} 秒直接进入 {mutation_warning} 秒异变预警，期间不能采收；随后钻出强化萝卜怪（HP {elite_hp} / 伤害 {elite_damage} / 移速 {elite_speed}）。",
		"击败它掉强化核心（基础 {elite_core_base} 金）；两株一起消失，南瓜锁死不可收。只能南瓜→胡萝卜、混种后不能再种、南瓜成熟后不能套种；普通胡萝卜的预警期仍可按 E 早收。",
	],
	"cores_weapons": [
		"普通核心（基础 {normal_core_base} 金）由萝卜怪掉落：卖掉可得 {normal_core_min}–{normal_core_max} 金，也是买步枪的启动费。",
		"强化核心（基础 {elite_core_base} 金）由强化萝卜怪掉落：卖掉可得 {elite_core_min}–{elite_core_max} 金，或留 1 个给霸主仪式。按 F 打开交付面板勾选要卖的，默认都不勾；Tab 可看背包里每个核心的价值；蘑菇一行整组卖/不卖。",
		"手枪 {pistol_price} 金（{pistol_damage} 伤害 / {pistol_mag} 发 / 只能点按 / 换弹 {pistol_reload}s）；步枪 {rifle_price} 金 + 1 个普通核心（{rifle_damage} 伤害 / {rifle_mag} 发 / 可长按连发 / 换弹 {rifle_reload}s）；医疗包 {medkit_price} 金（+{medkit_heal} HP）。记得留 1 个普通核心买步枪、留 1 个强化核心做仪式。",
	],
	"boss": [
		"商店买霸主种子（{boss_seed_price} 金）→ 到 Boss 地按 E 种下 → 喷壶浇水 → 按 F 施肥 → 按 E 投喂 1 个强化核心。",
		"5 秒后霸主南瓜破土：HP {boss_hp}，两阶段，攻击都有预警；破绽期伤害 ×{expose_mult}。没有强化核心？去套种南瓜+胡萝卜。",
		"击败霸主南瓜会打开通关结算（按用时评级 S/A/B/C）；HP 归零会打开失败面板；按 R 重开整局（重置状态并重新加载关卡）。",
	],
	"next_step": [
		"{next_step}",
		"缺钱就采蘑菇，缺核心就打怪；想把货换成钱就靠近我按 F，在交付面板里勾选要卖的。记不清下一步，随时回来按 E 问我。",
	],
	"bye": [
		"去吧，船员！需要帮忙就回来按 E 找我——别忘了按 F 打开交付面板，把想卖的核心和蘑菇交给我。",
	],
}


# ================================================================ 只读数据

static func get_topic_ids() -> Array[String]:
	return TOPIC_ORDER.duplicate()


static func has_topic(topic_id: String) -> bool:
	return TOPIC_PAGES.has(topic_id) or ACTION_TOPICS.has(topic_id)


static func is_action_topic(topic_id: String) -> bool:
	return ACTION_TOPICS.has(topic_id)


static func get_topic_title(topic_id: String) -> String:
	return str(TOPIC_TITLES.get(topic_id, topic_id))


static func get_opening_pages() -> Array[String]:
	return _format_pages(OPENING_PAGES)


static func get_pages(topic_id: String) -> Array[String]:
	if not TOPIC_PAGES.has(topic_id):
		return []
	var vars := get_vars()
	if topic_id == "next_step":
		vars["next_step"] = next_step_text()
	var pages: Array[String] = []
	for page in TOPIC_PAGES[topic_id]:
		pages.append(str(page).format(vars))
	return pages


## 所有文案的占位符取值（测试与 UI 可读取；全部来自当前游戏数据）
static func get_vars() -> Dictionary:
	var carrot := RunState.CROPS["carrot"] as CropData
	var pumpkin := RunState.CROPS["pumpkin"] as CropData
	var items := RunState.SHOP_ITEMS
	var pistol: Dictionary = PlayerTool.WEAPONS["pistol"]
	var rifle: Dictionary = PlayerTool.WEAPONS["rifle"]
	var elite_stats: Dictionary = _monster_stats().get("carrot_monster_elite", {})
	var boss_consts := _script_consts("res://Scripts/world/Boss.gd")
	return {
		"guide": GUIDE_NAME,
		"ship": SHIP_NAME,
		"carrot_price": int(items["carrot_seed"]["price"]),
		"pumpkin_price": int(items["pumpkin_seed"]["price"]),
		"boss_seed_price": int(items["boss_seed"]["price"]),
		"pistol_price": int(items["pistol"]["price"]),
		"rifle_price": int(items["rifle"]["price"]),
		"fert_price": int(items["fertilizer"]["price"]),
		"medkit_price": int(items["medkit"]["price"]),
		"medkit_heal": RunState.MEDKIT_HEAL,
		"fert_bonus": CropGrowth.FERTILIZE_BONUS,
		"fert_max": int(carrot.fertilize_max),
		"carrot_time": int(round(carrot.grow_time)),
		"pumpkin_time": int(round(pumpkin.grow_time)),
		"germ_time": int(round(CropData.GERMINATION_TIME)),
		"mature_window": int(round(CropData.MATURE_WINDOW)),
		"mutation_warning": int(round(CropData.MUTATION_WARNING)),
		"carrot_early": int(carrot.early_harvest_price),
		"pumpkin_base": int(pumpkin.early_harvest_price),
		"pumpkin_min": int(round(float(pumpkin.early_harvest_price) * CropGrowth.quality_multiplier(40))),
		"pumpkin_max": int(round(float(pumpkin.early_harvest_price) * CropGrowth.quality_multiplier(100))),
		"mushroom_price": RunState.MUSHROOM_PRICE,
		"normal_core_base": int(carrot.base_recycle_price),
		"normal_core_min": RunState.core_value(int(carrot.base_recycle_price), 40),
		"normal_core_max": RunState.core_value(int(carrot.base_recycle_price), 100),
		"elite_core_base": int(pumpkin.co_plant_base_recycle_price),
		"elite_core_min": RunState.core_value(int(pumpkin.co_plant_base_recycle_price), 40),
		"elite_core_max": RunState.core_value(int(pumpkin.co_plant_base_recycle_price), 100),
		"carrot_monster_hp": int(carrot.monster_hp),
		"elite_hp": int(pumpkin.co_plant_monster_hp),
		"elite_damage": int(elite_stats.get("damage", 20)),
		"elite_speed": float(elite_stats.get("speed", 2.6)),
		"pistol_damage": int(pistol["damage"]),
		"pistol_mag": int(pistol["magazine"]),
		"pistol_reload": float(pistol["reload"]),
		"rifle_damage": int(rifle["damage"]),
		"rifle_mag": int(rifle["magazine"]),
		"rifle_reload": float(rifle["reload"]),
		"boss_hp": int(boss_consts.get("MAX_HP", 3000)),
		"expose_mult": int(boss_consts.get("EXPOSED_DAMAGE_MULTIPLIER", 3)),
	}


# ================================================================ 动态「现在该做什么」

## 按当前 RunState 推导一句下一步建议（覆盖无种子 / 未买手枪 / 无核心 / 普通核心 / 强化核心 /
## 霸主种子 / 全部就绪等分支；D-022：F 打开交付面板，需要保留的核心用“交付时别勾选”表述）。
static func next_step_text() -> String:
	var v := get_vars()
	var carrot_price := int(v["carrot_price"])
	var pistol_price := int(v["pistol_price"])
	var rifle_price := int(v["rifle_price"])
	var boss_seed_price := int(v["boss_seed_price"])
	var plant_seeds := RunState.seed_count("carrot") + RunState.seed_count("pumpkin")
	var boss_seeds := RunState.seed_count("boss")
	var has_pistol := RunState.owned_tools.has("pistol")
	var has_rifle := RunState.owned_tools.has("rifle")
	var sellable := RunState.mushroom_count + RunState.core_count() + RunState.elite_core_count()

	if plant_seeds <= 0:
		if RunState.gold >= carrot_price:
			return "你还没种子：去商店买胡萝卜种子（%d 金），买完对空地按 E 种下。" % carrot_price
		if sellable > 0:
			return "你还没种子：靠近我按 F 打开交付面板，把蘑菇/核心交给阿豆换钱，再去商店买胡萝卜种子（%d 金）。" % carrot_price
		return "你还没种子：地上有蘑菇，按 E 采几朵，靠近我按 F 打开交付面板交给阿豆换钱，再去商店买胡萝卜种子（%d 金）。" % carrot_price
	if not has_pistol:
		if RunState.gold >= pistol_price:
			return "种子有了：去商店买手枪（%d 金），然后种地、浇水，等胡萝卜变异成萝卜怪拿普通核心。" % pistol_price
		return "种子有了：对空地按 E 种下、按 2 切喷壶浇水；攒够 %d 金去商店买手枪。" % pistol_price
	if not has_rifle and RunState.core_count() <= 0:
		return "你有手枪但还没有普通核心：种胡萝卜（别早收），等它变异成萝卜怪，用手枪打倒就能拿到普通核心。"
	if not has_rifle:
		if RunState.gold >= rifle_price:
			return "普通核心到手：去商店买步枪（%d 金 + 1 个普通核心，购买时会消耗核心）。" % rifle_price
		return "普通核心到手：按 F 交付时别勾选要留的核心；步枪要 %d 金 + 1 个普通核心，攒够钱就去商店买。" % rifle_price
	if RunState.elite_core_count() <= 0:
		return "该拿强化核心了：先种南瓜，未成熟时选中胡萝卜按 E 套种；等它异变成强化萝卜怪，击败后就能拿到强化核心。"
	if boss_seeds <= 0:
		if RunState.gold >= boss_seed_price:
			return "你有强化核心了：去商店买霸主种子（%d 金），然后去 Boss 地举行仪式。" % boss_seed_price
		return "你有强化核心了：再攒 %d 金去商店买霸主种子；强化核心按 F 交付时别勾选，仪式要用。" % boss_seed_price
	return "强化核心和霸主种子都齐了：到 Boss 地按 E 种下霸主种子 → 喷壶浇水 → F 施肥 → 按 E 投喂 1 个强化核心，5 秒后迎战霸主南瓜！"


# ================================================================ 内部工具

static func _format_pages(source: Array) -> Array[String]:
	var vars := get_vars()
	var pages: Array[String] = []
	for page in source:
		pages.append(str(page).format(vars))
	return pages


static func _script_consts(path: String) -> Dictionary:
	var script := load(path) as GDScript
	if script == null:
		return {}
	return script.get_script_constant_map()


static func _monster_stats() -> Dictionary:
	return _script_consts("res://Scripts/world/Monster.gd").get("STATS", {})
