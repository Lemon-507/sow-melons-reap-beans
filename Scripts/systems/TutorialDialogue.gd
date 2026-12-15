class_name TutorialDialogue
extends RefCounted
## D-023 阿豆气泡对话数据（4 阶段 5 组；只读数据 + 纯函数；用户以后可逐句改，文案全部集中在本文件）。
##
## 结构：组 = 0..4（阶段 1「落地」初见 / 阶段 1「落地」交付蘑菇后 / 阶段 2「变异与套种」/
## 阶段 3「霸主计划」/ 阶段 4「通关后」），句数 4/5/3/3/1（D-031）。
## 触发条件见 RunState.get_guide_group()：
##   0 开局；1 首次交付 ≥1 朵蘑菇（F 直接交付选中蘑菇）；2 首次获得基础核心（入栏）；
##   3 首次获得强化核心（入栏）；4 击败霸主南瓜（高组优先）。
## 呈现：GuideNPC 在玩家靠近时把「当前组第 N 句」交给 2D 气泡 SpeechBubble；E 翻页、组内循环。
## 名字/船名常量保留供说话人/标题复用（气泡名字标只显示“阿豆”；标题「阿豆 · 货船「瓜豆号」」由
## get_speaker_title() 提供）；旧的主题菜单/开场/动态建议/占位符机制已按 D-023 删除。

const GUIDE_NAME := "阿豆"
const SHIP_NAME := "瓜豆号"

## 组名（索引 = 组号 0..4）
const GROUP_NAMES: Array[String] = [
	"阶段 1「落地」· 初见",
	"阶段 1「落地」· 交付蘑菇后",
	"阶段 2「变异与套种」",
	"阶段 3「霸主计划」",
	"阶段 4「通关后」",
]

## 每组逐句正文（逐字使用；不要在此处加标题/页码/操作说明；方括号标签仅用于触发/文档）
const GROUP_LINES: Array = [
	[
		"咳……船员！我是阿豆。我们的飞船不小心坠毁了，我们必须重新搜集足够多的能源才能启动飞船！",
		"这个星球具有特殊的环境，部分作物如果种下之后不及时收割，会发生变异！我们或许可以从这些变异的作物里收集能源……",
		"先去采点蘑菇给我，我给你钱之后，可以去自动售货机换种子种地。",
		"最好再买一些防身的东西，比如草叉。",
	],
	[
		"好了，现在赶紧去自动售货机买点胡萝卜种子吧！",
		"种下胡萝卜种子后，需要用喷壶给它浇水。如果不这么做，它会停止生长。",
		"也可以给它施肥，每株作物只能施一次，收获后能多卖 30 金。",
		"植物周围偶尔会出现害虫，用任意一种武器杀死它！不然植物也会停止生长。",
		"胡萝卜成熟后可以直接收获，不过我不建议你那么做。或许你可以等它变异后击败它，看看会发生什么！",
	],
	[
		"是的是的，就是这个！基础核心里面蕴含着宝贵的能源，但还不够……",
		"自动售货机现在已经解锁了南瓜种子，你赶紧去种一下。它不会变异，但如果在同一块地上先种南瓜再种胡萝卜，或许会发生什么意想不到的事情……",
		"也可以顺带用这些核心升级一下你的武器哦！",
	],
	[
		"这个核心蕴藏着远超基础核心的能量，但怎么还是不够，难道……",
		"霸主种子解锁了，但种下它可能发生一些极度危险的事……",
		"可事到如今也只能这样了，种下霸主种子，浇水，施肥，然后用强化核心激活它吧！",
	],
	[
		"干得漂亮，船员！能源够了，我们可以回家了！",
	],
]


# ================================================================ 只读数据

## 组数（5）
static func get_group_count() -> int:
	return GROUP_NAMES.size()


## 组名；越界返回空字符串
static func get_group_name(group: int) -> String:
	if group < 0 or group >= GROUP_NAMES.size():
		return ""
	return GROUP_NAMES[group]


## 某组全部句子（副本）；越界返回空数组
static func get_group_sentences(group: int) -> Array[String]:
	var result: Array[String] = []
	if group < 0 or group >= GROUP_LINES.size():
		return result
	for line in GROUP_LINES[group]:
		result.append(str(line))
	return result


## 某组句数；越界返回 0
static func get_sentence_count(group: int) -> int:
	if group < 0 or group >= GROUP_LINES.size():
		return 0
	return GROUP_LINES[group].size()


## 某组第 index 句（index 从 0 开始）；越界返回空字符串
static func get_sentence(group: int, index: int) -> String:
	var sentences := get_group_sentences(group)
	if index < 0 or index >= sentences.size():
		return ""
	return sentences[index]


## 说话人标题（保留船名，可用于文档/未来 UI；气泡名字标只显示 GUIDE_NAME）
static func get_speaker_title() -> String:
	return "%s · 货船「%s」" % [GUIDE_NAME, SHIP_NAME]
