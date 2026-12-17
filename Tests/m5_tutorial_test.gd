extends Node
## D-025/D-026 阿豆气泡阶段对话 / 自动首显 / 组 0→1 自动显示（F 直接交付触发）/ 阶段 4 通关
## （D-026：击败掉霸主核心 → E 拾取 → 阿豆旁 F 交付 → 直接结算）/ 自动售货机解锁 / F 直接交付 /
## 术语与清理 / DevTools 参数守卫 专项回归测试（15 个测试之一）
##
## 对应 D-025（5 格实体物品栏、无背包、Tab 与 InventoryPanel/旧 Tab/旧交付面板全删、F 直接交付选中物品）：
## 1) 5 组数据：组数 5、组名、句数 4/5/3/3/1、越界行为、无占位符/无旧术语/无基础操作键教学；
##    D-031 新两句逐字（组 0 第 3 句含 蘑菇/钱/自动售货机/种子；组 1 第 2 句含 胡萝卜种子/喷壶/浇水/停止生长）；
##    旧「按 F 施肥」删除；其余按关键短语 + 少量标志性整句/首尾短语校验（不写死全部整句）。
## 2) 触发与 reset：交付蘑菇（deliver_selected_item 成功 + mushroom_delivered 信号）→ 组 1；获得基础/强化核心
##    （add_item 成功入栏）→ 组 2/3；boss_defeated → 组 4；最高组优先；只卖核心/作物不置蘑菇标记、不触发组 1；
##    卖核心不清解锁/阶段不倒退；满格失败不置核心标记；reset_run 重置阶段/已读/物品栏/金币/HP 但保留
##    guide_met / guide_auto_shown；has_unread_guide_content / mark_guide_group_seen 规则。
## 3) 气泡交互与自动首显：SpeechBubble 纯展示（3 Label、无按钮、mouse_filter IGNORE、layer 9）；
##    GuideNPC 配置（BubbleAnchor 2.3、范围 3.6、delay 0.75、interaction_range 2.8、新提示逐字）；
##    E 隐藏→显示当前（不前进）/ 显示→下一句 / 末句→第 1 句循环；首次 E 才置 guide_met；离开范围或
##    自动售货机/结算面板隐藏且进度保留（关闭后不自动恢复）；不暂停、不改鼠标；「!」条件与气泡互斥；
##    自动首显（headless 默认跳过、allow_headless_auto_open、--tutorial 强制、只发生一次、不置 guide_met）；
##    组 0→1 自动显示改由 F 直接交付成功 emit 的 mushroom_delivered 驱动（见 4）。
## 4) 组 0→1 自动显示（F 直接交付触发）：范围内 → 自动显示组 1 第 1 句（气泡当前状态；headless 下投影内容
##    安全隐藏但逻辑 active 保留；真实窗口背对只投影隐藏由真实窗口验收）；不在范围（直接交付）/被暂停面板挡住 →
##    不显示只亮「!」，回来/关闭后不自动显示，按 E 才显示；只卖核心/作物不触发；已在组 1 再卖蘑菇不重复、
##    不重置当前句；guide_met / guide_auto_shown 不变；卖蘑菇置 guide_mushroom_delivered + 信号，核心/作物不置。
## 5) F 新规则（真实 Player + PlayerTool + GuideNPC）：阿豆 ≤2.8m 内直接交付选中物品（不暂停/不改鼠标/不开面板、
##    无旧一次卖光）；空槽/不可交付 toast 原文；不在范围无动作/无提示/不施肥；
##    在地块旁不施肥（左键才施肥）；附近有掉落物/成熟作物也按与阿豆距离交付（不要求阿豆是最近对象）；
##    地块/掉落物不受影响；GuideNPC.deliver() 旧入口不存在；secondary_interact 直接交付（自身不检查距离）；
##    暂停/面板打开时 F 不生效。
## 6) 阶段 4 全流程（D-026）：BossPlot 击败后不弹结算、boss_defeated、run_active=false 停表、「!」亮、新 toast、
##    恰好掉 1 个 boss_core（value=-1/ammo=-1）；交付前 E 只显示/轮播最后一句（按 E 继续 ▸）绝不结算；
##    F 交付 boss_core → 立即 ResultPanel.open（boss_result_shown、! 熄灭、组 4 已读、不折金币、无金币 toast）；
##    ESC 后可 E 重看最后一句（按 E 结算 ▸）再 E 重开；结算前未看最后一句也可直接 F 交付；ResultPanel 缺失时
##    只 toast 不消耗；F 距离/暂停/面板保护；死亡仍即时失败面板；DevTools --result/--guide-group=4 调试路径保留。
## 7) 自动售货机解锁：南瓜种子←基础核心、霸主种子←强化核心；锁定时 buy_item 拒绝且不扣钱；ShopPanel 锁定
##    按钮 disabled + 灰显 + 条件提示原文，解锁后恢复可买；卖核心不重锁；reset 重锁；草叉/喷壶 20 金始终可买；
##    步枪 300 金 + 1 基础核心（物品栏内）仍成立。
## 8) DevTools 新参数守卫：--grant-items/--select-slot/--drop-item/--deliver-item 存在并可用；--fertilize/
##    -Fertilize 已删除；--guide-group 只置标记不自动冒泡；--ritual 走新物品流程（静态断言无旧 E/F 流程）；
##    无 --shot 零副作用（process 关闭、不应用覆盖）；--tutorial/--shot 自动首显抑制/强制语义不变。
## 9) 术语/清理静态扫描：现行生产脚本（非注释代码行）、场景、活跃测试（不得 preload/load 已删除面板）与现行文档
##    （README + docs/{TECH_SPEC,HANDOFF,NEXT_SESSION_PROMPT,VS_PLAN,ARCH_LAYERS,ASSET_LIST,ENVIRONMENT_SLOTS} +
##    Assets/Licenses/CREDITS.md）不再残留旧 Tab/旧交付面板/旧 API/旧 HUD/旧提示；现行文档中旧称仅允许出现在
##    含 `D-025`/`D-026`/`D-027`/`D-028`（或 `历史标注`/`历史说明`/`旧称对照`）的行（整行/表格行级别），其余行必须为现行玩法；
##    DECISIONS 旧条目、docs/audits、ART_BIBLE/ART_PIPELINE（旧截图说明）不扫描。
##    InventoryPanel 场景/脚本/uid 不存在；Level01 无 InventoryPanel；无 inventory_panel 组；HUD 无旧节点/旧 API；
##    InputMap 新动作（hotbar_1..5、drop_item=Q、deliver=F、tool_use、interact、restart）且旧动作/ Tab 全部移除；
##    RunState 旧 API/旧字段不存在；GuideNPC.deliver()/InteractionComponent.try_secondary_interact 不存在。
##
## 稳定性：自包含实例化 HUD / SpeechBubble / ResultPanel / ShopPanel（不再实例化已删除的 InventoryPanel）；
## 不依赖 Level01 真实相机投影（headless 下内层投影恒隐藏，逻辑可见用 npc.is_bubble_visible()/bubble.visible；
## 真实窗口背对阿豆只投影隐藏由真实窗口验收覆盖）。自动首显测试显式 allow_headless_auto_open=true + 短 delay。
## 旧称（旧核心/旧商店/旧水壶/旧 Tab/旧交付面板/旧 API 等）用拼接构造，避免本测试源码自身出现旧玩法文案；
## 扫描“生产脚本/现行文档/活跃测试”时用同一份拼接后的术语清单。
## 随机性控制：只用固定价值（20/45/108/324 等）与真实 API，不依赖随机掉落。
## 完整物品栏/商店/拾取/使用/丢弃细节见 m5_inventory_test / m5_hud_test / m3_* / m4_* 测试。

const TUTORIAL_SCRIPT := preload("res://Scripts/systems/TutorialDialogue.gd")
const GUIDE_SCENE := preload("res://Scenes/Props/GuideNPC.tscn")
const LEVEL_SCENE := preload("res://Scenes/World/Level01.tscn")
const MUSHROOM_SCENE := preload("res://Scenes/Props/Mushroom.tscn")
const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
const SHOP_SCENE := preload("res://Scenes/UI/ShopPanel.tscn")
const SHOP_TERMINAL_SCENE := preload("res://Scenes/Props/ShopTerminal.tscn")
const RESULT_SCENE := preload("res://Scenes/UI/ResultPanel.tscn")
const BUBBLE_SCENE := preload("res://Scenes/UI/SpeechBubble.tscn")
const PLOT_SCENE := preload("res://Scenes/Props/Plot.tscn")
const BOSS_PLOT_SCENE := preload("res://Scenes/Props/BossPlot.tscn")
const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const ITEM_PICKUP_SCENE := preload("res://Scenes/Props/ItemPickup.tscn")

## ---- 旧称/旧 API：拼接构造（避免本测试源码自身出现旧玩法文案；扫描生产代码/场景/现行文档/活跃测试时使用） ----
const OLD_INVENTORY_PANEL := "Inventory" + "Panel"
const OLD_INVENTORY_GROUP := "inventory" + "_panel"
const OLD_INVENTORY_SCENE_PATH := "res://Scenes/UI/Inventory" + "Panel.tscn"
const OLD_INVENTORY_SCRIPT_PATH := "res://Scripts/ui/Inventory" + "Panel.gd"
const OLD_DIALOGUE_PANEL := "Dialogue" + "Panel"
const OLD_DIALOGUE_GROUP := "dialogue" + "_panel"
const OLD_RECYCLE_STATION := "Recycle" + "Station"
const OLD_CORE := "普通" + "核心"
const OLD_WATERING := "水壶"
const OLD_SHOP := "商店"
const OLD_TAB := "Tab"
const OLD_TAB_HINT := "Tab 物品" + "栏"
const OLD_FERTILIZE_HINT := "按 F 施" + "肥"
const OLD_FERTILIZE_SHORT := "F 施" + "肥"
const OLD_Q_SEED_HINT := "按Q切换" + "种子"
const OLD_Q_SEED_HINT_SPACED := "按 Q 切换" + "种子"
const OLD_F_DELIVER_CORE := "按 F 交付核心" + "/蘑菇"
const OLD_DELIVERY_CORE := "交付核心" + "/蘑菇"
const OLD_OPEN_DELIVERY := "打开交付" + "面板"
const OLD_OPEN_DELIVERY_F := "按 F 打开交付" + "面板"
const OLD_DELIVERY_PANEL := "交付" + "面板"
## 旧交付面板标题（带引号）；不带引号的「交付给阿豆」是现行自然表述，允许
const OLD_DELIVERY_TO_BRACKET := "「交付给" + "阿豆」"
const OLD_DELIVERY_ITEM_WORD := "交付" + "物品"
const OLD_DELIVERY_MODE := "交付" + "模式"
const OLD_INV_VIEW_WORD := "物品栏" + "面板"
const OLD_CHECKBOX := "勾" + "选"
const OLD_SELECT_ALL := "全" + "选"
const OLD_CONFIRM_DELIVER := "确认交" + "付"
const OLD_NO_GOODS_TOAST := "无货 " + "toast"
const OLD_E_PLANT := "按 E 种" + "下"
const OLD_E_COPLANT := "按 E 套" + "种"
const OLD_E_FEED := "按 E 投" + "喂"
const OLD_E_GATHER := "按 E 采" + "集"
const OLD_E_GATHER_KEY := "E 键采" + "集"
const OLD_E_DELIVER := "按 E 交" + "付"
const OLD_TOOLBAR_NODE := "Tool" + "Bar"
const OLD_SEEDBAR_NODE := "Seed" + "Bar"
const OLD_SEEDSLOT_NODE := "Seed" + "Slot"
const OLD_SEEDHINT_NODE := "Seed" + "Hint"
const OLD_SEEDINFO_NODE := "Seed" + "Info"
const OLD_TOOLSLOT_NODE := "Tool" + "Slot"
const OLD_TOOL_HINT_WORD := "工具快捷" + "栏"
const OLD_TOOL_HINT_WORD2 := "工具" + "栏"
const OLD_SEEDBAR_HINT_WORD := "单槽种子" + "栏"
const OLD_SEEDBAR_WORD := "种子" + "栏"
const OLD_SEEDINFO_LINE := "种子信息" + "行"
const OLD_SEEDINFO_TEXT := "种子信息" + "文本"
const OLD_SEED_STOCK_WORD := "种子" + "库存"
const OLD_CORE_STOCK_WORD := "核心" + "库存"
const OLD_FERT_COUNT_WORD := "肥料" + "计数"
const OLD_SWITCH_TOOL := "切换" + "工具"
const OLD_SWITCH_SEED := "切换" + "种子"
const OLD_HOTBAR_1_4 := "hotbar_1..4"
## D-033 旧文案/旧肥料规则/旧核心落点（生产脚本与场景扫描；现行文档历史条目不扫这些，避免改动 D-031 记录）
const OLD_D033_SHOP_PITCHFORK := "反正是用来对付" + "作物的"
const OLD_D033_SHOP_PISTOL := "枪有" + "准又快"
const OLD_D033_WATER_SUCCESS := "浇水 +1 " + "格"
const OLD_D033_FERT_SUCCESS := "施肥 +15 " + "品质"
const OLD_D033_FERT_MAX := "每株最多 2 " + "次"
const OLD_D033_FERT_CONST := "FERTILIZE_" + "BONUS"
const OLD_D033_BOSS_DROP_FN := "_find_boss_core" + "_drop_position"
const OLD_D033_CORE_CENTER := "core.global_position = global_position + Vector3(0.0, 0.35, 0.0)"
## 旧输入动作在 .gd 代码里以带引号的字符串出现（避免误伤新方法 fertilize_crop/crop.fertilize/Lab inventory 英文）
const OLD_ACTION_QUOTED_INVENTORY := "\"inventory\""
const OLD_ACTION_QUOTED_FERTILIZE := "\"fertilize\""
const OLD_ACTION_QUOTED_SEED_CYCLE := "\"seed_cycle\""

## 旧玩法文案字面量（现行文档扫描用；`交付物品` 另有「可交付物品」前缀例外）
const DOC_OLD_LITERALS: Array = [
	OLD_INVENTORY_PANEL, OLD_INVENTORY_GROUP, OLD_DIALOGUE_PANEL, OLD_DIALOGUE_GROUP, OLD_RECYCLE_STATION, "回收站",
	OLD_TOOLBAR_NODE, OLD_SEEDBAR_NODE, OLD_SEEDSLOT_NODE, OLD_SEEDHINT_NODE, OLD_SEEDINFO_NODE, OLD_TOOLSLOT_NODE,
	OLD_TAB, OLD_TAB_HINT, OLD_FERTILIZE_HINT, OLD_FERTILIZE_SHORT, OLD_Q_SEED_HINT, OLD_Q_SEED_HINT_SPACED,
	OLD_F_DELIVER_CORE, OLD_DELIVERY_CORE, OLD_OPEN_DELIVERY, OLD_OPEN_DELIVERY_F, OLD_DELIVERY_PANEL,
	OLD_DELIVERY_TO_BRACKET, OLD_DELIVERY_ITEM_WORD, OLD_DELIVERY_MODE, OLD_INV_VIEW_WORD,
	OLD_CHECKBOX, OLD_SELECT_ALL, OLD_CONFIRM_DELIVER, OLD_NO_GOODS_TOAST,
	OLD_E_PLANT, OLD_E_COPLANT, OLD_E_FEED, OLD_E_GATHER, OLD_E_GATHER_KEY, OLD_E_DELIVER,
	OLD_TOOL_HINT_WORD, OLD_TOOL_HINT_WORD2, OLD_SEEDBAR_HINT_WORD, OLD_SEEDBAR_WORD,
	OLD_SEEDINFO_LINE, OLD_SEEDINFO_TEXT, OLD_SEED_STOCK_WORD, OLD_CORE_STOCK_WORD, OLD_FERT_COUNT_WORD,
	OLD_SWITCH_TOOL, OLD_SWITCH_SEED, OLD_HOTBAR_1_4,
	OLD_CORE, OLD_WATERING, OLD_SHOP,
]

## 旧 API/旧字段/旧动作 token（按标识符边界匹配：deliver_selected 不误伤 deliver_selected_item；
## fertilize 不误伤 fertilize_crop；deliver() 不误伤 debug_deliver()；inventory 不误伤 inventory_changed）
const OLD_API_TOKENS: Array = [
	"deliver_selected", "deliver_cores_and_mushrooms", "sell_mushrooms", "recycle_cores", "recycle_elite_cores",
	"add_core", "add_elite_core", "consume_core", "consume_elite_core", "consume_fertilizer", "add_mushroom",
	"core_values", "elite_core_values", "mushroom_count", "seed_stock", "selected_seed_id", "owned_tools",
	"current_tool_id", "current_tool_name", "fertilizer_count", "selected_crop", "mushroom_total_gold",
	"core_total_gold", "elite_core_total_gold", "TOOL_SLOTS", "SEED_ORDER", "TOOL_NAMES",
	"seed_changed", "tools_changed", "seed_count", "core_count", "elite_core_count",
	"consume_seed", "cycle_seed", "select_seed", "select_tool", "select_tool_by_id",
	"get_tool_slot_state", "get_seed_slot_state", "get_seed_info_text",
	"seed_cycle", "fertilize", "inventory", "open_deliver", "open_view", "try_secondary_interact",
	"deliver()", "debug_fertilize", "_auto_fertilize",
]

## 生产脚本/场景扫描用清单（.gd 只扫非注释代码行；.tscn 全行）。
## 代码里旧输入动作只认带引号的 "inventory"/"fertilize"/"seed_cycle"（新代码有 fertilize()/fertilize_crop/inventory_changed 等合法词）；
## `deliver()`/`try_secondary_interact`/旧字段仍按 token 查；ToolBar/SeedBar 等旧节点名禁止。
const CODE_OLD_LITERALS: Array = [
	OLD_INVENTORY_PANEL, OLD_INVENTORY_GROUP, OLD_DIALOGUE_PANEL, OLD_DIALOGUE_GROUP, OLD_RECYCLE_STATION, "回收站",
	OLD_TOOLBAR_NODE, OLD_SEEDBAR_NODE, OLD_SEEDSLOT_NODE, OLD_SEEDHINT_NODE, OLD_SEEDINFO_NODE, OLD_TOOLSLOT_NODE,
	OLD_TAB_HINT, OLD_FERTILIZE_HINT, OLD_FERTILIZE_SHORT, OLD_Q_SEED_HINT, OLD_Q_SEED_HINT_SPACED,
	OLD_F_DELIVER_CORE, OLD_DELIVERY_CORE, OLD_OPEN_DELIVERY, OLD_OPEN_DELIVERY_F, OLD_DELIVERY_PANEL,
	OLD_DELIVERY_TO_BRACKET, OLD_DELIVERY_ITEM_WORD, OLD_DELIVERY_MODE, OLD_INV_VIEW_WORD,
	OLD_CHECKBOX, OLD_SELECT_ALL, OLD_CONFIRM_DELIVER, OLD_NO_GOODS_TOAST,
	OLD_E_PLANT, OLD_E_COPLANT, OLD_E_FEED, OLD_E_GATHER, OLD_E_GATHER_KEY, OLD_E_DELIVER,
	OLD_ACTION_QUOTED_INVENTORY, OLD_ACTION_QUOTED_FERTILIZE, OLD_ACTION_QUOTED_SEED_CYCLE,
	OLD_CORE, OLD_WATERING, OLD_SHOP,
]
const CODE_OLD_TOKENS: Array = [
	"deliver_selected", "deliver_cores_and_mushrooms", "sell_mushrooms", "recycle_cores", "recycle_elite_cores",
	"add_core", "add_elite_core", "consume_core", "consume_elite_core", "consume_fertilizer", "add_mushroom",
	"core_values", "elite_core_values", "mushroom_count", "seed_stock", "selected_seed_id", "owned_tools",
	"current_tool_id", "current_tool_name", "fertilizer_count", "selected_crop", "mushroom_total_gold",
	"core_total_gold", "elite_core_total_gold", "TOOL_SLOTS", "SEED_ORDER", "TOOL_NAMES",
	"seed_changed", "tools_changed", "seed_count", "core_count", "elite_core_count",
	"consume_seed", "cycle_seed", "select_seed", "select_tool", "select_tool_by_id",
	"get_tool_slot_state", "get_seed_slot_state", "get_seed_info_text",
	"seed_cycle", "open_deliver", "open_view", "try_secondary_interact",
	"deliver()", "debug_fertilize", "_auto_fertilize", OLD_HOTBAR_1_4,
	OLD_D033_SHOP_PITCHFORK, OLD_D033_SHOP_PISTOL, OLD_D033_WATER_SUCCESS, OLD_D033_FERT_SUCCESS,
	OLD_D033_FERT_MAX, OLD_D033_FERT_CONST, OLD_D033_BOSS_DROP_FN, OLD_D033_CORE_CENTER,
]

## 现行文档扫描（9 个文件；CREDITS 位于 Assets/Licenses/）
const CURRENT_DOC_PATHS: Array = [
	"res://README.md",
	"res://docs/TECH_SPEC.md",
	"res://docs/HANDOFF.md",
	"res://docs/NEXT_SESSION_PROMPT.md",
	"res://docs/VS_PLAN.md",
	"res://docs/ARCH_LAYERS.md",
	"res://docs/ASSET_LIST.md",
	"res://docs/ENVIRONMENT_SLOTS.md",
	"res://Assets/Licenses/CREDITS.md",
]
## 现行文档中允许出现旧称的行：必须显式带以下标记之一（D-025~D-036 取代/历史标注）；表格行同样按整行判定
const HISTORY_MARKERS: Array = ["D-025", "D-026", "D-027", "D-028", "D-029", "D-030", "D-031", "D-032", "D-033", "D-034", "D-035", "D-036", "D-037", "历史标注", "历史说明", "旧称对照"]
const HISTORY_MARKER_DOC := "该行须含 D-025 / D-026 / D-027 / D-028 / D-029 / D-030 / D-031 / D-032 / D-033 / D-034 / D-035 / D-036 / D-037 / 历史标注 / 历史说明 / 旧称对照 之一"

## 5 组组名（与 D-023/D-025 一致）
const EXPECTED_GROUP_NAMES: Array = [
	"阶段 1「落地」· 初见",
	"阶段 1「落地」· 交付蘑菇后",
	"阶段 2「变异与套种」",
	"阶段 3「霸主计划」",
	"阶段 4「通关后」",
]

## 逐句关键短语（不写死全部整句）：KEY_PHRASES[组][句] = 该句必须包含的关键短语。
## D-031：5 组 16 句（4/5/3/3/1）关键短语；组 0 第 3 句含 蘑菇/钱/自动售货机/种子；
## 组 1 第 2 句含 胡萝卜种子/喷壶/浇水/停止生长；不新增全部句子的逐字锁定。
const KEY_PHRASES: Array = [
	[
		["咳……船员！", "我是阿豆", "坠毁", "能源"],
		["特殊的环境", "不及时收割", "变异", "收集能源"],
		["蘑菇", "钱", "自动售货机", "种子"],
		["防身", "草叉"],
	],
	[
		["自动售货机", "胡萝卜种子"],
		["胡萝卜种子", "喷壶", "浇水", "停止生长"],
		["施肥", "每株作物只能施一次", "多卖 30 金"],
		["害虫", "武器", "杀死", "停止生长"],
		["胡萝卜成熟", "直接收获", "变异", "击败"],
	],
	[
		["就是这个", "基础核心", "能源", "还不够"],
		["自动售货机", "南瓜种子", "不会变异", "同一块地", "先种南瓜", "再种胡萝卜"],
		["核心", "升级", "武器"],
	],
	[
		["远超基础核心", "能量", "不够"],
		["霸主种子", "解锁", "极度危险"],
		["霸主种子", "浇水", "施肥", "强化核心", "激活"],
	],
	[
		["干得漂亮", "能源够了", "回家"],
	],
]

## D-031 新改的两句（逐字；其余句子由关键短语/首尾断言覆盖）
const D031_G0_LINE3 := "先去采点蘑菇给我，我给你钱之后，可以去自动售货机换种子种地。"
const D031_G1_LINE2 := "种下胡萝卜种子后，需要用喷壶给它浇水。如果不这么做，它会停止生长。"
## D-033 新改的组 1 第 3 句（逐字）
const D033_G1_LINE3 := "也可以给它施肥，每株作物只能施一次，收获后能多卖 30 金。"
## 新 HUD 基础操作行（逐字）
const HUD_CONTROLS_TEXT := "WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付"
const PROMPT_NORMAL_TEXT := "按 E 与阿豆对话 · 按 F 交付选中物品"
const PROMPT_CONTINUE_TEXT := "按 E 继续 · 按 F 交付选中物品"
const PROMPT_SETTLE_TEXT := "按 E 结算 · 按 F 交付选中物品"
const DELIVER_EMPTY_TOAST_TEXT := "请先选中要交付的物品（1-5 选择物品栏）"
const DELIVER_NOT_DELIVERABLE_TEXT := "%s 不能交给阿豆（可交付：基础核心、强化核心、蘑菇、胡萝卜、南瓜、霸主核心）"
## D-026：击败 toast / 组 4 交付前提示 / 结算面板缺失提示（逐字）
const BOSS_DEFEATED_TOAST_TEXT := "霸主南瓜被击败！能源够了 —— 拾取霸主核心，回阿豆那里按 F 交付"
const BOSS_CORE_ITEM_ID := "boss_core"
const BOSS_CORE_NAME := "霸主核心"
const HINT_CONTINUE_TEXT := "按 E 继续 ▸"
const HINT_SETTLE_TEXT := "按 E 结算 ▸"
const RESULT_PANEL_MISSING_TOAST_TEXT := "结算面板未加载（场景缺少 ResultPanel）"

var _failed: bool = false
var _ok_count: int = 0
var _fail_count: int = 0
var _hud: Node = null
var _bubble: Node = null
var _result: Node = null
var _shop: Node = null
var _mushroom_signals: int = 0


func _ready() -> void:
	# 自包含 UI 夹具（顺序：HUD → 气泡 → 结算 → 自动售货机；已删除的 InventoryPanel 不再实例化）
	_hud = HUD_SCENE.instantiate()
	add_child(_hud)
	_bubble = BUBBLE_SCENE.instantiate()
	add_child(_bubble)
	_result = RESULT_SCENE.instantiate()
	add_child(_result)
	_shop = SHOP_SCENE.instantiate()
	add_child(_shop)
	await get_tree().process_frame

	_reset_state(false, false)
	_expect_bool("fixture: HUD in hud group", _hud.is_in_group("hud"), true)
	_expect_bool("fixture: bubble in speech_bubble group", _bubble.is_in_group("speech_bubble"), true)
	_expect_bool("fixture: result in result_panel group", _result.is_in_group("result_panel"), true)
	_expect_bool("fixture: shop in shop_panel group", _shop.is_in_group("shop_panel"), true)
	_expect_bool("fixture: no inventory_panel group nodes (panel removed)", get_tree().get_nodes_in_group(OLD_INVENTORY_GROUP).is_empty(), true)

	# 1) 数据
	_test_dialogue_data()
	# 2) 触发 / 组选择 / 已读 / reset
	_test_group_selection_and_unread()
	# 3a) 气泡结构 + 只读 API
	_test_speech_bubble_structure()
	# 8) DevTools：自动显示保护开关 + 新参数/守卫
	_test_devtools_flags()
	_test_devtools_debug_args()
	await _test_devtools_d030()
	# 7) 自动售货机解锁（状态 + UI）
	_test_shop_unlock()
	# 9) 术语/清理静态扫描 + 渲染文本
	_test_terms_and_static_scan()
	# 9) 清理（文件/Level01/HUD 旧节点/旧 API）
	_test_cleanup_static()
	# 3b) 气泡交互（E 规则 / 范围 / 面板 / 「!」）
	await _test_bubble_interaction()
	# 3c) 自动首显
	await _test_auto_show()
	# 4) 组 0→1 自动显示（F 直接交付触发）
	await _test_group1_auto_show()
	# 6) 阶段 4 全流程
	await _test_phase4_flow()
	# 5) 回归：Level01 / 蘑菇提示 / InputMap / 旧 API / HUD
	await _test_regression_and_legacy()
	# 5) F 新规则（真实 Player + PlayerTool）
	await _test_f_rules()

	await _cleanup()
	print("[m5_tutorial_test] frames_used=%d" % Engine.get_process_frames())
	print("[m5_tutorial_test] OK=%d FAIL=%d" % [_ok_count, _fail_count])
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

	var expected_counts := [4, 5, 3, 3, 1]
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
	_expect_int("16 distinct sentences", seen_lines.size(), 16)

	# D-031 新改的两句逐字（其余 14 句按关键短语 + 少量首尾）
	_expect_str("D-031 group 0 sentence 3 exact", TutorialDialogue.get_sentence(0, 2), D031_G0_LINE3)
	_expect_str("D-031 group 1 sentence 2 exact", TutorialDialogue.get_sentence(1, 1), D031_G1_LINE2)
	_expect_str("D-033 group 1 sentence 3 exact", TutorialDialogue.get_sentence(1, 2), D033_G1_LINE3)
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
	_expect_bool("group 1 watering line ends with 它会停止生长。", line_1_2.ends_with("它会停止生长。"), true)
	var line_0_4 := TutorialDialogue.get_sentence(0, 3)
	_expect_bool("D-031 group 0 closing line mentions 防身/草叉", line_0_4.contains("防身") and line_0_4.contains("草叉"), true)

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
	_expect_int("group sentences returns a copy", TutorialDialogue.get_sentence_count(0), 4)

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

	# 无基础操作教学（D-025：台词不含 WASD/E/F/Q/Tab/左键/物品栏 等基础操作键名；旧「按 F 施肥」已删除）
	for forbidden in ["WASD", "Shift", "Space", "Tab", "物品栏", "左键", "右键", "ESC", "R 重开", "1-4", "1-5", "按 E", "E 键", "F 键", "Q 键", "按 Q", "按 F", "鼠标", "空格", "回车", "对话面板", OLD_DELIVERY_ITEM_WORD, "主题菜单", "下一页", OLD_DELIVERY_PANEL, OLD_FERTILIZE_HINT, OLD_FERTILIZE_SHORT]:
		_expect_bool("dialogue does not teach basic control / old F instruction: " + str(forbidden), not all_lines.contains(str(forbidden)), true)

	# 无旧术语 / 旧设定 / 菜单残留
	for old_term in [OLD_CORE, OLD_WATERING, OLD_SHOP, "回收站", "跃迁核心", "拽落", "吞了", "瓜豆号", "霸主南瓜", "再见", OLD_F_DELIVER_CORE, OLD_DELIVERY_CORE, OLD_INVENTORY_PANEL]:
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
	_expect_contains("group 0 mentions 收集能源", g0, "收集能源")
	_expect_contains("group 0 mentions 变异", g0, "变异")
	_expect_contains("group 0 mentions 蘑菇", g0, "蘑菇")
	_expect_contains("group 0 mentions 自动售货机", g0, "自动售货机")
	_expect_contains("group 0 final line mentions 草叉", TutorialDialogue.get_sentence(0, 3), "草叉")
	_expect_contains("group 1 mentions 自动售货机", g1, "自动售货机")
	_expect_contains("group 1 mentions 胡萝卜种子", g1, "胡萝卜种子")
	_expect_contains("group 1 mentions 喷壶", g1, "喷壶")
	_expect_contains("group 1 mentions 浇水", g1, "浇水")
	_expect_contains("group 1 mentions 停止生长", g1, "停止生长")
	_expect_contains("group 1 mentions 施肥", g1, "施肥")
	_expect_contains("D-033 group 1 mentions 每株作物只能施一次", g1, "每株作物只能施一次")
	_expect_contains("D-033 group 1 mentions 多卖 30 金", g1, "多卖 30 金")
	_expect_bool("D-033 group 1 drops old fertilize-quality wording", not g1.contains("提高它的品质") and not g1.contains("这样能卖更多钱"), true)
	_expect_contains("group 1 mentions 害虫", g1, "害虫")
	_expect_contains("group 1 mentions 武器", g1, "武器")
	_expect_bool("group 1 drops old F-fertilize wording", not g1.contains(OLD_FERTILIZE_HINT) and not g1.contains("按 F"), true)
	_expect_contains("group 1 mentions 变异", g1, "变异")
	_expect_contains("group 2 mentions 基础核心能源", g2, "基础核心")
	_expect_contains("group 2 mentions 还不够", g2, "还不够")
	_expect_contains("group 2 mentions 南瓜种子", g2, "南瓜种子")
	_expect_contains("group 2 mentions 解锁", g2, "解锁")
	_expect_contains("group 2 mentions 同一块地", g2, "同一块地")
	_expect_contains("group 2 mentions 武器", g2, "武器")
	_expect_contains("group 3 mentions 基础核心", g3, "基础核心")
	_expect_contains("group 3 mentions 强化核心", g3, "强化核心")
	_expect_contains("group 3 mentions 霸主种子解锁", g3, "霸主种子解锁")
	_expect_contains("group 3 mentions 极度危险", g3, "极度危险")
	_expect_contains("group 3 mentions 激活", g3, "激活")
	_expect_contains("group 4 mentions 能源够了", g4, "能源够了")
	_expect_contains("group 4 mentions 回家", g4, "回家")

	# 旧机制/API 已删除；无“交付物品”菜单 / 旧交付面板文案
	var td_source := FileAccess.get_file_as_string("res://Scripts/systems/TutorialDialogue.gd")
	var stale_api: Array[String] = []
	for marker in ["func get_topic_ids", "func get_topic_title", "func get_pages", "func is_action_topic", "func has_topic", "func get_opening_pages", "func next_step_text", "func get_vars", "func select_topic", "func advance", "func back_to_menu"]:
		if td_source.contains(marker):
			stale_api.append(marker)
	_expect_bool("TutorialDialogue old topic/opening/next_step API removed", stale_api.is_empty(), true)
	for marker in stale_api:
		print("[m5_tutorial_test]   stale API: " + marker)
	_expect_bool("TutorialDialogue source has no old delivery menu wording", not _line_has_term(td_source, OLD_DELIVERY_ITEM_WORD), true)
	_expect_bool("TutorialDialogue source has no old F-fertilize / F-key wording", not td_source.contains(OLD_FERTILIZE_HINT) and not td_source.contains("按 F") and not td_source.contains(OLD_FERTILIZE_SHORT), true)
	_expect_bool("TutorialDialogue source has no old core/shop/watering terms", not td_source.contains(OLD_CORE) and not td_source.contains(OLD_SHOP) and not td_source.contains(OLD_WATERING), true)
	_expect_bool("TutorialDialogue source has no old panel/tab wording", not td_source.contains(OLD_INVENTORY_PANEL) and not td_source.contains(OLD_DELIVERY_PANEL) and not td_source.contains(OLD_TAB_HINT), true)
	_expect_bool("group names/lines have no 交付物品", not _join(TutorialDialogue.GROUP_NAMES).contains(OLD_DELIVERY_ITEM_WORD) and not _line_has_term(all_lines, OLD_DELIVERY_ITEM_WORD), true)


# ================================================================ 2) 触发 / 组选择 / 已读 / reset 语义

func _test_group_selection_and_unread() -> void:
	_reset_state(false, false)
	_mushroom_signals = 0
	if not RunState.mushroom_delivered.is_connected(_on_mushroom_signal):
		RunState.mushroom_delivered.connect(_on_mushroom_signal)

	# 初值
	_expect_int("fresh group 0", RunState.get_guide_group(), 0)
	_expect_bool("fresh guide_mushroom_delivered false", RunState.guide_mushroom_delivered, false)
	_expect_bool("fresh guide_base_core_obtained false", RunState.guide_base_core_obtained, false)
	_expect_bool("fresh guide_elite_core_obtained false", RunState.guide_elite_core_obtained, false)
	_expect_bool("fresh boss_defeated false", RunState.boss_defeated, false)
	_expect_bool("fresh boss_result_shown false", RunState.boss_result_shown, false)
	_expect_int("fresh guide_group_seen 0", RunState.guide_group_seen, 0)
	_expect_int("fresh selected slot 0", RunState.get_selected_slot(), 0)
	_expect_bool("fresh has free slot", RunState.has_free_slot(), true)
	for slot_index in range(5):
		_expect_bool("fresh slot %d empty" % (slot_index + 1), RunState.get_slot(slot_index).is_empty(), true)
	_expect_int("fresh gold 0", RunState.gold, 0)

	# 空槽交付：失败且不 emit 蘑菇信号、不改数据
	var result: Dictionary = RunState.deliver_selected_item()
	_expect_bool("deliver empty slot ok false", bool(result.get("ok", true)), false)
	_expect_str("deliver empty slot reason empty", str(result.get("reason", "")), "empty")
	_expect_int("deliver empty slot emits no mushroom signal", _mushroom_signals, 0)
	_expect_int("deliver empty slot keeps gold 0", RunState.gold, 0)
	_expect_bool("deliver empty slot keeps flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("deliver empty slot keeps group 0", RunState.get_guide_group(), 0)

	# 交付蘑菇：选中槽 → 入账 + 置标记 + emit mushroom_delivered + 自动选右侧非空槽
	RunState.select_slot(2)
	_expect_int("select empty slot 2 allowed", RunState.get_selected_slot(), 2)
	_expect_int("add mushroom slot 0", RunState.add_item("mushroom", 20), 0)
	_expect_int("add_item does not auto-select (selected still 2)", RunState.get_selected_slot(), 2)
	_expect_int("add carrot slot 1", RunState.add_item("carrot", 45), 1)
	RunState.select_slot(0)
	_expect_int("select mushroom slot 0", RunState.get_selected_slot(), 0)
	result = RunState.deliver_selected_item()
	_expect_bool("deliver mushroom ok", bool(result.get("ok", false)), true)
	_expect_str("deliver mushroom item_id", str(result.get("item_id", "")), "mushroom")
	_expect_str("deliver mushroom name", str(result.get("name", "")), "蘑菇")
	_expect_int("deliver mushroom value 20", int(result.get("value", -1)), 20)
	_expect_int("deliver mushroom gold_after 20", int(result.get("gold_after", -1)), 20)
	_expect_int("deliver mushroom gold 20", RunState.gold, 20)
	_expect_bool("first mushroom sets flag", RunState.guide_mushroom_delivered, true)
	_expect_int("first mushroom yields group 1", RunState.get_guide_group(), 1)
	_expect_int("mushroom delivery emits signal once", _mushroom_signals, 1)
	_expect_int("auto-select next non-empty slot 1 after mushroom", RunState.get_selected_slot(), 1)
	_expect_int("mushroom removed", RunState.get_item_count("mushroom"), 0)
	_expect_int("carrot kept", RunState.get_item_count("carrot"), 1)
	_expect_int("group seen untouched (0)", RunState.guide_group_seen, 0)

	# 继续交付作物：加金但不再 emit 蘑菇信号、不改组
	result = RunState.deliver_selected_item()
	_expect_bool("deliver carrot ok", bool(result.get("ok", false)), true)
	_expect_str("deliver carrot name", str(result.get("name", "")), "胡萝卜")
	_expect_int("deliver carrot value 45", int(result.get("value", -1)), 45)
	_expect_int("carrot delivery gold 65", RunState.gold, 65)
	_expect_int("carrot delivery emits no new mushroom signal", _mushroom_signals, 1)
	_expect_int("carrot delivery keeps group 1", RunState.get_guide_group(), 1)
	_expect_int("all empty keeps selected slot 1", RunState.get_selected_slot(), 1)

	# 只交付作物不触发组 1 / 不置蘑菇标记
	_reset_state(false, false)
	_expect_int("add carrot slot 0 (crop only)", RunState.add_item("carrot", 45), 0)
	result = RunState.deliver_selected_item()
	_expect_bool("crop-only delivery ok", bool(result.get("ok", false)), true)
	_expect_int("crop-only gold 45", RunState.gold, 45)
	_expect_bool("crop-only keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("crop-only keeps group 0", RunState.get_guide_group(), 0)
	_expect_int("crop-only emits no mushroom signal", _mushroom_signals, 1)

	# 只交付核心不触发组 1：基础核心入栏即组 2；交付后阶段/解锁不倒退
	_reset_state(false, false)
	_expect_int("add base core slot 0 (value default 150)", RunState.add_item("base_core"), 0)
	_expect_bool("add base core sets base flag", RunState.guide_base_core_obtained, true)
	_expect_int("base core default value 150", int(RunState.get_slot(0).get("value", -1)), 150)
	_expect_int("base core alone yields group 2", RunState.get_guide_group(), 2)
	_expect_bool("base core does not set mushroom flag", RunState.guide_mushroom_delivered, false)
	_expect_int("base core add emits no mushroom signal", _mushroom_signals, 1)
	_expect_int("find base core slot 0", RunState.find_item_slot("base_core"), 0)
	RunState.select_slot(RunState.find_item_slot("base_core"))
	result = RunState.deliver_selected_item()
	_expect_bool("deliver base core ok", bool(result.get("ok", false)), true)
	_expect_int("base core delivered value 150", int(result.get("value", -1)), 150)
	_expect_int("base core delivery gold 150", RunState.gold, 150)
	_expect_bool("base core delivery keeps base flag", RunState.guide_base_core_obtained, true)
	_expect_bool("base core delivery keeps mushroom flag false", RunState.guide_mushroom_delivered, false)
	_expect_int("base core delivery keeps group 2", RunState.get_guide_group(), 2)
	_expect_int("base core delivery emits no mushroom signal", _mushroom_signals, 1)
	_expect_bool("base core delivery unlocks pumpkin seed", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_int("base core removed after delivery", RunState.get_item_count("base_core"), 0)

	# 强化核心：入栏即组 3；只卖强化核心不倒退、不重锁
	_reset_state(false, false)
	_expect_int("add elite core slot 0 (value default 450)", RunState.add_item("elite_core"), 0)
	_expect_bool("add elite core sets elite flag", RunState.guide_elite_core_obtained, true)
	_expect_int("elite core default value 450", int(RunState.get_slot(0).get("value", -1)), 450)
	_expect_int("elite core alone yields group 3", RunState.get_guide_group(), 3)
	_expect_bool("elite alone keeps base flag false", RunState.guide_base_core_obtained, false)
	_expect_bool("elite core does not set mushroom flag", RunState.guide_mushroom_delivered, false)
	_expect_bool("elite core unlocks boss seed", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_bool("elite core keeps pumpkin seed locked without base", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	result = RunState.deliver_selected_item()
	_expect_bool("deliver elite core ok", bool(result.get("ok", false)), true)
	_expect_int("elite core delivered value 450", int(result.get("value", -1)), 450)
	_expect_int("elite delivery gold 450", RunState.gold, 450)
	_expect_bool("elite delivery keeps elite flag", RunState.guide_elite_core_obtained, true)
	_expect_int("elite delivery keeps group 3", RunState.get_guide_group(), 3)
	_expect_bool("elite delivery keeps boss seed unlocked", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("elite delivery emits no mushroom signal", _mushroom_signals, 1)
	_expect_int("no fallback group: group count still 5", TutorialDialogue.get_group_count(), 5)
	_expect_bool("group 3 sentence still present after selling elite core", TutorialDialogue.get_sentence(3, 0) != "", true)

	# 高组优先 / 不倒退（蘑菇 → 基础核心 → 强化核心 → Boss 击败）
	_reset_state(false, false)
	RunState.add_item("mushroom", 20)
	RunState.select_slot(0)
	RunState.deliver_selected_item()
	_expect_int("mushroom delivery -> group 1 (signal path)", RunState.get_guide_group(), 1)
	_expect_int("signal count 2 after second scenario", _mushroom_signals, 2)
	RunState.add_item("base_core", 108)
	_expect_int("mushroom + base -> group 2 (higher wins)", RunState.get_guide_group(), 2)
	RunState.add_item("elite_core", 324)
	_expect_int("+ elite -> group 3", RunState.get_guide_group(), 3)
	RunState.boss_defeated = true
	_expect_int("boss_defeated -> group 4", RunState.get_guide_group(), 4)
	RunState.boss_defeated = false
	_expect_int("clearing boss_defeated does not lose group 3", RunState.get_guide_group(), 3)
	_expect_str("group 4 sentence exists", TutorialDialogue.get_sentence(4, 0), "干得漂亮，船员！能源够了，我们可以回家了！")

	# 满格失败不置核心标记
	_reset_state(false, false)
	for index in range(5):
		_expect_int("fill slot %d with mushroom" % (index + 1), RunState.add_item("mushroom", 20), index)
	_expect_bool("inventory full", RunState.has_free_slot(), false)
	_expect_int("base core rejected when full", RunState.add_item("base_core", 108), -1)
	_expect_bool("rejected base core keeps flag false", RunState.guide_base_core_obtained, false)
	_expect_int("elite core rejected when full", RunState.add_item("elite_core", 324), -1)
	_expect_bool("rejected elite core keeps flag false", RunState.guide_elite_core_obtained, false)
	_expect_int("unknown item rejected", RunState.add_item("not_an_item"), -1)
	_expect_int("full inventory still group 0", RunState.get_guide_group(), 0)
	RunState.remove_item_at(4)
	_expect_int("base core accepted after freeing slot", RunState.add_item("base_core", 108), 4)
	_expect_bool("accepted base core sets flag", RunState.guide_base_core_obtained, true)
	_expect_int("base core accepted -> group 2", RunState.get_guide_group(), 2)

	# has_unread_guide_content / mark_guide_group_seen（新触发路径）
	_reset_state(false, false)
	_expect_bool("unread: fresh (not met) true", RunState.has_unread_guide_content(), true)
	RunState.mark_guide_group_seen()
	_expect_int("mark_guide_group_seen() at group 0 keeps 0", RunState.guide_group_seen, 0)
	_expect_bool("unread: still true while not met", RunState.has_unread_guide_content(), true)
	_reset_state(true, false)
	_expect_bool("unread: met + group 0 seen 0 => false", RunState.has_unread_guide_content(), false)
	RunState.add_item("mushroom", 20)
	RunState.select_slot(0)
	RunState.deliver_selected_item()
	_expect_int("unread scenario: mushroom delivery yields group 1", RunState.get_guide_group(), 1)
	_expect_bool("unread: group 1 > seen 0 => true", RunState.has_unread_guide_content(), true)
	RunState.mark_guide_group_seen()
	_expect_int("mark_guide_group_seen() marks current group 1", RunState.guide_group_seen, 1)
	_expect_bool("unread: group 1 seen => false", RunState.has_unread_guide_content(), false)
	RunState.mark_guide_group_seen(0)
	_expect_int("mark_guide_group_seen(0) never decreases", RunState.guide_group_seen, 1)
	RunState.add_item("base_core", 108)
	_expect_bool("unread: group 2 > seen 1 => true", RunState.has_unread_guide_content(), true)
	RunState.mark_guide_group_seen(2)
	_expect_bool("unread: group 2 seen => false", RunState.has_unread_guide_content(), false)
	RunState.add_item("elite_core", 324)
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
	RunState.guide_met = false
	RunState.boss_result_shown = true
	_expect_bool("unread: settlement shown extinguishes ! even if never met (D-026)", RunState.has_unread_guide_content(), false)
	RunState.boss_result_shown = false
	_expect_bool("unread: not met + result not shown keeps !", RunState.has_unread_guide_content(), true)

	# reset_run：重置阶段/已读/解锁/通关/物品栏/金币/HP；保留 guide_met / guide_auto_shown
	_reset_state(true, true)
	RunState.add_item("mushroom", 20)
	RunState.add_item("pistol")
	RunState.select_slot(4)
	RunState.guide_mushroom_delivered = true
	RunState.guide_base_core_obtained = true
	RunState.guide_elite_core_obtained = true
	RunState.boss_defeated = true
	RunState.boss_result_shown = true
	RunState.guide_group_seen = 4
	RunState.gold = 321
	RunState.damage(30)
	RunState.reset_run()
	_expect_int("reset clears guide_group_seen", RunState.guide_group_seen, 0)
	_expect_bool("reset clears guide_mushroom_delivered", RunState.guide_mushroom_delivered, false)
	_expect_bool("reset clears guide_base_core_obtained", RunState.guide_base_core_obtained, false)
	_expect_bool("reset clears guide_elite_core_obtained", RunState.guide_elite_core_obtained, false)
	_expect_bool("reset clears boss_defeated", RunState.boss_defeated, false)
	_expect_bool("reset clears boss_result_shown", RunState.boss_result_shown, false)
	_expect_int("reset returns to group 0", RunState.get_guide_group(), 0)
	_expect_int("reset clears inventory slots", RunState.get_item_count("mushroom") + RunState.get_item_count("pistol"), 0)
	_expect_int("reset resets selected slot 0", RunState.get_selected_slot(), 0)
	_expect_int("reset resets gold 0", RunState.gold, 0)
	_expect_int("reset resets HP 100", RunState.hp, 100)
	_expect_bool("reset restores run_active", RunState.run_active, true)
	_expect_bool("reset keeps guide_met true", RunState.guide_met, true)
	_expect_bool("reset keeps guide_auto_shown true", RunState.guide_auto_shown, true)
	_expect_bool("reset: met true => unread false at group 0", RunState.has_unread_guide_content(), false)
	_expect_bool("reset relocks pumpkin seed", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("reset relocks boss seed", RunState.is_shop_item_unlocked("boss_seed"), false)
	_reset_state(false, false)
	RunState.reset_run()
	_expect_bool("reset keeps guide_met false", RunState.guide_met, false)
	_expect_bool("reset keeps guide_auto_shown false", RunState.guide_auto_shown, false)
	_reset_state(true, false)
	RunState.reset_run()
	_expect_bool("reset keeps met=true/auto=false combination", RunState.guide_met and not RunState.guide_auto_shown, true)
	_reset_state(false, false)

	if RunState.mushroom_delivered.is_connected(_on_mushroom_signal):
		RunState.mushroom_delivered.disconnect(_on_mushroom_signal)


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


# ================================================================ 8a) DevTools：自动显示保护开关 + 新参数静态守卫

func _test_devtools_flags() -> void:
	var devtools := get_node_or_null("/root/DevTools")
	_expect_bool("devtools autoload exists", devtools != null, true)
	if devtools == null:
		return
	# 无 --shot 的运行：DevTools 保持零副作用（不应用覆盖、不帧触发；进程关闭）
	_expect_str("devtools no --shot: shot path empty", str(devtools.get("_shot_path")), "")
	_expect_bool("devtools no --shot: process disabled", devtools.is_processing(), false)
	_expect_int("devtools no --shot: frame counter untouched", int(devtools.get("_frame_count")), 0)
	_expect_bool("devtools no --shot: no grant ops queued", (devtools.get("_grant_ops") as Array).is_empty(), true)
	_expect_bool("devtools no --shot: no grant items queued", (devtools.get("_grant_items") as Array).is_empty(), true)
	_expect_bool("devtools no --shot: no seed grants queued", (devtools.get("_give_seeds") as Dictionary).is_empty(), true)
	_expect_bool("devtools no --shot: no tool grants queued", (devtools.get("_grant_tools") as Array).is_empty(), true)
	_expect_int("devtools no --shot: guide group not set", int(devtools.get("_guide_group")), -1)
	_expect_int("devtools no --shot: select slot not set", int(devtools.get("_select_slot")), 0)
	_expect_bool("devtools no --shot: auto deliver off", bool(devtools.get("_auto_deliver_item")), false)
	_expect_bool("devtools no --shot: auto drop off", bool(devtools.get("_auto_drop_item")), false)
	_expect_bool("devtools no --shot: auto ritual off", bool(devtools.get("_auto_ritual")), false)
	_expect_bool("devtools no --shot: auto use tool off", bool(devtools.get("_auto_use_tool")), false)
	# 静态：_ready 在无 --shot 时先 set_process(false)+return，之后才可能安排延迟覆盖（D-029 改为等待场景就绪）
	var src := FileAccess.get_file_as_string("res://Scripts/autoload/DevTools.gd")
	var no_shot_idx := src.find("if _shot_path.is_empty():")
	var stop_idx := src.find("set_process(false)")
	var apply_idx := src.find("call_deferred(\"_try_apply_pending_overrides\")")
	_expect_bool("DevTools source guards no-shot before applying any override", no_shot_idx >= 0 and stop_idx > no_shot_idx and apply_idx > stop_idx, true)
	if not (no_shot_idx >= 0 and stop_idx > no_shot_idx and apply_idx > stop_idx):
		print("[m5_tutorial_test]   devtools guard indexes: no_shot=%d stop=%d apply=%d" % [no_shot_idx, stop_idx, apply_idx])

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

	# D-029：菜单旁路/菜单打开参数（仅 --shot 生效；无 --shot 默认零副作用）
	_expect_bool("D-029 devtools is_shot_mode method", devtools.has_method("is_shot_mode"), true)
	_expect_bool("D-029 devtools should_skip_menu method", devtools.has_method("should_skip_menu"), true)
	_expect_bool("D-029 devtools no --shot: is_shot_mode false", bool(devtools.call("is_shot_mode")), false)
	_expect_bool("D-029 devtools no --shot: should_skip_menu false", bool(devtools.call("should_skip_menu")), false)
	_expect_bool("D-029 devtools no --shot: keep-menu default false", bool(devtools.get("_keep_menu")), false)
	_expect_str("D-029 devtools no --shot: open-menu default empty", str(devtools.get("_open_menu")), "")
	_expect_bool("D-029 devtools no --shot: pending overrides false", bool(devtools.get("_pending_overrides")), false)
	for marker in ["func is_shot_mode(", "func should_skip_menu(", "const KEEP_MENU_ARG := \"--keep-menu\"", "const OPEN_MENU_ARG := \"--open-menu=\"", "_open_pause_menu_panel(", "_frame_count == 8", "scene.is_in_group(\"main_menu\")", "_try_apply_pending_overrides"]:
		_expect_bool("D-029 DevTools source has " + marker, src.contains(marker), true)
	devtools.set("_shot_path", "res://Tests/_tmp/dummy.png")
	devtools.set("_keep_menu", false)
	_expect_bool("D-029 devtools shot mode true", bool(devtools.call("is_shot_mode")), true)
	_expect_bool("D-029 devtools shot without keep-menu skips menu", bool(devtools.call("should_skip_menu")), true)
	devtools.set("_keep_menu", true)
	_expect_bool("D-029 devtools shot with keep-menu keeps menu", bool(devtools.call("should_skip_menu")), false)
	devtools.set("_keep_menu", false)
	devtools.set("_shot_path", saved_shot)
	_expect_bool("D-029 devtools restored: not shot", bool(devtools.call("is_shot_mode")), bool(saved_shot != ""))

	# GuideNPC 场景默认配置（不自动冒泡、新提示逐字）
	var guide_probe := GUIDE_SCENE.instantiate()
	_expect_bool("GuideNPC scene default allows no headless auto-open", bool(guide_probe.get("allow_headless_auto_open")), false)
	_expect("GuideNPC scene default auto_open_delay 0.75", float(guide_probe.get("auto_open_delay")), 0.75, 0.001)
	_expect("GuideNPC scene default bubble_visible_range 3.6", float(guide_probe.get("bubble_visible_range")), 3.6, 0.001)
	_expect("GuideNPC scene default interaction_range 2.8", float(guide_probe.get("interaction_range")), 2.8, 0.001)
	_expect_str("GuideNPC scene prompt_text exact", str(guide_probe.get("prompt_text")), PROMPT_NORMAL_TEXT)
	var probe_anchor := guide_probe.get_node_or_null("BubbleAnchor") as Node3D
	_expect_bool("GuideNPC scene BubbleAnchor exists at y 2.3", probe_anchor != null and absf(probe_anchor.position.y - 2.3) <= 0.001, true)
	var probe_marker := guide_probe.get_node_or_null("Marker") as Label3D
	_expect_bool("GuideNPC scene Marker is Label3D with !", probe_marker != null and probe_marker.text == "!", true)
	guide_probe.free()


# ================================================================ 8b) DevTools：新参数（--grant-items/--select-slot/--drop-item/--deliver-item）与守卫

func _test_devtools_debug_args() -> void:
	var devtools := get_node_or_null("/root/DevTools")
	if devtools == null:
		_expect_bool("devtools autoload exists for debug args", false, true)
		return
	_expect_bool("devtools current_scene available for override path", get_tree().current_scene != null, true)
	var snapshot := _dev_snapshot(devtools)
	_dev_clear_grants(devtools)

	# ---- 静态：新参数常量/解析分支/守卫/帧触发；旧 --fertilize 删除；--ritual 新物品流程 ----
	var constants := _script_constants(devtools)
	_expect_str("DevTools GRANT_ITEMS_ARG constant", str(constants.get("GRANT_ITEMS_ARG", "")), "--grant-items=")
	_expect_str("DevTools SELECT_SLOT_ARG constant", str(constants.get("SELECT_SLOT_ARG", "")), "--select-slot=")
	_expect_str("DevTools DROP_ITEM_ARG constant", str(constants.get("DROP_ITEM_ARG", "")), "--drop-item")
	_expect_str("DevTools DELIVER_ITEM_ARG constant", str(constants.get("DELIVER_ITEM_ARG", "")), "--deliver-item")
	_expect_str("DevTools RITUAL_ARG constant", str(constants.get("RITUAL_ARG", "")), "--ritual")
	_expect_bool("DevTools has no FERTILIZE_ARG constant", not constants.has("FERTILIZE_ARG"), true)
	var src := FileAccess.get_file_as_string("res://Scripts/autoload/DevTools.gd")
	for marker in ["elif arg.begins_with(GRANT_ITEMS_ARG):", "elif arg == DROP_ITEM_ARG:", "elif arg == DELIVER_ITEM_ARG:", "elif arg.begins_with(SELECT_SLOT_ARG):"]:
		_expect_bool("DevTools parses " + marker, src.contains(marker), true)
	for marker in ["not _grant_items.is_empty()", "_select_slot > 0", "not _grant_ops.is_empty()"]:
		_expect_bool("DevTools no-shot override guard mentions " + marker, src.contains(marker), true)
	for field in ["_auto_drop_item", "_auto_deliver_item", "_auto_ritual"]:
		_expect_bool("DevTools field exists: " + field, devtools.get(field) != null, true)
	_expect_bool("DevTools lacks old _auto_fertilize field", devtools.get("_auto_fertilize") == null, true)
	for old_marker in ["\"--fertilize\"", "FERTILIZE_ARG", "_auto_fertilize", "debug_fertilize", "-Fertilize"]:
		_expect_bool("DevTools source drops old fertilize marker: " + old_marker, not src.contains(old_marker), true)
	_expect_bool("DevTools ritual uses new boss plot methods", src.contains("plant_boss_seed") and src.contains("water_crop") and src.contains("fertilize_crop") and src.contains("feed_elite_core") and src.contains("debug_advance_ritual"), true)
	var ritual_region := _function_region(src, "func _run_auto_ritual_on(")
	_expect_bool("DevTools ritual region found", ritual_region != "", true)
	for old_flow in ["\"interact\"", "try_interact", "secondary_interact", "debug_deliver", "_auto_deliver_item", "\"fertilize\"", "--fertilize", "debug_fertilize"]:
		_expect_bool("DevTools ritual region has no old E/F flow: " + old_flow, not ritual_region.contains(old_flow), true)
	_expect_bool("DevTools deliver-item frame trigger at 16 calls debug_deliver", src.contains("if _auto_deliver_item and _frame_count == 16:") and src.contains("_call_player_tool(\"debug_deliver\""), true)
	_expect_bool("DevTools drop-item frame trigger at 20 calls debug_drop_item", src.contains("if _auto_drop_item and _frame_count == 20:") and src.contains("_call_player_tool(\"debug_drop_item\""), true)
	_expect_contains("DevTools ritual frame trigger at 12", src, "if _auto_ritual and _frame_count == 12:")

	# ---- dev.ps1：新参数存在、-Fertilize 删除、BOM 保留 ----
	var ps1 := FileAccess.get_file_as_string("res://tools/dev.ps1")
	_expect_bool("dev.ps1 readable", ps1.length() > 1000, true)
	for ps_marker in ["[string]$GrantItems", "[int]$SelectSlot", "[switch]$DropItem", "[switch]$DeliverItem", ".PARAMETER GrantItems", ".PARAMETER SelectSlot", ".PARAMETER DropItem", ".PARAMETER DeliverItem", "-GrantItems", "-SelectSlot", "-AutoDropItem:$DropItem", "-AutoDeliverItem:$DeliverItem", "--grant-items=", "--select-slot=", "--drop-item", "--deliver-item"]:
		_expect_bool("dev.ps1 exposes " + ps_marker, ps1.contains(ps_marker), true)
	_expect_bool("dev.ps1 drops -Fertilize", not ps1.contains("Fertilize"), true)
	_expect_bool("dev.ps1 drops --fertilize", not ps1.contains("--fertilize"), true)
	var ps_bytes := FileAccess.get_file_as_bytes("res://tools/dev.ps1")
	_expect_bool("dev.ps1 keeps UTF-8 BOM", ps_bytes.size() >= 3 and ps_bytes[0] == 0xEF and ps_bytes[1] == 0xBB and ps_bytes[2] == 0xBF, true)

	# ---- A) --grant-items（fallback 字段注入：value 省略用调试默认、显式 value、自动选中最后加入槽）----
	_reset_state(false, true)
	devtools.set("_grant_items", ["pistol", {"item_id": "mushroom", "value": 30, "bad_value": false}])
	devtools.call("_apply_dev_overrides")
	_expect_int("--grant-items grants pistol", RunState.get_item_count("pistol"), 1)
	_expect_str("--grant-items slot 0 is pistol", str(RunState.get_slot(0).get("item_id", "")), "pistol")
	_expect_int("--grant-items pistol default full magazine 6", int(RunState.get_slot(0).get("ammo", -1)), 6)
	_expect_int("--grant-items pistol non-valued value -1", int(RunState.get_slot(0).get("value", 0)), -1)
	_expect_str("--grant-items slot 1 is mushroom", str(RunState.get_slot(1).get("item_id", "")), "mushroom")
	_expect_int("--grant-items explicit mushroom value 30", int(RunState.get_slot(1).get("value", -1)), 30)
	_expect_int("--grant-items auto-selects last added slot", RunState.get_selected_slot(), 1)
	_expect_int("--grant-items keeps guide group 0 (no core/mushroom delivery)", RunState.get_guide_group(), 0)

	# 默认值（value 省略）：mushroom 20 / carrot 45 / pumpkin 82 / base_core 150 / elite_core 450；超 5 格/未知项忽略
	_dev_clear_grants(devtools)
	RunState.reset_run()
	devtools.set("_grant_items", ["mushroom", "carrot", "pumpkin", "base_core", "elite_core", "pistol", "not_an_item"])
	devtools.call("_apply_dev_overrides")
	_expect_int("--grant-items default mushroom 20", int(RunState.get_slot(0).get("value", -1)), 20)
	_expect_int("--grant-items default carrot 45", int(RunState.get_slot(1).get("value", -1)), 45)
	_expect_int("--grant-items default pumpkin 82", int(RunState.get_slot(2).get("value", -1)), 82)
	_expect_int("--grant-items default base_core 150", int(RunState.get_slot(3).get("value", -1)), 150)
	_expect_int("--grant-items default elite_core 450", int(RunState.get_slot(4).get("value", -1)), 450)
	_expect_int("--grant-items ignores 6th item (no stacking/overflow)", RunState.get_item_count("pistol"), 0)
	_expect_int("--grant-items ignores unknown item", RunState.get_item_count("not_an_item"), 0)
	_expect_int("--grant-items overflow keeps last added selected slot 4", RunState.get_selected_slot(), 4)
	_expect_int("--grant-items base/elite raise guide group to 3", RunState.get_guide_group(), 3)
	_expect_bool("--grant-items default base/elite unlock shop items", RunState.is_shop_item_unlocked("pumpkin_seed") and RunState.is_shop_item_unlocked("boss_seed"), true)

	# ---- A2) --grant-items "boss_core"（D-026 第 15 个 item_id：无 value 默认、value=-1、自动选中）----
	_dev_clear_grants(devtools)
	RunState.reset_run()
	devtools.set("_grant_items", ["boss_core"])
	devtools.call("_apply_dev_overrides")
	_expect_int("--grant-items grants boss_core", RunState.get_item_count("boss_core"), 1)
	_expect_str("--grant-items boss_core slot 0", str(RunState.get_slot(0).get("item_id", "")), "boss_core")
	_expect_int("--grant-items boss_core value -1", int(RunState.get_slot(0).get("value", 0)), -1)
	_expect_int("--grant-items boss_core ammo -1", int(RunState.get_slot(0).get("ammo", 0)), -1)
	_expect_int("--grant-items boss_core auto-selected", RunState.get_selected_slot(), 0)
	_expect_int("--grant-items boss_core keeps guide group 0", RunState.get_guide_group(), 0)
	_expect_bool("--grant-items boss_core sets no core/mushroom flags", RunState.guide_mushroom_delivered == false and RunState.guide_base_core_obtained == false and RunState.guide_elite_core_obtained == false, true)

	# ---- B) --grant-items via _grant_ops（CLI 顺序）+ --select-slot 最后覆盖（空槽可选）----
	_dev_clear_grants(devtools)
	RunState.reset_run()
	var ops: Array = devtools.get("_grant_ops")
	ops.append({"kind": "item", "item_id": "mushroom", "value": 25, "bad_value": false})
	ops.append({"kind": "item", "item_id": "bad_item", "value": -1, "bad_value": false})
	ops.append({"kind": "item", "item_id": "carrot", "value": -1, "bad_value": false})
	devtools.set("_select_slot", 5)
	devtools.call("_apply_dev_overrides")
	_expect_int("--grant-ops order: mushroom value 25 in slot 0", int(RunState.get_slot(0).get("value", -1)), 25)
	_expect_str("--grant-ops order: carrot in slot 1", str(RunState.get_slot(1).get("item_id", "")), "carrot")
	_expect_int("--grant-ops order: carrot default 45", int(RunState.get_slot(1).get("value", -1)), 45)
	_expect_int("--grant-ops order: unknown item skipped (no 3rd item)", RunState.get_item_count("bad_item"), 0)
	_expect_int("--grant-ops order: only 2 items granted", RunState.get_item_count("mushroom") + RunState.get_item_count("carrot"), 2)
	_expect_int("--select-slot=5 overrides auto-select (empty slot 4 selected)", RunState.get_selected_slot(), 4)
	_expect_bool("--select-slot=5 selects empty slot", RunState.get_selected_item().is_empty(), true)

	# ---- C) --seed / --tool（选中第一个对应槽）；--select-slot 最后覆盖 ----
	_dev_clear_grants(devtools)
	RunState.reset_run()
	devtools.set("_grant_items", ["pistol", "carrot_seed", "watering_can"])
	devtools.set("_seed_id", "carrot")
	devtools.call("_apply_dev_overrides")
	_expect_str("--seed=carrot selects first carrot_seed slot 1", str(RunState.get_selected_item_id()), "carrot_seed")
	_expect_int("--seed=carrot selected slot 1", RunState.get_selected_slot(), 1)
	_dev_clear_grants(devtools)
	RunState.reset_run()
	devtools.set("_grant_items", ["pistol", "carrot_seed", "watering_can"])
	devtools.set("_seed_id", "carrot")
	devtools.set("_tool_id", "watering_can")
	devtools.set("_select_slot", 1)
	devtools.call("_apply_dev_overrides")
	_expect_int("--select-slot=1 overrides --seed/--tool (slot 0)", RunState.get_selected_slot(), 0)
	_expect_str("--select-slot=1 selected item pistol", RunState.get_selected_item_id(), "pistol")

	# ---- D) --grant-tools（逐件加入、不 dedup、自动选中最后加入项）----
	_dev_clear_grants(devtools)
	RunState.reset_run()
	var tools: Array = devtools.get("_grant_tools")
	tools.append("pistol")
	tools.append("pistol")
	devtools.call("_apply_dev_overrides")
	_expect_int("--grant-tools adds 2 pistols (no dedup)", RunState.get_item_count("pistol"), 2)
	_expect_int("--grant-tools pistol ammo full 6 each", int(RunState.get_slot(0).get("ammo", -1)) + int(RunState.get_slot(1).get("ammo", -1)), 12)
	_expect_int("--grant-tools auto-selects last added slot 1", RunState.get_selected_slot(), 1)

	# ---- E) --give-seeds / --grant-seeds（映射到种子物品；自动选中最后加入项）----
	_dev_clear_grants(devtools)
	RunState.reset_run()
	devtools.set("_give_seeds", {"carrot": 2, "pumpkin": 1, "boss": 1})
	devtools.call("_apply_dev_overrides")
	_expect_int("--give-seeds carrot:2 -> two carrot_seed items", RunState.get_item_count("carrot_seed"), 2)
	_expect_int("--give-seeds pumpkin:1 -> one pumpkin_seed", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_int("--give-seeds boss:1 -> one boss_seed", RunState.get_item_count("boss_seed"), 1)
	_expect_str("--give-seeds order slot 0 carrot_seed", str(RunState.get_slot(0).get("item_id", "")), "carrot_seed")
	_expect_str("--give-seeds order slot 2 pumpkin_seed", str(RunState.get_slot(2).get("item_id", "")), "pumpkin_seed")
	_expect_str("--give-seeds order slot 3 boss_seed", str(RunState.get_slot(3).get("item_id", "")), "boss_seed")
	_expect_int("--give-seeds auto-selects last added (slot 3)", RunState.get_selected_slot(), 3)
	_expect_bool("--give-seeds boss:1 does not set elite flag", RunState.guide_elite_core_obtained, false)
	_expect_int("--give-seeds boss:1 keeps guide group 0", RunState.get_guide_group(), 0)

	# ---- F) --cores / --elite-cores（入栏并自动选中；value 150/450；置标记/解锁）----
	_dev_clear_grants(devtools)
	RunState.reset_run()
	devtools.set("_demo_cores", 1)
	devtools.set("_elite_cores", 1)
	devtools.call("_apply_dev_overrides")
	_expect_int("--cores grants 1 base_core", RunState.get_item_count("base_core"), 1)
	_expect_int("--elite-cores grants 1 elite_core", RunState.get_item_count("elite_core"), 1)
	_expect_int("--cores base_core value 150", int(RunState.get_slot(RunState.find_item_slot("base_core")).get("value", -1)), 150)
	_expect_int("--elite-cores elite_core value 450", int(RunState.get_slot(RunState.find_item_slot("elite_core")).get("value", -1)), 450)
	_expect_bool("--cores sets base flag", RunState.guide_base_core_obtained, true)
	_expect_bool("--elite-cores sets elite flag", RunState.guide_elite_core_obtained, true)
	_expect_int("--cores/--elite-cores yield group 3", RunState.get_guide_group(), 3)
	_expect_bool("--cores unlocks pumpkin", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("--elite-cores unlocks boss seed", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("--cores/--elite-cores auto-select last added (base_core slot)", RunState.get_selected_slot(), RunState.find_item_slot("base_core"))

	# ---- G) --boss-seed（授予 1 个霸主种子并置强化核心标记 → 解锁霸主种子；不置基础核心标记）----
	_dev_clear_grants(devtools)
	RunState.reset_run()
	devtools.set("_give_boss_seed", true)
	devtools.call("_apply_dev_overrides")
	_expect_int("--boss-seed grants 1 boss_seed item", RunState.get_item_count("boss_seed"), 1)
	_expect_bool("--boss-seed sets elite core flag", RunState.guide_elite_core_obtained, true)
	_expect_bool("--boss-seed unlocks boss seed item", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_bool("--boss-seed does not set base flag", RunState.guide_base_core_obtained, false)
	_expect_int("--boss-seed group 3", RunState.get_guide_group(), 3)
	_expect_int("--boss-seed auto-selects boss seed slot 0", RunState.get_selected_slot(), 0)

	# ---- H) --guide-group：只置阶段/解锁标记，不自动冒泡、不置 guide_met/guide_auto_shown、不入栏 ----
	for group in range(0, 5):
		_reset_state(false, false)
		_dev_clear_grants(devtools)
		devtools.set("_guide_group", group)
		devtools.call("_apply_dev_overrides")
		_expect_int("--guide-group=%d yields group %d" % [group, group], RunState.get_guide_group(), group)
		_expect_bool("--guide-group=%d mushroom flag" % group, RunState.guide_mushroom_delivered == (group >= 1), true)
		_expect_bool("--guide-group=%d base flag" % group, RunState.guide_base_core_obtained == (group >= 2), true)
		_expect_bool("--guide-group=%d elite flag" % group, RunState.guide_elite_core_obtained == (group >= 3), true)
		_expect_bool("--guide-group=%d boss flag" % group, RunState.boss_defeated == (group >= 4), true)
		_expect_bool("--guide-group=%d run_active" % group, RunState.run_active == (group < 4), true)
		_expect_bool("--guide-group=%d does not set boss_result_shown" % group, RunState.boss_result_shown, false)
		_expect_bool("--guide-group=%d unlocks pumpkin" % group, RunState.is_shop_item_unlocked("pumpkin_seed") == (group >= 2), true)
		_expect_bool("--guide-group=%d unlocks boss seed" % group, RunState.is_shop_item_unlocked("boss_seed") == (group >= 3), true)
		_expect_bool("--guide-group=%d does not auto-show bubble" % group, not _bubble.visible and not RunState.guide_auto_shown, true)
		_expect_bool("--guide-group=%d does not set guide_met" % group, RunState.guide_met, false)
		_expect_int("--guide-group=%d adds no items" % group, RunState.get_item_count("boss_seed") + RunState.get_item_count("base_core") + RunState.get_item_count("elite_core") + RunState.get_item_count("mushroom") + RunState.get_item_count("boss_core"), 0)
		_expect_bool("--guide-group=%d creates no boss_core pickup" % group, _boss_core_pickups().is_empty(), true)
		_expect_bool("--guide-group=%d leaves ResultPanel closed" % group, not _result.visible, true)

	_dev_restore(devtools, snapshot)
	_reset_state(false, false)


# ================================================================ 8c) D-030 DevTools：--boss-telegraph 新 kind / --boss-phase2 新转阶段

func _test_devtools_d030() -> void:
	var devtools := get_node_or_null("/root/DevTools")
	_expect_bool("D-030 devtools autoload exists", devtools != null, true)
	if devtools == null:
		return
	var src := FileAccess.get_file_as_string("res://Scripts/autoload/DevTools.gd")
	var devtools_script: GDScript = load("res://Scripts/autoload/DevTools.gd") as GDScript
	var constants: Dictionary = devtools_script.get_script_constant_map()
	var values: Array = constants.get("BOSS_TELEGRAPH_VALUES", [])
	_expect_int("D-030 --boss-telegraph exposes 4 kinds", values.size(), 4)
	for kind in ["charge", "spikes", "spores", "quake"]:
		_expect_bool("D-030 --boss-telegraph kind " + kind, values.has(kind), true)
	_expect_bool("D-030 --boss-telegraph drops slam", not values.has("slam") and not src.contains("\"slam\""), true)
	for marker in ["--boss-telegraph=<charge|spikes|spores|quake>", "BOSS_TELEGRAPH_VALUES.has(_boss_telegraph)", "--boss-telegraph: unknown kind", "if (_boss_telegraph != \"\" or _force_boss_phase2) and _frame_count == 16:", "node.call(\"debug_show_telegraph\", _boss_telegraph)", "node.call(\"debug_enter_phase_two\")"]:
		_expect_bool("D-030 DevTools source has " + marker, src.contains(marker), true)
	_expect_bool("D-030 DevTools source parses --boss-telegraph without a kind check at parse time", src.contains("elif arg.begins_with(BOSS_TELEGRAPH_ARG):") and src.contains("_boss_telegraph = arg.substr(BOSS_TELEGRAPH_ARG.length())"), true)

	# 行为：第 16 帧触发 debug_show_telegraph(kind) 与 debug_enter_phase_two（真实 Boss 场景 + 真实 HUD 字幕）
	var saved_telegraph: String = str(devtools.get("_boss_telegraph"))
	var saved_phase2: bool = bool(devtools.get("_force_boss_phase2"))
	var saved_frame: int = int(devtools.get("_frame_count"))
	var pre_monsters := get_tree().get_nodes_in_group("monsters").duplicate()
	var pre_spores := get_tree().get_nodes_in_group("spores").duplicate()
	var boss_scene: PackedScene = load("res://Scenes/Props/Boss.tscn") as PackedScene
	var boss: Node = boss_scene.instantiate()
	add_child(boss)
	_expect_bool("D-030 test boss in boss group", boss.is_in_group("boss"), true)
	devtools.set("_boss_telegraph", "spikes")
	devtools.set("_force_boss_phase2", false)
	devtools.set("_frame_count", 15)
	devtools.call("_process", 0.0)
	_expect_int("D-030 DevTools frame counter advanced to 16", int(devtools.get("_frame_count")), 16)
	_expect_str("D-030 --boss-telegraph=spikes calls debug_show_telegraph", str(boss.call("get_pending_attack")), "spikes")
	_expect_str("D-030 --boss-telegraph=spikes enters TELEGRAPH", str(boss.call("get_state_name")), "TELEGRAPH")
	_expect_str("D-030 DevTools consumes _boss_telegraph", str(devtools.get("_boss_telegraph")), "")
	if _hud != null and _hud.has_method("is_boss_warning_visible"):
		_expect_bool("D-030 spikes debug hook shows HUD boss warning", bool(_hud.call("is_boss_warning_visible")), true)
	# --boss-phase2 → debug_enter_phase_two → SHIFT / 2 只强化萝卜怪 / 新 toast
	devtools.set("_boss_telegraph", "")
	devtools.set("_force_boss_phase2", true)
	devtools.set("_frame_count", 15)
	devtools.call("_process", 0.0)
	_expect_int("D-030 --boss-phase2 enters phase 2", int(boss.call("get_phase")), 2)
	_expect_str("D-030 --boss-phase2 enters SHIFT", str(boss.call("get_state_name")), "SHIFT")
	_expect_bool("D-030 --boss-phase2 consumes flag", bool(devtools.get("_force_boss_phase2")), false)
	var new_monsters := 0
	var new_elites := 0
	for monster in get_tree().get_nodes_in_group("monsters"):
		if pre_monsters.has(monster):
			continue
		new_monsters += 1
		if str(monster.get("kind")) == "carrot_monster_elite" and int(monster.call("get_hp")) == 200:
			new_elites += 1
	_expect_int("D-030 --boss-phase2 summons 2 monsters", new_monsters, 2)
	_expect_int("D-030 --boss-phase2 summons carrot_monster_elite HP 200", new_elites, 2)
	_expect_str("D-030 --boss-phase2 uses new D-030 toast", _toast_text(), "霸主南瓜进入二阶段：召唤强化萝卜怪 + 地刺 + 孢子弹幕 + 震地！")
	if _hud != null and _hud.has_method("is_boss_warning_visible"):
		_expect_bool("D-030 --boss-phase2 clears HUD boss warning", bool(_hud.call("is_boss_warning_visible")), false)
	# 清掉本次新增的 Boss / 强化萝卜怪 / 孢子，并恢复 DevTools 字段与 HUD
	for monster in get_tree().get_nodes_in_group("monsters"):
		if not pre_monsters.has(monster):
			if monster.get_parent() != null:
				monster.get_parent().remove_child(monster)
			monster.free()
	for spore in get_tree().get_nodes_in_group("spores"):
		if not pre_spores.has(spore):
			if spore.get_parent() != null:
				spore.get_parent().remove_child(spore)
			spore.free()
	if is_instance_valid(boss):
		if boss.get_parent() != null:
			boss.get_parent().remove_child(boss)
		boss.free()
	devtools.set("_boss_telegraph", saved_telegraph)
	devtools.set("_force_boss_phase2", saved_phase2)
	devtools.set("_frame_count", saved_frame)
	if _hud != null and _hud.has_method("clear_boss_warning"):
		_hud.call("clear_boss_warning")
	_clear_toast()
	await get_tree().process_frame


# ================================================================ 7) 自动售货机解锁（状态 + UI）

func _test_shop_unlock() -> void:
	_reset_state(false, true)
	# 初始解锁表（9 项：pitchfork/watering_can 始终可买）
	for always_id in ["pitchfork", "watering_can", "carrot_seed", "pistol", "rifle", "fertilizer", "medkit"]:
		_expect_bool("%s always unlocked" % str(always_id), RunState.is_shop_item_unlocked(str(always_id)), true)
	_expect_bool("pumpkin_seed locked initially", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("boss_seed locked initially", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_bool("unknown item locked", RunState.is_shop_item_unlocked("not_an_item"), false)
	_expect_str("pumpkin lock hint text", RunState.get_shop_item_lock_hint("pumpkin_seed"), "未解锁：获得基础核心后解锁")
	_expect_str("boss lock hint text", RunState.get_shop_item_lock_hint("boss_seed"), "未解锁：获得强化核心后解锁")
	_expect_str("carrot lock hint empty", RunState.get_shop_item_lock_hint("carrot_seed"), "")
	_expect_str("unknown lock hint empty", RunState.get_shop_item_lock_hint("not_an_item"), "")
	_expect_int("SHOP_ITEMS has 9 items (D-025)", RunState.SHOP_ITEMS.size(), 9)
	_expect_str("SHOP_ITEMS order is fixed 9-item order", ",".join(RunState.SHOP_ITEMS.keys()), "pitchfork,watering_can,carrot_seed,pumpkin_seed,boss_seed,pistol,rifle,fertilizer,medkit")
	_expect_str("SHOP_ITEMS pumpkin lock_hint metadata", str(RunState.SHOP_ITEMS["pumpkin_seed"].get("lock_hint", "")), "未解锁：获得基础核心后解锁")
	_expect_str("SHOP_ITEMS boss lock_hint metadata", str(RunState.SHOP_ITEMS["boss_seed"].get("lock_hint", "")), "未解锁：获得强化核心后解锁")
	_expect_bool("SHOP_ITEMS carrot has no lock_hint", RunState.SHOP_ITEMS["carrot_seed"].has("lock_hint"), false)
	_expect_int("SHOP_ITEMS pitchfork price 20 (new D-025 item)", int(RunState.SHOP_ITEMS["pitchfork"].get("price", -1)), 20)
	_expect_int("SHOP_ITEMS watering_can price 20 (new D-025 item)", int(RunState.SHOP_ITEMS["watering_can"].get("price", -1)), 20)
	_expect_contains("rifle price text uses 基础核心", str(RunState.SHOP_ITEMS["rifle"].get("price_text", "")), "基础核心")
	_expect_bool("rifle desc no longer uses 基础核心", not str(RunState.SHOP_ITEMS["rifle"].get("desc", "")).contains("基础核心"), true)
	_expect_bool("SHOP_ITEMS texts have no old core term", _shop_items_text().contains(OLD_CORE), false)
	_expect_bool("SHOP_ITEMS texts have no old shop term", _shop_items_text().contains(OLD_SHOP), false)
	_expect_bool("SHOP_ITEMS texts have no old tab/delivery-panel wording", _shop_items_text().contains(OLD_TAB) == false and _shop_items_text().contains(OLD_DELIVERY_PANEL) == false and _shop_items_text().contains(OLD_FERTILIZE_HINT) == false, true)

	# 锁定时购买：拒绝并返回提示原文、不扣钱、不入栏
	_reset_state(false, true)
	RunState.gold = 1000
	var err := RunState.buy_item("pumpkin_seed")
	_expect_str("buy locked pumpkin returns lock hint", err, "未解锁：获得基础核心后解锁")
	_expect_int("buy locked pumpkin keeps gold", RunState.gold, 1000)
	_expect_int("buy locked pumpkin grants no item", RunState.get_item_count("pumpkin_seed"), 0)
	err = RunState.buy_item("boss_seed")
	_expect_str("buy locked boss seed returns lock hint", err, "未解锁：获得强化核心后解锁")
	_expect_int("buy locked boss seed keeps gold", RunState.gold, 1000)
	_expect_int("buy locked boss seed grants no item", RunState.get_item_count("boss_seed"), 0)
	err = RunState.buy_item("carrot_seed")
	_expect_str("carrot_seed still buyable while seeds locked", err, "")
	_expect_int("carrot_seed costs 20", RunState.gold, 980)
	_expect_int("carrot_seed granted", RunState.get_item_count("carrot_seed"), 1)
	_expect_str("carrot_seed placed in slot 0", str(RunState.get_slot(0).get("item_id", "")), "carrot_seed")
	_expect_int("shop purchase auto-selects new slot", RunState.get_selected_slot(), 0)

	# 基础核心入栏 → 解锁南瓜种子；可购买；霸主种子仍锁
	_reset_state(false, true)
	RunState.gold = 30
	_expect_int("add base core slot 0", RunState.add_item("base_core", 100), 0)
	_expect_bool("add base core unlocks pumpkin_seed", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("add base core keeps boss_seed locked", RunState.is_shop_item_unlocked("boss_seed"), false)
	_expect_int("add base core yields group 2", RunState.get_guide_group(), 2)
	err = RunState.buy_item("pumpkin_seed")
	_expect_str("buy unlocked pumpkin ok", err, "")
	_expect_int("pumpkin purchase costs 30", RunState.gold, 0)
	_expect_int("pumpkin_seed item granted", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_str("pumpkin_seed placed in first free slot 1", str(RunState.get_slot(1).get("item_id", "")), "pumpkin_seed")
	_expect_int("pumpkin purchase auto-selects new slot 1", RunState.get_selected_slot(), 1)

	# 强化核心入栏 → 解锁霸主种子；南瓜种子未解锁（无基础核心）
	_reset_state(false, true)
	RunState.gold = 250
	_expect_int("add elite core slot 0", RunState.add_item("elite_core", 324), 0)
	_expect_bool("add elite core unlocks boss_seed", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_bool("add elite core keeps pumpkin_seed locked without base core", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_int("add elite core yields group 3", RunState.get_guide_group(), 3)
	err = RunState.buy_item("boss_seed")
	_expect_str("buy unlocked boss seed ok", err, "")
	_expect_int("boss seed purchase costs 250", RunState.gold, 0)
	_expect_int("boss_seed item granted", RunState.get_item_count("boss_seed"), 1)
	_expect_int("boss seed purchase auto-selects new slot 1", RunState.get_selected_slot(), 1)

	# 卖核心不重锁；解锁永久（曾获得过即可）；阶段不倒退
	_reset_state(false, true)
	RunState.gold = 500
	RunState.add_item("base_core", 108)
	RunState.add_item("elite_core", 324)
	RunState.select_slot(0)
	RunState.deliver_selected_item()
	RunState.deliver_selected_item()
	_expect_int("sold all cores before relock check", RunState.get_item_count("base_core") + RunState.get_item_count("elite_core"), 0)
	_expect_int("selling cores yields gold 500+108+324", RunState.gold, 932)
	_expect_bool("pumpkin stays unlocked after selling core", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_bool("boss stays unlocked after selling core", RunState.is_shop_item_unlocked("boss_seed"), true)
	_expect_int("group stays 3 after selling cores", RunState.get_guide_group(), 3)
	err = RunState.buy_item("pumpkin_seed")
	_expect_str("can still buy pumpkin after selling base core", err, "")
	_expect_int("pumpkin purchase after selling deducts 30", RunState.gold, 902)
	_expect_int("pumpkin bought after selling core", RunState.get_item_count("pumpkin_seed"), 1)

	# reset_run 重锁
	RunState.reset_run()
	_expect_bool("reset relocks pumpkin_seed", RunState.is_shop_item_unlocked("pumpkin_seed"), false)
	_expect_bool("reset relocks boss_seed", RunState.is_shop_item_unlocked("boss_seed"), false)
	RunState.gold = 1000
	err = RunState.buy_item("pumpkin_seed")
	_expect_str("buy pumpkin rejected after reset", err, "未解锁：获得基础核心后解锁")
	_expect_int("rejected after reset keeps gold", RunState.gold, 1000)

	# 步枪：仍 300 金 + 1 基础核心（物品栏内，购买消耗）；其它商品不依赖解锁
	_reset_state(false, true)
	RunState.gold = 300
	err = RunState.buy_item("rifle")
	_expect_contains("rifle without base core rejected with 基础核心 hint", err, "基础核心")
	_expect_int("rifle rejected keeps gold", RunState.gold, 300)
	_expect_int("rifle not granted on rejection", RunState.get_item_count("rifle"), 0)
	RunState.add_item("base_core", 108)
	_expect_int("add base core yields group 2 before rifle purchase", RunState.get_guide_group(), 2)
	RunState.gold = 299
	err = RunState.buy_item("rifle")
	_expect_str("rifle insufficient gold with core returns exact error", err, "金币不足（需要 300 金）")
	_expect_int("rifle insufficient gold keeps base core", RunState.get_item_count("base_core"), 1)
	_expect_int("rifle insufficient gold keeps gold 299", RunState.gold, 299)
	RunState.gold = 300
	err = RunState.buy_item("rifle")
	_expect_str("rifle with base core ok", err, "")
	_expect_int("rifle granted", RunState.get_item_count("rifle"), 1)
	_expect_int("rifle costs 300", RunState.gold, 0)
	_expect_int("rifle consumes 1 base core", RunState.get_item_count("base_core"), 0)
	_expect_int("rifle new magazine full 30", int(RunState.get_slot(RunState.find_item_slot("rifle")).get("ammo", -1)), 30)
	_expect_bool("rifle purchase keeps pumpkin unlocked", RunState.is_shop_item_unlocked("pumpkin_seed"), true)

	# 始终可买：草叉/喷壶各 20 金
	_reset_state(false, true)
	RunState.gold = 40
	err = RunState.buy_item("pitchfork")
	_expect_str("pitchfork buy ok without unlocks", err, "")
	_expect_int("pitchfork costs 20", RunState.gold, 20)
	err = RunState.buy_item("watering_can")
	_expect_str("watering_can buy ok without unlocks", err, "")
	_expect_int("watering_can costs 20", RunState.gold, 0)
	_expect_int("pitchfork granted", RunState.get_item_count("pitchfork"), 1)
	_expect_int("watering_can granted", RunState.get_item_count("watering_can"), 1)
	_expect_int("buying second item auto-selects slot 1", RunState.get_selected_slot(), 1)

	_reset_state(false, true)
	RunState.gold = 150 + 10 + 30
	RunState.damage(60)
	err = RunState.buy_item("pistol")
	_expect_str("pistol buy ok without unlocks", err, "")
	_expect_int("pistol granted", RunState.get_item_count("pistol"), 1)
	err = RunState.buy_item("fertilizer")
	_expect_str("fertilizer buy ok without unlocks", err, "")
	_expect_int("fertilizer item granted", RunState.get_item_count("fertilizer"), 1)
	err = RunState.buy_item("medkit")
	_expect_str("medkit buy ok without unlocks", err, "")
	_expect_int("medkit item granted", RunState.get_item_count("medkit"), 1)
	_expect_int("medkit purchase does not heal directly (item model)", RunState.hp, 40)
	_expect_int("always-buyable items spent all gold", RunState.gold, 0)
	_expect_int("pistol new magazine full 6", int(RunState.get_slot(RunState.find_item_slot("pistol")).get("ammo", -1)), 6)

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
	var state_pf := _shop.call("get_item_state", "pitchfork") as Dictionary
	_expect_bool("shop UI pitchfork unlocked and enabled", bool(state_pf.get("unlocked", false)) and not bool(state_pf.get("disabled", true)), true)
	_expect_contains("shop UI pitchfork text shows name/price 20 金", str(state_pf.get("text", "")), "草叉")
	_expect_contains("shop UI pitchfork text shows 20 金", str(state_pf.get("text", "")), "20 金")

	var shop_ui_text := _collect_ui_text(_shop)
	_expect_contains("shop UI title is 自动售货机", (_shop.get_node("Root/Center/Panel/Margin/VBox/Title") as Label).text, "自动售货机")
	_expect_bool("shop UI text has no old shop term", shop_ui_text.contains(OLD_SHOP), false)
	_expect_bool("shop UI text has no old core term", shop_ui_text.contains(OLD_CORE), false)
	var rifle_text := str(_shop.call("get_item_text", "rifle"))
	_expect_str("shop UI rifle rendered text exact", rifle_text, "步枪    300金且物品栏内至少有一个基础核心    —  我建议最终boss前带上这个")
	_expect_int("shop UI rifle actual price still 300", int(RunState.SHOP_ITEMS["rifle"].get("price", 0)), 300)
	_expect_contains("shop UI rifle price text uses 基础核心", shop_ui_text, "300金且物品栏内至少有一个基础核心")

	# 锁定商品被点击（直接触发按钮信号/内部入口）：只提示解锁条件、不扣钱
	if pumpkin_btn != null:
		pumpkin_btn.emit_signal("pressed")
	_expect_bool("locked button press keeps button disabled", (_shop.call("get_item_button", "pumpkin_seed") as Button).disabled, true)
	_expect_contains("locked UI purchase message shows lock hint", (_shop.get_node("Root/Center/Panel/Margin/VBox/Message") as Label).text, "未解锁：获得基础核心后解锁")
	_expect_int("locked UI purchase keeps gold", RunState.gold, 100)
	_expect_int("locked UI purchase grants no item", RunState.get_item_count("pumpkin_seed"), 0)

	# 面板打开期间获得基础核心 + refresh → 南瓜解锁可买；霸主仍锁（HUD 由 inventory_changed 即时刷新）
	RunState.add_item("base_core", 108)
	_shop.call("refresh")
	var state_p2 := _shop.call("get_item_state", "pumpkin_seed") as Dictionary
	_expect_bool("refresh: pumpkin unlocked", bool(state_p2.get("unlocked", false)), true)
	_expect_bool("refresh: pumpkin button enabled", not bool(state_p2.get("disabled", true)), true)
	_expect_bool("refresh: pumpkin text drops lock hint", not str(state_p2.get("text", "")).contains("未解锁"), true)
	_expect_contains("refresh: pumpkin text keeps name", str(state_p2.get("text", "")), "南瓜种子")
	_expect_contains("refresh: pumpkin text keeps price 30", str(state_p2.get("text", "")), "30 金")
	_expect_str("refresh: pumpkin lock_hint empty", str(_shop.call("get_item_lock_hint", "pumpkin_seed")), "")
	_expect_bool("refresh: boss still locked", bool((_shop.call("get_item_state", "boss_seed") as Dictionary).get("locked", false)), true)
	_expect_contains("HUD item info refreshes while paused (base_core)", _hud.get_item_info_text(), "基础核心")
	var pumpkin_btn2 := _shop.call("get_item_button", "pumpkin_seed") as Button
	_expect_bool("refresh: pumpkin button not dimmed", pumpkin_btn2.modulate.r >= 0.99 and pumpkin_btn2.modulate.g >= 0.99, true)
	pumpkin_btn2.emit_signal("pressed")
	_expect_int("UI purchase pumpkin deducts 30", RunState.gold, 70)
	_expect_int("UI purchase pumpkin grants item", RunState.get_item_count("pumpkin_seed"), 1)
	_expect_str("UI purchase pumpkin message", (_shop.get_node("Root/Center/Panel/Margin/VBox/Message") as Label).text, "已购买：南瓜种子")
	_shop.call("close")
	_expect_bool("shop close hides panel", _shop.visible, false)
	_expect_bool("shop close unpauses", get_tree().paused, false)

	# 关闭后获得强化核心 → 重新 open 反映最新解锁：霸主可买；金币不足提示；足够后购买成功
	RunState.add_item("elite_core", 324)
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
	_expect_int("boss insufficient grants no item", RunState.get_item_count("boss_seed"), 0)
	RunState.gold = 250
	_shop.call("refresh")
	boss_btn.emit_signal("pressed")
	_expect_int("UI purchase boss seed deducts 250", RunState.gold, 0)
	_expect_int("UI purchase boss seed grants item", RunState.get_item_count("boss_seed"), 1)
	_expect_str("UI purchase boss seed message", (_shop.get_node("Root/Center/Panel/Margin/VBox/Message") as Label).text, "已购买：霸主种子")
	_expect_bool("all unlocked: shop UI has no lock hint text", _collect_ui_text(_shop).contains("未解锁"), false)
	_expect_bool("all unlocked: shop UI still has no old terms", not _collect_ui_text(_shop).contains(OLD_SHOP) and not _collect_ui_text(_shop).contains(OLD_CORE), true)
	_expect_bool("all unlocked: shop UI has no old tab/delivery-panel wording", not _collect_ui_text(_shop).contains(OLD_TAB) and not _collect_ui_text(_shop).contains(OLD_DELIVERY_PANEL) and not _collect_ui_text(_shop).contains(OLD_FERTILIZE_HINT), true)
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


# ================================================================ 9a) 术语与静态扫描（生产脚本/场景/活跃测试/现行文档 + 渲染文本）

func _test_terms_and_static_scan() -> void:
	# a) 生产脚本（非注释代码行）：旧面板/旧 Tab/旧交付面板/旧提示/旧 HUD 节点/旧 API/旧术语
	var scripts := _collect_files("res://Scripts", ".gd")
	_expect_bool("scripts scan found files", scripts.size() >= 20, true)
	var code_offenders := _scan_files(scripts, CODE_OLD_LITERALS, CODE_OLD_TOKENS, true, false)
	_report_offenders("production script offender", code_offenders)
	_expect_bool("production scripts contain no old tab/delivery-panel/HUD/prompt/API wording", code_offenders.is_empty(), true)

	# b) 场景（全行）：旧面板/旧节点/旧提示
	var scenes := _collect_files("res://Scenes", ".tscn")
	_expect_bool("scenes scan found files", scenes.size() >= 20, true)
	var scene_offenders := _scan_files(scenes, CODE_OLD_LITERALS, CODE_OLD_TOKENS, false, false)
	_report_offenders("scene offender", scene_offenders)
	_expect_bool("scenes contain no old tab/delivery-panel/HUD/prompt wording", scene_offenders.is_empty(), true)

	# c) 活跃测试（Tests/*.gd，不含历史 Tests/_tmp）：不得 preload/load 已删除的旧面板
	var tests := _collect_files("res://Tests", ".gd", ["_tmp"])
	_expect_bool("active tests scan found files", tests.size() >= 15, true)
	var preload_offenders := _scan_tests_for_removed_panel(tests)
	_report_offenders("active test preload offender", preload_offenders)
	_expect_bool("active tests do not preload/load removed inventory panel", preload_offenders.is_empty(), true)

# d) 现行文档（9 个；DECISIONS/audits/ART_* 不扫）：旧称仅允许出现在含 D-025/D-026/D-027/D-028/历史标注/历史说明/旧称对照 的行
	var docs := _read_files(CURRENT_DOC_PATHS)
	_expect_bool("current docs scan found README", docs.has("res://README.md"), true)
	_expect_bool("current docs scan found >= 8 current docs", docs.size() >= 8, true)
	if not docs.has("res://Assets/Licenses/CREDITS.md"):
		print("[m5_tutorial_test]   note: CREDITS.md not found (optional)")
	var doc_total := 0
	for path in CURRENT_DOC_PATHS:
		if not docs.has(str(path)):
			continue
		var doc_offenders := _scan_doc_lines(str(path), str(docs[str(path)]))
		doc_total += doc_offenders.size()
		_report_offenders("doc offender", doc_offenders)
		_expect_bool("current doc has no stale old gameplay wording: " + str(path).get_file(), doc_offenders.is_empty(), true)
	_expect_int("current docs old-wording line total (0 when docs synced; " + HISTORY_MARKER_DOC + ")", doc_total, 0)

	# e) 渲染文本/提示术语
	# HUD 操作行逐字（新）与新 ItemInfo
	var controls_text: String = str(_hud.get_controls_text())
	_expect_str("HUD controls text is D-025 text", controls_text, HUD_CONTROLS_TEXT)
	_expect_str("HUD Controls node matches getter", str(_hud.get_node("Root/Controls").text), controls_text)
	_expect_contains("HUD controls mention E interact/pickup", controls_text, "E 交互/拾取")
	_expect_contains("HUD controls mention 1-5 inventory select", controls_text, "1-5 选择物品栏")
	_expect_contains("HUD controls mention Q drop", controls_text, "Q 丢弃")
	_expect_contains("HUD controls mention F deliver", controls_text, "F 交付")
	_expect_bool("HUD controls have no Tab", controls_text.contains(OLD_TAB), false)
	_expect_bool("HUD controls have no old core term", controls_text.contains(OLD_CORE), false)
	for old_hud in [OLD_TAB_HINT, OLD_FERTILIZE_HINT, OLD_FERTILIZE_SHORT, OLD_Q_SEED_HINT, OLD_SWITCH_TOOL, OLD_SWITCH_SEED, OLD_DELIVERY_PANEL, OLD_DELIVERY_MODE, OLD_TOOL_HINT_WORD, OLD_SEEDBAR_WORD]:
		_expect_bool("HUD controls avoid old wording: " + str(old_hud), not controls_text.contains(str(old_hud)), true)
	_reset_state(false, true)
	_expect_str("HUD ItemInfo empty text", _hud.get_item_info_text(), "当前物品：空")
	RunState.add_item("mushroom", 20)
	RunState.select_slot(0)
	_expect_bool("HUD ItemInfo shows mushroom name", _hud.get_item_info_text().contains("蘑菇"), true)
	_expect_contains("HUD ItemInfo shows deliver hint 交给阿豆（F）", _hud.get_item_info_text(), "交给阿豆（F）")
	_expect_contains("HUD ItemInfo shows mushroom value 20 金", _hud.get_item_info_text(), "价值 20 金")
	_expect_bool("HUD ItemInfo has no old core/shop terms", not _hud.get_item_info_text().contains(OLD_CORE) and not _hud.get_item_info_text().contains(OLD_SHOP), true)
	RunState.reset_run()
	_expect_str("HUD ItemInfo back to empty after reset", _hud.get_item_info_text(), "当前物品：空")

	# ShopPanel 渲染文本：新商品（草叉/喷壶）+ 无旧称
	var shop_text := _collect_ui_text(_shop)
	_expect_contains("shop UI lists 草叉 (new D-025 item)", shop_text, "草叉")
	_expect_contains("shop UI lists 喷壶 (new D-025 item)", shop_text, "喷壶")
	_expect_contains("shop UI lists 基础核心", shop_text, "基础核心")
	_expect_bool("shop UI has no old core term", shop_text.contains(OLD_CORE), false)
	_expect_bool("shop UI has no old shop term", shop_text.contains(OLD_SHOP), false)
	for old_shop in [OLD_TAB, OLD_TAB_HINT, OLD_DELIVERY_PANEL, OLD_DELIVERY_MODE, OLD_INV_VIEW_WORD, OLD_INVENTORY_PANEL, OLD_FERTILIZE_HINT]:
		_expect_bool("shop UI avoids old wording: " + str(old_shop), not shop_text.contains(str(old_shop)), true)

	# RunState 物品表/提示术语（与台词新词对应）
	for item_id in ["pitchfork", "watering_can", "pistol", "rifle", "carrot_seed", "pumpkin_seed", "boss_seed", "carrot", "pumpkin", "mushroom", "base_core", "elite_core", "fertilizer", "medkit", "boss_core"]:
		_expect_bool("ITEM_NAMES has " + str(item_id), RunState.ITEM_NAMES.has(str(item_id)), true)
	_expect_int("ITEM_NAMES has 15 items", RunState.ITEM_NAMES.size(), 15)
	_expect_str("ITEM_NAMES pitchfork 草叉", str(RunState.ITEM_NAMES.get("pitchfork", "")), "草叉")
	_expect_str("ITEM_NAMES watering_can 喷壶", str(RunState.ITEM_NAMES.get("watering_can", "")), "喷壶")
	_expect_str("ITEM_NAMES mushroom 蘑菇", str(RunState.ITEM_NAMES.get("mushroom", "")), "蘑菇")
	_expect_str("ITEM_NAMES carrot_seed 胡萝卜种子", str(RunState.ITEM_NAMES.get("carrot_seed", "")), "胡萝卜种子")
	_expect_str("RunState hint mushroom 20", RunState.get_item_use_hint("mushroom", 20), "价值 20 金 · 交给阿豆（F）")
	_expect_str("RunState hint base_core 108", RunState.get_item_use_hint("base_core", 108), "价值 108 金 · 可买步枪 / 交给阿豆（F）")
	_expect_str("RunState hint elite_core 450", RunState.get_item_use_hint("elite_core", 450), "价值 450 金 · 可喂霸主南瓜 / 交给阿豆（F）")
	_expect_str("RunState hint boss_core exact", RunState.get_item_use_hint("boss_core"), "带回阿豆（F）结算")
	_expect_bool("boss_core not valued", RunState.is_valued_item("boss_core"), false)
	_expect_bool("boss_core not coin-deliverable", RunState.is_deliverable("boss_core"), false)
	_expect_bool("boss_core not in SHOP_ITEMS", RunState.SHOP_ITEMS.has("boss_core"), false)
	_expect_str("boss_core pickup prompt exact", RunState.format_pickup_prompt("boss_core"), "按 E 拾取 霸主核心")
	_expect_str("boss_core pickup toast exact", RunState.format_pickup_toast("boss_core"), "拾取 霸主核心")
	_expect_bool("SHOP_ITEMS sells 草叉 20", int(RunState.SHOP_ITEMS.get("pitchfork", {}).get("price", -1)) == 20, true)
	_expect_bool("SHOP_ITEMS sells 喷壶 20", int(RunState.SHOP_ITEMS.get("watering_can", {}).get("price", -1)) == 20, true)
	_expect_bool("SHOP_ITEMS sells 胡萝卜种子 20", int(RunState.SHOP_ITEMS.get("carrot_seed", {}).get("price", -1)) == 20, true)
	_expect_str("deliverable list is 5 items", ",".join(RunState.DELIVERABLE_ITEM_IDS), "base_core,elite_core,mushroom,carrot,pumpkin")
	_expect_str("seed item list is 3 items", ",".join(RunState.SEED_ITEM_IDS), "carrot_seed,pumpkin_seed,boss_seed")
	_expect_str("tool item list is 4 items", ",".join(RunState.TOOL_ITEM_IDS), "pitchfork,watering_can,pistol,rifle")

	# PlayerTool 源码提供 F/Q/左键 调试入口，不残留旧称
	var player_tool_src := FileAccess.get_file_as_string("res://Scripts/player/PlayerTool.gd")
	for marker in ["func debug_deliver", "func debug_drop_item", "func debug_use_tool", "secondary_interact", "is_action_pressed(\"deliver\")", "is_action_pressed(\"drop_item\")"]:
		_expect_bool("PlayerTool source exposes " + str(marker), player_tool_src.contains(str(marker)), true)
	_expect_bool("PlayerTool has no old core/shop/watering terms", not player_tool_src.contains(OLD_CORE) and not player_tool_src.contains(OLD_SHOP) and not player_tool_src.contains(OLD_WATERING), true)
	_expect_bool("PlayerTool has no old F-key/panel wording", not player_tool_src.contains(OLD_FERTILIZE_HINT) and not player_tool_src.contains(OLD_DELIVERY_PANEL) and not player_tool_src.contains(OLD_INVENTORY_PANEL), true)


# ================================================================ 9b) 清理（被删文件 / Level01 / HUD 旧节点 / GuideNPC 旧入口）

func _test_cleanup_static() -> void:
	# --- 被删除的旧面板/旧文件 ---
	_expect_bool("InventoryPanel scene removed", ResourceLoader.exists(OLD_INVENTORY_SCENE_PATH), false)
	_expect_bool("InventoryPanel script removed", FileAccess.file_exists(OLD_INVENTORY_SCRIPT_PATH), false)
	_expect_bool("InventoryPanel script uid removed", FileAccess.file_exists(OLD_INVENTORY_SCRIPT_PATH + ".uid"), false)
	_expect_bool("no inventory_panel nodes in test tree", get_tree().get_nodes_in_group(OLD_INVENTORY_GROUP).is_empty(), true)
	_expect_bool("no InventoryPanel node in test tree", get_tree().root.find_child(OLD_INVENTORY_PANEL, true, false) == null, true)
	# D-023 旧对话面板不回归
	_expect_bool("DialoguePanel scene removed", ResourceLoader.exists("res://Scenes/UI/" + OLD_DIALOGUE_PANEL + ".tscn"), false)
	_expect_bool("DialoguePanel script removed", ResourceLoader.exists("res://Scripts/ui/" + OLD_DIALOGUE_PANEL + ".gd"), false)
	_expect_bool("DialoguePanel script uid removed", FileAccess.file_exists("res://Scripts/ui/" + OLD_DIALOGUE_PANEL + ".gd.uid"), false)
	_expect_bool("no dialogue_panel nodes in test tree", get_tree().get_nodes_in_group(OLD_DIALOGUE_GROUP).is_empty(), true)
	# D-021 RecycleStation 不回归
	_expect_bool("RecycleStation scene removed", ResourceLoader.exists("res://Scenes/Props/" + OLD_RECYCLE_STATION + ".tscn"), false)
	_expect_bool("RecycleStation script removed", ResourceLoader.exists("res://Scripts/world/" + OLD_RECYCLE_STATION + ".gd"), false)

	# --- HUD 旧结构/旧 API 移除；新 5 格/ItemInfo 存在 ---
	for old_node_path in ["Root/" + OLD_TOOLBAR_NODE, "Root/" + OLD_SEEDBAR_NODE, "Root/" + OLD_TOOLBAR_NODE + "/" + OLD_TOOLSLOT_NODE + "1", "Root/" + OLD_SEEDBAR_NODE + "/" + OLD_SEEDSLOT_NODE, "Root/" + OLD_SEEDBAR_NODE + "/" + OLD_SEEDHINT_NODE, "Root/" + OLD_SEEDINFO_NODE]:
		_expect_bool("HUD old node removed: " + str(old_node_path), _hud.get_node_or_null(str(old_node_path)) == null, true)
	_expect_bool("HUD has new ItemBar with 5 slots", _hud.get_node_or_null("Root/ItemBar/ItemSlot1") != null and _hud.get_node_or_null("Root/ItemBar/ItemSlot5") != null, true)
	_expect_bool("HUD has new ItemInfo", _hud.get_node_or_null("Root/ItemInfo") != null, true)
	_expect_bool("HUD has Controls", _hud.get_node_or_null("Root/Controls") != null, true)
	_expect_bool("HUD old API removed: get_tool_slot_state", not _hud.has_method("get_tool_slot_state"), true)
	_expect_bool("HUD old API removed: get_seed_slot_state", not _hud.has_method("get_seed_slot_state"), true)
	_expect_bool("HUD new API present: get_item_slot_state", _hud.has_method("get_item_slot_state"), true)
	_expect_bool("HUD new API present: get_item_info_text/get_controls_text", _hud.has_method("get_item_info_text") and _hud.has_method("get_controls_text"), true)

	# --- GuideNPC：新提示常量/新入口；旧 deliver()/旧面板/旧流程不存在 ---
	var guide_probe := GUIDE_SCENE.instantiate()
	var guide_consts := _script_constants(guide_probe)
	_expect_str("GuideNPC PROMPT_NORMAL exact", str(guide_consts.get("PROMPT_NORMAL", "")), "按 E 与%s对话 · 按 F 交付选中物品")
	_expect_str("GuideNPC PROMPT_CONTINUE exact", str(guide_consts.get("PROMPT_CONTINUE", "")), PROMPT_CONTINUE_TEXT)
	_expect_str("GuideNPC PROMPT_SETTLE exact", str(guide_consts.get("PROMPT_SETTLE", "")), PROMPT_SETTLE_TEXT)
	_expect_str("GuideNPC HINT_CONTINUE exact", str(guide_consts.get("HINT_CONTINUE", "")), "按 E 继续 ▸")
	_expect_str("GuideNPC HINT_SETTLE exact", str(guide_consts.get("HINT_SETTLE", "")), "按 E 结算 ▸")
	_expect_str("GuideNPC empty deliver toast exact", str(guide_consts.get("DELIVER_EMPTY_TOAST", "")), DELIVER_EMPTY_TOAST_TEXT)
	_expect_str("GuideNPC not-deliverable toast exact", str(guide_consts.get("DELIVER_NOT_DELIVERABLE_TOAST", "")), DELIVER_NOT_DELIVERABLE_TEXT)
	_expect_str("GuideNPC scene prompt_text exact", str(guide_probe.get("prompt_text")), PROMPT_NORMAL_TEXT)
	_expect("GuideNPC scene interaction_range 2.8", float(guide_probe.get("interaction_range")), 2.8, 0.001)
	guide_probe.free()
	var guide_src := FileAccess.get_file_as_string("res://Scripts/world/GuideNPC.gd")
	_expect_bool("GuideNPC old deliver() method removed", not guide_src.contains("func deliver("), true)
	_expect_bool("GuideNPC has no old inventory panel references", not guide_src.contains(OLD_INVENTORY_PANEL) and not guide_src.contains(OLD_INVENTORY_GROUP) and not guide_src.contains("open_deliver"), true)
	_expect_bool("GuideNPC has no old delivery-panel wording", not guide_src.contains(OLD_DELIVERY_PANEL) and not guide_src.contains(OLD_DELIVERY_MODE), true)
	_expect_bool("GuideNPC secondary_interact directly delivers selected item", guide_src.contains("func secondary_interact") and guide_src.contains("RunState.deliver_selected_item()"), true)
	_expect_bool("GuideNPC joins RunState.mushroom_delivered once (is_connected guard)", guide_src.contains("mushroom_delivered.is_connected(_on_mushroom_delivered)") and guide_src.contains("mushroom_delivered.connect(_on_mushroom_delivered)") and guide_src.contains("func _on_mushroom_delivered"), true)
	var blocking_region := _function_region(guide_src, "func _blocking_panel_open(")
	_expect_bool("GuideNPC blocking panels are only shop/result (no inventory)", blocking_region.contains("\"shop_panel\"") and blocking_region.contains("\"result_panel\"") and not blocking_region.contains("inventory") and not blocking_region.contains("Inventory"), true)
	var mushroom_region := _function_region(guide_src, "func _on_mushroom_delivered(")
	_expect_bool("GuideNPC mushroom handler auto-shows only from group 0 to group 1, unblocked, in range", mushroom_region.contains("_group == 0") and mushroom_region.contains("current == 1") and mushroom_region.contains("not _is_blocked()") and mushroom_region.contains("is_player_in_bubble_range()") and mushroom_region.contains("_show_current_sentence()"), true)
	_expect_bool("GuideNPC mushroom handler never sets guide_met/guide_auto_shown", not mushroom_region.contains("guide_met") and not mushroom_region.contains("guide_auto_shown"), true)
	_expect_bool("GuideNPC mushroom handler keeps logical bubble active regardless of camera (off-camera = projection-only hide)", not mushroom_region.contains("is_npc_in_camera_view"), true)
	var bubble_src := FileAccess.get_file_as_string("res://Scripts/ui/SpeechBubble.gd")
	_expect_bool("GuideNPC/SpeechBubble keep off-camera projection-only hiding logic", guide_src.contains("func is_npc_in_camera_view") and guide_src.contains("_bubble_active and is_npc_in_camera_view()") and guide_src.contains("func _is_bubble_effectively_visible") and bubble_src.contains("is_position_behind"), true)
	var secondary_region := _function_region(guide_src, "func secondary_interact(")
	_expect_bool("GuideNPC secondary_interact has D-026 boss_core settlement branch before coin delivery", secondary_region != "" and secondary_region.contains("RunState.get_selected_item_id() == BOSS_CORE_ID") and secondary_region.contains("RESULT_PANEL_MISSING_TOAST") and secondary_region.contains("remove_item_at") and secondary_region.contains("mark_guide_group_seen(4)") and secondary_region.contains("result_panel.call(\"open\")") and secondary_region.find("RunState.get_selected_item_id() == BOSS_CORE_ID") < secondary_region.find("RunState.deliver_selected_item()"), true)
	_expect_bool("GuideNPC secondary_interact missing panel toast leaves core (guarded before remove)", secondary_region.find("RESULT_PANEL_MISSING_TOAST") >= 0 and secondary_region.find("RESULT_PANEL_MISSING_TOAST") < secondary_region.find("remove_item_at"), true)
	_expect_bool("GuideNPC secondary_interact does not itself pause/change mouse or touch shop/inventory panel", not secondary_region.contains("paused = true") and not secondary_region.contains("Input.mouse_mode") and not secondary_region.contains("_open_result_panel") and not secondary_region.contains("open_deliver") and not secondary_region.contains("_shop") and not secondary_region.contains(OLD_INVENTORY_PANEL), true)
	var guide_interact_region := _function_region(guide_src, "func interact(")
	_expect_bool("GuideNPC E opens result only when boss_result_shown true", guide_interact_region.contains("RunState.boss_result_shown") and guide_interact_region.contains("_open_result_panel()"), true)
	var current_hint_region := _function_region(guide_src, "func _current_hint(")
	_expect_bool("GuideNPC hint gate uses boss_result_shown", current_hint_region.contains("RunState.boss_result_shown") and current_hint_region.contains("HINT_SETTLE") and current_hint_region.contains("HINT_CONTINUE"), true)
	_expect_bool("GuideNPC source has new prompts", guide_src.contains("按 E 与%s对话 · 按 F 交付选中物品") and guide_src.contains("按 E 继续 · 按 F 交付选中物品") and guide_src.contains("按 E 结算 · 按 F 交付选中物品"), true)
	_expect_bool("GuideNPC source has no old prompt wording", not guide_src.contains(OLD_F_DELIVER_CORE) and not guide_src.contains(OLD_DELIVERY_CORE) and not guide_src.contains(OLD_FERTILIZE_HINT) and not guide_src.contains(OLD_TAB), true)
	# --- BossPlot：D-026 击败掉 1 个霸主核心（不自动结算、旧 toast 删除）---
	var boss_plot_src := FileAccess.get_file_as_string("res://Scripts/world/BossPlot.gd")
	var boss_plot_probe := BOSS_PLOT_SCENE.instantiate()
	var boss_plot_consts := _script_constants(boss_plot_probe)
	boss_plot_probe.free()
	_expect_str("BossPlot defeat toast constant exact", str(boss_plot_consts.get("BOSS_DEFEATED_TOAST", "")), BOSS_DEFEATED_TOAST_TEXT)
	_expect_str("BossPlot boss_core item id", str(boss_plot_consts.get("BOSS_CORE_ITEM_ID", "")), BOSS_CORE_ITEM_ID)
	_expect_bool("BossPlot drops exactly one boss_core via ItemPickup and guards duplicate defeat", boss_plot_src.contains("_boss_core_spawned") and boss_plot_src.contains("if _boss_core_spawned:") and boss_plot_src.contains("_spawn_boss_core_pickup()") and boss_plot_src.contains("ITEM_PICKUP_SCENE") and boss_plot_src.contains("\"boss_core\""), true)
	var boss_plot_code := _strip_comment_lines(boss_plot_src)
	_expect_bool("BossPlot defeat does not open ResultPanel or auto-settle", not boss_plot_code.contains("ResultPanel") and not boss_plot_code.contains("boss_result_shown") and not boss_plot_code.contains("result_panel"), true)
	_expect_bool("BossPlot source drops old E-settle toast", not boss_plot_src.contains("按 E 结算吧") and not boss_plot_src.contains("回阿豆那里按 E"), true)

	# --- InteractionComponent：E 只找最近 Interactable；旧次级交互/F 路径已删；PlayerController 不再消费 Q ---
	var interaction_code := _strip_comment_lines(FileAccess.get_file_as_string("res://Scripts/player/InteractionComponent.gd"))
	_expect_bool("InteractionComponent old try_secondary_interact removed from code", not interaction_code.contains("try_secondary_interact") and not interaction_code.contains("secondary_interact"), true)
	var controller_code := _strip_comment_lines(FileAccess.get_file_as_string("res://Scripts/player/PlayerController.gd"))
	_expect_bool("PlayerController no longer consumes Q/drop/seed action", not controller_code.contains("drop_item") and not controller_code.contains("seed_cycle") and not _contains_token(controller_code, "fertilize"), true)

	# --- Level01 红线：无 InventoryPanel/DialoguePanel/RecycleStation；SpeechBubble/HUD/面板/Prop 位置按 D-028 最终布局基线 ---
	var level: Node = LEVEL_SCENE.instantiate()
	_expect_bool("Level01 has no InventoryPanel node", level.get_node_or_null(OLD_INVENTORY_PANEL) == null and level.find_child(OLD_INVENTORY_PANEL, true, false) == null, true)
	_expect_bool("Level01 has no inventory_panel-named node", level.find_child(OLD_INVENTORY_GROUP, true, false) == null, true)
	_expect_bool("Level01 has no DialoguePanel node", level.find_child(OLD_DIALOGUE_PANEL, true, false) == null, true)
	_expect_bool("Level01 has no RecycleStation node", level.find_child(OLD_RECYCLE_STATION, true, false) == null, true)
	_expect_bool("Level01 has SpeechBubble", level.get_node_or_null("SpeechBubble") != null, true)
	_expect_bool("Level01 SpeechBubble is CanvasLayer", level.get_node_or_null("SpeechBubble") is CanvasLayer, true)
	if level.get_node_or_null("SpeechBubble") is CanvasLayer:
		_expect_int("Level01 SpeechBubble layer 9", (level.get_node("SpeechBubble") as CanvasLayer).layer, 9)
	_expect_bool("Level01 has HUD/ShopPanel/ResultPanel", level.get_node_or_null("HUD") != null and level.get_node_or_null("ShopPanel") != null and level.get_node_or_null("ResultPanel") != null, true)
	_expect_bool("Level01 HUD is CanvasLayer layer 10", level.get_node_or_null("HUD") is CanvasLayer and (level.get_node("HUD") as CanvasLayer).layer == 10, true)
	var level_pause: Node = level.get_node_or_null("PauseMenu")
	_expect_bool("D-029 Level01 has PauseMenu instance", level_pause != null, true)
	_expect_bool("D-029 Level01 PauseMenu hidden CanvasLayer layer 40 ALWAYS", level_pause is CanvasLayer and (level_pause as CanvasLayer).layer == 40 and not (level_pause as CanvasLayer).visible and level_pause.process_mode == Node.PROCESS_MODE_ALWAYS, true)
	_expect_bool("D-029 Level01 PauseMenu has shared subpanels", level_pause != null and level_pause.find_child("SettingsPanel", true, false) != null and level_pause.find_child("ControlsPanel", true, false) != null and level_pause.find_child("CreditsPanel", true, false) != null, true)
	_expect_bool("Level01 has GuideNPC/ShopTerminal/CrashedShip/BossPlot", level.get_node_or_null("Props/GuideNPC") != null and level.get_node_or_null("Props/ShopTerminal") != null and level.get_node_or_null("Props/CrashedShip") != null and level.get_node_or_null("Props/BossPlot") != null, true)
	_expect_bool("Level01 D-028 baseline Player (0,1.05,13)", (level.get_node("Player") as Node3D).position.is_equal_approx(Vector3(0, 1.05, 13)), true)
	_expect_bool("Level01 D-028 baseline ShopTerminal (-5.269635,0,10.200746)", (level.get_node("Props/ShopTerminal") as Node3D).position.is_equal_approx(Vector3(-5.269635, 0, 10.200746)), true)
	_expect_bool("Level01 D-028 baseline Plot01 (-10,0,-3)", (level.get_node("Props/Plot01") as Node3D).position.is_equal_approx(Vector3(-10, 0, -3)), true)
	_expect_bool("Level01 D-028 baseline BossPlot (4.8138185,0,0)", (level.get_node("Props/BossPlot") as Node3D).position.is_equal_approx(Vector3(4.8138185, 0, 0)), true)
	_expect_bool("Level01 D-028 baseline CrashedShip (-5.8,0,13)", (level.get_node("Props/CrashedShip") as Node3D).position.is_equal_approx(Vector3(-5.8, 0, 13)), true)
	_expect_bool("Level01 D-028 baseline GuideNPC (-1.8,0,11.9)", (level.get_node("Props/GuideNPC") as Node3D).position.is_equal_approx(Vector3(-1.8, 0, 11.9)), true)
	_expect_bool("Level01 D-028 baseline Plot02 (-6,0,-3)", (level.get_node("Props/Plot02") as Node3D).position.is_equal_approx(Vector3(-6, 0, -3)), true)
	_expect_bool("Level01 D-028 baseline Plot03 (-10,0,1)", (level.get_node("Props/Plot03") as Node3D).position.is_equal_approx(Vector3(-10, 0, 1)), true)
	_expect_bool("Level01 D-028 baseline Plot04 (-6,0,1)", (level.get_node("Props/Plot04") as Node3D).position.is_equal_approx(Vector3(-6, 0, 1)), true)
	var cover_g := level.get_node_or_null("Geometry/CoverG") as Node3D
	_expect_bool("Level01 D-028 baseline CoverG exists at (-3,0.3,11)", cover_g != null and cover_g.position.is_equal_approx(Vector3(-3, 0.3, 11)), true)
	_expect_bool("Level01 D-028 baseline CoverA-CoverF absent", level.find_child("CoverA", true, false) == null and level.find_child("CoverB", true, false) == null and level.find_child("CoverC", true, false) == null and level.find_child("CoverD", true, false) == null and level.find_child("CoverE", true, false) == null and level.find_child("CoverF", true, false) == null, true)
	_expect_bool("GuideNPC far enough from ShopTerminal", (level.get_node("Props/GuideNPC") as Node3D).position.distance_to((level.get_node("Props/ShopTerminal") as Node3D).position) >= 3.0, true)
	var level_guide: Node = level.get_node("Props/GuideNPC")
	_expect_bool("Level01 GuideNPC allow_headless_auto_open false", bool(level_guide.get("allow_headless_auto_open")), false)
	_expect("Level01 GuideNPC bubble range 3.6", float(level_guide.get("bubble_visible_range")), 3.6, 0.001)
	_expect("Level01 GuideNPC auto delay 0.75", float(level_guide.get("auto_open_delay")), 0.75, 0.001)
	_expect("Level01 GuideNPC interaction range 2.8", float(level_guide.get("interaction_range")), 2.8, 0.001)
	_expect_str("Level01 GuideNPC prompt_text new", str(level_guide.get("prompt_text")), PROMPT_NORMAL_TEXT)
	var level_anchor := level_guide.get_node_or_null("BubbleAnchor") as Node3D
	_expect_bool("Level01 GuideNPC BubbleAnchor exists", level_anchor != null, true)
	if level_anchor != null:
		_expect("Level01 BubbleAnchor height 2.3", level_anchor.position.y, 2.3, 0.001)
	_expect_bool("Level01 GuideNPC Marker is Label3D with !", level_guide.get_node_or_null("Marker") is Label3D and (level_guide.get_node("Marker") as Label3D).text == "!", true)
	_expect_bool("Level01 has no HUD ToolBar/SeedBar nodes", level.find_child(OLD_TOOLBAR_NODE, true, false) == null and level.find_child(OLD_SEEDBAR_NODE, true, false) == null, true)
	var level_source := FileAccess.get_file_as_string("res://Scenes/World/Level01.tscn")
	var boss_plot_at := level_source.find("[node name=\"BossPlot\"")
	_expect_bool("Level01 D-028 baseline BossPlot plot_id boss", boss_plot_at >= 0 and level_source.substr(boss_plot_at, 260).contains("plot_id = \"boss\""), true)
	_expect_bool("Level01.tscn source has no InventoryPanel", not level_source.contains(OLD_INVENTORY_PANEL) and not level_source.contains(OLD_INVENTORY_GROUP), true)
	_expect_bool("Level01.tscn source has no DialoguePanel/RecycleStation", not level_source.contains(OLD_DIALOGUE_PANEL) and not level_source.contains(OLD_RECYCLE_STATION), true)
	_expect_bool("Level01.tscn source has SpeechBubble", level_source.contains("SpeechBubble"), true)
	_expect_bool("Level01.tscn source has no old Tab hint", not level_source.contains(OLD_TAB_HINT) and not level_source.contains(OLD_TAB), true)
	level.free()


# ================================================================ 3b) 气泡交互（E 规则 / 范围 / 面板 / 「!」）

func _test_bubble_interaction() -> void:
	await _cleanup()
	_reset_state(false, false)  # 自动首显关闭（allow_headless=false 默认）；guide_met=false
	var player := _new_player_stub(Vector3(0, 0, 1.5))
	var npc := _new_npc(false, 0.75)
	await get_tree().process_frame
	npc.call("refresh_state")

	# --- GuideNPC 配置 / 只读接口 / 提示常量 ---
	_expect_bool("guide in interactables group", npc.is_in_group("interactables"), true)
	_expect_bool("guide in guide_npc group", npc.is_in_group("guide_npc"), true)
	_expect_bool("guide is Interactable", npc is Interactable, true)
	_expect_int("guide process_mode ALWAYS", npc.process_mode, Node.PROCESS_MODE_ALWAYS)
	_expect("guide bubble_visible_range 3.6", float(npc.get("bubble_visible_range")), 3.6, 0.001)
	_expect("guide auto_open_delay 0.75", float(npc.get("auto_open_delay")), 0.75, 0.001)
	_expect_bool("guide allow_headless_auto_open false", bool(npc.get("allow_headless_auto_open")), false)
	_expect("guide interaction_range 2.8", float(npc.get("interaction_range")), 2.8, 0.001)
	var anchor := npc.get_node_or_null("BubbleAnchor") as Node3D
	_expect_bool("guide BubbleAnchor exists", anchor != null, true)
	if anchor != null:
		_expect("BubbleAnchor height 2.3", anchor.position.y, 2.3, 0.001)
	var marker := npc.get_node_or_null("Marker") as Label3D
	_expect_bool("guide Marker is Label3D", marker != null, true)
	if marker != null:
		_expect_str("Marker text is !", marker.text, "!")
	var guide_consts := _script_constants(npc)
	_expect_str("guide PROMPT_NORMAL constant", str(guide_consts.get("PROMPT_NORMAL", "")), "按 E 与%s对话 · 按 F 交付选中物品")
	_expect_str("guide PROMPT_CONTINUE constant", str(guide_consts.get("PROMPT_CONTINUE", "")), PROMPT_CONTINUE_TEXT)
	_expect_str("guide PROMPT_SETTLE constant", str(guide_consts.get("PROMPT_SETTLE", "")), PROMPT_SETTLE_TEXT)
	var missing_api: Array[String] = []
	for method_name in ["is_bubble_visible", "is_bubble_on_screen", "is_npc_in_camera_view", "is_marker_visible", "has_unread_guide_content", "get_current_group", "get_current_sentence_index", "get_current_sentence", "get_bubble_hint", "is_player_in_bubble_range", "refresh_state", "secondary_interact", "is_bubble_range_configured"]:
		if not npc.has_method(str(method_name)):
			missing_api.append(str(method_name))
	_expect_bool("GuideNPC debug/test API complete", missing_api.is_empty(), true)
	for method_name in missing_api:
		print("[m5_tutorial_test]   missing guide API: " + method_name)
	_expect_bool("GuideNPC old deliver() API removed", not npc.has_method("deliver"), true)
	_expect_bool("guide bubble range >= interaction range", bool(npc.call("is_bubble_range_configured")), true)
	_expect_bool("guide in camera view (headless)", bool(npc.call("is_npc_in_camera_view")), true)

	# --- 初始状态 ---
	_expect_bool("baseline: bubble hidden", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("baseline: bubble canvas hidden", _bubble.visible, false)
	_expect_bool("baseline: bubble not on screen", bool(npc.call("is_bubble_on_screen")), false)
	_expect_int("baseline: group 0", int(npc.call("get_current_group")), 0)
	_expect_int("baseline: index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("baseline: hint 继续", str(npc.call("get_bubble_hint")), "按 E 继续 ▸")
	_expect_str("baseline: prompt normal", str(npc.call("get_prompt", player)), PROMPT_NORMAL_TEXT)
	_expect_bool("baseline: guide_met false", RunState.guide_met, false)
	_expect_bool("baseline: guide_auto_shown false", RunState.guide_auto_shown, false)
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
	_expect_bool("E1 keeps guide_auto_shown false", RunState.guide_auto_shown, false)
	_expect_bool("E1 bubble logical visible", bool(npc.call("is_bubble_visible")), true)
	_expect_bool("E1 bubble canvas visible", _bubble.visible, true)
	_expect_bool("E1 bubble on screen (headless)", bool(npc.call("is_bubble_on_screen")), true)
	_expect_bool("E1 projected content hidden in headless (logical active kept)", bool(_bubble.call("is_projected_visible")), false)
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
	_expect_str("E1 prompt continue", str(npc.call("get_prompt", player)), PROMPT_CONTINUE_TEXT)
	_expect_bool("E1 does not pause", get_tree().paused, false)
	_expect_int("E1 does not change mouse mode", int(Input.mouse_mode), mouse_before)

	# --- E2/E3/E4/E5：显示中 → 下一句；末句 → 第 1 句循环（D-031：组 0 共 4 句）---
	npc.call("interact", player)
	_expect_int("E2 advances to index 1", int(npc.call("get_current_sentence_index")), 1)
	_expect_str("E2 body = group 0 sentence 2", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 1))
	npc.call("interact", player)
	_expect_int("E3 advances to index 2", int(npc.call("get_current_sentence_index")), 2)
	_expect_str("E3 body = group 0 sentence 3 (D-031 text)", _bubble.get_body_text(), D031_G0_LINE3)
	npc.call("interact", player)
	_expect_int("E4 advances to index 3", int(npc.call("get_current_sentence_index")), 3)
	_expect_str("E4 body = group 0 sentence 4", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 3))
	_expect_bool("E4 bubble still visible", bool(npc.call("is_bubble_visible")), true)
	_expect_bool("E4 still not paused", get_tree().paused, false)
	npc.call("interact", player)
	_expect_int("E5 wraps last sentence back to index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("E5 body = group 0 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 0))
	_expect_bool("E5 still not paused", get_tree().paused, false)
	_expect_int("E5 mouse still unchanged", int(Input.mouse_mode), mouse_before)

	# --- 离开范围：隐藏且进度保留；回来不自动恢复；按 E 显示当前句（不前进）---
	npc.call("interact", player)
	_expect_int("E5 advances to index 1", int(npc.call("get_current_sentence_index")), 1)
	player.position = Vector3(0, 0, 5.0)  # 距离 5m > 3.6m
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("leaving range hides bubble logically", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("leaving range hides bubble canvas", _bubble.visible, false)
	_expect_str("leaving range prompt returns normal", str(npc.call("get_prompt", player)), PROMPT_NORMAL_TEXT)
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
	_expect_str("E then body = group 0 sentence 3", _bubble.get_body_text(), D031_G0_LINE3)

	# --- 自动售货机面板（暂停）打开：隐藏气泡、保留进度；关闭后不自动恢复 ---
	_shop.call("open")
	_expect_bool("shop opens", _shop.visible, true)
	_expect_bool("shop pauses tree", get_tree().paused, true)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("shop open hides bubble logically", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("shop open hides bubble canvas", _bubble.visible, false)
	_expect_int("shop open preserves index 2", int(npc.call("get_current_sentence_index")), 2)
	_shop.call("close")
	_expect_bool("shop close unpauses", get_tree().paused, false)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("bubble stays hidden after shop close", bool(npc.call("is_bubble_visible")), false)
	_expect_int("index preserved after shop panel", int(npc.call("get_current_sentence_index")), 2)
	_expect_bool("marker hidden after shop close (met, no unread)", bool(npc.call("is_marker_visible")), false)

	# --- E 重新显示当前句 idx 2；再按 → idx 3 → 循环回 idx 0（D-031：组 0 共 4 句）---
	npc.call("interact", player)
	_expect_bool("E after shop shows bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_int("E after shop shows current idx 2 (no advance)", int(npc.call("get_current_sentence_index")), 2)
	_expect_str("E after shop body = group 0 sentence 3", _bubble.get_body_text(), D031_G0_LINE3)
	npc.call("interact", player)
	_expect_int("E advances to idx 3 from idx 2", int(npc.call("get_current_sentence_index")), 3)
	_expect_str("E body = group 0 sentence 4", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 3))
	npc.call("interact", player)
	_expect_int("E wraps to index 0 from last sentence", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("E wraps body = group 0 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 0))

	# --- 结算面板（暂停）打开：隐藏气泡、保留进度；ESC 关闭后不自动恢复 ---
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


# ================================================================ 3c) 首次自动显示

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
	_expect_bool("auto show: projected content hidden in headless (logical kept)", bool(_bubble.call("is_projected_visible")), false)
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
	_expect_str("auto show: prompt continue", str(npc.call("get_prompt", player)), PROMPT_CONTINUE_TEXT)

	# 自动首显后被暂停面板（自动售货机）隐藏：仍不算聊过；气泡收起后「!」重新亮起，直到首次 E
	_shop.call("open")
	_expect_bool("auto show: panel opens", _shop.visible, true)
	_expect_bool("auto show: panel pauses tree", get_tree().paused, true)
	await get_tree().process_frame
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("auto show: panel open hides bubble", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("auto show: marker returns while panel open (not met)", bool(npc.call("is_marker_visible")), true)
	_expect_bool("auto show: still not met after panel open", RunState.guide_met, false)
	_expect_bool("auto show: auto_shown stays true after panel open", RunState.guide_auto_shown, true)
	_shop.call("close")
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
	_expect_str("auto show: prompt normal when hidden", str(npc.call("get_prompt", player)), PROMPT_NORMAL_TEXT)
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
	_shop.call("open")
	_expect_bool("auto show blocked: shop opens", _shop.visible, true)
	_expect_bool("auto show blocked: tree paused by panel", get_tree().paused, true)
	npc = _new_npc(true, 0.02)
	await get_tree().create_timer(0.15).timeout
	npc.call("refresh_state")
	_expect_bool("auto show blocked: no bubble while panel open", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("auto show blocked: guide_auto_shown still false", RunState.guide_auto_shown, false)
	_expect_bool("auto show blocked: guide_met still false", RunState.guide_met, false)
	_shop.call("close")
	_expect_bool("auto show blocked: panel close unpauses", get_tree().paused, false)
	await get_tree().create_timer(0.45).timeout
	npc.call("refresh_state")
	_expect_bool("auto show blocked: shows once panel closes", bool(npc.call("is_bubble_visible")), true)
	_expect_str("auto show blocked: body = group 0 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(0, 0))
	_expect_bool("auto show blocked: guide_auto_shown true", RunState.guide_auto_shown, true)
	_expect_bool("auto show blocked: guide_met still false", RunState.guide_met, false)
	_expect_bool("auto show blocked: marker hidden while bubble shown", bool(npc.call("is_marker_visible")), false)
	_expect_int("auto show blocked: index 0", int(npc.call("get_current_sentence_index")), 0)
	await _cleanup([npc, player])

	# e) 到点前组已变化（获得基础核心 → 组 2，不触发蘑菇信号）→ 放弃自动显示（不消耗 auto_shown；只亮「!」）
	_reset_state(false, false)
	player = _new_player_stub(Vector3(0, 0, 1.5))
	npc = _new_npc(true, 0.12)
	await get_tree().create_timer(0.03).timeout
	RunState.add_item("base_core", 108)
	RunState.select_slot(0)
	RunState.deliver_selected_item()
	_expect_int("auto show abandoned: group becomes 2 before delay", RunState.get_guide_group(), 2)
	await get_tree().create_timer(0.3).timeout
	npc.call("refresh_state")
	_expect_bool("auto show abandoned: no bubble", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("auto show abandoned: bubble canvas hidden", _bubble.visible, false)
	_expect_bool("auto show abandoned: guide_auto_shown stays false", RunState.guide_auto_shown, false)
	_expect_bool("auto show abandoned: guide_met stays false", RunState.guide_met, false)
	_expect_int("auto show abandoned: npc current group 2", int(npc.call("get_current_group")), 2)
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
	devtools.set("_shot_path", saved_shot)
	devtools.set("_force_tutorial", saved_force)
	await _cleanup([npc, player])
	_reset_state(false, false)


# ================================================================ 4) 组 0→1 自动显示（F 直接交付触发 / mushroom_delivered 信号）

func _test_group1_auto_show() -> void:
	await _cleanup()

	# a) 范围内：F 直接交付蘑菇（真实 Player + PlayerTool.debug_deliver）→ 组 0→1 自动显示组 1 第 1 句；
	#    不暂停/不改鼠标/不开面板/不一次卖光；已在组 1 再卖蘑菇不重复、不重置当前句
	_reset_state(true, true)  # met=true / auto_shown=true：不自动首显；seen=0 → 初始无未读
	var player := _new_real_player(Vector3(0, 0, 1.5))
	var npc := _new_npc(false, 0.75)
	await get_tree().process_frame
	await get_tree().physics_frame
	npc.call("refresh_state")
	var tool: Node = player.get_node("PlayerTool")
	_expect_bool("group1 a: player in bubble range", bool(npc.call("is_player_in_bubble_range")), true)
	_expect_bool("group1 a: baseline bubble hidden", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("group1 a: baseline marker hidden (met, seen 0)", bool(npc.call("is_marker_visible")), false)
	_expect_int("group1 a: baseline group 0", int(npc.call("get_current_group")), 0)
	_expect_bool("group1 a: baseline not paused", get_tree().paused, false)

	RunState.add_item("mushroom", 20)  # slot 0
	RunState.add_item("carrot", 45)    # slot 1
	RunState.add_item("pumpkin", 82)   # slot 2
	_expect_int("group1 a: three items in inventory", RunState.get_item_count("mushroom") + RunState.get_item_count("carrot") + RunState.get_item_count("pumpkin"), 3)
	RunState.select_slot(0)
	_clear_toast()
	var mouse_before := int(Input.mouse_mode)
	var paused_before := get_tree().paused
	var handled: bool = tool.call("debug_deliver")
	_expect_bool("group1 a: F deliver handled", handled, true)
	_expect_int("group1 a: gold 20 (only selected mushroom sold)", RunState.gold, 20)
	_expect_int("group1 a: only selected item delivered (carrot kept)", RunState.get_item_count("carrot"), 1)
	_expect_int("group1 a: only selected item delivered (pumpkin kept)", RunState.get_item_count("pumpkin"), 1)
	_expect_int("group1 a: auto-select next non-empty slot 1", RunState.get_selected_slot(), 1)
	_expect_bool("group1 a: mushroom flag set", RunState.guide_mushroom_delivered, true)
	_expect_int("group1 a: RunState group 1", RunState.get_guide_group(), 1)
	_expect_int("group1 a: npc group 1", int(npc.call("get_current_group")), 1)
	_expect_int("group1 a: sentence index reset 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("group1 a: bubble auto shown (logical)", bool(npc.call("is_bubble_visible")), true)
	_expect_bool("group1 a: bubble canvas visible", _bubble.visible, true)
	_expect_bool("group1 a: bubble effectively visible (headless/on screen)", bool(npc.call("is_bubble_on_screen")), true)
	_expect_bool("group1 a: projected content hidden in headless while logical bubble stays active", bool(_bubble.call("is_projected_visible")), false)
	_expect_str("group1 a: body = group 1 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(1, 0))
	_expect_str("group1 a: speaker 阿豆", _bubble.get_speaker_text(), "阿豆")
	_expect_str("group1 a: hint 按 E 继续 ▸", _bubble.get_hint_text(), "按 E 继续 ▸")
	_expect_int("group1 a: group 1 marked seen on auto show", RunState.guide_group_seen, 1)
	_expect_bool("group1 a: marker hidden while bubble shown", bool(npc.call("is_marker_visible")), false)
	_expect_bool("group1 a: auto show does not pause", get_tree().paused, false)
	_expect_int("group1 a: auto show does not change mouse", int(Input.mouse_mode), mouse_before)
	_expect_bool("group1 a: auto show keeps guide_met true", RunState.guide_met, true)
	_expect_bool("group1 a: auto show keeps guide_auto_shown true", RunState.guide_auto_shown, true)
	_expect_bool("group1 a: auto show does not open shop", _shop.visible, false)
	_expect_bool("group1 a: auto show does not open result", _result.visible, false)
	_expect_bool("group1 a: no inventory_panel nodes opened", get_tree().get_nodes_in_group(OLD_INVENTORY_GROUP).is_empty(), true)
	_expect_str("group1 a: delivery toast exact", _toast_text(), "交付 蘑菇：+20 金（当前金币 20）")
	_expect_str("group1 a: prompt continue", str(npc.call("get_prompt", player)), PROMPT_CONTINUE_TEXT)
	_expect_bool("group1 a: pause state unchanged", get_tree().paused == paused_before, true)

	# 已在组 1：气泡显示第 2 句时再卖蘑菇 → 不重复自动显示、不重置当前句
	npc.call("interact", player)
	_expect_int("group1 a2: E advances to group 1 sentence 2", int(npc.call("get_current_sentence_index")), 1)
	_expect_str("group1 a2: E body = group 1 sentence 2 (D-031 text)", _bubble.get_body_text(), D031_G1_LINE2)
	_expect_int("group1 a2: add second mushroom slot 0", RunState.add_item("mushroom", 20), 0)
	RunState.select_slot(0)
	_clear_toast()
	handled = tool.call("debug_deliver")
	_expect_bool("group1 a2: second F deliver handled", handled, true)
	_expect_int("group1 a2: gold 40", RunState.gold, 40)
	_expect_int("group1 a2: second mushroom removed", RunState.get_item_count("mushroom"), 0)
	_expect_bool("group1 a2: bubble still visible", bool(npc.call("is_bubble_visible")), true)
	_expect_int("group1 a2: sentence index stays 1 (no repeat auto show/reset)", int(npc.call("get_current_sentence_index")), 1)
	_expect_str("group1 a2: body still group 1 sentence 2", _bubble.get_body_text(), D031_G1_LINE2)
	_expect_int("group1 a2: group stays 1", RunState.get_guide_group(), 1)
	_expect_int("group1 a2: npc group stays 1", int(npc.call("get_current_group")), 1)
	_expect_int("group1 a2: seen stays 1", RunState.guide_group_seen, 1)
	_expect_bool("group1 a2: marker stays hidden", bool(npc.call("is_marker_visible")), false)
	_expect_str("group1 a2: second delivery toast current gold 40", _toast_text(), "交付 蘑菇：+20 金（当前金币 40）")
	_expect_bool("group1 a2: still not paused", get_tree().paused, false)

	# 离开范围后再卖蘑菇（直接交付）：不重复自动显示、不亮「!」、保留当前句；回来不自动恢复，E 显示当前句
	player.global_position = Vector3(0, 0, 6.0)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("group1 a3: leaving range hides bubble", bool(npc.call("is_bubble_visible")), false)
	_expect_int("group1 a3: leaving preserves index 1", int(npc.call("get_current_sentence_index")), 1)
	_expect_bool("group1 a3: marker hidden (met, group 1 seen 1)", bool(npc.call("is_marker_visible")), false)
	RunState.add_item("mushroom", 20)
	RunState.select_slot(RunState.find_item_slot("mushroom"))
	_clear_toast()
	var direct_result: Dictionary = RunState.deliver_selected_item()
	_expect_bool("group1 a3: direct delivery ok", bool(direct_result.get("ok", false)), true)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_int("group1 a3: gold 60", RunState.gold, 60)
	_expect_int("group1 a3: group stays 1", RunState.get_guide_group(), 1)
	_expect_int("group1 a3: npc group stays 1", int(npc.call("get_current_group")), 1)
	_expect_bool("group1 a3: already group 1 -> no repeat auto show", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("group1 a3: no bubble canvas", _bubble.visible, false)
	_expect_bool("group1 a3: marker stays hidden", bool(npc.call("is_marker_visible")), false)
	_expect_int("group1 a3: index stays 1", int(npc.call("get_current_sentence_index")), 1)
	_expect_int("group1 a3: seen stays 1", RunState.guide_group_seen, 1)
	_expect_bool("group1 a3: guide_met/auto_shown unchanged", RunState.guide_met and RunState.guide_auto_shown, true)
	player.global_position = Vector3(0, 0, 1.5)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("group1 a3: walking back does not auto show", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("group1 a3: marker still hidden", bool(npc.call("is_marker_visible")), false)
	npc.call("interact", player)
	_expect_bool("group1 a3: E shows bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_int("group1 a3: E shows current index 1 (not reset)", int(npc.call("get_current_sentence_index")), 1)
	_expect_str("group1 a3: E body = group 1 sentence 2", _bubble.get_body_text(), D031_G1_LINE2)
	_expect_int("group1 a3: seen stays 1", RunState.guide_group_seen, 1)
	await _cleanup([npc, player])

	# b) 不在气泡范围：交付成功（直接交付；F 在范围外不生效）→ 不显示、只亮「!」；走回不自动显示，E 才显示
	await _cleanup()
	_reset_state(true, true)
	player = _new_real_player(Vector3(0, 0, 8.0))
	npc = _new_npc(false, 0.75)
	await get_tree().process_frame
	await get_tree().physics_frame
	npc.call("refresh_state")
	tool = player.get_node("PlayerTool")
	_expect_bool("group1 b: player outside bubble range", bool(npc.call("is_player_in_bubble_range")), false)
	RunState.add_item("mushroom", 20)
	_clear_toast()
	var res: Dictionary = RunState.deliver_selected_item()
	_expect_bool("group1 b: direct delivery ok", bool(res.get("ok", false)), true)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_int("group1 b: gold 20", RunState.gold, 20)
	_expect_bool("group1 b: mushroom flag set", RunState.guide_mushroom_delivered, true)
	_expect_int("group1 b: group 1", RunState.get_guide_group(), 1)
	_expect_int("group1 b: npc group synced 1", int(npc.call("get_current_group")), 1)
	_expect_int("group1 b: index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("group1 b: bubble NOT auto shown out of range", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("group1 b: bubble canvas hidden", _bubble.visible, false)
	_expect_bool("group1 b: marker visible (unread group 1)", bool(npc.call("is_marker_visible")), true)
	_expect_bool("group1 b: unread true", RunState.has_unread_guide_content(), true)
	_expect_int("group1 b: group 1 not seen yet", RunState.guide_group_seen, 0)
	_expect_str("group1 b: prompt normal", str(npc.call("get_prompt", player)), PROMPT_NORMAL_TEXT)
	_expect_bool("group1 b: guide_met/auto_shown unchanged", RunState.guide_met and RunState.guide_auto_shown, true)
	# 范围外按 F：不生效、无提示、不交付
	RunState.add_item("mushroom", 20)
	_clear_toast()
	var f_far: bool = tool.call("debug_deliver")
	_expect_bool("group1 b: F out of interaction range returns false", f_far, false)
	_expect_int("group1 b: F out of range keeps mushroom", RunState.get_item_count("mushroom"), 1)
	_expect_int("group1 b: F out of range keeps gold 20", RunState.gold, 20)
	_expect_str("group1 b: F out of range shows no toast", _toast_text(), "")
	# 走回范围：不自动显示，「!」仍亮
	player.global_position = Vector3(0, 0, 1.5)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("group1 b: walking back does not auto show", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("group1 b: marker still visible before E", bool(npc.call("is_marker_visible")), true)
	_expect_int("group1 b: index still 0", int(npc.call("get_current_sentence_index")), 0)
	npc.call("interact", player)
	_expect_bool("group1 b: E shows bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_int("group1 b: E shows current idx 0 (no advance)", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("group1 b: E body = group 1 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(1, 0))
	_expect_int("group1 b: showing group 1 marks seen 1", RunState.guide_group_seen, 1)
	_expect_bool("group1 b: marker hidden after showing group 1", bool(npc.call("is_marker_visible")), false)
	_expect_bool("group1 b: unread false after showing group 1", RunState.has_unread_guide_content(), false)
	await _cleanup([npc, player])

	# c) 被暂停面板挡住：交付成功（直接交付）但商店打开/树暂停 → 不显示、只亮「!」；关闭后仍不显示；E 才显示
	await _cleanup()
	_reset_state(true, true)
	player = _new_real_player(Vector3(0, 0, 1.5))
	npc = _new_npc(false, 0.75)
	await get_tree().process_frame
	await get_tree().physics_frame
	npc.call("refresh_state")
	RunState.add_item("mushroom", 20)
	_shop.call("open")
	_expect_bool("group1 c: shop open pauses", get_tree().paused, true)
	_expect_bool("group1 c: shop visible", _shop.visible, true)
	var c_result: Dictionary = RunState.deliver_selected_item()
	_expect_bool("group1 c: direct delivery ok while paused", bool(c_result.get("ok", false)), true)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_int("group1 c: gold 20", RunState.gold, 20)
	_expect_int("group1 c: group 1", RunState.get_guide_group(), 1)
	_expect_int("group1 c: npc group 1", int(npc.call("get_current_group")), 1)
	_expect_int("group1 c: index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("group1 c: bubble NOT shown while blocked", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("group1 c: bubble canvas hidden", _bubble.visible, false)
	_expect_bool("group1 c: marker lights for unread group 1", bool(npc.call("is_marker_visible")), true)
	_expect_int("group1 c: group 1 not seen yet", RunState.guide_group_seen, 0)
	_expect_bool("group1 c: unread true", RunState.has_unread_guide_content(), true)
	_shop.call("close")
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("group1 c: close unpauses", get_tree().paused, false)
	_expect_bool("group1 c: bubble stays hidden after close", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("group1 c: marker still visible after close", bool(npc.call("is_marker_visible")), true)
	_expect_int("group1 c: index still 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("group1 c: prompt normal after close", str(npc.call("get_prompt", player)), PROMPT_NORMAL_TEXT)
	npc.call("interact", player)
	_expect_bool("group1 c: E shows bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_str("group1 c: E body = group 1 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(1, 0))
	_expect_int("group1 c: showing marks seen 1", RunState.guide_group_seen, 1)
	_expect_bool("group1 c: marker hidden after showing", bool(npc.call("is_marker_visible")), false)
	await _cleanup([npc, player])

	# d) 只卖核心/作物不触发组 1 自动显示（范围内按 F）：基础核心→组 2、强化核心→组 3、胡萝卜不升组；均不自动显示
	await _cleanup()
	_reset_state(true, true)
	player = _new_real_player(Vector3(0, 0, 1.5))
	npc = _new_npc(false, 0.75)
	await get_tree().process_frame
	await get_tree().physics_frame
	npc.call("refresh_state")
	tool = player.get_node("PlayerTool")
	RunState.add_item("base_core", 108)
	RunState.select_slot(0)
	_clear_toast()
	var core_handled: bool = tool.call("debug_deliver")
	_expect_bool("group1 d: F base core handled", core_handled, true)
	_expect_int("group1 d: gold 108", RunState.gold, 108)
	_expect_bool("group1 d: base flag set", RunState.guide_base_core_obtained, true)
	_expect_bool("group1 d: mushroom flag stays false (core delivery)", RunState.guide_mushroom_delivered, false)
	_expect_int("group1 d: group 2 (not 1)", RunState.get_guide_group(), 2)
	_expect_int("group1 d: npc group 2", int(npc.call("get_current_group")), 2)
	_expect_int("group1 d: index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("group1 d: base core does NOT auto-show", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("group1 d: bubble canvas hidden", _bubble.visible, false)
	_expect_bool("group1 d: marker lights for unread group 2", bool(npc.call("is_marker_visible")), true)
	_expect_int("group1 d: group 2 not seen", RunState.guide_group_seen, 0)
	_expect_bool("group1 d: unread true", RunState.has_unread_guide_content(), true)
	_expect_str("group1 d: toast base core", _toast_text(), "交付 基础核心：+108 金（当前金币 108）")
	_expect_bool("group1 d: not paused/open panel", not get_tree().paused and not _shop.visible and not _result.visible, true)
	# 按 E 才显示组 2 第 1 句
	npc.call("interact", player)
	_expect_bool("group1 d: E shows group 2 bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_str("group1 d: E body = group 2 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(2, 0))
	_expect_int("group1 d: showing group 2 marks seen 2", RunState.guide_group_seen, 2)
	_expect_bool("group1 d: marker hidden after E", bool(npc.call("is_marker_visible")), false)
	# 气泡显示组 2 时交付强化核心（范围内 F）：组 2→3，不自动显示、收气泡、进度归 0、只亮「!」
	RunState.add_item("elite_core", 324)
	RunState.select_slot(RunState.find_item_slot("elite_core"))
	_clear_toast()
	var elite_handled: bool = tool.call("debug_deliver")
	_expect_bool("group1 d: F elite core handled", elite_handled, true)
	_expect_int("group1 d: gold 432", RunState.gold, 432)
	_expect_bool("group1 d: elite flag set", RunState.guide_elite_core_obtained, true)
	_expect_bool("group1 d: mushroom flag still false", RunState.guide_mushroom_delivered, false)
	_expect_int("group1 d: group 3", RunState.get_guide_group(), 3)
	_expect_int("group1 d: npc group 3", int(npc.call("get_current_group")), 3)
	_expect_int("group1 d: group change resets index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("group1 d: group change hides bubble with no auto show", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("group1 d: bubble canvas hidden after elite", _bubble.visible, false)
	_expect_bool("group1 d: marker lights for unread group 3", bool(npc.call("is_marker_visible")), true)
	_expect_int("group1 d: seen stays 2", RunState.guide_group_seen, 2)
	_expect_str("group1 d: toast elite core", _toast_text(), "交付 强化核心：+324 金（当前金币 432）")
	# 交付作物（胡萝卜）：组不变、不自动显示、不重置「!」未读状态
	RunState.add_item("carrot", 45)
	RunState.select_slot(RunState.find_item_slot("carrot"))
	_clear_toast()
	var carrot_handled: bool = tool.call("debug_deliver")
	_expect_bool("group1 d: F carrot handled", carrot_handled, true)
	_expect_int("group1 d: gold 477", RunState.gold, 477)
	_expect_int("group1 d: group stays 3", RunState.get_guide_group(), 3)
	_expect_int("group1 d: npc group stays 3", int(npc.call("get_current_group")), 3)
	_expect_bool("group1 d: crop delivery does NOT auto-show", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("group1 d: marker stays visible for unread group 3", bool(npc.call("is_marker_visible")), true)
	_expect_int("group1 d: seen stays 2 after crop", RunState.guide_group_seen, 2)
	npc.call("interact", player)
	_expect_bool("group1 d: E shows group 3 bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_str("group1 d: E body = group 3 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(3, 0))
	_expect_int("group1 d: showing group 3 marks seen 3", RunState.guide_group_seen, 3)
	_expect_bool("group1 d: marker hidden after group 3 shown", bool(npc.call("is_marker_visible")), false)
	await _cleanup([npc, player])

	# e) guide_met / guide_auto_shown 不变：未聊过/未自动首显时，F 交付触发的组 1 自动显示只置已读，不置两标记
	await _cleanup()
	_reset_state(false, false)
	player = _new_real_player(Vector3(0, 0, 1.5))
	npc = _new_npc(false, 0.75)
	await get_tree().process_frame
	await get_tree().physics_frame
	npc.call("refresh_state")
	tool = player.get_node("PlayerTool")
	_expect_bool("group1 e: baseline guide_met false", RunState.guide_met, false)
	_expect_bool("group1 e: baseline guide_auto_shown false", RunState.guide_auto_shown, false)
	_expect_bool("group1 e: baseline marker visible (not met)", bool(npc.call("is_marker_visible")), true)
	RunState.add_item("mushroom", 20)
	_clear_toast()
	var e_handled: bool = tool.call("debug_deliver")
	_expect_bool("group1 e: F deliver handled", e_handled, true)
	_expect_bool("group1 e: group 1 auto-show bubble visible", bool(npc.call("is_bubble_visible")), true)
	_expect_str("group1 e: body = group 1 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(1, 0))
	_expect_int("group1 e: group 1 seen", RunState.guide_group_seen, 1)
	_expect_bool("group1 e: guide_met stays false after auto show", RunState.guide_met, false)
	_expect_bool("group1 e: guide_auto_shown stays false after auto show", RunState.guide_auto_shown, false)
	_expect_bool("group1 e: unread stays true while not met", RunState.has_unread_guide_content(), true)
	_expect_bool("group1 e: marker hidden while bubble shown", bool(npc.call("is_marker_visible")), false)
	_expect_str("group1 e: prompt continue", str(npc.call("get_prompt", player)), PROMPT_CONTINUE_TEXT)
	# 离开范围：隐藏，「!」重新亮（未聊过）；guide_met/auto_shown 仍不变
	player.global_position = Vector3(0, 0, 6.0)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("group1 e: leave hides bubble", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("group1 e: leave hides canvas", _bubble.visible, false)
	_expect_bool("group1 e: marker returns after leaving (not met)", bool(npc.call("is_marker_visible")), true)
	_expect_bool("group1 e: unread true after leaving", RunState.has_unread_guide_content(), true)
	_expect_bool("group1 e: guide_met still false after leaving", RunState.guide_met, false)
	_expect_bool("group1 e: guide_auto_shown still false after leaving", RunState.guide_auto_shown, false)
	_expect_int("group1 e: index preserved 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("group1 e: prompt normal when hidden", str(npc.call("get_prompt", player)), PROMPT_NORMAL_TEXT)
	# 回来：不自动恢复；按 E 显示当前句（不前进）并首次置 guide_met；不暂停不改鼠标
	player.global_position = Vector3(0, 0, 1.5)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("group1 e: returning does not auto reopen", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("group1 e: marker visible before first E", bool(npc.call("is_marker_visible")), true)
	var mouse_before_e := int(Input.mouse_mode)
	npc.call("interact", player)
	_expect_bool("group1 e: first E sets guide_met true", RunState.guide_met, true)
	_expect_bool("group1 e: E shows bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_int("group1 e: E shows current index 0 (no advance)", int(npc.call("get_current_sentence_index")), 0)
	_expect_str("group1 e: E body = group 1 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(1, 0))
	_expect_bool("group1 e: marker hidden after first E", bool(npc.call("is_marker_visible")), false)
	_expect_bool("group1 e: unread false after first E", RunState.has_unread_guide_content(), false)
	_expect_bool("group1 e: E does not pause", get_tree().paused, false)
	_expect_int("group1 e: E does not change mouse", int(Input.mouse_mode), mouse_before_e)
	_expect_bool("group1 e: guide_auto_shown still false after E", RunState.guide_auto_shown, false)
	await _cleanup([npc, player])

	# f) F 只按与阿豆距离 ≤ 2.8m：3.0m（仍在气泡 3.6m 范围）不生效；2.7m 生效并自动显示组 1
	await _cleanup()
	_reset_state(true, true)
	player = _new_real_player(Vector3(0, 0, 3.0))
	npc = _new_npc(false, 0.75)
	await get_tree().process_frame
	await get_tree().physics_frame
	npc.call("refresh_state")
	tool = player.get_node("PlayerTool")
	_expect_bool("group1 f: 3.0m is within bubble range", bool(npc.call("is_player_in_bubble_range")), true)
	RunState.add_item("mushroom", 20)
	_clear_toast()
	_expect_bool("group1 f: F at 3.0m returns false", tool.call("debug_deliver"), false)
	_expect_int("group1 f: F at 3.0m keeps mushroom", RunState.get_item_count("mushroom"), 1)
	_expect_int("group1 f: F at 3.0m keeps gold 0", RunState.gold, 0)
	_expect_int("group1 f: F at 3.0m keeps guide group 0", RunState.get_guide_group(), 0)
	_expect_int("group1 f: F at 3.0m keeps npc group 0", int(npc.call("get_current_group")), 0)
	_expect_bool("group1 f: F at 3.0m shows no bubble", bool(npc.call("is_bubble_visible")), false)
	_expect_str("group1 f: F at 3.0m shows no toast", _toast_text(), "")
	_expect_bool("group1 f: F at 3.0m does not pause", get_tree().paused, false)
	player.global_position = Vector3(0, 0, 2.7)
	await get_tree().process_frame
	npc.call("refresh_state")
	var f_handled: bool = tool.call("debug_deliver")
	_expect_bool("group1 f: F at 2.7m handled", f_handled, true)
	_expect_int("group1 f: F at 2.7m gold 20", RunState.gold, 20)
	_expect_int("group1 f: F at 2.7m npc group 1", int(npc.call("get_current_group")), 1)
	_expect_bool("group1 f: F at 2.7m auto-shows group 1", bool(npc.call("is_bubble_visible")), true)
	_expect_str("group1 f: F at 2.7m body = group 1 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(1, 0))
	await _cleanup([npc, player])

	# g) GuideNPC.secondary_interact 直接交付（自身不检查距离；距离由 PlayerTool F 入口判定）；旧 deliver() 不存在
	await _cleanup()
	_reset_state(true, true)
	npc = _new_npc(false, 0.75)
	var stub := _new_player_stub(Vector3(0, 0, 8.0))
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("group1 g: GuideNPC old deliver() absent", not npc.has_method("deliver"), true)
	RunState.add_item("mushroom", 20)
	_clear_toast()
	var mouse_before_g := int(Input.mouse_mode)
	var g_handled: bool = npc.call("secondary_interact", stub)
	_expect_bool("group1 g: secondary_interact handled", g_handled, true)
	_expect_int("group1 g: gold 20", RunState.gold, 20)
	_expect_int("group1 g: mushroom removed", RunState.get_item_count("mushroom"), 0)
	_expect_bool("group1 g: mushroom flag set", RunState.guide_mushroom_delivered, true)
	_expect_int("group1 g: group 1", RunState.get_guide_group(), 1)
	_expect_int("group1 g: npc group 1", int(npc.call("get_current_group")), 1)
	_expect_str("group1 g: toast exact", _toast_text(), "交付 蘑菇：+20 金（当前金币 20）")
	_expect_bool("group1 g: far secondary_interact does not auto-show", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("group1 g: marker visible for unread group 1", bool(npc.call("is_marker_visible")), true)
	_expect_int("group1 g: group 1 not seen", RunState.guide_group_seen, 0)
	_expect_bool("group1 g: not paused/opened", not get_tree().paused and not _shop.visible and not _result.visible, true)
	_expect_int("group1 g: mouse unchanged", int(Input.mouse_mode), mouse_before_g)
	# 空槽 / 不可交付：文案逐字、不改数据、不暂停
	_clear_toast()
	var g_empty: bool = npc.call("secondary_interact", stub)
	_expect_bool("group1 g: empty secondary_interact handled", g_empty, true)
	_expect_str("group1 g: empty toast exact", _toast_text(), DELIVER_EMPTY_TOAST_TEXT)
	_expect_int("group1 g: empty keeps gold 20", RunState.gold, 20)
	RunState.add_item("pitchfork")
	RunState.select_slot(RunState.find_item_slot("pitchfork"))
	_clear_toast()
	var g_bad: bool = npc.call("secondary_interact", stub)
	_expect_bool("group1 g: non-deliverable secondary_interact handled", g_bad, true)
	_expect_str("group1 g: non-deliverable toast exact", _toast_text(), DELIVER_NOT_DELIVERABLE_TEXT % "草叉")
	_expect_int("group1 g: non-deliverable keeps item", RunState.get_item_count("pitchfork"), 1)
	_expect_int("group1 g: non-deliverable keeps gold 20", RunState.gold, 20)
	_expect_bool("group1 g: non-deliverable does not pause/open panel", not get_tree().paused and not _shop.visible and not _result.visible, true)
	await _cleanup([npc, stub])
	_reset_state(false, false)


# ================================================================ 6) 阶段 4 全流程

func _test_phase4_flow() -> void:
	await _cleanup()
	_reset_state(true, true)
	RunState.guide_met = true
	RunState.run_active = true
	RunState.run_time = 100.0
	var devtools := get_node_or_null("/root/DevTools")
	var player := _new_real_player(Vector3(0, 0, 1.5)) as Node3D
	var npc := _new_npc(false, 0.75)
	var boss_plot := BOSS_PLOT_SCENE.instantiate() as Node3D
	boss_plot.position = Vector3(4, 0, 0)
	add_child(boss_plot)
	await get_tree().process_frame
	await get_tree().physics_frame
	npc.call("refresh_state")
	var tool: Node = player.get_node("PlayerTool")
	var title := _result.get_node("Root/Center/Panel/Margin/VBox/Title") as Label
	var time_label := _result.get_node("Root/Center/Panel/Margin/VBox/TimeLabel") as Label
	var rating_label := _result.get_node("Root/Center/Panel/Margin/VBox/RatingLabel") as Label
	var hint := _result.get_node("Root/Center/Panel/Margin/VBox/Hint") as Label
	if not RunState.mushroom_delivered.is_connected(_on_mushroom_signal):
		RunState.mushroom_delivered.connect(_on_mushroom_signal)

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

	# 击败霸主南瓜：BossPlot.on_boss_defeated() 不打开结算；停表；掉恰好 1 个霸主核心；新 toast
	RunState.run_time = 123.0
	_clear_toast()
	boss_plot.call("on_boss_defeated")
	boss_plot.call("on_boss_defeated")  # 重复调用不得再掉核心
	var stopped_time := RunState.run_time
	_expect_bool("boss defeat sets boss_defeated", RunState.boss_defeated, true)
	_expect_bool("boss defeat stops run timer (run_active false)", RunState.run_active, false)
	_expect_bool("boss defeat does NOT open ResultPanel", _result.visible, false)
	_expect_bool("boss defeat does not pause tree", get_tree().paused, false)
	_expect_bool("boss defeat does not set boss_result_shown", RunState.boss_result_shown, false)
	_expect_int("boss defeat sets guide group 4", RunState.get_guide_group(), 4)
	_expect_str("boss defeat toast exact (D-026)", _toast_text(), BOSS_DEFEATED_TOAST_TEXT)
	_expect_bool("boss defeat toast drops old E-settle wording", not _toast_text().contains("按 E 结算吧"), true)
	_expect_str("boss plot ritual reset after defeat (D-025 prompt)", str(boss_plot.call("get_prompt", null)), "霸主南瓜地：选中霸主种子按左键种下")
	# D-026 掉落：恰好 1 个 boss_core ItemPickup，value=-1/ammo=-1，不自动入包
	var boss_pickups := _boss_core_pickups()
	_expect_int("boss defeat spawns exactly one boss_core pickup (repeat call included)", boss_pickups.size(), 1)
	var boss_pickup: Node3D = boss_pickups[0] as Node3D if not boss_pickups.is_empty() else null
	if boss_pickup != null:
		_expect_str("boss_core pickup item id", str(boss_pickup.call("get_item_id")), BOSS_CORE_ITEM_ID)
		_expect_str("boss_core pickup held name", str(boss_pickup.call("get_held_name")), BOSS_CORE_NAME)
		_expect_int("boss_core pickup value -1", int(boss_pickup.call("get_value")), -1)
		_expect_int("boss_core pickup ammo -1", int(boss_pickup.call("get_ammo")), -1)
		_expect_str("boss_core pickup prompt exact", str(boss_pickup.call("get_prompt", player)), "按 E 拾取 霸主核心")
		_expect_bool("boss_core pickup in item_pickups/interactables groups", boss_pickup.is_in_group("item_pickups") and boss_pickup.is_in_group("interactables"), true)
		_expect_str("boss_core pickup uses Jewel model visual", str(boss_pickup.call("get_visual_mode")), "model")
		_expect_bool("boss_core pickup is not visual fallback", bool(boss_pickup.call("is_visual_fallback")), false)
	_expect_int("boss_core not auto-added to inventory", RunState.get_item_count("boss_core"), 0)
	await get_tree().create_timer(0.15).timeout
	_expect("boss defeat stops HUD timer", RunState.run_time, stopped_time, 0.001)
	npc.call("refresh_state")
	_expect_int("boss defeat: npc group 4", int(npc.call("get_current_group")), 4)
	_expect_int("boss defeat: sentence index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("boss defeat: bubble hidden (no auto show)", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("boss defeat: marker visible for phase 4", bool(npc.call("is_marker_visible")), true)
	_expect_bool("boss defeat: unread true", RunState.has_unread_guide_content(), true)

	# ① 交付前在阿豆旁按 E：只显示/轮播最后一句，绝不打开结算；“继续”提示
	npc.call("interact", player)
	_expect_bool("phase4 E1: bubble shown", bool(npc.call("is_bubble_visible")), true)
	_expect_bool("phase4 E1: bubble canvas shown", _bubble.visible, true)
	_expect_str("phase4 E1: body = phase 4 line 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(4, 0))
	_expect_str("phase4 E1: hint 按 E 继续 ▸", _bubble.get_hint_text(), HINT_CONTINUE_TEXT)
	_expect_str("phase4 E1: get_bubble_hint continue", str(npc.call("get_bubble_hint")), HINT_CONTINUE_TEXT)
	_expect_str("phase4 E1: prompt continue (D-026 gate)", str(npc.call("get_prompt", player)), PROMPT_CONTINUE_TEXT)
	_expect_int("phase4 E1: index 0", int(npc.call("get_current_sentence_index")), 0)
	_expect_int("phase4 E1: marks group 4 seen", RunState.guide_group_seen, 4)
	_expect_bool("phase4 E1: marker hidden while bubble shown", bool(npc.call("is_marker_visible")), false)
	_expect_bool("phase4 E1: unread still true (result not shown)", RunState.has_unread_guide_content(), true)
	_expect_bool("phase4 E1: result still hidden", _result.visible, false)
	_expect_bool("phase4 E1: boss_result_shown still false", RunState.boss_result_shown, false)
	_expect_bool("phase4 E1: not paused", get_tree().paused, false)
	_expect_bool("phase4 E1: projected content hidden in headless but logical active", bool(_bubble.call("is_projected_visible")), false)
	# 气泡显示中连续按 E：仍只轮播最后一句，绝不打开结算（旧“第二次 E 开结算”作废）
	for press_index in range(3):
		npc.call("interact", player)
		_expect_bool("phase4 E-shown[%d]: result stays hidden" % press_index, _result.visible, false)
		_expect_bool("phase4 E-shown[%d]: tree stays unpaused" % press_index, get_tree().paused, false)
		_expect_bool("phase4 E-shown[%d]: boss_result_shown false" % press_index, RunState.boss_result_shown, false)
		_expect_bool("phase4 E-shown[%d]: bubble still shown" % press_index, bool(npc.call("is_bubble_visible")), true)
		_expect_str("phase4 E-shown[%d]: hint continue" % press_index, str(npc.call("get_bubble_hint")), HINT_CONTINUE_TEXT)
		_expect_str("phase4 E-shown[%d]: body remains last line" % press_index, _bubble.get_body_text(), TutorialDialogue.get_sentence(4, 0))

	# 走开再回来：交付前「!」仍在（未结算）；回来不自动恢复；E 显示最后一句
	player.global_position = Vector3(0, 0, 6.0)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("phase4 leave: bubble hidden", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("phase4 leave: marker returns (boss defeated, result not shown)", bool(npc.call("is_marker_visible")), true)
	_expect_str("phase4 leave: prompt normal while bubble hidden", str(npc.call("get_prompt", player)), PROMPT_NORMAL_TEXT)
	_expect_bool("phase4 leave: result still hidden", _result.visible, false)
	player.global_position = Vector3(0, 0, 1.5)
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_bool("phase4 return: bubble stays hidden", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("phase4 return: marker still visible before E", bool(npc.call("is_marker_visible")), true)
	npc.call("interact", player)
	_expect_bool("phase4 E-return: bubble shown again", bool(npc.call("is_bubble_visible")), true)
	_expect_str("phase4 E-return: hint continue", _bubble.get_hint_text(), HINT_CONTINUE_TEXT)
	_expect_str("phase4 E-return: prompt continue", str(npc.call("get_prompt", player)), PROMPT_CONTINUE_TEXT)
	_expect_bool("phase4 E-return: result still hidden", _result.visible, false)

	# E 拾取霸主核心（必须先拾取；不自动入包、不自动选中）
	_expect_int("phase4: add medkit for auto-select check", RunState.add_item("medkit"), 0)
	_clear_toast()
	if boss_pickup != null:
		boss_pickup.call("interact", player)
	_expect_int("phase4: boss_core picked into first free slot 1", RunState.get_item_count("boss_core"), 1)
	_expect_str("phase4: picked boss_core slot 1", str((RunState.get_slot(1) as Dictionary).get("item_id", "")), "boss_core")
	_expect_int("phase4: boss_core pickup does not auto-select (medkit still selected)", RunState.get_selected_slot(), 0)
	_expect_str("phase4: boss_core pickup toast exact", _toast_text(), "拾取 霸主核心")
	_expect_bool("phase4: boss_core pickup leaves item_pickups group", _boss_core_pickups().is_empty(), true)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_bool("phase4: picked boss_core pickup freed", boss_pickup == null or not is_instance_valid(boss_pickup), true)
	RunState.select_slot(1)
	_expect_str("phase4: selected boss_core", RunState.get_selected_item_id(), "boss_core")
	_expect_str("phase4: HUD ItemInfo boss_core exact", str(_hud.call("get_item_info_text")), "当前物品：霸主核心\n带回阿豆（F）结算")

	# F 距离/暂停保护：不在阿豆 2.8m 内或商店暂停时不生效
	player.global_position = Vector3(0, 0, 3.0)
	_clear_toast()
	_expect_bool("phase4: F boss_core out of guide range returns false", bool(tool.call("debug_deliver")), false)
	_expect_int("phase4: out-of-range F keeps boss_core", RunState.get_item_count("boss_core"), 1)
	_expect_bool("phase4: out-of-range F does not open result", _result.visible, false)
	_expect_str("phase4: out-of-range F shows no toast", _toast_text(), "")
	player.global_position = Vector3(0, 0, 1.5)
	await get_tree().physics_frame
	_shop.call("open")
	_expect_bool("phase4: shop open pauses", get_tree().paused, true)
	_clear_toast()
	_expect_bool("phase4: F boss_core while shop open returns false", bool(tool.call("debug_deliver")), false)
	_expect_int("phase4: shop-paused F keeps boss_core", RunState.get_item_count("boss_core"), 1)
	_expect_bool("phase4: shop-paused F does not set boss_result_shown", RunState.boss_result_shown, false)
	_expect_str("phase4: shop-paused F shows no toast", _toast_text(), "")
	_shop.call("close")
	_expect_bool("phase4: shop close unpauses", get_tree().paused, false)

	# ResultPanel 缺失：toast 提示、不消耗核心、不加金币、不结算、不暂停
	_result.remove_from_group("result_panel")
	_clear_toast()
	_expect_bool("phase4: F boss_core missing ResultPanel handled", bool(tool.call("debug_deliver")), true)
	_expect_str("phase4: missing ResultPanel toast exact", _toast_text(), RESULT_PANEL_MISSING_TOAST_TEXT)
	_expect_int("phase4: missing panel keeps boss_core", RunState.get_item_count("boss_core"), 1)
	_expect_int("phase4: missing panel keeps gold 0", RunState.gold, 0)
	_expect_bool("phase4: missing panel keeps boss_result_shown false", RunState.boss_result_shown, false)
	_expect_bool("phase4: missing panel keeps result hidden", _result.visible, false)
	_expect_bool("phase4: missing panel keeps tree unpaused", get_tree().paused, false)
	_result.add_to_group("result_panel")
	_expect_bool("phase4: ResultPanel restored to group", _result.is_in_group("result_panel"), true)

	# ② F 交付霸主核心：立即打开 ResultPanel、boss_result_shown=true、组 4 已读、! 熄灭、不折金币、不发金币 toast
	RunState.add_gold(7)
	_clear_toast()
	var gold_before_f := RunState.gold
	var mushroom_signals_before_f := _mushroom_signals
	_expect_bool("phase4 F boss_core handled", bool(tool.call("debug_deliver")), true)
	_expect_int("phase4 F: boss_core removed", RunState.get_item_count("boss_core"), 0)
	_expect_int("phase4 F: medkit kept", RunState.get_item_count("medkit"), 1)
	_expect_int("phase4 F: auto-selects next non-empty slot 0 (medkit)", RunState.get_selected_slot(), 0)
	_expect_str("phase4 F: selected item medkit", RunState.get_selected_item_id(), "medkit")
	_expect_bool("phase4 F: result opens immediately", _result.visible, true)
	_expect_bool("phase4 F: tree paused by result", get_tree().paused, true)
	_expect_bool("phase4 F: bubble hidden logically", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("phase4 F: bubble canvas hidden", _bubble.visible, false)
	_expect_bool("phase4 F: ResultPanel.open sets boss_result_shown", RunState.boss_result_shown, true)
	_expect_bool("phase4 F: run_active stays false", RunState.run_active, false)
	_expect_bool("phase4 F: marker hidden after settlement", bool(npc.call("is_marker_visible")), false)
	_expect_bool("phase4 F: unread false after settlement", RunState.has_unread_guide_content(), false)
	_expect_int("phase4 F: group seen 4", RunState.guide_group_seen, 4)
	_expect_int("phase4 F: group 4", RunState.get_guide_group(), 4)
	_expect_int("phase4 F: boss_core not converted to gold", RunState.gold, gold_before_f)
	_expect_bool("phase4 F: no mushroom_delivered signal", _mushroom_signals == mushroom_signals_before_f, true)
	_expect_bool("phase4 F: guide_mushroom_delivered stays false", RunState.guide_mushroom_delivered, false)
	_expect_str("phase4 F: no coin delivery toast", _toast_text(), "")
	_expect_bool("phase4 F: no '交付 霸主核心' gold toast", not _toast_text().contains("交付 霸主核心"), true)
	_expect_str("phase4 F: result title 通关！", title.text, "通关！")
	_expect_str("phase4 F: result time uses stopped run_time", time_label.text, "用时：02:03")
	_expect_str("phase4 F: result rating S for 123s", rating_label.text, "评级：S")
	_expect_contains("phase4 F: result hint has restart", hint.text, "按 R 重开整局")
	_expect_contains("phase4 F: result hint has ESC close", hint.text, "ESC 暂时关闭")

	# ③ ESC 关闭结算：已结算后恢复「按 E 结算」；E 重看最后一句，再 E 重开结算
	_result.call("_unhandled_input", _action_event("ui_cancel"))
	_expect_bool("phase4 ESC: result closes", _result.visible, false)
	_expect_bool("phase4 ESC: tree unpaused", get_tree().paused, false)
	_expect_bool("phase4 ESC: run_active stays false", RunState.run_active, false)
	_expect_bool("phase4 ESC: boss_result_shown stays true", RunState.boss_result_shown, true)
	_expect_bool("phase4 ESC: bubble stays hidden", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("phase4 ESC: marker stays hidden (already settled)", bool(npc.call("is_marker_visible")), false)
	_expect_bool("phase4 ESC: unread stays false", RunState.has_unread_guide_content(), false)
	_expect_str("phase4 ESC: prompt normal while bubble hidden", str(npc.call("get_prompt", player)), PROMPT_NORMAL_TEXT)
	npc.call("interact", player)
	_expect_bool("phase4 repeat: E shows last sentence again", bool(npc.call("is_bubble_visible")), true)
	_expect_str("phase4 repeat: body = phase 4 line 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(4, 0))
	_expect_str("phase4 repeat: hint 按 E 结算 ▸", _bubble.get_hint_text(), HINT_SETTLE_TEXT)
	_expect_str("phase4 repeat: get_bubble_hint settle", str(npc.call("get_bubble_hint")), HINT_SETTLE_TEXT)
	_expect_str("phase4 repeat: prompt settle", str(npc.call("get_prompt", player)), PROMPT_SETTLE_TEXT)
	_expect_bool("phase4 repeat: result still hidden", _result.visible, false)
	_expect_bool("phase4 repeat: not paused", get_tree().paused, false)
	npc.call("interact", player)
	_expect_bool("phase4 repeat: second E reopens result", _result.visible, true)
	_expect_bool("phase4 repeat: paused again", get_tree().paused, true)
	_expect_bool("phase4 repeat: boss_result_shown still true", RunState.boss_result_shown, true)
	_expect_str("phase4 repeat: result title 通关！", title.text, "通关！")
	_expect_bool("phase4 repeat: reopen needs no boss_core", RunState.get_item_count("boss_core") == 0, true)
	_result.call("_unhandled_input", _action_event("ui_cancel"))
	_expect_bool("phase4 repeat: ESC closes again", _result.visible, false)
	_expect_bool("phase4 repeat: unpaused again", get_tree().paused, false)

	# 清理主场景
	await _cleanup([npc, player, boss_plot])
	_result.call("close")
	_reset_state(false, true)

	# ④ 未看最后一句也可直接 F 交付：用 DevTools --deliver-item 帧路径验证；交付后组 4 视为已读、直接结算
	_reset_state(true, true)
	RunState.guide_met = false
	RunState.run_active = true
	RunState.run_time = 55.0
	RunState.guide_group_seen = 3
	player = _new_real_player(Vector3(0, 0, 1.5)) as Node3D
	npc = _new_npc(false, 0.75)
	boss_plot = BOSS_PLOT_SCENE.instantiate() as Node3D
	boss_plot.position = Vector3(4, 0, 0)
	add_child(boss_plot)
	await get_tree().process_frame
	await get_tree().physics_frame
	npc.call("refresh_state")
	boss_plot.call("on_boss_defeated")
	await get_tree().process_frame
	npc.call("refresh_state")
	_expect_int("direct-F baseline: group seen still 3 (no E)", RunState.guide_group_seen, 3)
	_expect_int("direct-F baseline: group 4", RunState.get_guide_group(), 4)
	_expect_bool("direct-F baseline: guide_met still false (never E)", RunState.guide_met, false)
	_expect_bool("direct-F baseline: bubble hidden", bool(npc.call("is_bubble_visible")), false)
	_expect_bool("direct-F baseline: marker visible", bool(npc.call("is_marker_visible")), true)
	var direct_pickups := _boss_core_pickups()
	_expect_int("direct-F: boss_core pickup exists", direct_pickups.size(), 1)
	if not direct_pickups.is_empty():
		(direct_pickups[0] as Node3D).call("interact", player)
	_expect_int("direct-F: boss_core picked", RunState.get_item_count("boss_core"), 1)
	RunState.select_slot(RunState.find_item_slot("boss_core"))
	_expect_bool("direct-F: group still seen 3 before F", RunState.guide_group_seen == 3, true)
	_clear_toast()
	if devtools != null:
		var saved_frame := int(devtools.get("_frame_count"))
		var saved_auto_deliver := bool(devtools.get("_auto_deliver_item"))
		var saved_capture := int(devtools.get("_capture_frame"))
		var saved_show_result := bool(devtools.get("_show_result"))
		devtools.set("_frame_count", 15)
		devtools.set("_auto_deliver_item", true)
		devtools.set("_capture_frame", 60)
		devtools.set("_show_result", false)
		devtools.call("_process", 0.0)
		var deliver_flag_consumed := bool(devtools.get("_auto_deliver_item"))
		devtools.set("_frame_count", saved_frame)
		devtools.set("_auto_deliver_item", saved_auto_deliver)
		devtools.set("_capture_frame", saved_capture)
		devtools.set("_show_result", saved_show_result)
		_expect_bool("direct-F: DevTools --deliver-item consumed", deliver_flag_consumed, false)
	else:
		_expect_bool("direct-F: DevTools autoload present", false, true)
	_expect_bool("direct-F: result opens from F without viewing last sentence", _result.visible, true)
	_expect_bool("direct-F: paused", get_tree().paused, true)
	_expect_bool("direct-F: boss_result_shown true", RunState.boss_result_shown, true)
	_expect_int("direct-F: group 4 marked seen by delivery", RunState.guide_group_seen, 4)
	_expect_bool("direct-F: unread false", RunState.has_unread_guide_content(), false)
	_expect_bool("direct-F: marker hidden", bool(npc.call("is_marker_visible")), false)
	_expect_bool("direct-F: bubble hidden", bool(npc.call("is_bubble_visible")), false)
	_expect_int("direct-F: boss_core removed", RunState.get_item_count("boss_core"), 0)
	_expect_int("direct-F: gold unchanged", RunState.gold, 0)
	_expect_str("direct-F: no coin toast", _toast_text(), "")
	_expect_str("direct-F: result title", title.text, "通关！")
	_expect_str("direct-F: result time 00:55", time_label.text, "用时：00:55")
	_expect_str("direct-F: result rating S", rating_label.text, "评级：S")
	_result.call("_unhandled_input", _action_event("ui_cancel"))
	await _cleanup([npc, player, boss_plot])
	_result.call("close")
	_reset_state(false, true)

	# ⑤ DevTools --guide-group=4 调试路径：只置标记，不生成核心；E 不再足以结算
	_reset_state(true, true)
	RunState.guide_met = true
	if devtools != null:
		devtools.call("_apply_guide_group", 4)
	_expect_bool("guide-group=4 debug: boss_defeated true", RunState.boss_defeated, true)
	_expect_bool("guide-group=4 debug: boss_result_shown false", RunState.boss_result_shown, false)
	_expect_bool("guide-group=4 debug: no boss_core item granted", RunState.get_item_count("boss_core") == 0, true)
	_expect_int("guide-group=4 debug: no boss_core pickup spawned", _boss_core_pickups().size(), 0)
	player = _new_player_stub(Vector3(0, 0, 1.5)) as Node3D
	npc = _new_npc(false, 0.75)
	await get_tree().process_frame
	npc.call("refresh_state")
	npc.call("refresh_state")
	_expect_bool("guide-group=4 debug: marker visible", bool(npc.call("is_marker_visible")), true)
	npc.call("interact", player)
	_expect_bool("guide-group=4 debug: E shows bubble", bool(npc.call("is_bubble_visible")), true)
	_expect_str("guide-group=4 debug: hint continue", _bubble.get_hint_text(), HINT_CONTINUE_TEXT)
	_expect_bool("guide-group=4 debug: result hidden after first E", _result.visible, false)
	npc.call("interact", player)
	npc.call("interact", player)
	_expect_bool("guide-group=4 debug: E never settles", _result.visible, false)
	_expect_bool("guide-group=4 debug: boss_result_shown stays false", RunState.boss_result_shown, false)
	_expect_bool("guide-group=4 debug: tree stays unpaused", get_tree().paused, false)
	_expect_bool("guide-group=4 debug: unread stays true", RunState.has_unread_guide_content(), true)
	await _cleanup([npc, player])
	_reset_state(false, true)

	# ⑥ 死亡仍即时失败面板（不因延迟结算改动）；失败面板不能 ESC 关闭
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

	# ⑦ DevTools --result 直开路径保留（模拟 --result 第 18 帧分支）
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
	if RunState.mushroom_delivered.is_connected(_on_mushroom_signal):
		RunState.mushroom_delivered.disconnect(_on_mushroom_signal)
	_reset_state(false, true)
	_expect_bool("phase4 tests leave result hidden", _result.visible, false)

# ================================================================ 5a) 回归：蘑菇提示 / InputMap / 旧 API / HUD

func _test_regression_and_legacy() -> void:
	await _cleanup()
	_reset_state(false, true)

	# --- D-025 蘑菇提示：按 E 拾取 蘑菇（价值 20 金）；无旧回收站/采集/旧提示 ---
	var mushroom := MUSHROOM_SCENE.instantiate()
	add_child(mushroom)
	await get_tree().process_frame
	var prompt := str(mushroom.call("get_prompt", null))
	_expect_str("mushroom prompt exact (D-025 pickup)", prompt, "按 E 拾取 蘑菇（价值 20 金）")
	_expect_bool("mushroom prompt has no old recycle station", prompt.contains("回收站"), false)
	_expect_bool("mushroom prompt has no old gather wording", not prompt.contains(OLD_E_GATHER) and not prompt.contains(OLD_E_GATHER_KEY) and not prompt.contains("采集"), true)
	await _cleanup([mushroom])

	# --- InputMap：新动作存在（drop_item=Q、deliver=F、hotbar_5=5）；旧动作与 Tab 全部移除 ---
	_expect_bool("InputMap has drop_item action", InputMap.has_action("drop_item"), true)
	_expect_bool("drop_item bound to Q", _action_has_key(InputMap.action_get_events("drop_item"), KEY_Q), true)
	_expect_bool("InputMap has deliver action", InputMap.has_action("deliver"), true)
	_expect_bool("deliver bound to F", _action_has_key(InputMap.action_get_events("deliver"), KEY_F), true)
	_expect_bool("InputMap has hotbar_5 action", InputMap.has_action("hotbar_5"), true)
	_expect_bool("hotbar_5 bound to key 5", _action_has_key(InputMap.action_get_events("hotbar_5"), KEY_5), true)
	_expect_bool("hotbar_1..4 actions retained", InputMap.has_action("hotbar_1") and InputMap.has_action("hotbar_2") and InputMap.has_action("hotbar_3") and InputMap.has_action("hotbar_4"), true)
	_expect_bool("hotbar_1 still key 1", _action_has_key(InputMap.action_get_events("hotbar_1"), KEY_1), true)
	_expect_bool("hotbar_2 still key 2", _action_has_key(InputMap.action_get_events("hotbar_2"), KEY_2), true)
	_expect_bool("hotbar_3 still key 3", _action_has_key(InputMap.action_get_events("hotbar_3"), KEY_3), true)
	_expect_bool("hotbar_4 still key 4", _action_has_key(InputMap.action_get_events("hotbar_4"), KEY_4), true)
	_expect_bool("interact bound to E", _action_has_key(InputMap.action_get_events("interact"), KEY_E), true)
	_expect_bool("restart bound to R", _action_has_key(InputMap.action_get_events("restart"), KEY_R), true)
	_expect_bool("tool_use action exists", InputMap.has_action("tool_use"), true)
	var tool_use_has_mouse := false
	for ev in InputMap.action_get_events("tool_use"):
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			tool_use_has_mouse = true
	_expect_bool("tool_use bound to left mouse button", tool_use_has_mouse, true)
	_expect_bool("InputMap old inventory action removed", not InputMap.has_action("inventory"), true)
	_expect_bool("InputMap old fertilize action removed", not InputMap.has_action("fertilize"), true)
	_expect_bool("InputMap old seed_cycle action removed", not InputMap.has_action("seed_cycle"), true)
	var tab_bound := false
	for action in InputMap.get_actions():
		if str(action).begins_with("ui_"):
			continue
		if _action_has_key(InputMap.action_get_events(action), KEY_TAB):
			tab_bound = true
	_expect_bool("no gameplay action bound to Tab (Tab has no function)", tab_bound, false)

	# --- RunState 旧 API/旧字段全部删除；新 API/信号齐全 ---
	for method_name in ["sell_mushrooms", "deliver_cores_and_mushrooms", "deliver_selected", "recycle_cores", "recycle_elite_cores", "add_core", "add_elite_core", "consume_core", "consume_elite_core", "consume_fertilizer", "add_mushroom", "select_tool", "select_tool_by_id", "cycle_seed", "select_seed", "consume_seed", "seed_count", "core_count", "elite_core_count", "mushroom_total_gold", "core_total_gold", "elite_core_total_gold", "get_seed_info_text"]:
		_expect_bool("RunState old API removed: " + str(method_name), not RunState.has_method(str(method_name)), true)
	for property_name in ["core_values", "elite_core_values", "mushroom_count", "seed_stock", "selected_seed_id", "owned_tools", "current_tool_id", "current_tool_name", "fertilizer_count", "selected_crop", "mushroom_total_gold", "core_total_gold", "elite_core_total_gold", "seed_changed", "tools_changed", "TOOL_SLOTS", "SEED_ORDER", "TOOL_NAMES"]:
		_expect_bool("RunState old field/const removed: " + str(property_name), RunState.get(str(property_name)) == null, true)
	for method_name in ["get_selected_slot", "select_slot", "get_slot", "get_selected_item", "get_selected_item_id", "get_item_count", "find_item_slot", "has_free_slot", "add_item", "remove_item_at", "deliver_selected_item", "set_slot_ammo", "get_item_name", "is_deliverable", "is_seed_item", "is_valued_item", "get_item_use_hint", "format_pickup_prompt", "format_pickup_toast", "buy_item", "reset_run", "get_guide_group", "has_unread_guide_content", "mark_guide_group_seen", "is_shop_item_unlocked", "get_shop_item_lock_hint"]:
		_expect_bool("RunState new API present: " + str(method_name), RunState.has_method(str(method_name)), true)
	_expect_bool("RunState signal inventory_changed present", RunState.has_signal("inventory_changed"), true)
	_expect_bool("RunState signal mushroom_delivered present", RunState.has_signal("mushroom_delivered"), true)
	_expect_bool("RunState signal health_changed present", RunState.has_signal("health_changed"), true)
	for method_name in ["sell_mushrooms", "deliver_cores_and_mushrooms", "add_core", "add_elite_core", "deliver_selected", "get_tool_slot_state", "get_seed_slot_state", "try_secondary_interact"]:
		_expect_bool("test fixture does not expose old API: " + str(method_name), not RunState.has_method(str(method_name)) and not _hud.has_method(str(method_name)) and not _shop.has_method(str(method_name)), true)

	# --- HUD 操作行/旧节点/旧 API（新文本逐字 + 无 Tab/旧称） ---
	_reset_state(false, true)
	var controls_text := str(_hud.get_node("Root/Controls").text)
	_expect_str("HUD controls new text (regression)", controls_text, HUD_CONTROLS_TEXT)
	_expect_bool("HUD controls drop Tab", not controls_text.contains(OLD_TAB), true)
	_expect_bool("HUD controls no old core term", not controls_text.contains(OLD_CORE), true)
	_expect_bool("HUD controls drop old M1 placeholder text", not controls_text.contains("M1 " + "灰盒"), true)
	_expect_bool("HUD has no old seed info node", _hud.get_node_or_null("Root/" + OLD_SEEDINFO_NODE) == null, true)
	_expect_bool("HUD has no old ToolBar/SeedBar nodes", _hud.get_node_or_null("Root/" + OLD_TOOLBAR_NODE) == null and _hud.get_node_or_null("Root/" + OLD_SEEDBAR_NODE) == null, true)
	_expect_bool("HUD has 5 item slots and ItemInfo", _hud.get_node_or_null("Root/ItemBar/ItemSlot5") != null and _hud.get_node_or_null("Root/ItemInfo") != null, true)
	_expect_int("HUD get_item_slot_state(1) works (number '1')", 1 if str((_hud.call("get_item_slot_state", 1) as Dictionary).get("number", "")) == "1" else 0, 1)
	_expect_bool("HUD old get_tool_slot_state/get_seed_slot_state removed", not _hud.has_method("get_tool_slot_state") and not _hud.has_method("get_seed_slot_state"), true)
	# Tab 当前无任何效果：无 inventory 动作 / 无面板打开 / 不暂停
	_expect_bool("Tab has no panel: shop/result hidden", not _shop.visible and not _result.visible and not get_tree().paused, true)
	_expect_bool("Tab has no inventory group nodes", get_tree().get_nodes_in_group(OLD_INVENTORY_GROUP).is_empty(), true)
	_reset_state(false, false)


# ================================================================ 5b) F 新规则（真实 Player + PlayerTool + GuideNPC + Plot + ItemPickup）

func _test_f_rules() -> void:
	await _cleanup()

	# F1) 阿豆旁 F 直接交付：只交付选中（无旧一次卖光）；不暂停/不改鼠标/不开面板；自动选槽；toast 逐字
	_reset_state(true, true)
	var player := _new_real_player(Vector3(0, 0, 0))
	var npc := _new_npc(false, 0.75)
	npc.position = Vector3(0, 0, 1.0)
	await get_tree().process_frame
	await get_tree().physics_frame
	npc.call("refresh_state")
	var tool: Node = player.get_node("PlayerTool")
	RunState.add_item("mushroom", 20)
	RunState.add_item("carrot", 45)
	RunState.add_item("pumpkin", 82)
	RunState.select_slot(0)
	_clear_toast()
	var mouse_before := int(Input.mouse_mode)
	_expect_bool("F1: guide within interaction range (1.0m)", bool(npc.call("is_player_in_bubble_range")), true)
	tool.call("_unhandled_input", _action_event("deliver"))
	_expect_int("F1: F delivers only selected mushroom (+20)", RunState.gold, 20)
	_expect_int("F1: mushroom removed", RunState.get_item_count("mushroom"), 0)
	_expect_int("F1: carrot not sold (no old sell-all)", RunState.get_item_count("carrot"), 1)
	_expect_int("F1: pumpkin not sold (no old sell-all)", RunState.get_item_count("pumpkin"), 1)
	_expect_int("F1: auto-select next non-empty slot 1", RunState.get_selected_slot(), 1)
	_expect_str("F1: toast exact", _toast_text(), "交付 蘑菇：+20 金（当前金币 20）")
	_expect_bool("F1: guide_met/guide_auto_shown unchanged", RunState.guide_met and RunState.guide_auto_shown, true)
	_expect_bool("F1: not paused", get_tree().paused, false)
	_expect_int("F1: mouse unchanged", int(Input.mouse_mode), mouse_before)
	_expect_bool("F1: shop/result stay hidden", not _shop.visible and not _result.visible, true)
	_expect_bool("F1: no inventory_panel group nodes", get_tree().get_nodes_in_group(OLD_INVENTORY_GROUP).is_empty(), true)
	_expect_bool("F1: F auto-shows group 1 (in range, unblocked)", bool(npc.call("is_bubble_visible")), true)
	_expect_str("F1: bubble body = group 1 sentence 1", _bubble.get_body_text(), TutorialDialogue.get_sentence(1, 0))
	_expect_bool("F1: GuideNPC.deliver() old entry absent", not npc.has_method("deliver"), true)

	# 再按 F：当前选中为胡萝卜 → 只交付胡萝卜；组不变、气泡不重置；仍不暂停/不改鼠标
	tool.call("_unhandled_input", _action_event("deliver"))
	_expect_int("F1b: second F delivers carrot only (gold 65)", RunState.gold, 65)
	_expect_int("F1b: carrot removed", RunState.get_item_count("carrot"), 0)
	_expect_int("F1b: pumpkin kept", RunState.get_item_count("pumpkin"), 1)
	_expect_int("F1b: auto-select next non-empty slot 2", RunState.get_selected_slot(), 2)
	_expect_str("F1b: toast exact (gold 65)", _toast_text(), "交付 胡萝卜：+45 金（当前金币 65）")
	_expect_int("F1b: group stays 1", RunState.get_guide_group(), 1)
	_expect_int("F1b: bubble index stays 0 (not re-triggered)", int(npc.call("get_current_sentence_index")), 0)
	_expect_bool("F1b: bubble still visible", bool(npc.call("is_bubble_visible")), true)
	_expect_bool("F1b: not paused / no panel", not get_tree().paused and not _shop.visible and not _result.visible, true)
	_expect_int("F1b: mouse unchanged", int(Input.mouse_mode), mouse_before)

	# 第三次 F：南瓜 → +82；随后空槽 F → 空槽文案；不可交付（草叉）→ 文案逐字；均不改数据/不暂停/不开面板
	tool.call("_unhandled_input", _action_event("deliver"))
	_expect_int("F1c: third F delivers pumpkin only (gold 147)", RunState.gold, 147)
	_expect_int("F1c: pumpkin removed", RunState.get_item_count("pumpkin"), 0)
	_expect_str("F1c: toast exact (gold 147)", _toast_text(), "交付 南瓜：+82 金（当前金币 147）")
	_clear_toast()
	var empty_handled: bool = tool.call("debug_deliver")
	_expect_bool("F1d: F on empty slot handled", empty_handled, true)
	_expect_str("F1d: empty slot toast exact", _toast_text(), DELIVER_EMPTY_TOAST_TEXT)
	_expect_int("F1d: empty slot keeps gold 147", RunState.gold, 147)
	_expect_bool("F1d: empty slot does not pause/open panel", not get_tree().paused and not _shop.visible and not _result.visible, true)
	_expect_int("F1d: mouse unchanged", int(Input.mouse_mode), mouse_before)
	RunState.add_item("pitchfork")
	RunState.select_slot(RunState.find_item_slot("pitchfork"))
	_clear_toast()
	var not_deliverable_handled: bool = tool.call("debug_deliver")
	_expect_bool("F1e: F on pitchfork handled", not_deliverable_handled, true)
	_expect_str("F1e: not-deliverable toast exact", _toast_text(), DELIVER_NOT_DELIVERABLE_TEXT % "草叉")
	_expect_int("F1e: pitchfork kept", RunState.get_item_count("pitchfork"), 1)
	_expect_int("F1e: gold unchanged 147", RunState.gold, 147)
	_expect_bool("F1e: not-deliverable does not pause/open panel", not get_tree().paused and not _shop.visible and not _result.visible, true)
	_expect_bool("F1e: no inventory_panel group nodes", get_tree().get_nodes_in_group(OLD_INVENTORY_GROUP).is_empty(), true)
	await _cleanup([npc, player])

	# F2) 不在范围无动作无提示不施肥；在地块旁（远离阿豆）F 不施肥，左键才施肥
	await _cleanup()
	_reset_state(true, true)
	player = _new_real_player(Vector3(10, 0, 0))
	npc = _new_npc(false, 0.75)
	npc.position = Vector3(10, 0, 20)  # 20m 远
	var plot := PLOT_SCENE.instantiate()
	add_child(plot)
	plot.position = Vector3(10, 0, 1.2)  # 距玩家 1.2m
	await get_tree().process_frame
	await get_tree().physics_frame
	npc.call("refresh_state")
	tool = player.get_node("PlayerTool")
	_expect_bool("F2: player far from guide (not in bubble range)", bool(npc.call("is_player_in_bubble_range")), false)
	# 左键选中种子：2.5m 内最近地块种植
	RunState.add_item("carrot_seed")
	RunState.select_slot(0)
	_expect_bool("F2: LMB seed plants carrot", tool.call("debug_use_tool"), true)
	_expect_int("F2: carrot_seed consumed", RunState.get_item_count("carrot_seed"), 0)
	_expect_contains("F2: plot has carrot crop", str(plot.call("get_prompt", null)), "胡萝卜")
	# 选中肥料，站在地块旁按 F：无动作、无提示、不消耗肥料、不施肥
	RunState.add_item("fertilizer")
	RunState.select_slot(0)
	_clear_toast()
	var mouse_before2 := int(Input.mouse_mode)
	tool.call("_unhandled_input", _action_event("deliver"))
	_expect_str("F2: F near plot (far from guide) shows no toast", _toast_text(), "")
	_expect_int("F2: F near plot keeps fertilizer", RunState.get_item_count("fertilizer"), 1)
	_expect_str("F2: F near plot keeps fertilizer selected", RunState.get_selected_item_id(), "fertilizer")
	_expect_contains("D-033 F2: F near plot does not fertilize crop", str(plot.call("get_crop_status_text")), "肥 0/1")
	_expect_int("F2: F near plot keeps gold 0", RunState.gold, 0)
	_expect_int("F2: F near plot keeps group 0", RunState.get_guide_group(), 0)
	_expect_int("F2: F near plot keeps npc group 0", int(npc.call("get_current_group")), 0)
	_expect_bool("F2: F near plot does not pause/open panel", not get_tree().paused and not _shop.visible and not _result.visible, true)
	_expect_int("F2: F near plot does not change mouse", int(Input.mouse_mode), mouse_before2)
	# 左键（tool_use）才施肥：成功消耗选中 1 个肥料
	tool.call("_unhandled_input", _action_event("tool_use"))
	_expect_int("F2: LMB fertilize consumes the selected fertilizer", RunState.get_item_count("fertilizer"), 0)
	_expect_contains("D-033 F2: LMB fertilize updates crop status", str(plot.call("get_crop_status_text")), "肥 1/1")
	_expect_contains("D-033 F2: LMB fertilize toast", _toast_text(), "施肥成功！")
	await _cleanup([npc, player, plot])

	# F3) 附近有掉落物/成熟作物也可按与阿豆距离交付（不要求阿豆是最近可交互对象；不碰掉落物/作物）
	await _cleanup()
	_reset_state(true, true)
	player = _new_real_player(Vector3(0, 0, 0))
	npc = _new_npc(false, 0.75)
	npc.position = Vector3(0, 0, 1.8)  # 1.8m ≤ 2.8m
	plot = PLOT_SCENE.instantiate()
	add_child(plot)
	plot.position = Vector3(0.9, 0, 0.6)
	await get_tree().process_frame
	await get_tree().physics_frame
	npc.call("refresh_state")
	tool = player.get_node("PlayerTool")
	# 成熟胡萝卜（E 可收获）
	RunState.add_item("carrot_seed")
	RunState.select_slot(0)
	plot.call("use_seed", "carrot_seed")
	# D-032：成熟前置必须先浇水，并在进入成长后清掉随机虫害，再推进剩余时间
	plot.call("water_crop")
	plot.call("debug_advance", 5.1)
	plot.call("_clear_pests")
	plot.call("debug_advance", 5.1)
	_expect_contains("F3: plot has mature carrot (E harvestable)", str(plot.call("get_prompt", null)), "按 E 收获")
	# 地面掉落物（ItemPickup）
	var pickup := ITEM_PICKUP_SCENE.instantiate()
	add_child(pickup)
	pickup.global_position = Vector3(0.4, 0, 0.3)
	pickup.call("setup", {"item_id": "mushroom", "name": "蘑菇", "value": 20, "ammo": -1})
	_expect_bool("F3: pickup joins item_pickups group", pickup.is_in_group("item_pickups"), true)
	# 选中背包里的蘑菇按 F：仍按与阿豆距离交付（1.8m），不碰更近的掉落物/作物
	RunState.add_item("mushroom", 20)
	RunState.select_slot(RunState.find_item_slot("mushroom"))
	_clear_toast()
	var f3_handled: bool = tool.call("debug_deliver")
	_expect_bool("F3: F handled", f3_handled, true)
	_expect_int("F3: F delivers inventory mushroom (+20)", RunState.gold, 20)
	_expect_int("F3: inventory mushroom removed", RunState.get_item_count("mushroom"), 0)
	_expect_bool("F3: nearby pickup NOT picked up (still in item_pickups)", is_instance_valid(pickup) and pickup.is_in_group("item_pickups") and str(pickup.call("get_item_id")) == "mushroom", true)
	_expect_bool("F3: nearby mature crop NOT harvested", RunState.get_item_count("carrot") == 0 and str(plot.call("get_prompt", null)).contains("按 E 收获"), true)
	_expect_str("F3: toast exact", _toast_text(), "交付 蘑菇：+20 金（当前金币 20）")
	_expect_bool("F3: F auto-shows group 1 (in range 1.8m)", bool(npc.call("is_bubble_visible")), true)
	_expect_bool("F3: not paused / no panel", not get_tree().paused and not _shop.visible and not _result.visible, true)
	await _cleanup([npc, player, plot, pickup])

	# F4) 暂停/面板打开时 F 不生效（守卫）：不交付、无提示、不关面板、不暂停变化
	await _cleanup()
	_reset_state(true, true)
	player = _new_real_player(Vector3(0, 0, 0.8))
	npc = _new_npc(false, 0.75)
	npc.position = Vector3(0, 0, 1.0)
	await get_tree().process_frame
	await get_tree().physics_frame
	npc.call("refresh_state")
	tool = player.get_node("PlayerTool")
	RunState.add_item("mushroom", 20)
	_shop.call("open")
	_expect_bool("F4: shop open pauses", get_tree().paused, true)
	_clear_toast()
	var paused_f: bool = tool.call("debug_deliver")
	_expect_bool("F4: F while paused returns false", paused_f, false)
	_expect_int("F4: F while paused keeps mushroom", RunState.get_item_count("mushroom"), 1)
	_expect_int("F4: F while paused keeps gold 0", RunState.gold, 0)
	_expect_int("F4: F while paused keeps group 0", RunState.get_guide_group(), 0)
	_expect_int("F4: F while paused keeps npc group 0", int(npc.call("get_current_group")), 0)
	_expect_str("F4: F while paused shows no toast", _toast_text(), "")
	_expect_bool("F4: shop stays open", _shop.visible, true)
	_shop.call("close")
	_expect_bool("F4: shop close unpauses", get_tree().paused, false)
	await _cleanup([npc, player])
	_reset_state(false, false)


# ================================================================ 工具

func _on_mushroom_signal() -> void:
	_mushroom_signals += 1


func _reset_state(met: bool = false, auto_shown: bool = true) -> void:
	_hide_all_panels()
	RunState.reset_run()
	RunState.reset_health()
	RunState.guide_met = met
	RunState.guide_auto_shown = auto_shown


func _hide_all_panels() -> void:
	get_tree().paused = false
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


func _new_real_player(pos: Vector3 = Vector3(0, 0, 1.5)) -> Node:
	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	player.set_physics_process(false)
	player.set_process(false)
	player.global_position = pos
	return player


func _new_npc(allow_headless: bool = false, delay: float = 0.75, pos: Vector3 = Vector3.ZERO) -> Node:
	var npc := GUIDE_SCENE.instantiate()
	npc.set("allow_headless_auto_open", allow_headless)
	npc.set("auto_open_delay", delay)
	npc.position = pos
	add_child(npc)
	return npc


## DevTools 字段快照（typed Array 字段用 duplicate 保存，恢复时对活数组 clear/append）
func _dev_snapshot(devtools: Node) -> Dictionary:
	return {
		"grant_ops": (devtools.get("_grant_ops") as Array).duplicate(),
		"grant_tools": (devtools.get("_grant_tools") as Array).duplicate(),
		"grant_items": (devtools.get("_grant_items") as Array).duplicate(),
		"give_seeds": (devtools.get("_give_seeds") as Dictionary).duplicate(),
		"demo_cores": int(devtools.get("_demo_cores")),
		"elite_cores": int(devtools.get("_elite_cores")),
		"give_boss_seed": bool(devtools.get("_give_boss_seed")),
		"guide_group": int(devtools.get("_guide_group")),
		"select_slot": int(devtools.get("_select_slot")),
		"seed_id": str(devtools.get("_seed_id")),
		"tool_id": str(devtools.get("_tool_id")),
		"auto_ritual": bool(devtools.get("_auto_ritual")),
		"auto_deliver": bool(devtools.get("_auto_deliver_item")),
		"auto_drop": bool(devtools.get("_auto_drop_item")),
	}


## 清空 DevTools 授权/选择字段（typed Array 通过活引用 clear，避免 set 类型不匹配）
func _dev_clear_grants(devtools: Node) -> void:
	var ops: Array = devtools.get("_grant_ops")
	ops.clear()
	var tools: Array = devtools.get("_grant_tools")
	tools.clear()
	devtools.set("_grant_items", [])
	devtools.set("_give_seeds", {})
	devtools.set("_demo_cores", 0)
	devtools.set("_elite_cores", 0)
	devtools.set("_give_boss_seed", false)
	devtools.set("_guide_group", -1)
	devtools.set("_select_slot", 0)
	devtools.set("_seed_id", "")
	devtools.set("_tool_id", "")


func _dev_restore(devtools: Node, snapshot: Dictionary) -> void:
	var ops: Array = devtools.get("_grant_ops")
	ops.clear()
	ops.append_array(snapshot.get("grant_ops", []))
	var tools: Array = devtools.get("_grant_tools")
	tools.clear()
	tools.append_array(snapshot.get("grant_tools", []))
	devtools.set("_grant_items", snapshot.get("grant_items", []))
	devtools.set("_give_seeds", snapshot.get("give_seeds", {}))
	devtools.set("_demo_cores", int(snapshot.get("demo_cores", 0)))
	devtools.set("_elite_cores", int(snapshot.get("elite_cores", 0)))
	devtools.set("_give_boss_seed", bool(snapshot.get("give_boss_seed", false)))
	devtools.set("_guide_group", int(snapshot.get("guide_group", -1)))
	devtools.set("_select_slot", int(snapshot.get("select_slot", 0)))
	devtools.set("_seed_id", str(snapshot.get("seed_id", "")))
	devtools.set("_tool_id", str(snapshot.get("tool_id", "")))
	devtools.set("_auto_ritual", bool(snapshot.get("auto_ritual", false)))
	devtools.set("_auto_deliver_item", bool(snapshot.get("auto_deliver", false)))
	devtools.set("_auto_drop_item", bool(snapshot.get("auto_drop", false)))


func _clear_toast() -> void:
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("show_toast"):
		_hud.call("show_toast", "")


func _toast_text() -> String:
	return str(_hud.get_node("Root/Toast").text)


## D-026：当前场景里 boss_core 的 ItemPickup（通常应为 0 或 1 个）
func _boss_core_pickups() -> Array:
	var found: Array = []
	for pickup in get_tree().get_nodes_in_group("item_pickups"):
		if pickup != null and pickup.has_method("get_item_id") and str(pickup.call("get_item_id")) == BOSS_CORE_ITEM_ID:
			found.append(pickup)
	return found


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
		parts.append(str(item.get("price_text", "")))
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


# ---- 静态扫描辅助（术语/旧 API/旧面板） ----

func _script_constants(node: Node) -> Dictionary:
	var script: Script = node.get_script() as Script
	if script == null:
		return {}
	return script.get_script_constant_map()


## 提取 `func xxx(` 到下一个顶层 `\nfunc ` 之间的源码区域（用于检查函数实现；去掉整行注释，避免注释里的说明/历史词误判）
func _function_region(source: String, signature: String) -> String:
	var start := source.find(signature)
	if start < 0:
		return ""
	var next := source.find("\nfunc ", start + signature.length())
	var region := source.substr(start) if next < 0 else source.substr(start, next - start)
	return _strip_comment_lines(region)


## 去掉整行注释（GDScript 以 # 开头的行）；注释里的历史说明不计入旧 API/旧称扫描
func _strip_comment_lines(source: String) -> String:
	var kept: Array[String] = []
	for raw_line in source.split("\n"):
		if raw_line.strip_edges().begins_with("#"):
			continue
		kept.append(raw_line)
	return "\n".join(kept)


func _is_ident_char(ch: String) -> bool:
	if ch == "":
		return false
	if ch == "_":
		return true
	return (ch >= "0" and ch <= "9") or (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z")


## 标识符边界匹配旧 API token（避免 deliver_selected 误伤 deliver_selected_item、fertilize 误伤 fertilize_crop 等）
func _contains_token(text: String, token: String) -> bool:
	if token.is_empty():
		return false
	var from := 0
	while true:
		var idx := text.find(token, from)
		if idx < 0:
			return false
		var before := "" if idx == 0 else text.substr(idx - 1, 1)
		var after_pos := idx + token.length()
		var after := "" if after_pos >= text.length() else text.substr(after_pos, 1)
		if (before == "" or not _is_ident_char(before)) and (after == "" or not _is_ident_char(after)):
			return true
		from = idx + 1
	return false


## 旧菜单词「交付物品」特例：前面紧邻「可」字的「可交付物品」是现行表述，不算旧词
func _line_has_term(line: String, term: String) -> bool:
	if term == OLD_DELIVERY_ITEM_WORD:
		var from := 0
		while true:
			var idx := line.find(term, from)
			if idx < 0:
				return false
			var before := "" if idx == 0 else line.substr(idx - 1, 1)
			if before != "可":
				return true
			from = idx + 1
		return false
	return line.contains(term)


## 现行文档旧称豁免：整行必须显式含 HISTORY_MARKERS 之一（D-025/D-026/D-027/D-028 取代/历史标注）；表格行同样按整行判定
func _is_history_line(line: String) -> bool:
	for marker in HISTORY_MARKERS:
		if line.contains(str(marker)):
			return true
	return false


func _unique_strings(items: Array) -> Array[String]:
	var out: Array[String] = []
	for item in items:
		if not out.has(str(item)):
			out.append(str(item))
	return out


## 扫描文件字典：返回 "path:line: [命中] 行内容" 列表；.gd 可 strip_comments（只查非注释代码行）；
## allow_history 仅用于现行文档（整行含 D-025/D-026/历史标注等才豁免）。
func _scan_files(files: Dictionary, literals: Array, tokens: Array, strip_comments: bool, allow_history: bool) -> Array[String]:
	var offenders: Array[String] = []
	var paths := files.keys()
	paths.sort()
	for path in paths:
		var content := str(files[path])
		var line_no := 0
		for raw_line in content.split("\n"):
			line_no += 1
			var trimmed := raw_line.strip_edges()
			if strip_comments and trimmed.begins_with("#"):
				continue
			if allow_history and _is_history_line(raw_line):
				continue
			var found: Array[String] = []
			for term in literals:
				if _line_has_term(raw_line, str(term)):
					found.append(str(term))
			for token in tokens:
				if _contains_token(raw_line, str(token)):
					found.append(str(token))
			if not found.is_empty():
				offenders.append("%s:%d: [%s] %s" % [str(path), line_no, ", ".join(_unique_strings(found)), trimmed.substr(0, 150)])
	return offenders


func _scan_doc_lines(path: String, content: String) -> Array[String]:
	var files := {path: content}
	return _scan_files(files, DOC_OLD_LITERALS, OLD_API_TOKENS, false, true)


## 活跃测试不得 preload/load 已删除的 InventoryPanel 场景/脚本
func _scan_tests_for_removed_panel(files: Dictionary) -> Array[String]:
	var offenders: Array[String] = []
	var removed_paths: Array = [OLD_INVENTORY_SCENE_PATH, OLD_INVENTORY_SCRIPT_PATH, OLD_INVENTORY_SCRIPT_PATH + ".uid"]
	var paths := files.keys()
	paths.sort()
	for path in paths:
		var content := str(files[path])
		var line_no := 0
		for raw_line in content.split("\n"):
			line_no += 1
			if not raw_line.contains("preload(") and not raw_line.contains("load("):
				continue
			for removed in removed_paths:
				if raw_line.contains(str(removed)):
					offenders.append("%s:%d: %s" % [str(path), line_no, raw_line.strip_edges().substr(0, 150)])
					break
	return offenders


func _report_offenders(prefix: String, offenders: Array) -> void:
	for offender in offenders:
		print("[m5_tutorial_test]   %s: %s" % [prefix, str(offender)])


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
	if ok:
		_ok_count += 1
	else:
		_failed = true
		_fail_count += 1
	print("[m5_tutorial_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if ok:
		_ok_count += 1
	else:
		_failed = true
		_fail_count += 1
	print("[m5_tutorial_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if ok:
		_ok_count += 1
	else:
		_failed = true
		_fail_count += 1
	print("[m5_tutorial_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if ok:
		_ok_count += 1
	else:
		_failed = true
		_fail_count += 1
	print("[m5_tutorial_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])


func _expect(label: String, actual: float, expected: float, tolerance: float) -> void:
	var ok := absf(actual - expected) <= tolerance
	if ok:
		_ok_count += 1
	else:
		_failed = true
		_fail_count += 1
	print("[m5_tutorial_test] %s %s: %.3f (expected %.3f +- %.3f)" % ["OK  " if ok else "FAIL", label, actual, expected, tolerance])
