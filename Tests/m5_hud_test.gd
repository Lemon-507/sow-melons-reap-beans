extends Node
## D-025/D-026 HUD / 图标 / 商店 UI 专项回归测试（D-025 重写；D-026 适配 15 个 item_id 与 4 个新模型）
##
## 运行（唯一日志；直接命令）：
##   $env:APPDATA = (Join-Path (Get-Location) '.engine_data'); & tools/engine/godot.exe --headless --path . `
##     --quit-after 1200 --scene res://Tests/m5_hud_test.tscn --log-file logs/owner_hud.log *> logs/owner_hud.out.txt
## 说明：Godot 日志写入 --log-file，stdout 重定向可能为空；结果看 logs/owner_hud.log 与 logs/owner_hud.out.txt。
##
## 覆盖（D-025 测试计划 §2；按实际实现对齐）：
## A) 结构/布局：逻辑画布 1152×648（窗口 1280×720）；HUD layer 10 / SpeechBubble layer 9；
##    ItemBar 5 槽 92×92、间隔 10、底 -36、居中（x 326..826 / y 520..612）；
##    Number 1..5 常驻（槽内 8,4 / 24×22）、SeedBadge「种」右上（槽内 58,4 / 28×22）；
##    ItemInfo 左下 16..316 / 510..604、autowrap、14px、outline 3；Controls 逐字、13px、单行不截断、y 618..640；
##    保留节点（HP/Timer/Debug/Prompt/Ammo/Gold/Boss/CropInfo/Crosshair/Toast/HitFlash）原位；
##    旧工具栏/旧种子栏节点与旧只读 API 全部删除；新元素与旧元素互不重叠；HUD 全部 Control mouse_filter=IGNORE、无按钮。
## B) 槽位状态/样式：初始 5 空第 1 格 selected；空槽可选且用 selected 样式；selected/normal/empty 三态色值；
##    数字常驻；只读 API 13 键与越界 {}；HP 保留订阅。
## C) 15 类物品逐一：ItemInfo 两行逐字（第一行名称 + RunState.get_item_use_hint 第二行）、价值随槽位 value；
##    种子角标仅 3 种子可见、seed_badge_text 恒「种」、is_seed；图标懒创建 / 回退符号 / 视口 / 绘制顺序。
## D) 图标生命周期：初始 0 Icon / 0 SubViewport；逐件创建；同槽换物复用同一 Icon 实例；
##    空槽释放 Icon/视口；5 槽最多 5 组件 / 5 视口；非 UPDATE_ALWAYS、一次性渲染；reset_run 清空释放。
## E) ItemIcon3D：15 配置；4 武器与 carrot/pumpkin 原配置不变；3 种子复用路径且 fill 0.64–0.72 小于收获物；
##    肥料/医疗包新路径；D-026 蘑菇/基础核心/强化核心/霸主核心 4 个新模型路径；15 个非空模型路径全部存在；
##    缺失 override 时才回退 2D Fallback 并显示符号 菇/核/强/霸核；未知 item「?」；
##    未知 item「?」；缺失 override 安全回退并可在同一实例恢复；幂等/切换清理；fill 通过相机正交尺寸实测。
## F) 暂停中商店购买联调（HUD + ShopPanel + Player/PlayerTool）：草叉/喷壶/种子/肥料/步枪/手枪/医疗包；
##    不 await 立即检查槽位/图标/选中/ItemInfo/金币；买种自动选中；满格失败不改；基础核心被步枪消耗腾位；
##    AmmoInfo 由 PlayerTool 在暂停中随 inventory_changed 即时刷新；close 取消暂停；手工 emit 刷新；HUD 订阅正确。
## G) AmmoInfo：仅选中手枪/步枪显示（其余 12 类物品/空槽隐藏）；手枪 6/6、步枪 30/30；换弹中文案与完成；逐帧同步。
## H) 清理/InputMap：旧 HUD 节点与旧 API 不存在；HUD/ItemIcon3D/ShopPanel 脚本与 HUD 场景无旧标识符/旧文案；
##    旧物品栏面板文件不存在；InputMap 新动作/键位（drop_item=Q/81、deliver=F/70、hotbar_5=5/53）；
##    旧种子循环/旧施肥/旧物品栏动作已删除；project.godot 无旧动作与旧物品栏键位绑定。
##
## 说明：不 preload 已删除的旧面板、不引用旧工具栏/旧种子栏脚本；布局按实际视口换算（窗口 1280×720 → 逻辑 1152×648，
## 元素底边/中心锚定）；旧名/旧文案字面量在测试源码中以拼接构造，避免测试自身残留旧词。随机性：无。

const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
const SHOP_SCENE := preload("res://Scenes/UI/ShopPanel.tscn")
const PLAYER_SCENE := preload("res://Scenes/Player/Player.tscn")
const BUBBLE_SCENE := preload("res://Scenes/UI/SpeechBubble.tscn")
const ICON_SCRIPT := preload("res://Scripts/ui/ItemIcon3D.gd")

## 操作行逐字（空格 + 中点 + 空格分隔）
const CONTROLS_TEXT := "WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付"
## 空槽 ItemInfo 逐字
const EMPTY_INFO_TEXT := "当前物品：空"
## 种子角标逐字
const BADGE_TEXT := "种"
## 选中槽边框色（橙金）
const SELECTED_COLOR := Color(1.0, 0.88, 0.4, 1.0)

const ALL_ITEMS: Array[String] = [
	"pitchfork", "watering_can", "pistol", "rifle",
	"carrot_seed", "pumpkin_seed", "boss_seed",
	"carrot", "pumpkin", "mushroom", "base_core", "elite_core",
	"fertilizer", "medkit", "boss_core",
]
const SEED_ITEMS: Array[String] = ["carrot_seed", "pumpkin_seed", "boss_seed"]
## 非枪械物品（AmmoInfo 应隐藏）
const NON_GUN_ITEMS: Array[String] = [
	"pitchfork", "watering_can", "carrot_seed", "pumpkin_seed", "boss_seed",
	"carrot", "pumpkin", "mushroom", "base_core", "elite_core", "fertilizer", "medkit", "boss_core",
]
## D-026：4 个新模型物品；模型缺失/override 缺失时才回退 2D Fallback，符号仍保留
const D026_NEW_MODEL_SYMBOLS := {"mushroom": "菇", "base_core": "核", "elite_core": "强", "boss_core": "霸核"}
## 带价值物品的调试默认值（add_item 省略 value 时）
const VALUE_DEFAULTS := {"mushroom": 20, "carrot": 45, "pumpkin": 82, "base_core": 150, "elite_core": 450}
## 自定义 value 验证（槽位 value 变化 → ItemInfo 第二行价值随之变化）
const VALUE_ITEM_CUSTOM := {"mushroom": 25, "carrot": 60, "pumpkin": 90, "base_core": 108, "elite_core": 324}
const VALUE_ITEM_INFO_TEXT := {
	"mushroom": "当前物品：蘑菇\n价值 25 金 · 交给阿豆（F）",
	"carrot": "当前物品：胡萝卜\n价值 60 金 · 交给阿豆（F）",
	"pumpkin": "当前物品：南瓜\n价值 90 金 · 交给阿豆（F）",
	"base_core": "当前物品：基础核心\n价值 108 金 · 可买步枪 / 交给阿豆（F）",
	"elite_core": "当前物品：强化核心\n价值 324 金 · 可喂霸主南瓜 / 交给阿豆（F）",
}

## 15 个物品显示名（与 RunState.ITEM_NAMES 一致；逐字核对）
const ITEM_NAMES := {
	"pitchfork": "草叉",
	"watering_can": "喷壶",
	"pistol": "手枪",
	"rifle": "步枪",
	"carrot_seed": "胡萝卜种子",
	"pumpkin_seed": "南瓜种子",
	"boss_seed": "霸主种子",
	"carrot": "胡萝卜",
	"pumpkin": "南瓜",
	"mushroom": "蘑菇",
	"base_core": "基础核心",
	"elite_core": "强化核心",
	"fertilizer": "肥料",
	"medkit": "医疗包",
	"boss_core": "霸主核心",
}

## ItemInfo 第二行（默认 value；与 RunState.get_item_use_hint 逐字一致）
const ITEM_HINT_TEXT := {
	"pitchfork": "左键：近战攻击",
	"watering_can": "左键：给作物浇水",
	"pistol": "左键：射击（15 伤害 / 6 发）",
	"rifle": "左键：射击（15 伤害 / 30 发）",
	"carrot_seed": "左键：种植 / 套种胡萝卜",
	"pumpkin_seed": "左键：种植南瓜",
	"boss_seed": "左键：在霸主南瓜地种下",
	"carrot": "价值 45 金 · 交给阿豆（F）",
	"pumpkin": "价值 82 金 · 交给阿豆（F）",
	"mushroom": "价值 20 金 · 交给阿豆（F）",
	"base_core": "价值 150 金 · 可买步枪 / 交给阿豆（F）",
	"elite_core": "价值 450 金 · 可喂霸主南瓜 / 交给阿豆（F）",
	"fertilizer": "左键：对作物施肥（每株最多 1 次，收获售价 +30）",
	"medkit": "左键：回复 50 HP",
	"boss_core": "带回阿豆（F）结算",
}

## ItemInfo 完整两行（默认 value）
const ITEM_INFO_TEXT := {
	"pitchfork": "当前物品：草叉\n左键：近战攻击",
	"watering_can": "当前物品：喷壶\n左键：给作物浇水",
	"pistol": "当前物品：手枪\n左键：射击（15 伤害 / 6 发）",
	"rifle": "当前物品：步枪\n左键：射击（15 伤害 / 30 发）",
	"carrot_seed": "当前物品：胡萝卜种子\n左键：种植 / 套种胡萝卜",
	"pumpkin_seed": "当前物品：南瓜种子\n左键：种植南瓜",
	"boss_seed": "当前物品：霸主种子\n左键：在霸主南瓜地种下",
	"carrot": "当前物品：胡萝卜\n价值 45 金 · 交给阿豆（F）",
	"pumpkin": "当前物品：南瓜\n价值 82 金 · 交给阿豆（F）",
	"mushroom": "当前物品：蘑菇\n价值 20 金 · 交给阿豆（F）",
	"base_core": "当前物品：基础核心\n价值 150 金 · 可买步枪 / 交给阿豆（F）",
	"elite_core": "当前物品：强化核心\n价值 450 金 · 可喂霸主南瓜 / 交给阿豆（F）",
	"fertilizer": "当前物品：肥料\n左键：对作物施肥（每株最多 1 次，收获售价 +30）",
	"medkit": "当前物品：医疗包\n左键：回复 50 HP",
	"boss_core": "当前物品：霸主核心\n带回阿豆（F）结算",
}

## 4 武器原配置（D-024 原值，D-025 不变）
const WEAPON_CONFIGS := {
	"pitchfork": {
		"path": "res://Assets/Models/Weapons/Pitchfork/Pitchfork.glb",
		"yaw": 0.0, "pitch": 0.0, "roll": 0.0, "fill": 0.90, "exposure": 1.05, "symbol": "叉",
	},
	"watering_can": {
		"path": "res://Assets/Models/Weapons/WateringCan/WaterCan.glb",
		"yaw": 0.0, "pitch": 0.0, "roll": 0.0, "fill": 0.86, "exposure": 1.0, "symbol": "壶",
	},
	"pistol": {
		"path": "res://Assets/Models/Weapons/Pistol/Pistol.glb",
		"yaw": 0.0, "pitch": 0.0, "roll": 0.0, "fill": 0.88, "exposure": 1.38, "symbol": "枪",
	},
	"rifle": {
		"path": "res://Assets/Models/Weapons/AssaultRifle/Assault_Rifle.glb",
		"yaw": -75.0, "pitch": 14.0, "roll": 0.0, "fill": 0.88, "exposure": 1.45, "symbol": "步",
	},
}
## 2 作物原配置（D-024 原值，D-025 不变）
const CROP_CONFIGS := {
	"carrot": {
		"path": "res://Assets/Models/Crops/Carrot/Carrot.glb",
		"yaw": 24.0, "pitch": 0.0, "roll": 0.0, "fill": 0.88, "exposure": 1.0, "symbol": "萝",
	},
	"pumpkin": {
		"path": "res://Assets/Models/Crops/Pumpkin/Pumpkin.glb",
		"yaw": 10.0, "pitch": 0.0, "roll": 0.0, "fill": 0.88, "exposure": 0.86, "symbol": "瓜",
	},
}
## 3 种子配置（复用模型、fill 更小）
const SEED_SYMBOLS := {"carrot_seed": "萝种", "pumpkin_seed": "瓜种", "boss_seed": "霸种"}
const SEED_REUSE := {"carrot_seed": "carrot", "pumpkin_seed": "pumpkin", "boss_seed": "pumpkin"}
const SEED_EXPECTED_PATHS := {
	"carrot_seed": "res://Assets/Models/Crops/Carrot/Carrot.glb",
	"pumpkin_seed": "res://Assets/Models/Crops/Pumpkin/Pumpkin.glb",
	"boss_seed": "res://Assets/Models/Boss/Pumpkin/Pumpkin.glb",
}
## D-025/D-026 新素材配置（模型路径 + fill 区间 + 回退符号）
const NEW_ITEM_CONFIGS := {
	"fertilizer": {
		"path": "res://Assets/Models/Items/Fertilizer/FertilizerBag.glb",
		"fill_min": 0.76, "fill_max": 0.84, "symbol": "肥",
	},
	"medkit": {
		"path": "res://Assets/Models/Items/Medkit/FirstAidKit.glb",
		"fill_min": 0.76, "fill_max": 0.84, "symbol": "医",
	},
	"mushroom": {
		"path": "res://Assets/Models/Items/Mushroom/Mushrooms.glb",
		"fill_min": 0.80, "fill_max": 0.94, "symbol": "菇",
	},
	"base_core": {
		"path": "res://Assets/Models/Items/BaseCore/Gem.glb",
		"fill_min": 0.80, "fill_max": 0.94, "symbol": "核",
	},
	"elite_core": {
		"path": "res://Assets/Models/Items/EliteCore/GemGreen.glb",
		"fill_min": 0.80, "fill_max": 0.94, "symbol": "强",
	},
	"boss_core": {
		"path": "res://Assets/Models/Items/BossCore/Jewel.glb",
		"fill_min": 0.80, "fill_max": 0.94, "symbol": "霸核",
	},
}

## 旧名称/旧文案：拼接构造，使“无残留”扫描时本测试源码自身不含旧字面量
const OLD_TOOLBAR := "Tool" + "Bar"
const OLD_TOOLSLOT := "Tool" + "Slot"
const OLD_SEEDBAR := "Seed" + "Bar"
const OLD_SEEDSLOT := "Seed" + "Slot"
const OLD_SEEDHINT := "Seed" + "Hint"
const OLD_SEEDINFO := "Seed" + "Info"
const OLD_COUNT := "Cou" + "nt"
const OLD_TAB := "T" + "ab"
const OLD_TOOL_SLOT_STATE := "get_tool_" + "slot_state"
const OLD_SEED_SLOT_STATE := "get_seed_" + "slot_state"
const OLD_SEED_INFO_TEXT := "get_seed_" + "info_text"
const OLD_SELECT_TOOL := "select_" + "tool"
const OLD_SEED_STOCK := "seed_" + "stock"
const OLD_SEED_CHANGED := "seed_" + "changed"
const OLD_TOOLS_CHANGED := "tools_" + "changed"
const OLD_OWNED_TOOLS := "owned_" + "tools"
const OLD_CURRENT_TOOL := "current_" + "tool_id"
const OLD_INVENTORY_PANEL_SNAKE := "inventory_" + "panel"
const OLD_INVENTORY_PANEL_CAMEL := "Inventory" + "Panel"
const OLD_ACTION_SEED_CYCLE := "seed_" + "cycle"
const OLD_ACTION_FERTILIZE := "fertil" + "ize"
const OLD_ACTION_INVENTORY := "invent" + "ory"
const OLD_TEXT_TOOL_SWITCH := "1-4 " + "切换工具"
const OLD_TEXT_SEED_CYCLE := "Q " + "切换种子"
const OLD_TEXT_FERTILIZE := "F " + "施肥/交付"
const OLD_TEXT_SEED_HINT := "按Q" + "切换种子"
const OLD_TEXT_TAB := "Tab " + "物品栏"
const OLD_TEXT_M1 := "M1 " + "灰盒"
## HUD/ItemIcon3D/ShopPanel/HUD.tscn 的旧标识符/旧文案扫描清单（全部由常量拼接，测试源码自身不含旧字面量）
const OLD_SCAN_TOKENS: Array[String] = [
	OLD_TOOLBAR, OLD_TOOLSLOT, OLD_SEEDBAR, OLD_SEEDSLOT, OLD_SEEDHINT, OLD_SEEDINFO, OLD_COUNT,
	OLD_TOOL_SLOT_STATE, OLD_SEED_SLOT_STATE, OLD_SEED_INFO_TEXT, OLD_SELECT_TOOL, OLD_SEED_STOCK,
	OLD_SEED_CHANGED, OLD_TOOLS_CHANGED, OLD_OWNED_TOOLS, OLD_CURRENT_TOOL,
	OLD_INVENTORY_PANEL_SNAKE, OLD_INVENTORY_PANEL_CAMEL, OLD_TAB,
	OLD_TEXT_TOOL_SWITCH, OLD_TEXT_SEED_CYCLE, OLD_TEXT_FERTILIZE, OLD_TEXT_SEED_HINT, OLD_TEXT_TAB, OLD_TEXT_M1,
]

var _failed: bool = false
var _hud: CanvasLayer = null
var _shop: CanvasLayer = null
var _player: CharacterBody3D = null
var _player_tool: Node = null
var _inv_signal_count: int = 0


func _ready() -> void:
	# headless 默认可见矩形是 1152×1152；设窗口 1280×720 后 stretch(canvas_items, expand) 得到逻辑画布 1152×648
	get_window().size = Vector2i(1280, 720)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().paused = false
	RunState.reset_run()

	var shop_scene: PackedScene = SHOP_SCENE
	_hud = HUD_SCENE.instantiate() as CanvasLayer
	add_child(_hud)
	_shop = shop_scene.instantiate() as CanvasLayer
	add_child(_shop)
	RunState.inventory_changed.connect(_on_inv_changed)
	await get_tree().process_frame
	await get_tree().process_frame

	# Player.tscn 带 Camera3D/ViewModel/PlayerTool；PlayerTool 通过 hud 组找到本测试的 HUD
	var player_node := PLAYER_SCENE.instantiate()
	add_child(player_node)
	_player = player_node as CharacterBody3D
	if _player != null:
		_player.set_physics_process(false)
		_player_tool = _player.get_node_or_null("PlayerTool")
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame

	await _test_structure_and_layout()
	await _test_boss_warning()
	await _test_slot_states_and_styles()
	await _test_item_info_and_badges()
	await _test_icon_lifecycle_and_limits()
	await _test_item_icon_component()
	await _test_pause_shop_purchase_refresh()
	await _test_ammo_info()
	await _test_cleanup_and_inputmap()

	# 清理：确保关闭商店/取消暂停/断开自建信号连接
	if _shop != null and _shop.visible:
		_shop.call("close")
	get_tree().paused = false
	RunState.reset_run()
	if RunState.inventory_changed.is_connected(_on_inv_changed):
		RunState.inventory_changed.disconnect(_on_inv_changed)
	await get_tree().process_frame
	print("[m5_hud_test] frames_used=%d" % Engine.get_process_frames())
	print("[m5_hud_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


func _on_inv_changed() -> void:
	_inv_signal_count += 1


# ================================================================ A) 结构 / 布局

func _test_structure_and_layout() -> void:
	RunState.reset_run()
	await get_tree().process_frame

	_expect_bool("HUD instantiable and in tree", is_instance_valid(_hud) and _hud.is_inside_tree(), true)
	_expect_bool("HUD is CanvasLayer", _hud is CanvasLayer, true)
	_expect_int("HUD layer 10", (_hud as CanvasLayer).layer, 10)
	_expect_bool("HUD in hud group", _hud.is_in_group("hud"), true)
	_expect_bool("HUD exposes get_item_slot_state", _hud.has_method("get_item_slot_state"), true)
	_expect_bool("HUD exposes get_item_info_text", _hud.has_method("get_item_info_text"), true)
	_expect_bool("HUD exposes get_controls_text", _hud.has_method("get_controls_text"), true)
	_expect_bool("HUD exposes set_ammo_info (PlayerTool interface)", _hud.has_method("set_ammo_info"), true)
	_expect_bool("HUD exposes set_prompt", _hud.has_method("set_prompt"), true)
	_expect_bool("HUD exposes set_crop_info", _hud.has_method("set_crop_info"), true)
	_expect_bool("HUD exposes show_toast", _hud.has_method("show_toast"), true)
	_expect_bool("D-030 HUD exposes show_boss_warning", _hud.has_method("show_boss_warning"), true)
	_expect_bool("D-030 HUD exposes clear_boss_warning", _hud.has_method("clear_boss_warning"), true)
	_expect_bool("HUD dropped old tool slot API", not _hud.has_method(OLD_TOOL_SLOT_STATE), true)
	_expect_bool("HUD dropped old seed slot API", not _hud.has_method(OLD_SEED_SLOT_STATE), true)
	_expect_bool("HUD dropped old seed info API", not _hud.has_method(OLD_SEED_INFO_TEXT), true)

	# SpeechBubble 仍为 layer 9（低于 HUD 10）
	var bubble: Node = BUBBLE_SCENE.instantiate()
	add_child(bubble)
	_expect_bool("SpeechBubble is CanvasLayer", bubble is CanvasLayer, true)
	if bubble is CanvasLayer:
		_expect_int("SpeechBubble layer 9", (bubble as CanvasLayer).layer, 9)
		_expect_bool("SpeechBubble layer below HUD", (bubble as CanvasLayer).layer < (_hud as CanvasLayer).layer, true)
	bubble.queue_free()

	# 逻辑画布 1152×648（窗口 1280×720）
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_expect_bool("logical viewport is 1152x648", vp.is_equal_approx(Vector2(1152.0, 648.0)), true)
	var root := _hud.get_node("Root") as Control
	_expect_bool("Root is Control", root != null, true)
	_expect_rect("Root covers logical viewport", root.get_global_rect(), Rect2(0.0, 0.0, vp.x, vp.y))

	# 保留节点 + 新节点齐全
	var required_paths: Array[String] = [
		"Root", "Root/Prompt", "Root/Toast", "Root/HPBar", "Root/HPBar/HPText", "Root/TimerLabel",
		"Root/AmmoInfo", "Root/GoldLabel", "Root/BossBar", "Root/BossBar/BossText", "Root/CropInfo",
		"Root/Crosshair", "Root/HitFlash", "Root/Debug", "Root/ItemBar",
		"Root/ItemBar/ItemSlot1", "Root/ItemBar/ItemSlot2", "Root/ItemBar/ItemSlot3",
		"Root/ItemBar/ItemSlot4", "Root/ItemBar/ItemSlot5", "Root/ItemInfo", "Root/Controls",
		"Root/BossWarning",
	]
	for path in required_paths:
		_expect_bool("HUD has " + path, _hud.get_node_or_null(path) != null, true)

	# 节点类型
	_expect_bool("HPBar is ProgressBar", _hud.get_node("Root/HPBar") is ProgressBar, true)
	_expect_bool("HPBar/HPText is Label", _hud.get_node("Root/HPBar/HPText") is Label, true)
	_expect_bool("BossBar is ProgressBar", _hud.get_node("Root/BossBar") is ProgressBar, true)
	_expect_bool("BossBar/BossText is Label", _hud.get_node("Root/BossBar/BossText") is Label, true)
	for label_path in ["Root/TimerLabel", "Root/Debug", "Root/Prompt", "Root/AmmoInfo", "Root/GoldLabel", "Root/CropInfo", "Root/Crosshair", "Root/Toast", "Root/ItemInfo", "Root/Controls", "Root/BossWarning"]:
		_expect_bool(label_path + " is Label", _hud.get_node(label_path) is Label, true)
	_expect_bool("HitFlash is ColorRect", _hud.get_node("Root/HitFlash") is ColorRect, true)
	_expect_bool("ItemBar is HBoxContainer", _hud.get_node("Root/ItemBar") is HBoxContainer, true)

	# 旧节点/旧 API 已删除（根下与任意层级均不存在）
	_expect_bool("HUD has no old toolbar container", _hud.get_node_or_null("Root/" + OLD_TOOLBAR) == null and _hud.find_child(OLD_TOOLBAR, true, false) == null, true)
	_expect_bool("HUD has no old seed bar container", _hud.get_node_or_null("Root/" + OLD_SEEDBAR) == null and _hud.find_child(OLD_SEEDBAR, true, false) == null, true)
	_expect_bool("HUD has no old seed slot", _hud.get_node_or_null("Root/" + OLD_SEEDBAR + "/" + OLD_SEEDSLOT) == null and _hud.find_child(OLD_SEEDSLOT, true, false) == null, true)
	_expect_bool("HUD has no old seed hint", _hud.get_node_or_null("Root/" + OLD_SEEDBAR + "/" + OLD_SEEDHINT) == null and _hud.find_child(OLD_SEEDHINT, true, false) == null, true)
	_expect_bool("HUD has no old seed info node", _hud.find_child(OLD_SEEDINFO, true, false) == null, true)
	_expect_bool("HUD has no old seed count label", _hud.find_child(OLD_COUNT, true, false) == null, true)
	for index in range(1, 5):
		_expect_bool("HUD has no old tool slot %d path" % index, _hud.get_node_or_null("Root/" + OLD_TOOLBAR + "/" + OLD_TOOLSLOT + str(index)) == null, true)
		_expect_bool("HUD has no node named old tool slot %d" % index, _hud.find_child(OLD_TOOLSLOT + str(index), true, false) == null, true)

	# ItemBar：HBoxContainer，5 槽、间隔 10、居中、底 -36（逻辑 1152×648 → x 326..826 / y 520..612）
	var item_bar := _hud.get_node("Root/ItemBar") as HBoxContainer
	_expect_int("ItemBar has 5 slots", item_bar.get_child_count(), 5)
	_expect_int("ItemBar alignment center", item_bar.alignment, BoxContainer.ALIGNMENT_CENTER)
	_expect_int("ItemBar separation 10", item_bar.get_theme_constant("separation"), 10)
	_expect_bool("ItemBar mouse_filter IGNORE", item_bar.mouse_filter == Control.MOUSE_FILTER_IGNORE, true)
	var bar_rect := item_bar.get_global_rect()
	_expect_rect("ItemBar logical rect (326,520,500,92)", bar_rect, Rect2(326.0, 520.0, 500.0, 92.0))
	_expect_rect("ItemBar rect from viewport edges", bar_rect, Rect2(vp.x * 0.5 - 250.0, vp.y - 128.0, 500.0, 92.0))
	_expect_bool("ItemBar centered on logical canvas", absf(bar_rect.get_center().x - vp.x * 0.5) <= 0.5, true)
	_expect_bool("ItemBar bottom is -36 from bottom", absf(bar_rect.end.y - (vp.y - 36.0)) <= 0.5, true)
	_expect_bool("ItemBar inside viewport", bar_rect.position.x >= 0.0 and bar_rect.end.x <= vp.x + 0.5 and bar_rect.position.y >= 0.0 and bar_rect.end.y <= vp.y + 0.5, true)

	# 5 个槽：92×92、间隔 10、槽 x=326/428/530/632/734、Number 1..5、SeedBadge 右上、初始无 Icon
	var last_right := -1.0
	var slot_xs := [326.0, 428.0, 530.0, 632.0, 734.0]
	for index in range(1, 6):
		var slot_name := "ItemSlot%d" % index
		_expect_str("ItemBar child%d is %s" % [index - 1, slot_name], str(item_bar.get_child(index - 1).name), slot_name)
		var slot := _hud_slot(index)
		_expect_bool(slot_name + " is Panel", slot != null and slot is Panel, true)
		if slot == null:
			continue
		var slot_rect := slot.get_global_rect()
		_expect_rect(slot_name + " logical rect", slot_rect, Rect2(float(slot_xs[index - 1]), 520.0, 92.0, 92.0))
		_expect_rect(slot_name + " rect relative to ItemBar", slot_rect, Rect2(bar_rect.position.x + float(index - 1) * 102.0, bar_rect.position.y, 92.0, 92.0))
		_expect_bool(slot_name + " is 92x92", absf(slot_rect.size.x - 92.0) <= 0.5 and absf(slot_rect.size.y - 92.0) <= 0.5, true)
		_expect_bool(slot_name + " custom_minimum_size 92x92", slot.custom_minimum_size.is_equal_approx(Vector2(92.0, 92.0)), true)
		_expect_bool(slot_name + " laid out left to right", slot_rect.position.x > last_right, true)
		_expect_bool(slot_name + " gap from previous slot is 10", (absf(slot_rect.position.x - last_right - 10.0) <= 0.5) if index > 1 else true, true)
		last_right = slot_rect.end.x
		_expect_bool(slot_name + " inside ItemBar", slot_rect.position.x >= bar_rect.position.x - 0.5 and slot_rect.end.x <= bar_rect.end.x + 0.5 and slot_rect.position.y >= bar_rect.position.y - 0.5 and slot_rect.end.y <= bar_rect.end.y + 0.5, true)
		_expect_bool(slot_name + " mouse_filter IGNORE", slot.mouse_filter == Control.MOUSE_FILTER_IGNORE, true)

		var number := slot.get_node_or_null("Number") as Label
		_expect_bool(slot_name + " has Number Label", number != null, true)
		if number != null:
			_expect_str(slot_name + " Number text", number.text, str(index))
			_expect_bool(slot_name + " Number visible", number.visible, true)
			_expect_bool(slot_name + " Number mouse_filter IGNORE", number.mouse_filter == Control.MOUSE_FILTER_IGNORE, true)
			_expect_int(slot_name + " Number font size 14", number.get_theme_font_size("font_size"), 14)
			_expect_int(slot_name + " Number outline 4", number.get_theme_constant("outline_size"), 4)
			_expect_rect(slot_name + " Number rect (slot+8,4 24x22)", number.get_global_rect(), Rect2(slot_rect.position + Vector2(8.0, 4.0), Vector2(24.0, 22.0)))

		var badge := slot.get_node_or_null("SeedBadge") as Label
		_expect_bool(slot_name + " has SeedBadge Label", badge != null, true)
		if badge != null:
			_expect_str(slot_name + " SeedBadge text", badge.text, BADGE_TEXT)
			_expect_bool(slot_name + " SeedBadge hidden initially", not badge.visible, true)
			_expect_bool(slot_name + " SeedBadge mouse_filter IGNORE", badge.mouse_filter == Control.MOUSE_FILTER_IGNORE, true)
			_expect_int(slot_name + " SeedBadge font size 13", badge.get_theme_font_size("font_size"), 13)
			_expect_int(slot_name + " SeedBadge outline 4", badge.get_theme_constant("outline_size"), 4)
			var badge_rect := badge.get_global_rect()
			_expect_rect(slot_name + " SeedBadge rect (slot+58,4 28x22)", badge_rect, Rect2(slot_rect.position + Vector2(58.0, 4.0), Vector2(28.0, 22.0)))
			_expect_bool(slot_name + " SeedBadge sits top-right inside slot", badge_rect.position.x > slot_rect.position.x + slot_rect.size.x * 0.5 and badge_rect.end.x <= slot_rect.end.x + 0.5 and badge_rect.position.y >= slot_rect.position.y - 0.5 and badge_rect.end.y < slot_rect.position.y + slot_rect.size.y * 0.5, true)
			if number != null:
				_expect_bool(slot_name + " Number and SeedBadge do not overlap", not number.get_global_rect().intersects(badge_rect), true)
		_expect_bool(slot_name + " has no Icon initially (lazy creation)", slot.get_node_or_null("Icon") == null, true)

	# ItemInfo：锚定左下，逻辑 16..316 / 510..604（300×94）
	var info := _hud.get_node("Root/ItemInfo") as Label
	_expect_bool("ItemInfo is Label", info != null, true)
	var info_rect := Rect2()
	if info != null:
		info_rect = info.get_global_rect()
		_expect_bool("ItemInfo anchored bottom-left", absf(info.anchor_left) <= 0.0001 and absf(info.anchor_top - 1.0) <= 0.0001 and absf(info.anchor_right) <= 0.0001 and absf(info.anchor_bottom - 1.0) <= 0.0001, true)
		_expect_rect("ItemInfo logical rect 16..316 x 510..604", info_rect, Rect2(16.0, 510.0, 300.0, 94.0))
		_expect_rect("ItemInfo rect from viewport bottom", info_rect, Rect2(16.0, vp.y - 138.0, 300.0, 94.0))
		_expect_str("ItemInfo initial text", info.text, EMPTY_INFO_TEXT)
		_expect_str("get_item_info_text initial", str(_hud.call("get_item_info_text")), EMPTY_INFO_TEXT)
		_expect_bool("ItemInfo autowrap enabled", info.autowrap_mode != TextServer.AUTOWRAP_OFF, true)
		_expect_int("ItemInfo font size 14", info.get_theme_font_size("font_size"), 14)
		_expect_int("ItemInfo outline 3", info.get_theme_constant("outline_size"), 3)
		_expect_int("ItemInfo vertical alignment top", info.vertical_alignment, VERTICAL_ALIGNMENT_TOP)
		_expect_bool("ItemInfo mouse_filter IGNORE", info.mouse_filter == Control.MOUSE_FILTER_IGNORE, true)

	# Controls：逐字、13px、单行不换行、居中、y 618..640、宽度不截断
	var controls := _hud.get_node("Root/Controls") as Label
	_expect_str("Controls text exact", controls.text, CONTROLS_TEXT)
	_expect_str("get_controls_text exact", str(_hud.call("get_controls_text")), CONTROLS_TEXT)
	_expect_bool("Controls is single line", not controls.text.contains("\n"), true)
	_expect_int("Controls autowrap OFF", controls.autowrap_mode, TextServer.AUTOWRAP_OFF)
	_expect_int("Controls horizontal alignment center", controls.horizontal_alignment, HORIZONTAL_ALIGNMENT_CENTER)
	_expect_int("Controls font size 13", controls.get_theme_font_size("font_size"), 13)
	_expect_bool("Controls mouse_filter IGNORE", controls.mouse_filter == Control.MOUSE_FILTER_IGNORE, true)
	var controls_rect := controls.get_global_rect()
	_expect_rect("Controls logical rect 16..1136 x 618..640", controls_rect, Rect2(16.0, 618.0, 1120.0, 22.0))
	_expect_rect("Controls rect from viewport", controls_rect, Rect2(vp.x * 0.5 - 560.0, vp.y - 30.0, 1120.0, 22.0))
	_expect_bool("Controls horizontally centered", absf(controls_rect.get_center().x - vp.x * 0.5) <= 0.5, true)
	var controls_font := controls.get_theme_font("font")
	var controls_font_size := controls.get_theme_font_size("font_size")
	var controls_text_width := controls_font.get_string_size(controls.text, HORIZONTAL_ALIGNMENT_LEFT, -1, controls_font_size).x
	_expect_bool("Controls text fits its rect (not truncated)", controls_text_width <= controls_rect.size.x + 0.5, true)
	_expect_bool("Controls text fits logical viewport with margins", controls_text_width <= vp.x - 16.0, true)
	_expect_bool("Controls width 1120 fits logical canvas", controls_rect.size.x <= vp.x + 0.5, true)
	var old_fragments: Array[String] = [OLD_TAB, OLD_TEXT_TOOL_SWITCH, OLD_TEXT_SEED_CYCLE, OLD_TEXT_FERTILIZE, OLD_TEXT_SEED_HINT, OLD_TEXT_TAB]
	for fragment_index in range(old_fragments.size()):
		_expect_bool("Controls drops old operation-hint fragment #%d" % (fragment_index + 1), not controls.text.contains(old_fragments[fragment_index]), true)

	# 保留元素原位/原样
	var hp_rect := (_hud.get_node("Root/HPBar") as Control).get_global_rect()
	var hp_text_rect := (_hud.get_node("Root/HPBar/HPText") as Control).get_global_rect()
	var timer_rect := (_hud.get_node("Root/TimerLabel") as Control).get_global_rect()
	var debug_rect := (_hud.get_node("Root/Debug") as Control).get_global_rect()
	var prompt_rect := (_hud.get_node("Root/Prompt") as Control).get_global_rect()
	var ammo_rect := (_hud.get_node("Root/AmmoInfo") as Control).get_global_rect()
	var gold_rect := (_hud.get_node("Root/GoldLabel") as Control).get_global_rect()
	var boss_rect := (_hud.get_node("Root/BossBar") as Control).get_global_rect()
	var boss_text_rect := (_hud.get_node("Root/BossBar/BossText") as Control).get_global_rect()
	var crop_rect := (_hud.get_node("Root/CropInfo") as Control).get_global_rect()
	var crosshair_rect := (_hud.get_node("Root/Crosshair") as Control).get_global_rect()
	var toast_rect := (_hud.get_node("Root/Toast") as Control).get_global_rect()
	var hitflash_rect := (_hud.get_node("Root/HitFlash") as Control).get_global_rect()

	_expect_rect("HPBar preserved rect 16..248 x 12..42", hp_rect, Rect2(16.0, 12.0, 232.0, 30.0))
	_expect_rect("HPBar/HPText fills HPBar", hp_text_rect, hp_rect)
	_expect_rect("TimerLabel preserved rect 16..320 x 48..72", timer_rect, Rect2(16.0, 48.0, 304.0, 24.0))
	_expect_rect("Debug preserved rect 16..500 x 78..102", debug_rect, Rect2(16.0, 78.0, 484.0, 24.0))
	_expect_rect("Prompt preserved rect 176..976 x 476..506", prompt_rect, Rect2(vp.x * 0.5 - 400.0, vp.y - 172.0, 800.0, 30.0))
	_expect_rect("AmmoInfo preserved rect 892..1136 x 508..538", ammo_rect, Rect2(vp.x - 260.0, vp.y - 140.0, 244.0, 30.0))
	_expect_rect("GoldLabel preserved rect 892..1136 x 544..574", gold_rect, Rect2(vp.x - 260.0, vp.y - 104.0, 244.0, 30.0))
	_expect_rect("BossBar preserved rect 256..896 x 10..34", boss_rect, Rect2(vp.x * 0.5 - 320.0, 10.0, 640.0, 24.0))
	_expect_rect("BossBar/BossText fills BossBar", boss_text_rect, boss_rect)
	_expect_rect("CropInfo preserved rect 592..1136 x 12..40", crop_rect, Rect2(vp.x - 560.0, 12.0, 544.0, 28.0))
	_expect_rect("Crosshair preserved rect 566..586 x 308..340", crosshair_rect, Rect2(vp.x * 0.5 - 10.0, vp.y * 0.5 - 16.0, 20.0, 32.0))
	_expect_rect("Toast preserved rect 256..896 x 372..408", toast_rect, Rect2(vp.x * 0.5 - 320.0, vp.y * 0.5 + 48.0, 640.0, 36.0))
	var boss_warning_rect := (_hud.get_node("Root/BossWarning") as Control).get_global_rect()
	_expect_rect("D-030 BossWarning rect 96..1056 x 224..278 (screen middle)", boss_warning_rect, Rect2(vp.x * 0.5 - 480.0, vp.y * 0.5 - 100.0, 960.0, 54.0))
	_expect_bool("D-030 BossWarning does not overlap Crosshair", not boss_warning_rect.intersects(crosshair_rect), true)
	_expect_bool("D-030 BossWarning does not overlap Toast", not boss_warning_rect.intersects(toast_rect), true)
	_expect_bool("D-030 BossWarning does not overlap Prompt", not boss_warning_rect.intersects(prompt_rect), true)
	_expect_bool("D-030 BossWarning does not overlap ItemBar", not boss_warning_rect.intersects(bar_rect), true)
	_expect_rect("HitFlash covers logical viewport", hitflash_rect, Rect2(0.0, 0.0, vp.x, vp.y))

	# 保留元素的默认状态
	_expect_bool("Prompt hidden by default", not (_hud.get_node("Root/Prompt") as Control).visible, true)
	_expect_bool("Toast hidden by default", not (_hud.get_node("Root/Toast") as Control).visible, true)
	_expect_bool("CropInfo hidden by default", not (_hud.get_node("Root/CropInfo") as Control).visible, true)
	_expect_bool("Debug hidden by default (F3 toggles)", not (_hud.get_node("Root/Debug") as Control).visible, true)
	_expect_bool("BossBar hidden by default", not (_hud.get_node("Root/BossBar") as Control).visible, true)
	_expect_bool("D-030 BossWarning hidden by default", not (_hud.get_node("Root/BossWarning") as Control).visible, true)
	_expect_bool("Crosshair visible by default", (_hud.get_node("Root/Crosshair") as Control).visible, true)
	_expect_str("AmmoInfo text empty initially", (_hud.get_node("Root/AmmoInfo") as Label).text, "")
	_expect_bool("TimerLabel shows formatted run time", (_hud.get_node("Root/TimerLabel") as Label).text.begins_with("用时 "), true)
	# D-026 新击败 toast：保持单行、完整落在 Toast 标签宽度内（不截断/不溢出）
	var toast_label := _hud.get_node("Root/Toast") as Label
	var d026_toast := "霸主南瓜被击败！能源够了 —— 拾取霸主核心，回阿豆那里按 F 交付"
	var toast_font := toast_label.get_theme_font("font")
	var toast_font_size := toast_label.get_theme_font_size("font_size")
	var d026_toast_width := toast_font.get_string_size(d026_toast, HORIZONTAL_ALIGNMENT_LEFT, -1, toast_font_size).x if toast_font != null else INF
	var d026_toast_height := toast_font.get_height(toast_font_size) if toast_font != null else INF
	_expect_bool("D-026 boss-defeat toast matches Toast label width in one line (%.1f <= %.1f)" % [d026_toast_width, toast_rect.size.x], d026_toast_width <= toast_rect.size.x + 0.5, true)
	_expect_bool("D-026 boss-defeat toast fits Toast label height (%.1f <= %.1f)" % [d026_toast_height, toast_rect.size.y], d026_toast_height <= toast_rect.size.y + 0.5, true)
	_expect_bool("Toast keeps no autowrap (single line)", toast_label.autowrap_mode == TextServer.AUTOWRAP_OFF, true)

	# 保留元素相对关系
	_expect_bool("HPBar above TimerLabel", hp_rect.end.y <= timer_rect.position.y + 0.5 and not hp_rect.intersects(timer_rect), true)
	_expect_bool("Debug below TimerLabel", debug_rect.position.y >= timer_rect.end.y - 0.5 and not debug_rect.intersects(timer_rect), true)
	_expect_bool("HPBar does not overlap BossBar", not hp_rect.intersects(boss_rect), true)

	# 新旧元素不重叠（Prompt 即使默认隐藏也参与；HitFlash 为全屏铺底不参与）
	var old_rects := {
		"HPBar": hp_rect, "TimerLabel": timer_rect, "Debug": debug_rect, "Prompt": prompt_rect,
		"AmmoInfo": ammo_rect, "GoldLabel": gold_rect, "BossBar": boss_rect, "CropInfo": crop_rect,
		"Crosshair": crosshair_rect, "Toast": toast_rect,
	}
	var new_rects := {"ItemBar": bar_rect, "ItemInfo": info_rect, "Controls": controls_rect}
	var overlap_offenders: Array[String] = []
	for new_name in new_rects.keys():
		for old_name in old_rects.keys():
			if (new_rects[new_name] as Rect2).intersects(old_rects[old_name] as Rect2):
				overlap_offenders.append("%s~%s" % [str(new_name), str(old_name)])
	_expect_bool("new HUD elements do not overlap preserved elements " + ",".join(overlap_offenders), overlap_offenders.is_empty(), true)
	_expect_bool("new HUD elements do not overlap each other", not bar_rect.intersects(info_rect) and not bar_rect.intersects(controls_rect) and not info_rect.intersects(controls_rect), true)
	_expect_bool("Controls sits below ItemBar", controls_rect.position.y >= bar_rect.end.y - 0.5, true)
	_expect_bool("Controls sits below ItemInfo", controls_rect.position.y >= info_rect.end.y - 0.5, true)
	_expect_bool("ItemInfo ends left of ItemBar", info_rect.end.x <= bar_rect.position.x + 0.5, true)
	_expect_bool("Prompt above ItemBar", prompt_rect.end.y <= bar_rect.position.y + 0.5 and not prompt_rect.intersects(bar_rect), true)
	_expect_bool("Prompt above ItemInfo", prompt_rect.end.y <= info_rect.position.y + 0.5 and not prompt_rect.intersects(info_rect), true)

	# 全部 HUD Control mouse_filter=IGNORE；HUD 无按钮/无鼠标交互
	_expect_mouse_ignore("all HUD controls mouse_filter IGNORE")
	_expect_bool("HUD Root mouse_filter IGNORE", root.mouse_filter == Control.MOUSE_FILTER_IGNORE, true)
	_expect_bool("HUD contains no BaseButton", _hud.find_children("*", "BaseButton", true, false).is_empty(), true)

	await get_tree().process_frame


# ================================================================ A2) D-030 BossWarning 屏幕中间字幕

func _test_boss_warning() -> void:
	RunState.reset_run()
	var warning := _hud.get_node("Root/BossWarning") as Label
	_expect_bool("D-030 BossWarning is Label", warning != null, true)
	if warning == null:
		return
	_expect_bool("D-030 BossWarning hidden by default", not warning.visible, true)
	_expect_bool("D-030 BossWarning mouse_filter IGNORE", warning.mouse_filter == Control.MOUSE_FILTER_IGNORE, true)
	_expect_str("D-030 BossWarning default text empty", warning.text, "")
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var warning_rect := warning.get_global_rect()
	_expect_bool("D-030 BossWarning horizontally centered", absf(warning_rect.get_center().x - vp.x * 0.5) <= 0.5, true)
	_expect_bool("D-030 BossWarning in screen middle (upper half, above center line)", warning_rect.position.y > 100.0 and warning_rect.end.y < vp.y * 0.5, true)
	_expect_int("D-030 BossWarning font size 26", warning.get_theme_font_size("font_size"), 26)
	_expect_bool("D-030 BossWarning has outline", warning.get_theme_constant("outline_size") >= 1, true)
	_expect_int("D-030 BossWarning horizontal alignment center", warning.horizontal_alignment, HORIZONTAL_ALIGNMENT_CENTER)
	_expect_int("D-030 BossWarning vertical alignment center", warning.vertical_alignment, VERTICAL_ALIGNMENT_CENTER)
	var quake_text := "霸主南瓜高高跃起 —— 登上高台躲避震地！"
	var font := warning.get_theme_font("font")
	var font_size := warning.get_theme_font_size("font_size")
	if font != null:
		var text_width := font.get_string_size(quake_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var text_height := font.get_height(font_size)
		_expect_bool("D-030 quake warning text fits BossWarning width in one line (%.1f <= %.1f)" % [text_width, warning_rect.size.x], text_width <= warning_rect.size.x + 0.5, true)
		_expect_bool("D-030 quake warning text fits BossWarning height (%.1f <= %.1f)" % [text_height, warning_rect.size.y], text_height <= warning_rect.size.y + 0.5, true)
	# 显示满 duration 秒（delta 计时）；不改游戏暂停/鼠标/输入
	var paused_before := get_tree().paused
	var mouse_before := Input.mouse_mode
	_hud.call("show_boss_warning", quake_text, 3.0)
	_expect_bool("D-030 show_boss_warning makes label visible", warning.visible, true)
	_expect_str("D-030 show_boss_warning sets exact text", warning.text, quake_text)
	_expect_bool("D-030 show_boss_warning does not pause game", get_tree().paused == paused_before, true)
	_expect_bool("D-030 show_boss_warning does not change mouse mode", Input.mouse_mode == mouse_before, true)
	_expect_float("D-030 show_boss_warning timer equals duration 3.0", float(_hud.get("_boss_warning_timer")), 3.0, 0.0001)
	# show_toast 不覆盖/不提前隐藏 BossWarning
	_hud.call("show_toast", "toast 不应覆盖 Boss 字幕")
	_expect_bool("D-030 show_toast keeps BossWarning visible", warning.visible, true)
	_expect_str("D-030 show_toast keeps BossWarning text", warning.text, quake_text)
	_hud.call("_process", 1.5)
	_expect_bool("D-030 BossWarning visible after 1.5s of 3.0s", warning.visible, true)
	_expect_float("D-030 BossWarning timer after 1.5s", float(_hud.get("_boss_warning_timer")), 1.5, 0.001)
	_hud.call("_process", 1.4)
	_expect_bool("D-030 BossWarning still visible after 2.9s of 3.0s", warning.visible, true)
	_hud.call("_process", 0.2)
	_expect_bool("D-030 BossWarning hidden after full 3.0s elapsed", warning.visible, false)
	_expect_float("D-030 BossWarning timer clamps at 0", float(_hud.get("_boss_warning_timer")), 0.0, 0.0001)
	# 默认 duration = 3.0；clear 立即隐藏并清空文本
	_hud.call("show_boss_warning", "默认时长")
	_expect_float("D-030 show_boss_warning default duration 3.0", float(_hud.get("_boss_warning_timer")), 3.0, 0.0001)
	_hud.call("clear_boss_warning")
	_expect_bool("D-030 clear_boss_warning hides immediately", warning.visible, false)
	_expect_str("D-030 clear_boss_warning clears text", warning.text, "")
	_expect_float("D-030 clear_boss_warning resets timer", float(_hud.get("_boss_warning_timer")), 0.0, 0.0001)
	# 回归：HUD layer 10 / 原有节点/操作行/全部 Control mouse_filter IGNORE / 无按钮
	_expect_int("D-030 HUD layer remains 10", (_hud as CanvasLayer).layer, 10)
	_expect_bool("D-030 HUD still has no BaseButton", _hud.find_children("*", "BaseButton", true, false).is_empty(), true)
	_expect_str("D-030 HUD Controls row unchanged", str(_hud.call("get_controls_text")), CONTROLS_TEXT)
	_expect_mouse_ignore("D-030 all HUD controls mouse_filter IGNORE incl. BossWarning")
	_expect_bool("D-030 BossWarning still hidden before next frame", not warning.visible, true)
	await get_tree().process_frame


# ================================================================ B) 槽位状态 / 样式

func _test_slot_states_and_styles() -> void:
	RunState.reset_run()
	await get_tree().process_frame

	var state_keys: Array[String] = [
		"slot", "item_id", "item_name", "empty", "selected", "has_icon", "icon_item",
		"icon_is_fallback", "number", "style", "is_seed", "seed_badge_visible", "seed_badge_text",
	]
	var st1 := _state(1)
	for key in state_keys:
		_expect_bool("slot state has key " + key, st1.has(key), true)
	_expect_int("slot state has exactly 13 keys", st1.size(), 13)
	_expect_int("get_item_slot_state(0) returns empty dict", (_hud.call("get_item_slot_state", 0) as Dictionary).size(), 0)
	_expect_int("get_item_slot_state(6) returns empty dict", (_hud.call("get_item_slot_state", 6) as Dictionary).size(), 0)
	_expect_int("get_item_slot_state(-1) returns empty dict", (_hud.call("get_item_slot_state", -1) as Dictionary).size(), 0)

	# 初始：5 空、第 1 格选中、其余 empty；数字常驻；角标隐藏但文本恒「种」
	for slot in range(1, 6):
		var st := _state(slot)
		_expect_int("initial slot%d index" % slot, int(st.get("slot", -1)), slot)
		_expect_str("initial slot%d item_id empty" % slot, str(st.get("item_id", "x")), "")
		_expect_str("initial slot%d item_name empty" % slot, str(st.get("item_name", "x")), "")
		_expect_bool("initial slot%d empty true" % slot, bool(st.get("empty", false)), true)
		_expect_bool("initial slot%d selected only slot1" % slot, bool(st.get("selected", not (slot == 1))), slot == 1)
		_expect_bool("initial slot%d has_icon false" % slot, bool(st.get("has_icon", true)), false)
		_expect_str("initial slot%d icon_item empty" % slot, str(st.get("icon_item", "x")), "")
		_expect_bool("initial slot%d icon_is_fallback false" % slot, bool(st.get("icon_is_fallback", true)), false)
		_expect_str("initial slot%d number" % slot, str(st.get("number", "")), str(slot))
		_expect_str("initial slot%d style" % slot, str(st.get("style", "")), "selected" if slot == 1 else "empty")
		_expect_bool("initial slot%d is_seed false" % slot, bool(st.get("is_seed", true)), false)
		_expect_bool("initial slot%d seed_badge_visible false" % slot, bool(st.get("seed_badge_visible", true)), false)
		_expect_str("initial slot%d seed_badge_text 种" % slot, str(st.get("seed_badge_text", "")), BADGE_TEXT)
		_expect_bool("initial slot%d has no Icon node" % slot, _icon_node(slot) == null, true)
		var number_node := _slot_node(slot, "Number") as Label
		_expect_bool("initial slot%d Number visible" % slot, number_node != null and number_node.visible and number_node.text == str(slot), true)
		var badge_node := _slot_node(slot, "SeedBadge") as Label
		_expect_bool("initial slot%d SeedBadge hidden" % slot, badge_node != null and not badge_node.visible, true)
	_expect_str("initial HUD gold label", (_hud.get_node("Root/GoldLabel") as Label).text, "金币 0")

	# 样式：选中=橙金描边(2)+略亮底；空槽=暗底细描边(1)
	var sb_selected := _slot_style(1)
	var sb_empty := _slot_style(2)
	_expect_bool("selected slot stylebox is StyleBoxFlat", sb_selected != null, true)
	_expect_bool("empty slot stylebox is StyleBoxFlat", sb_empty != null, true)
	if sb_selected != null:
		_expect_bool("selected border orange-gold", sb_selected.border_color.is_equal_approx(SELECTED_COLOR), true)
		_expect_int("selected border width left 2", sb_selected.border_width_left, 2)
		_expect_int("selected border width top 2", sb_selected.border_width_top, 2)
		_expect_int("selected border width right 2", sb_selected.border_width_right, 2)
		_expect_int("selected border width bottom 2", sb_selected.border_width_bottom, 2)
	if sb_empty != null:
		_expect_int("empty border width 1", sb_empty.border_width_left, 1)
		_expect_bool("empty border not selected color", not sb_empty.border_color.is_equal_approx(SELECTED_COLOR), true)
		_expect_bool("empty border low alpha", sb_empty.border_color.a < 0.5, true)
		_expect_bool("empty bg dark translucent", sb_empty.bg_color.a < 1.0 and sb_empty.bg_color.v < 0.2, true)
	if sb_selected != null and sb_empty != null:
		_expect_bool("selected bg brighter than empty bg", sb_selected.bg_color.v > sb_empty.bg_color.v, true)

	# 空槽可选：选第 2 格（空）→ selected 样式仍为橙金描边(2)；ItemInfo「当前物品：空」；无图标
	_expect_bool("select_slot(1) on empty slot returns true", RunState.select_slot(1), true)
	_expect_int("selected slot index 1", RunState.get_selected_slot(), 1)
	var e2 := _state(2)
	_expect_bool("empty selected slot2 selected flag", bool(e2.get("selected", false)), true)
	_expect_str("empty selected slot2 style selected", str(e2.get("style", "")), "selected")
	_expect_bool("empty selected slot2 still empty", bool(e2.get("empty", false)), true)
	_expect_bool("empty selected slot2 has no icon", bool(e2.get("has_icon", true)), false)
	_expect_bool("empty selected slot2 Icon node absent", _icon_node(2) == null, true)
	var sb_selected_empty := _slot_style(2)
	_expect_bool("empty selected stylebox is StyleBoxFlat", sb_selected_empty != null, true)
	if sb_selected_empty != null:
		_expect_bool("empty selected border orange-gold", sb_selected_empty.border_color.is_equal_approx(SELECTED_COLOR), true)
		_expect_int("empty selected border width 2", sb_selected_empty.border_width_left, 2)
	if sb_selected_empty != null and sb_empty != null:
		_expect_bool("empty selected bg brighter than unselected empty", sb_selected_empty.bg_color.v > sb_empty.bg_color.v, true)
	var e1 := _state(1)
	_expect_bool("slot1 not selected after selecting slot2", bool(e1.get("selected", true)), false)
	_expect_str("slot1 style empty (empty + unselected)", str(e1.get("style", "")), "empty")
	_expect_bool("slot1 stylebox back to empty border 1", _slot_style(1) != null and _slot_style(1).border_width_left == 1, true)
	_expect_str("ItemInfo empty when empty slot selected", str(_hud.call("get_item_info_text")), EMPTY_INFO_TEXT)
	_expect_bool("empty slot selection keeps Number 1/2 visible", (_slot_node(1, "Number") as Label).text == "1" and (_slot_node(1, "Number") as Label).visible and (_slot_node(2, "Number") as Label).text == "2" and (_slot_node(2, "Number") as Label).visible, true)

	# 空槽第 5 格可选；越界/非法 false 不改变选中
	_expect_bool("select_slot(4) on empty slot 5 returns true", RunState.select_slot(4), true)
	_expect_str("slot5 empty selected style", str(_state(5).get("style", "")), "selected")
	_expect_bool("slot5 empty selected flag", bool(_state(5).get("selected", false)), true)
	_expect_bool("select_slot(5) invalid returns false", RunState.select_slot(5), false)
	_expect_bool("select_slot(-1) invalid returns false", RunState.select_slot(-1), false)
	_expect_int("invalid selects leave selected slot 4", RunState.get_selected_slot(), 4)
	_expect_bool("select back to slot 1", RunState.select_slot(0), true)
	_expect_str("slot1 selected again after select(0)", str(_state(1).get("style", "")), "selected")
	_expect_str("slot5 empty style restored after select(0)", str(_state(5).get("style", "")), "empty")

	# 非空槽：add_item 不自动选中；未选中非空=normal；选中=selected
	_expect_int("add pitchfork returns slot 1 index 0", RunState.add_item("pitchfork"), 0)
	_expect_int("add watering_can returns slot 2 index 1", RunState.add_item("watering_can"), 1)
	_expect_int("add_item does not auto-select; selected stays 0", RunState.get_selected_slot(), 0)
	var n1 := _state(1)
	var n2 := _state(2)
	_expect_str("non-empty selected slot1 style selected", str(n1.get("style", "")), "selected")
	_expect_bool("non-empty selected slot1 has icon", bool(n1.get("has_icon", false)), true)
	_expect_str("non-empty selected slot1 icon_item", str(n1.get("icon_item", "")), "pitchfork")
	_expect_str("non-empty unselected slot2 style normal", str(n2.get("style", "")), "normal")
	_expect_bool("slot2 not selected", bool(n2.get("selected", true)), false)
	_expect_bool("slot2 icon exists lazily", bool(n2.get("has_icon", false)), true)
	_expect_str("slot2 item_id watering_can", str(n2.get("item_id", "")), "watering_can")
	_expect_str("slot2 number stays 2 with item", str(n2.get("number", "")), "2")
	_expect_str("ItemInfo shows selected pitchfork", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["pitchfork"])
	var sb_normal := _slot_style(2)
	_expect_bool("normal slot stylebox is StyleBoxFlat", sb_normal != null, true)
	if sb_normal != null:
		_expect_int("normal border width 1", sb_normal.border_width_left, 1)
		_expect_bool("normal border is not selected color", not sb_normal.border_color.is_equal_approx(SELECTED_COLOR), true)
		if sb_empty != null:
			_expect_bool("normal and empty borders differ", not sb_normal.border_color.is_equal_approx(sb_empty.border_color), true)
			_expect_bool("normal and empty backgrounds differ", not sb_normal.bg_color.is_equal_approx(sb_empty.bg_color), true)
		if sb_selected != null:
			_expect_bool("selected bg brighter than normal bg", sb_selected.bg_color.v > sb_normal.bg_color.v, true)

	# 选中有物品的槽 2 → 高亮切换、ItemInfo 换文、图标实例不重建
	var icon_ids_before := _icon_instance_ids(_hud)
	_expect_bool("select_slot(1) with item", RunState.select_slot(1), true)
	_expect_str("slot2 selected style after select", str(_state(2).get("style", "")), "selected")
	_expect_str("slot1 normal style after selecting slot2", str(_state(1).get("style", "")), "normal")
	_expect_bool("slot1 not selected after selecting slot2", bool(_state(1).get("selected", true)), false)
	_expect_bool("slot2 border orange-gold after select", _slot_style(2) != null and _slot_style(2).border_color.is_equal_approx(SELECTED_COLOR), true)
	_expect_bool("slot1 border no longer orange-gold", _slot_style(1) != null and not _slot_style(1).border_color.is_equal_approx(SELECTED_COLOR), true)
	_expect_str("ItemInfo shows selected watering_can", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["watering_can"])
	_expect_bool("selection does not recreate icon instances", _icon_instance_ids(_hud) == icon_ids_before, true)
	_expect_bool("selection keeps 2 icon nodes", _count_icons(_hud) == 2, true)

	# 保留的 HP 显示仍订阅 health_changed
	RunState.reset_run()
	_expect_str("HPText initial 100/100", (_hud.get_node("Root/HPBar/HPText") as Label).text, "HP 100/100")
	_expect_int("HPBar max 100", int((_hud.get_node("Root/HPBar") as ProgressBar).max_value), 100)
	RunState.damage(30)
	_expect_str("HPText updates on damage", (_hud.get_node("Root/HPBar/HPText") as Label).text, "HP 70/100")
	_expect_int("HPBar value follows hp", int((_hud.get_node("Root/HPBar") as ProgressBar).value), 70)
	RunState.heal(50)
	_expect_str("HPText updates on heal (capped 100)", (_hud.get_node("Root/HPBar/HPText") as Label).text, "HP 100/100")
	_expect_bool("HUD connected to health_changed", RunState.health_changed.is_connected(Callable(_hud, "_on_health_changed")), true)
	RunState.reset_health()
	_expect_str("HPText resets to 100/100", (_hud.get_node("Root/HPBar/HPText") as Label).text, "HP 100/100")
	await get_tree().process_frame


# ================================================================ C) 15 类物品逐字 ItemInfo / 角标 / 图标回退

func _test_item_info_and_badges() -> void:
	for item_id in ALL_ITEMS:
		RunState.reset_run()
		var value: int = int(VALUE_DEFAULTS.get(item_id, -1))
		var expected_model: bool = _model_expected(item_id)
		var expected_seed: bool = SEED_ITEMS.has(item_id)
		var expected_symbol: String = _config_symbol(item_id)

		_expect_int("item[%s] add_item returns slot 1 index 0" % item_id, RunState.add_item(item_id, value), 0)

		var st := _state(1)
		_expect_bool("item[%s] state empty false" % item_id, bool(st.get("empty", true)), false)
		_expect_str("item[%s] state item_id" % item_id, str(st.get("item_id", "")), item_id)
		_expect_str("item[%s] state item_name" % item_id, str(st.get("item_name", "")), str(ITEM_NAMES[item_id]))
		_expect_bool("item[%s] selected true" % item_id, bool(st.get("selected", false)), true)
		_expect_str("item[%s] style selected" % item_id, str(st.get("style", "")), "selected")
		_expect_str("item[%s] number 1" % item_id, str(st.get("number", "")), "1")
		_expect_bool("item[%s] has_icon true" % item_id, bool(st.get("has_icon", false)), true)
		_expect_str("item[%s] icon_item" % item_id, str(st.get("icon_item", "")), item_id)
		_expect_bool("item[%s] icon_is_fallback" % item_id, bool(st.get("icon_is_fallback", not expected_model)), not expected_model)
		_expect_bool("item[%s] is_seed" % item_id, bool(st.get("is_seed", not expected_seed)), expected_seed)
		_expect_bool("item[%s] seed_badge_visible" % item_id, bool(st.get("seed_badge_visible", not expected_seed)), expected_seed)
		_expect_str("item[%s] seed_badge_text 种" % item_id, str(st.get("seed_badge_text", "")), BADGE_TEXT)

		# ItemInfo 两行逐字 + RunState.get_item_use_hint 一致
		var info_expected: String = str(ITEM_INFO_TEXT[item_id])
		var hint_expected: String = str(ITEM_HINT_TEXT[item_id])
		_expect_str("item[%s] ItemInfo API exact 2 lines" % item_id, str(_hud.call("get_item_info_text")), info_expected)
		_expect_str("item[%s] ItemInfo label matches API" % item_id, (_hud.get_node("Root/ItemInfo") as Label).text, info_expected)
		_expect_str("item[%s] RunState hint matches literal second line" % item_id, RunState.get_item_use_hint(item_id, value), hint_expected)
		_expect_bool("item[%s] ItemInfo second line is hint" % item_id, info_expected.split("\n").size() == 2 and info_expected.split("\n")[1] == hint_expected, true)

		# 图标数量/视口
		_expect_int("item[%s] exactly 1 ItemIcon3D under HUD" % item_id, _count_icons(_hud), 1)
		_expect_int("item[%s] SubViewport count = model presence" % item_id, _count_subviewports(_hud), 1 if expected_model else 0)

		var slot := _hud_slot(1)
		var icon := _icon_node(1)
		_expect_bool("item[%s] Icon node exists in slot 1" % item_id, icon != null, true)
		if icon != null and slot != null:
			_expect_bool("item[%s] Icon is ItemIcon3D" % item_id, icon.get_script() == ICON_SCRIPT, true)
			_expect_str("item[%s] Icon item id" % item_id, str(icon.call("get_item_id")), item_id)
			_expect_bool("item[%s] Icon child of slot 1" % item_id, icon.get_parent() == slot, true)
			_expect_str("item[%s] Icon node name Icon" % item_id, str(icon.name), "Icon")
			_expect_int("item[%s] Icon draws below Number/SeedBadge (index 0)" % item_id, icon.get_index(), 0)
			_expect_bool("item[%s] Number above Icon" % item_id, slot.get_node("Number").get_index() > icon.get_index(), true)
			_expect_bool("item[%s] SeedBadge above Icon" % item_id, slot.get_node("SeedBadge").get_index() > icon.get_index(), true)
			_expect_rect("item[%s] Icon fills slot with 4px margin" % item_id, icon.get_global_rect(), Rect2(slot.get_global_rect().position + Vector2(4.0, 4.0), Vector2(84.0, 84.0)))
			_expect_bool("item[%s] Icon visible" % item_id, icon.visible, true)
			_expect_bool("item[%s] Icon mouse_filter IGNORE" % item_id, icon.mouse_filter == Control.MOUSE_FILTER_IGNORE, true)
			var fallback := icon.get_node_or_null("Fallback") as Control
			var fallback_label := icon.get_node_or_null("Fallback/Label") as Label
			_expect_bool("item[%s] Fallback node exists" % item_id, fallback != null, true)
			if expected_model:
				_expect_bool("item[%s] is_fallback false" % item_id, bool(icon.call("is_fallback")), false)
				_expect_bool("item[%s] has_model true" % item_id, bool(icon.call("has_model")), true)
				_expect_str("item[%s] model path" % item_id, str(icon.call("get_model_path")), _config_path(item_id))
				_expect_bool("item[%s] Fallback hidden" % item_id, fallback != null and not fallback.visible, true)
				var sv := icon.call("get_subviewport") as SubViewport
				_expect_bool("item[%s] SubViewport exists" % item_id, sv != null, true)
				if sv != null:
					_expect_bool("item[%s] SubViewport transparent_bg" % item_id, sv.transparent_bg, true)
					_expect_bool("item[%s] SubViewport own_world_3d" % item_id, sv.own_world_3d, true)
					_expect_int("item[%s] SubViewport one-shot UPDATE_ONCE" % item_id, sv.render_target_update_mode, SubViewport.UPDATE_ONCE)
					_expect_bool("item[%s] SubViewport never UPDATE_ALWAYS" % item_id, sv.render_target_update_mode != SubViewport.UPDATE_ALWAYS, true)
			else:
				_expect_bool("item[%s] is_fallback true" % item_id, bool(icon.call("is_fallback")), true)
				_expect_bool("item[%s] has_model false" % item_id, bool(icon.call("has_model")), false)
				_expect_str("item[%s] model path empty" % item_id, str(icon.call("get_model_path")), "")
				_expect_bool("item[%s] Fallback visible" % item_id, fallback != null and fallback.visible, true)
				_expect_str("item[%s] Fallback symbol" % item_id, fallback_label.text if fallback_label != null else "", expected_symbol)
				_expect_bool("item[%s] no SubViewport on fallback" % item_id, icon.call("get_subviewport") == null, true)
			if fallback != null:
				_expect_bool("item[%s] Fallback visibility matches fallback state" % item_id, fallback.visible == (not expected_model), true)
			if fallback_label != null:
				_expect_bool("item[%s] Fallback/Label mouse_filter IGNORE" % item_id, fallback_label.mouse_filter == Control.MOUSE_FILTER_IGNORE, true)

		var badge := _slot_node(1, "SeedBadge") as Label
		_expect_bool("item[%s] badge label visible matches" % item_id, badge != null and badge.visible == expected_seed, true)
		_expect_str("item[%s] badge label text stays 种" % item_id, badge.text if badge != null else "", BADGE_TEXT)
		var number := _slot_node(1, "Number") as Label
		_expect_bool("item[%s] Number stays visible 1" % item_id, number != null and number.visible and number.text == "1", true)
		await get_tree().process_frame

	# 自定义 value：价值随槽位 value 显示（RunState.get_item_use_hint 逐字一致）
	for item_id in ["mushroom", "carrot", "pumpkin", "base_core", "elite_core"]:
		RunState.reset_run()
		var custom_value: int = int(VALUE_ITEM_CUSTOM[item_id])
		_expect_int("custom[%s] add returns slot 0" % item_id, RunState.add_item(item_id, custom_value), 0)
		_expect_str("custom[%s] ItemInfo shows actual slot value" % item_id, str(_hud.call("get_item_info_text")), str(VALUE_ITEM_INFO_TEXT[item_id]))
		_expect_str("custom[%s] hint second line matches RunState for value" % item_id, RunState.get_item_use_hint(item_id, custom_value), str(VALUE_ITEM_INFO_TEXT[item_id]).split("\n")[1])
		_expect_int("custom[%s] slot value stored" % item_id, int(RunState.get_slot(0).get("value", -1)), custom_value)
		await get_tree().process_frame

	RunState.reset_run()
	await get_tree().process_frame


# ================================================================ D) 图标懒创建 / 复用 / 释放 / 上限

func _test_icon_lifecycle_and_limits() -> void:
	RunState.reset_run()
	await get_tree().process_frame

	# 初始：0 Icon / 0 SubViewport（懒创建）
	_expect_int("lazy: fresh HUD has 0 ItemIcon3D", _count_icons(_hud), 0)
	_expect_int("lazy: fresh HUD has 0 SubViewport", _count_subviewports(_hud), 0)
	for slot in range(1, 6):
		_expect_bool("lazy: fresh slot%d has no Icon node" % slot, _icon_node(slot) == null, true)
		_expect_bool("lazy: fresh slot%d state has_icon false" % slot, bool(_state(slot).get("has_icon", true)), false)

	# 首件物品懒创建 1 个 Icon / 1 个视口
	_expect_int("lazy: add pitchfork slot 0", RunState.add_item("pitchfork"), 0)
	_expect_int("lazy: 1 ItemIcon3D after pitchfork", _count_icons(_hud), 1)
	_expect_int("lazy: 1 SubViewport after pitchfork", _count_subviewports(_hud), 1)
	_expect_bool("lazy: slot1 Icon named Icon exists", _icon_node(1) != null and str(_icon_node(1).name) == "Icon", true)
	_expect_bool("lazy: empty slots still have no Icon", _icon_node(2) == null and _icon_node(3) == null and _icon_node(4) == null and _icon_node(5) == null, true)

	# 填满 5 格（全部 3D 模型）→ 5 组件、5 视口
	_expect_int("fill: add mushroom slot 1", RunState.add_item("mushroom", 20), 1)
	_expect_int("fill: add medkit slot 2", RunState.add_item("medkit"), 2)
	_expect_int("fill: add carrot_seed slot 3", RunState.add_item("carrot_seed"), 3)
	_expect_int("fill: add watering_can slot 4", RunState.add_item("watering_can"), 4)
	_expect_int("fill: 5 ItemIcon3D for 5 full slots", _count_icons(_hud), 5)
	_expect_int("fill: 5 SubViewports (all 5 items are model-backed)", _count_subviewports(_hud), 5)
	_expect_bool("fill: icon count <= 5", _count_icons(_hud) <= 5, true)
	_expect_bool("fill: subviewport count <= 5", _count_subviewports(_hud) <= 5, true)
	var expected_ids := ["pitchfork", "mushroom", "medkit", "carrot_seed", "watering_can"]
	for slot in range(1, 6):
		var st := _state(slot)
		_expect_str("fill: slot%d item" % slot, str(st.get("item_id", "")), str(expected_ids[slot - 1]))
		_expect_bool("fill: slot%d has icon" % slot, bool(st.get("has_icon", false)), true)
		_expect_str("fill: slot%d icon_item" % slot, str(st.get("icon_item", "")), str(expected_ids[slot - 1]))
		_expect_str("fill: slot%d style" % slot, str(st.get("style", "")), "selected" if slot == 1 else "normal")
		_expect_bool("fill: slot%d selected only slot1" % slot, bool(st.get("selected", not (slot == 1))), slot == 1)
		_expect_bool("fill: slot%d badge visible only for carrot_seed" % slot, bool(st.get("seed_badge_visible", not (slot == 4))), slot == 4)
		_expect_bool("fill: slot%d is_seed only for carrot_seed" % slot, bool(st.get("is_seed", not (slot == 4))), slot == 4)
		var slot_node := _hud_slot(slot)
		var icons_in_slot := 0
		var direct_viewports := 0
		for child in slot_node.get_children():
			if child.get_script() == ICON_SCRIPT:
				icons_in_slot += 1
			if child is SubViewport:
				direct_viewports += 1
		_expect_int("fill: slot%d holds exactly 1 ItemIcon3D" % slot, icons_in_slot, 1)
		_expect_int("fill: slot%d has no direct SubViewport" % slot, direct_viewports, 0)
		var icon := _icon_node(slot)
		_expect_bool("fill: slot%d Icon index 0" % slot, icon != null and icon.get_index() == 0, true)
		_expect_bool("fill: slot%d Number/SeedBadge drawn above Icon" % slot, icon != null and slot_node.get_node("Number").get_index() > icon.get_index() and slot_node.get_node("SeedBadge").get_index() > icon.get_index(), true)

	# 每图标最多 1 个 SubViewport、_viewport 最多 5 个、非 UPDATE_ALWAYS、一次性、不每帧 process
	var total_icon_viewports := 0
	var all_once := true
	var all_not_always := true
	var all_static := true
	for node in _hud.find_children("*", "Control", true, false):
		if node.get_script() != ICON_SCRIPT:
			continue
		var icon_node := node as Control
		var svs := icon_node.find_children("*", "SubViewport", true, false)
		_expect_bool("limits: icon in slot %s has at most 1 SubViewport" % str(icon_node.get_parent().name), svs.size() <= 1, true)
		var vp_prop: Variant = icon_node.get("_viewport")
		_expect_bool("limits: icon _viewport is null or SubViewport", vp_prop == null or vp_prop is SubViewport, true)
		if vp_prop is SubViewport:
			total_icon_viewports += 1
		for sv_node in svs:
			var sv := sv_node as SubViewport
			if sv.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
				all_not_always = false
			if sv.render_target_update_mode != SubViewport.UPDATE_ONCE:
				all_once = false
		if icon_node.is_processing():
			all_static = false
	_expect_bool("limits: icon _viewport count <= 5", total_icon_viewports <= 5, true)
	_expect_int("limits: icon SubViewport count matches tree count", _count_subviewports(_hud), total_icon_viewports)
	_expect_int("limits: 5 viewport-backed icons", total_icon_viewports, 5)
	_expect_bool("limits: every icon SubViewport is one-shot UPDATE_ONCE", all_once, true)
	_expect_bool("limits: no icon SubViewport is UPDATE_ALWAYS", all_not_always, true)
	_expect_bool("limits: icons do not process every frame", all_static, true)

	# 等帧后：仍是一次性（ONCE/DISABLED），绝不 ALWAYS；数量与实例不变
	var icon_ids_before := _icon_instance_ids(_hud)
	var sv_ids_before := _subviewport_ids(_hud)
	await get_tree().process_frame
	await get_tree().process_frame
	var still_one_shot := true
	for sv_node in _hud.find_children("*", "SubViewport", true, false):
		var sv := sv_node as SubViewport
		if sv.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
			still_one_shot = false
		if sv.render_target_update_mode != SubViewport.UPDATE_ONCE and sv.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			still_one_shot = false
	_expect_bool("limits: after frames viewports remain one-shot (never UPDATE_ALWAYS)", still_one_shot, true)
	_expect_int("limits: icon count stays 5 after frames", _count_icons(_hud), 5)
	_expect_int("limits: subviewport count stays 5 after frames", _count_subviewports(_hud), 5)

	# 选格只换高亮/说明，不重建图标/视口
	_expect_bool("select slot 2 (mushroom)", RunState.select_slot(1), true)
	_expect_bool("select slot 4 (carrot_seed)", RunState.select_slot(3), true)
	_expect_bool("select slot 5 (watering_can)", RunState.select_slot(4), true)
	_expect_bool("select slot 1 (pitchfork)", RunState.select_slot(0), true)
	_expect_bool("selection keeps icon instances", _icon_instance_ids(_hud) == icon_ids_before, true)
	_expect_bool("selection keeps SubViewport instances", _subviewport_ids(_hud) == sv_ids_before, true)
	_expect_int("selection keeps 5 icons", _count_icons(_hud), 5)
	_expect_int("selection keeps 5 subviewports", _count_subviewports(_hud), 5)

	# 移除选中的空槽 2（蘑菇）：自动选下一个非空槽（槽 3），Icon 立即移除/无可见视口
	_expect_bool("select slot 2 before removal", RunState.select_slot(1), true)
	_expect_str("ItemInfo mushroom before removal", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["mushroom"])
	var removed_mushroom := RunState.remove_item_at(1)
	_expect_str("remove selected slot returns mushroom", str(removed_mushroom.get("item_id", "")), "mushroom")
	_expect_int("remove selected slot auto-selects next non-empty slot 3", RunState.get_selected_slot(), 2)
	var m2 := _state(2)
	_expect_bool("removed slot2 empty", bool(m2.get("empty", false)), true)
	_expect_bool("removed slot2 has_icon false", bool(m2.get("has_icon", true)), false)
	_expect_str("removed slot2 icon_item empty", str(m2.get("icon_item", "x")), "")
	_expect_bool("removed slot2 icon_is_fallback false", bool(m2.get("icon_is_fallback", true)), false)
	_expect_str("removed slot2 style empty", str(m2.get("style", "")), "empty")
	_expect_str("removed slot2 number stays 2", str(m2.get("number", "")), "2")
	_expect_str("removed slot2 badge text stays 种", str(m2.get("seed_badge_text", "")), BADGE_TEXT)
	_expect_bool("removed slot2 badge hidden", bool(m2.get("seed_badge_visible", true)), false)
	_expect_bool("removed slot2 Icon node removed immediately", _icon_node(2) == null, true)
	_expect_int("removed slot2 leaves 4 icons", _count_icons(_hud), 4)
	_expect_int("removed slot2 leaves 4 subviewports", _count_subviewports(_hud), 4)
	_expect_bool("slot3 (medkit) selected after removal", bool(_state(3).get("selected", false)), true)
	_expect_str("slot3 style selected after removal", str(_state(3).get("style", "")), "selected")
	_expect_str("slot1 style normal after removal", str(_state(1).get("style", "")), "normal")
	_expect_str("ItemInfo medkit after removal", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["medkit"])

	# 移除未选中的槽 4（胡萝卜种子）：选中不跳转，Icon 与视口释放、角标隐藏、无缓存残留
	_expect_int("selected stays slot 3 before removing non-selected", RunState.get_selected_slot(), 2)
	var removed_seed := RunState.remove_item_at(3)
	_expect_str("remove non-selected slot returns carrot_seed", str(removed_seed.get("item_id", "")), "carrot_seed")
	_expect_int("remove non-selected does not move selection", RunState.get_selected_slot(), 2)
	var m4 := _state(4)
	_expect_bool("removed non-selected slot4 empty", bool(m4.get("empty", false)), true)
	_expect_bool("removed non-selected slot4 has_icon false", bool(m4.get("has_icon", true)), false)
	_expect_bool("removed non-selected slot4 badge hidden", bool(m4.get("seed_badge_visible", true)), false)
	_expect_str("removed non-selected slot4 badge text stays 种", str(m4.get("seed_badge_text", "")), BADGE_TEXT)
	_expect_bool("removed non-selected slot4 Icon node removed", _icon_node(4) == null, true)
	_expect_int("removed seed releases its SubViewport (3 left)", _count_subviewports(_hud), 3)
	_expect_int("removed seed leaves 3 icons", _count_icons(_hud), 3)
	_expect_bool("removed seed reduces icon instances by one", _icon_instance_ids(_hud).size() == 4 - 1, true)
	_expect_str("ItemInfo stays medkit after non-selected removal", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["medkit"])
	_expect_str("slot5 style normal after removal", str(_state(5).get("style", "")), "normal")
	for slot in range(1, 6):
		_expect_bool("after removals slot%d Icon presence" % slot, _icon_node(slot) != null, slot == 1 or slot == 3 or slot == 5)

	# 5 槽全满且全部模型：5 组件 / 5 视口；不超上限；图标子节点含内部 Control
	RunState.reset_run()
	await get_tree().process_frame
	_expect_int("max: reset clears icons before refill", _count_icons(_hud), 0)
	var full_ids := ["pitchfork", "watering_can", "pistol", "carrot_seed", "medkit"]
	for index in range(full_ids.size()):
		_expect_int("max: add %s to slot %d" % [str(full_ids[index]), index + 1], RunState.add_item(str(full_ids[index])), index)
	_expect_int("max: 5 icons for 5 model-backed items", _count_icons(_hud), 5)
	_expect_int("max: 5 SubViewports for 5 model-backed items", _count_subviewports(_hud), 5)
	_expect_bool("max: icon count never exceeds 5", _count_icons(_hud) <= 5, true)
	_expect_bool("max: subviewport count never exceeds 5", _count_subviewports(_hud) <= 5, true)
	_expect_bool("max: 5 distinct icon instances", _icon_instance_ids(_hud).size() == 5, true)
	_expect_bool("max: 5 distinct subviewport instances", _subviewport_ids(_hud).size() == 5, true)
	for slot in range(1, 6):
		var icon := _icon_node(slot)
		_expect_bool("max: slot%d has one icon" % slot, icon != null, true)
		if icon != null:
			_expect_int("max: slot%d icon has exactly one SubViewport" % slot, icon.find_children("*", "SubViewport", true, false).size(), 1)
			var sv := icon.call("get_subviewport") as SubViewport
			_expect_bool("max: slot%d icon SubViewport exists and is not UPDATE_ALWAYS" % slot, sv != null and sv.render_target_update_mode != SubViewport.UPDATE_ALWAYS, true)
			_expect_bool("max: slot%d icon update mode is UPDATE_ONCE" % slot, sv != null and sv.render_target_update_mode == SubViewport.UPDATE_ONCE, true)
			_expect_bool("max: slot%d icon has no playing animation" % slot, not _has_playing_animation(icon), true)
	_expect_mouse_ignore("max: all controls incl. ItemIcon3D internals mouse_filter IGNORE")

	# 第 6 件拒绝：图标/视口/说明不变
	_expect_int("max: 6th item rejected", RunState.add_item("carrot"), -1)
	_expect_int("max: rejected add keeps 5 icons", _count_icons(_hud), 5)
	_expect_int("max: rejected add keeps 5 subviewports", _count_subviewports(_hud), 5)
	_expect_str("max: rejected add keeps ItemInfo of selected slot 1", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["pitchfork"])

	# reset_run：清空 5 格/选中归 1/释放全部图标与视口/金币归 0
	_expect_bool("max: select slot 3 before reset", RunState.select_slot(2), true)
	_expect_str("max: ItemInfo pistol before reset", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["pistol"])
	RunState.reset_run()
	_expect_int("reset: selected slot back to 0", RunState.get_selected_slot(), 0)
	for slot in range(1, 6):
		var st := _state(slot)
		_expect_bool("reset: slot%d empty" % slot, bool(st.get("empty", false)), true)
		_expect_bool("reset: slot%d has_icon false" % slot, bool(st.get("has_icon", true)), false)
		_expect_bool("reset: slot%d Icon node removed" % slot, _icon_node(slot) == null, true)
		_expect_bool("reset: slot%d badge hidden" % slot, bool(st.get("seed_badge_visible", true)), false)
		_expect_str("reset: slot%d style" % slot, str(st.get("style", "")), "selected" if slot == 1 else "empty")
		_expect_str("reset: slot%d number stays" % slot, str(st.get("number", "")), str(slot))
	_expect_int("reset: 0 icons", _count_icons(_hud), 0)
	_expect_int("reset: 0 SubViewports", _count_subviewports(_hud), 0)
	_expect_str("reset: ItemInfo empty", str(_hud.call("get_item_info_text")), EMPTY_INFO_TEXT)
	_expect_str("reset: HUD gold label 0", (_hud.get_node("Root/GoldLabel") as Label).text, "金币 0")
	await get_tree().process_frame
	await get_tree().process_frame
	_expect_int("reset: still 0 icons after frames", _count_icons(_hud), 0)
	_expect_int("reset: still 0 SubViewports after frames", _count_subviewports(_hud), 0)

	# 同槽非空换物：基础核心（D-026 新 3D 模型）→ 买步枪（消耗同槽核心并放回同槽）→ 复用同一 Icon 实例再 setup
	RunState.reset_run()
	RunState.add_gold(300)
	_expect_int("same-slot: base_core added to slot 1", RunState.add_item("base_core", 150), 0)
	await get_tree().process_frame
	_expect_str("same-slot: slot1 base_core", str(_state(1).get("item_id", "")), "base_core")
	_expect_bool("same-slot: base_core is 3D icon (not fallback)", bool(_state(1).get("icon_is_fallback", false)), false)
	_expect_int("same-slot: 1 subviewport before", _count_subviewports(_hud), 1)
	var core_icon := _icon_node(1)
	_expect_bool("same-slot: base_core Icon exists", core_icon != null, true)
	var core_icon_id := core_icon.get_instance_id() if core_icon != null else 0
	_expect_bool("same-slot: base_core fallback hidden", core_icon != null and core_icon.get_node_or_null("Fallback") != null and not (core_icon.get_node("Fallback") as Control).visible, true)
	_expect_str("same-slot: buy rifle ok", RunState.buy_item("rifle"), "")
	_expect_int("same-slot: gold 0 after rifle", RunState.gold, 0)
	var sr := _state(1)
	_expect_str("same-slot: slot1 now rifle", str(sr.get("item_id", "")), "rifle")
	_expect_bool("same-slot: slot1 selected", bool(sr.get("selected", false)), true)
	_expect_str("same-slot: slot1 icon_item rifle", str(sr.get("icon_item", "")), "rifle")
	_expect_bool("same-slot: slot1 icon no longer fallback", bool(sr.get("icon_is_fallback", true)), false)
	_expect_int("same-slot: 1 icon", _count_icons(_hud), 1)
	_expect_int("same-slot: 1 subviewport after rifle", _count_subviewports(_hud), 1)
	var rifle_icon := _icon_node(1)
	_expect_bool("same-slot: same Icon instance reused", rifle_icon != null and core_icon_id != 0 and rifle_icon.get_instance_id() == core_icon_id, true)
	_expect_bool("same-slot: reused Icon shows rifle", rifle_icon != null and str(rifle_icon.call("get_item_id")) == "rifle", true)
	_expect_bool("same-slot: reused Icon Fallback hidden", rifle_icon != null and rifle_icon.get_node_or_null("Fallback") != null and not (rifle_icon.get_node("Fallback") as Control).visible, true)
	_expect_bool("same-slot: reused Icon stays index 0", rifle_icon != null and rifle_icon.get_index() == 0, true)
	_expect_str("same-slot: ItemInfo rifle", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["rifle"])
	await get_tree().process_frame
	RunState.reset_run()
	await get_tree().process_frame


# ================================================================ E) ItemIcon3D 组件 / 15 配置

func _test_item_icon_component() -> void:
	_expect_bool("ItemIcon3D script is GDScript", ICON_SCRIPT is GDScript, true)
	var configs: Dictionary = ICON_SCRIPT.ITEM_CONFIGS
	_expect_int("ITEM_CONFIGS has 15 entries", configs.size(), 15)
	var keys: Array = configs.keys()
	keys.sort()
	var expected_keys: Array = ALL_ITEMS.duplicate()
	expected_keys.sort()
	_expect_bool("ITEM_CONFIGS keys are exactly the 15 item ids", keys == expected_keys, true)
	for item_id in ALL_ITEMS:
		_expect_bool("ITEM_CONFIGS has " + item_id, configs.has(item_id), true)
		if configs.has(item_id):
			var cfg: Dictionary = configs[item_id]
			for field in ["path", "yaw", "pitch", "roll", "fill", "exposure", "symbol"]:
				_expect_bool("ITEM_CONFIGS[%s] has field %s" % [item_id, str(field)], cfg.has(field), true)

	# 4 武器原配置不变（path/yaw/pitch/roll/fill/exposure/symbol 全部逐值）
	for item_id in WEAPON_CONFIGS.keys():
		_expect_config("weapon " + str(item_id), configs.get(item_id, {}) as Dictionary, WEAPON_CONFIGS[item_id] as Dictionary)
	# carrot/pumpkin 原配置不变
	for item_id in CROP_CONFIGS.keys():
		_expect_config("crop " + str(item_id), configs.get(item_id, {}) as Dictionary, CROP_CONFIGS[item_id] as Dictionary)

	# 3 种子：复用路径正确、fill 0.64–0.72 且小于收获物、朝向/曝光复用、符号非空
	for seed_id in ["carrot_seed", "pumpkin_seed", "boss_seed"]:
		var seed_cfg: Dictionary = configs.get(seed_id, {}) as Dictionary
		var reuse_id: String = str(SEED_REUSE[seed_id])
		var reuse_cfg: Dictionary = configs.get(reuse_id, {}) as Dictionary
		_expect_str("seed %s path" % seed_id, str(seed_cfg.get("path", "")), str(SEED_EXPECTED_PATHS[seed_id]))
		if seed_id != "boss_seed":
			_expect_str("seed %s reuses %s model path" % [seed_id, reuse_id], str(seed_cfg.get("path", "")), str(reuse_cfg.get("path", "")))
		_expect_bool("seed %s path exists" % seed_id, ResourceLoader.exists(str(seed_cfg.get("path", ""))), true)
		var seed_fill := float(seed_cfg.get("fill", 0.0))
		var harvest_fill := float(reuse_cfg.get("fill", 0.0))
		_expect_bool("seed %s fill in 0.64..0.72" % seed_id, seed_fill >= 0.64 and seed_fill <= 0.72, true)
		_expect_bool("seed %s fill smaller than harvested %s fill" % [seed_id, reuse_id], seed_fill < harvest_fill, true)
		_expect_str("seed %s symbol" % seed_id, str(seed_cfg.get("symbol", "")), str(SEED_SYMBOLS[seed_id]))
		if seed_id != "boss_seed":
			_expect_float("seed %s yaw matches crop" % seed_id, float(seed_cfg.get("yaw", 0.0)), float(reuse_cfg.get("yaw", 0.0)), 0.0001)
			_expect_float("seed %s pitch matches crop" % seed_id, float(seed_cfg.get("pitch", 0.0)), float(reuse_cfg.get("pitch", 0.0)), 0.0001)
			_expect_float("seed %s roll matches crop" % seed_id, float(seed_cfg.get("roll", 0.0)), float(reuse_cfg.get("roll", 0.0)), 0.0001)
			_expect_float("seed %s exposure matches crop" % seed_id, float(seed_cfg.get("exposure", 0.0)), float(reuse_cfg.get("exposure", 0.0)), 0.0001)
		else:
			_expect_bool("boss_seed fill in 0.68..0.72", seed_fill >= 0.68 and seed_fill <= 0.72, true)

	# 肥料/医疗包：新素材路径存在、fill 0.76–0.84、符号
	for item_id in NEW_ITEM_CONFIGS.keys():
		var new_cfg: Dictionary = configs.get(item_id, {}) as Dictionary
		var new_exp: Dictionary = NEW_ITEM_CONFIGS[item_id] as Dictionary
		_expect_str("new item %s path" % str(item_id), str(new_cfg.get("path", "")), str(new_exp["path"]))
		_expect_bool("new item %s model path exists" % str(item_id), ResourceLoader.exists(str(new_exp["path"])), true)
		var new_fill := float(new_cfg.get("fill", 0.0))
		_expect_bool("new item %s fill in 0.76..0.84" % str(item_id), new_fill >= float(new_exp["fill_min"]) and new_fill <= float(new_exp["fill_max"]), true)
		_expect_str("new item %s symbol" % str(item_id), str(new_cfg.get("symbol", "")), str(new_exp["symbol"]))

	# D-026：15 个模型路径全部非空且存在；不再有空路径项；4 个新模型仍保留 fallback 符号
	var non_empty_ids: Array[String] = []
	var empty_ids: Array[String] = []
	for item_id in ALL_ITEMS:
		if _config_path(item_id).is_empty():
			empty_ids.append(item_id)
		else:
			non_empty_ids.append(item_id)
	_expect_int("15 items have non-empty model paths", non_empty_ids.size(), 15)
	_expect_int("0 items have empty model paths", empty_ids.size(), 0)
	empty_ids.sort()
	_expect_str("no empty-path item ids", ",".join(empty_ids), "")
	for item_id in non_empty_ids:
		_expect_bool("model path exists for " + item_id, ResourceLoader.exists(_config_path(item_id)), true)
	for item_id in D026_NEW_MODEL_SYMBOLS.keys():
		_expect_bool("D-026 item %s has non-empty path" % item_id, _config_path(item_id) != "", true)
		_expect_str("D-026 item %s fallback symbol preserved" % item_id, _config_symbol(item_id), str(D026_NEW_MODEL_SYMBOLS[item_id]))
		_expect_bool("D-026 item %s model path exists" % item_id, ResourceLoader.exists(_config_path(item_id)), true)

	# 逐项 setup：模型项返回 true / 视口 / 一次性；Fallback 项返回 false / 无视口 / 符号
	for item_id in ALL_ITEMS:
		var icon: Control = ICON_SCRIPT.new()
		add_child(icon)
		var expect_model := _model_expected(item_id)
		var cfg: Dictionary = configs.get(item_id, {}) as Dictionary
		var expected_path := str(cfg.get("path", ""))
		var ok: bool = bool(icon.call("setup", item_id))
		_expect_bool("icon[%s] setup return = model presence" % item_id, ok, expect_model)
		_expect_str("icon[%s] item id" % item_id, str(icon.call("get_item_id")), item_id)
		_expect_str("icon[%s] model path" % item_id, str(icon.call("get_model_path")), expected_path)
		_expect_bool("icon[%s] has_model" % item_id, bool(icon.call("has_model")), expect_model)
		_expect_bool("icon[%s] is_fallback" % item_id, bool(icon.call("is_fallback")), not expect_model)
		_expect_bool("icon[%s] mouse_filter IGNORE" % item_id, icon.mouse_filter == Control.MOUSE_FILTER_IGNORE, true)
		_expect_bool("icon[%s] does not process every frame" % item_id, not icon.is_processing(), true)
		var fallback := icon.get_node_or_null("Fallback") as Control
		var fallback_label := icon.get_node_or_null("Fallback/Label") as Label
		_expect_bool("icon[%s] Fallback node exists" % item_id, fallback != null, true)
		_expect_bool("icon[%s] Fallback mouse_filter IGNORE" % item_id, fallback != null and fallback.mouse_filter == Control.MOUSE_FILTER_IGNORE, true)
		_expect_bool("icon[%s] Fallback/Label mouse_filter IGNORE" % item_id, fallback_label != null and fallback_label.mouse_filter == Control.MOUSE_FILTER_IGNORE, true)
		var sv := icon.call("get_subviewport") as SubViewport
		if expect_model:
			_expect_bool("icon[%s] Fallback hidden when model" % item_id, fallback != null and not fallback.visible, true)
			_expect_bool("icon[%s] SubViewport exists" % item_id, sv != null, true)
			if sv != null:
				_expect_bool("icon[%s] SubViewport transparent_bg" % item_id, sv.transparent_bg, true)
				_expect_bool("icon[%s] SubViewport own_world_3d" % item_id, sv.own_world_3d, true)
				_expect_int("icon[%s] SubViewport width 256" % item_id, sv.size.x, 256)
				_expect_int("icon[%s] SubViewport height 256" % item_id, sv.size.y, 256)
				_expect_int("icon[%s] SubViewport update mode UPDATE_ONCE" % item_id, sv.render_target_update_mode, SubViewport.UPDATE_ONCE)
				_expect_bool("icon[%s] SubViewport not UPDATE_ALWAYS" % item_id, sv.render_target_update_mode != SubViewport.UPDATE_ALWAYS, true)
			_expect_bool("icon[%s] get_model is Node3D" % item_id, icon.call("get_model") is Node3D, true)
			_expect_bool("icon[%s] no animation playing" % item_id, not _has_playing_animation(icon), true)
		else:
			_expect_bool("icon[%s] Fallback visible" % item_id, fallback != null and fallback.visible, true)
			_expect_str("icon[%s] Fallback symbol" % item_id, fallback_label.text if fallback_label != null else "", str(cfg.get("symbol", "?")))
			_expect_bool("icon[%s] no SubViewport" % item_id, sv == null, true)
			_expect_bool("icon[%s] get_model null" % item_id, icon.call("get_model") == null, true)
		if fallback != null:
			_expect_bool("icon[%s] Fallback visibility matches fallback state" % item_id, fallback.visible == (not expect_model), true)
		remove_child(icon)
		icon.queue_free()
		await get_tree().process_frame
	_expect_int("component icons left no ItemIcon3D under HUD", _count_icons(_hud), 0)
	_expect_int("component icons left no SubViewport under HUD", _count_subviewports(_hud), 0)

	# 未知 item：?，无路径/无模型/无视口
	var unknown_icon: Control = ICON_SCRIPT.new()
	add_child(unknown_icon)
	_expect_bool("unknown item setup returns false", bool(unknown_icon.call("setup", "not_a_real_item")), false)
	_expect_str("unknown item keeps item id", str(unknown_icon.call("get_item_id")), "not_a_real_item")
	_expect_bool("unknown item is_fallback true", bool(unknown_icon.call("is_fallback")), true)
	_expect_bool("unknown item has_model false", bool(unknown_icon.call("has_model")), false)
	_expect_str("unknown item model path empty", str(unknown_icon.call("get_model_path")), "")
	_expect_bool("unknown item get_model null", unknown_icon.call("get_model") == null, true)
	_expect_bool("unknown item no SubViewport", unknown_icon.call("get_subviewport") == null, true)
	var unknown_fb := unknown_icon.get_node_or_null("Fallback") as Control
	_expect_bool("unknown item Fallback visible", unknown_fb != null and unknown_fb.visible, true)
	_expect_str("unknown item Fallback symbol ?", (unknown_icon.get_node_or_null("Fallback/Label") as Label).text if unknown_icon.get_node_or_null("Fallback/Label") != null else "", "?")
	remove_child(unknown_icon)
	unknown_icon.queue_free()

	# 缺失 override：安全回退（不报错、符号用已知物品符号），同一实例可恢复并在切换时清理旧视口
	var missing_path := "res://Assets/Models/__d025_missing__/DoesNotExist.glb"
	_expect_bool("missing override path really absent", not ResourceLoader.exists(missing_path) and not FileAccess.file_exists(missing_path), true)
	var missing_icon: Control = ICON_SCRIPT.new()
	add_child(missing_icon)
	_expect_bool("missing override setup returns false", bool(missing_icon.call("setup", "pistol", missing_path)), false)
	_expect_bool("missing override is_fallback true", bool(missing_icon.call("is_fallback")), true)
	_expect_bool("missing override has_model false", bool(missing_icon.call("has_model")), false)
	_expect_str("missing override keeps item id", str(missing_icon.call("get_item_id")), "pistol")
	_expect_str("missing override get_model_path returns attempted path", str(missing_icon.call("get_model_path")), missing_path)
	_expect_bool("missing override get_model null", missing_icon.call("get_model") == null, true)
	_expect_bool("missing override no SubViewport", missing_icon.call("get_subviewport") == null, true)
	var missing_fb := missing_icon.get_node_or_null("Fallback") as Control
	var missing_label := missing_icon.get_node_or_null("Fallback/Label") as Label
	_expect_bool("missing override Fallback visible", missing_fb != null and missing_fb.visible, true)
	_expect_str("missing override Fallback symbol is known-item symbol", missing_label.text if missing_label != null else "", "枪")
	_expect_str("missing override item info stays empty for unset item", str(missing_icon.call("get_item_id")), "pistol")
	# D-026：4 个新模型项在 override 缺失时仍回退到各自符号（菇/核/强/霸核），不建 SubViewport
	for new_item_id in D026_NEW_MODEL_SYMBOLS.keys():
		var fallback_icon: Control = ICON_SCRIPT.new()
		add_child(fallback_icon)
		_expect_bool("D-026 missing override %s setup returns false" % new_item_id, bool(fallback_icon.call("setup", str(new_item_id), missing_path)), false)
		_expect_bool("D-026 missing override %s is_fallback" % new_item_id, bool(fallback_icon.call("is_fallback")), true)
		_expect_bool("D-026 missing override %s no SubViewport" % new_item_id, fallback_icon.call("get_subviewport") == null, true)
		_expect_str("D-026 missing override %s symbol" % new_item_id, (fallback_icon.get_node("Fallback/Label") as Label).text if fallback_icon.get_node_or_null("Fallback/Label") != null else "", str(D026_NEW_MODEL_SYMBOLS[new_item_id]))
		remove_child(fallback_icon)
		fallback_icon.queue_free()
		await get_tree().process_frame
	# 同一实例 setup 有效物品：从 Fallback 恢复到模型 + 视口
	_expect_bool("recovery: setup carrot returns true", bool(missing_icon.call("setup", "carrot")), true)
	_expect_str("recovery: item id carrot", str(missing_icon.call("get_item_id")), "carrot")
	_expect_str("recovery: model path carrot", str(missing_icon.call("get_model_path")), _config_path("carrot"))
	_expect_bool("recovery: is_fallback false", bool(missing_icon.call("is_fallback")), false)
	_expect_bool("recovery: has_model true", bool(missing_icon.call("has_model")), true)
	_expect_bool("recovery: SubViewport exists", missing_icon.call("get_subviewport") is SubViewport, true)
	_expect_int("recovery: exactly one SubViewport", missing_icon.find_children("*", "SubViewport", true, false).size(), 1)
	_expect_bool("recovery: Fallback hidden", missing_fb != null and not missing_fb.visible, true)
	# 切换到缺失 override（蘑菇）：旧视口释放、显示「菇」
	_expect_bool("switch: setup mushroom missing override returns false", bool(missing_icon.call("setup", "mushroom", missing_path)), false)
	_expect_str("switch: item id mushroom", str(missing_icon.call("get_item_id")), "mushroom")
	_expect_bool("switch: is_fallback true", bool(missing_icon.call("is_fallback")), true)
	_expect_str("switch: model path is attempted missing override", str(missing_icon.call("get_model_path")), missing_path)
	_expect_bool("switch: get_model null", missing_icon.call("get_model") == null, true)
	_expect_bool("switch: SubViewport released", missing_icon.call("get_subviewport") == null and missing_icon.find_children("*", "SubViewport", true, false).size() == 0, true)
	_expect_bool("switch: Fallback visible", missing_fb != null and missing_fb.visible, true)
	_expect_str("switch: Fallback symbol 菇", missing_label.text if missing_label != null else "", "菇")
	remove_child(missing_icon)
	missing_icon.queue_free()

	# 幂等 / 切换清理 / fill 实测（相机正交尺寸 = 2.0 / fill）
	var icon: Control = ICON_SCRIPT.new()
	add_child(icon)
	_expect_bool("idempotent: first setup pistol", bool(icon.call("setup", "pistol")), true)
	var sv_first := icon.call("get_subviewport") as SubViewport
	var model_first: Variant = icon.call("get_model")
	_expect_bool("idempotent: first viewport exists", sv_first != null, true)
	_expect_bool("idempotent: second setup pistol returns true", bool(icon.call("setup", "pistol")), true)
	_expect_bool("idempotent: same SubViewport instance", icon.call("get_subviewport") == sv_first, true)
	_expect_bool("idempotent: same model instance", icon.call("get_model") == model_first, true)
	_expect_int("idempotent: exactly one SubViewport child", icon.find_children("*", "SubViewport", true, false).size(), 1)
	_expect_int("idempotent: exactly one Fallback node", icon.find_children("Fallback", "Panel", true, false).size(), 1)
	_expect_bool("idempotent: viewport still UPDATE_ONCE", sv_first != null and sv_first.render_target_update_mode == SubViewport.UPDATE_ONCE, true)
	# 切换 pistol → carrot：旧视口替换，仅 1 个视口
	_expect_bool("switch: setup carrot on same icon", bool(icon.call("setup", "carrot")), true)
	var sv_carrot := icon.call("get_subviewport") as SubViewport
	_expect_bool("switch: viewport replaced (new instance)", sv_carrot != null and sv_carrot != sv_first, true)
	_expect_int("switch: still exactly one SubViewport child", icon.find_children("*", "SubViewport", true, false).size(), 1)
	_expect_str("switch: model path carrot", str(icon.call("get_model_path")), _config_path("carrot"))
	var cam_carrot := sv_carrot.get_node_or_null("Camera3D") as Camera3D if sv_carrot != null else null
	_expect_bool("switch: carrot camera exists", cam_carrot != null, true)
	var carrot_camera_size := cam_carrot.size if cam_carrot != null else 0.0
	_expect_float("fill: carrot ortho camera size = 2.0 / 0.88", carrot_camera_size, 2.0 / 0.88, 0.001)
	# 切换 carrot → carrot_seed：同路径不同 item 也重建；fill 更小 → 相机更大（物体更小），符号/复用路径正确
	_expect_bool("switch: setup carrot_seed on same icon", bool(icon.call("setup", "carrot_seed")), true)
	var sv_seed := icon.call("get_subviewport") as SubViewport
	_expect_bool("switch: carrot_seed rebuilds viewport despite same model path", sv_seed != null and sv_seed != sv_carrot, true)
	_expect_int("switch: still exactly one SubViewport child after seed", icon.find_children("*", "SubViewport", true, false).size(), 1)
	_expect_str("switch: carrot_seed model path reuses carrot", str(icon.call("get_model_path")), _config_path("carrot"))
	var cam_seed := sv_seed.get_node_or_null("Camera3D") as Camera3D if sv_seed != null else null
	_expect_bool("switch: carrot_seed camera exists", cam_seed != null, true)
	var seed_camera_size := cam_seed.size if cam_seed != null else 0.0
	_expect_float("fill: carrot_seed ortho camera size = 2.0 / 0.68", seed_camera_size, 2.0 / 0.68, 0.001)
	_expect_bool("fill: seed icon renders smaller than harvested crop (larger ortho size)", seed_camera_size > carrot_camera_size, true)
	remove_child(icon)
	icon.queue_free()
	await get_tree().process_frame
	RunState.reset_run()
	await get_tree().process_frame


# ================================================================ F) 暂停中商店购买即时刷新（HUD + ShopPanel + Player/PlayerTool）

func _test_pause_shop_purchase_refresh() -> void:
	get_tree().paused = false
	await get_tree().process_frame
	RunState.reset_run()
	RunState.add_gold(5000)
	await get_tree().process_frame

	var gold_label := _hud.get_node("Root/GoldLabel") as Label
	var ammo_info := _hud.get_node("Root/AmmoInfo") as Label
	var shop_message := _shop.get_node("Root/Center/Panel/Margin/VBox/Message") as Label
	var shop_gold := _shop.get_node("Root/Center/Panel/Margin/VBox/GoldLabel") as Label

	_expect_bool("pause: PlayerTool node available in Player", _player_tool != null and _player_tool.has_method("debug_use_tool"), true)
	_expect_bool("pause: PlayerTool resolved HUD via hud group", _player_tool != null and _player_tool.get("_hud") == _hud, true)
	_expect_bool("pause: shop hidden before open", _shop.visible, false)
	_expect_int("pause: HUD starts with 0 icons", _count_icons(_hud), 0)
	_expect_str("pause: HUD gold label before shop open", gold_label.text, "金币 5000")

	_shop.call("open")
	_expect_bool("pause: shop open makes panel visible", _shop.visible, true)
	_expect_bool("pause: shop open pauses the tree", get_tree().paused, true)
	_expect_bool("pause: HUD process paused while tree paused", not _hud.can_process(), true)
	_expect_bool("pause: PlayerTool process paused while tree paused", _player_tool != null and not _player_tool.can_process(), true)
	_expect_str("pause: shop gold label on open", shop_gold.text, "金币：5000")
	_expect_str("pause: shop message cleared on open", shop_message.text, "")

	# 暂停中 PlayerTool 的调试物品入口全部拒绝（不消耗、不丢弃、不交付）
	_expect_bool("pause: debug_use_tool returns false while paused", bool(_player_tool.call("debug_use_tool")), false)
	_expect_bool("pause: debug_drop_item returns false while paused", bool(_player_tool.call("debug_drop_item")), false)
	_expect_bool("pause: debug_deliver returns false while paused", bool(_player_tool.call("debug_deliver")), false)
	_expect_int("pause: paused tool ops keep inventory empty", _count_icons(_hud), 0)
	_expect_int("pause: paused tool ops keep selected slot 0", RunState.get_selected_slot(), 0)
	_expect_int("pause: paused tool ops keep gold 5000", RunState.gold, 5000)

	# ---- 买草叉（20）：槽 1 / 图标 / 选中 / ItemInfo / 金币 立即刷新（不 await）
	var inv_before := _inv_signal_count
	_press_shop_button("pitchfork")
	_expect_int("pause[pitchfork]: inventory_changed emitted once", _inv_signal_count - inv_before, 1)
	_expect_str("pause[pitchfork]: shop message", shop_message.text, "已购买：草叉")
	_expect_int("pause[pitchfork]: RunState gold 4980", RunState.gold, 4980)
	_expect_str("pause[pitchfork]: HUD gold label 4980", gold_label.text, "金币 4980")
	_expect_str("pause[pitchfork]: shop gold label 4980", shop_gold.text, "金币：4980")
	var s1 := _state(1)
	_expect_str("pause[pitchfork]: slot1 item", str(s1.get("item_id", "")), "pitchfork")
	_expect_bool("pause[pitchfork]: slot1 selected", bool(s1.get("selected", false)), true)
	_expect_str("pause[pitchfork]: slot1 style selected", str(s1.get("style", "")), "selected")
	_expect_bool("pause[pitchfork]: slot1 has icon", bool(s1.get("has_icon", false)), true)
	_expect_str("pause[pitchfork]: slot1 icon_item", str(s1.get("icon_item", "")), "pitchfork")
	_expect_bool("pause[pitchfork]: slot1 icon not fallback", bool(s1.get("icon_is_fallback", true)), false)
	_expect_bool("pause[pitchfork]: slot1 Icon node exists immediately", _icon_node(1) != null, true)
	_expect_int("pause[pitchfork]: 1 icon", _count_icons(_hud), 1)
	_expect_int("pause[pitchfork]: 1 subviewport", _count_subviewports(_hud), 1)
	_expect_str("pause[pitchfork]: ItemInfo pitchfork", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["pitchfork"])
	_expect_bool("pause[pitchfork]: AmmoInfo hidden (non-gun)", ammo_info.visible, false)
	_expect_bool("pause[pitchfork]: tree still paused", get_tree().paused, true)
	_expect_bool("pause[pitchfork]: shop still visible", _shop.visible, true)

	# ---- 买喷壶（20）：槽 2 / 选中 / 槽 1 变 normal
	inv_before = _inv_signal_count
	_press_shop_button("watering_can")
	_expect_int("pause[watering_can]: inventory_changed emitted once", _inv_signal_count - inv_before, 1)
	_expect_str("pause[watering_can]: shop message", shop_message.text, "已购买：喷壶")
	_expect_int("pause[watering_can]: gold 4960", RunState.gold, 4960)
	_expect_str("pause[watering_can]: HUD gold 4960", gold_label.text, "金币 4960")
	_expect_str("pause[watering_can]: shop gold 4960", shop_gold.text, "金币：4960")
	var c2 := _state(2)
	_expect_str("pause[watering_can]: slot2 item", str(c2.get("item_id", "")), "watering_can")
	_expect_bool("pause[watering_can]: slot2 selected", bool(c2.get("selected", false)), true)
	_expect_str("pause[watering_can]: slot2 style selected", str(c2.get("style", "")), "selected")
	_expect_str("pause[watering_can]: slot2 icon_item", str(c2.get("icon_item", "")), "watering_can")
	_expect_str("pause[watering_can]: slot1 style normal", str(_state(1).get("style", "")), "normal")
	_expect_bool("pause[watering_can]: slot1 not selected", bool(_state(1).get("selected", true)), false)
	_expect_str("pause[watering_can]: ItemInfo watering_can", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["watering_can"])
	_expect_int("pause[watering_can]: 2 icons", _count_icons(_hud), 2)
	_expect_int("pause[watering_can]: 2 subviewports", _count_subviewports(_hud), 2)
	_expect_bool("pause[watering_can]: AmmoInfo hidden (non-gun)", ammo_info.visible, false)

	# ---- 买胡萝卜种子（20）：槽 3 / 买种自动选中 / 角标可见；前一个选中非空槽 2
	inv_before = _inv_signal_count
	_press_shop_button("carrot_seed")
	_expect_int("pause[carrot_seed]: inventory_changed emitted once", _inv_signal_count - inv_before, 1)
	_expect_str("pause[carrot_seed]: shop message", shop_message.text, "已购买：胡萝卜种子")
	_expect_int("pause[carrot_seed]: gold 4940", RunState.gold, 4940)
	_expect_str("pause[carrot_seed]: HUD gold 4940", gold_label.text, "金币 4940")
	_expect_str("pause[carrot_seed]: shop gold 4940", shop_gold.text, "金币：4940")
	_expect_int("pause[carrot_seed]: seed auto-selected into slot 3", RunState.get_selected_slot(), 2)
	var c3 := _state(3)
	_expect_str("pause[carrot_seed]: slot3 item", str(c3.get("item_id", "")), "carrot_seed")
	_expect_bool("pause[carrot_seed]: slot3 selected", bool(c3.get("selected", false)), true)
	_expect_str("pause[carrot_seed]: slot3 style selected", str(c3.get("style", "")), "selected")
	_expect_bool("pause[carrot_seed]: slot3 is_seed true", bool(c3.get("is_seed", false)), true)
	_expect_bool("pause[carrot_seed]: slot3 seed_badge_visible true", bool(c3.get("seed_badge_visible", false)), true)
	_expect_str("pause[carrot_seed]: slot3 icon_item", str(c3.get("icon_item", "")), "carrot_seed")
	_expect_bool("pause[carrot_seed]: slot3 icon not fallback", bool(c3.get("icon_is_fallback", true)), false)
	_expect_bool("pause[carrot_seed]: slot3 SeedBadge label visible", (_slot_node(3, "SeedBadge") as Label) != null and (_slot_node(3, "SeedBadge") as Label).visible, true)
	_expect_str("pause[carrot_seed]: slot2 style normal", str(_state(2).get("style", "")), "normal")
	_expect_str("pause[carrot_seed]: ItemInfo carrot_seed", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["carrot_seed"])
	_expect_int("pause[carrot_seed]: 3 icons", _count_icons(_hud), 3)
	_expect_int("pause[carrot_seed]: 3 subviewports", _count_subviewports(_hud), 3)

	# ---- 买肥料（10）：槽 4 / 选中
	inv_before = _inv_signal_count
	_press_shop_button("fertilizer")
	_expect_int("pause[fertilizer]: inventory_changed emitted once", _inv_signal_count - inv_before, 1)
	_expect_str("pause[fertilizer]: shop message", shop_message.text, "已购买：肥料")
	_expect_int("pause[fertilizer]: gold 4930", RunState.gold, 4930)
	_expect_str("pause[fertilizer]: HUD gold 4930", gold_label.text, "金币 4930")
	_expect_str("pause[fertilizer]: shop gold 4930", shop_gold.text, "金币：4930")
	var c4 := _state(4)
	_expect_str("pause[fertilizer]: slot4 item", str(c4.get("item_id", "")), "fertilizer")
	_expect_bool("pause[fertilizer]: slot4 selected", bool(c4.get("selected", false)), true)
	_expect_str("pause[fertilizer]: slot4 style selected", str(c4.get("style", "")), "selected")
	_expect_bool("pause[fertilizer]: slot4 badge hidden", bool(c4.get("seed_badge_visible", true)), false)
	_expect_str("pause[fertilizer]: slot3 style normal", str(_state(3).get("style", "")), "normal")
	_expect_str("pause[fertilizer]: ItemInfo fertilizer", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["fertilizer"])
	_expect_int("pause[fertilizer]: 4 icons", _count_icons(_hud), 4)
	_expect_int("pause[fertilizer]: 4 subviewports", _count_subviewports(_hud), 4)

	# ---- 暂停中放入基础核心到槽 5（满 5 格）：供步枪消耗
	inv_before = _inv_signal_count
	_expect_int("pause[base_core]: add base_core to slot 5", RunState.add_item("base_core", 150), 4)
	_expect_int("pause[base_core]: inventory_changed emitted once", _inv_signal_count - inv_before, 1)
	_expect_int("pause[base_core]: selected stays slot 4", RunState.get_selected_slot(), 3)
	var c5 := _state(5)
	_expect_str("pause[base_core]: slot5 item", str(c5.get("item_id", "")), "base_core")
	_expect_str("pause[base_core]: slot5 style normal", str(c5.get("style", "")), "normal")
	_expect_bool("pause[base_core]: slot5 has icon", bool(c5.get("has_icon", false)), true)
	_expect_bool("pause[base_core]: slot5 icon is 3D (not fallback)", bool(c5.get("icon_is_fallback", false)), false)
	_expect_str("pause[base_core]: slot5 icon_item", str(c5.get("icon_item", "")), "base_core")
	_expect_int("pause[base_core]: 5 icons", _count_icons(_hud), 5)
	_expect_int("pause[base_core]: 5 subviewports", _count_subviewports(_hud), 5)
	_expect_str("pause[base_core]: ItemInfo stays fertilizer", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["fertilizer"])
	var core_icon := _icon_node(5)
	_expect_bool("pause[base_core]: slot5 Icon exists", core_icon != null, true)
	_expect_bool("pause[base_core]: slot5 fallback hidden while model", core_icon != null and core_icon.get_node_or_null("Fallback") != null and not (core_icon.get_node("Fallback") as Control).visible, true)
	var core_icon_id := core_icon.get_instance_id() if core_icon != null else 0
	_expect_str("pause[base_core]: HUD gold still 4930", gold_label.text, "金币 4930")
	_expect_bool("pause[base_core]: still paused", get_tree().paused, true)

	# ---- 满格（5/5）买医疗包失败：消息逐字、金币/槽位/图标/选中/说明均不变
	var icon_ids_before_full := _icon_instance_ids(_hud)
	var sv_ids_before_full := _subviewport_ids(_hud)
	inv_before = _inv_signal_count
	_press_shop_button("medkit")
	_expect_int("pause[full]: failed purchase emits no inventory_changed", _inv_signal_count - inv_before, 0)
	_expect_str("pause[full]: shop message exact", shop_message.text, "物品栏已满（5/5），无法购买（先丢弃或交付一件物品）")
	_expect_int("pause[full]: gold unchanged 4930", RunState.gold, 4930)
	_expect_str("pause[full]: HUD gold unchanged 4930", gold_label.text, "金币 4930")
	_expect_str("pause[full]: shop gold unchanged 4930", shop_gold.text, "金币：4930")
	_expect_bool("pause[full]: selected stays slot 4", RunState.get_selected_slot() == 3, true)
	var expected_full := ["pitchfork", "watering_can", "carrot_seed", "fertilizer", "base_core"]
	for slot in range(1, 6):
		var st := _state(slot)
		_expect_str("pause[full]: slot%d item unchanged" % slot, str(st.get("item_id", "")), str(expected_full[slot - 1]))
		_expect_bool("pause[full]: slot%d keeps icon" % slot, bool(st.get("has_icon", false)), true)
		_expect_str("pause[full]: slot%d keeps icon_item" % slot, str(st.get("icon_item", "")), str(expected_full[slot - 1]))
		_expect_str("pause[full]: slot%d keeps style" % slot, str(st.get("style", "")), "selected" if slot == 4 else "normal")
	_expect_bool("pause[full]: icon instances unchanged", _icon_instance_ids(_hud) == icon_ids_before_full, true)
	_expect_bool("pause[full]: subviewport instances unchanged", _subviewport_ids(_hud) == sv_ids_before_full, true)
	_expect_int("pause[full]: 5 icons", _count_icons(_hud), 5)
	_expect_int("pause[full]: 5 subviewports", _count_subviewports(_hud), 5)
	_expect_str("pause[full]: ItemInfo unchanged", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["fertilizer"])
	_expect_bool("pause[full]: still paused", get_tree().paused, true)

	# ---- 满格买步枪成功：消耗槽 5 基础核心，步枪放入同槽并自动选中；图标同槽复用；暂停中 AmmoInfo 立即显示
	inv_before = _inv_signal_count
	_press_shop_button("rifle")
	_expect_int("pause[rifle]: inventory_changed emitted once", _inv_signal_count - inv_before, 1)
	_expect_str("pause[rifle]: shop message", shop_message.text, "已购买：步枪")
	_expect_int("pause[rifle]: gold 4630", RunState.gold, 4630)
	_expect_str("pause[rifle]: HUD gold 4630", gold_label.text, "金币 4630")
	_expect_str("pause[rifle]: shop gold 4630", shop_gold.text, "金币：4630")
	_expect_int("pause[rifle]: base core consumed from inventory", RunState.get_item_count("base_core"), 0)
	_expect_int("pause[rifle]: rifle auto-selected in slot 5", RunState.get_selected_slot(), 4)
	var expected_after_rifle := ["pitchfork", "watering_can", "carrot_seed", "fertilizer", "rifle"]
	for slot in range(1, 6):
		var st := _state(slot)
		_expect_str("pause[rifle]: slot%d item" % slot, str(st.get("item_id", "")), str(expected_after_rifle[slot - 1]))
		_expect_bool("pause[rifle]: slot%d has icon" % slot, bool(st.get("has_icon", false)), true)
		_expect_str("pause[rifle]: slot%d icon_item" % slot, str(st.get("icon_item", "")), str(expected_after_rifle[slot - 1]))
		_expect_str("pause[rifle]: slot%d style" % slot, str(st.get("style", "")), "selected" if slot == 5 else "normal")
		_expect_bool("pause[rifle]: slot%d selected flag" % slot, bool(st.get("selected", false)), slot == 5)
		_expect_bool("pause[rifle]: slot%d icon not fallback" % slot, bool(st.get("icon_is_fallback", true)), false)
	_expect_int("pause[rifle]: 5 icons", _count_icons(_hud), 5)
	_expect_int("pause[rifle]: 5 subviewports", _count_subviewports(_hud), 5)
	var rifle_icon := _icon_node(5)
	_expect_bool("pause[rifle]: slot5 Icon reused from base_core placeholder", rifle_icon != null and core_icon_id != 0 and rifle_icon.get_instance_id() == core_icon_id, true)
	_expect_bool("pause[rifle]: slot5 Icon now shows rifle", rifle_icon != null and str(rifle_icon.call("get_item_id")) == "rifle", true)
	_expect_str("pause[rifle]: ItemInfo rifle", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["rifle"])
	_expect_bool("pause[rifle]: AmmoInfo visible immediately after rifle purchase", ammo_info.visible, true)
	_expect_str("pause[rifle]: AmmoInfo text 步枪 30/30 while paused", ammo_info.text, "步枪 30/30")
	_expect_bool("pause[rifle]: still paused", get_tree().paused, true)

	# ---- 腾出槽 4（移除肥料）后买手枪：槽 4 自动选中；AmmoInfo 立即切到手枪 6/6
	inv_before = _inv_signal_count
	var removed_fert := RunState.remove_item_at(3)
	_expect_int("pause[free slot 4]: remove fertilizer emits once", _inv_signal_count - inv_before, 1)
	_expect_str("pause[free slot 4]: removed fertilizer", str(removed_fert.get("item_id", "")), "fertilizer")
	_expect_int("pause[free slot 4]: selected stays rifle slot 5", RunState.get_selected_slot(), 4)
	var s4_empty := _state(4)
	_expect_bool("pause[free slot 4]: slot4 empty", bool(s4_empty.get("empty", false)), true)
	_expect_bool("pause[free slot 4]: slot4 icon released", bool(s4_empty.get("has_icon", true)), false)
	_expect_bool("pause[free slot 4]: slot4 Icon node removed", _icon_node(4) == null, true)
	_expect_int("pause[free slot 4]: 4 icons", _count_icons(_hud), 4)
	_expect_int("pause[free slot 4]: 4 subviewports", _count_subviewports(_hud), 4)
	_expect_bool("pause[free slot 4]: AmmoInfo still visible", ammo_info.visible, true)
	_expect_str("pause[free slot 4]: AmmoInfo stays 步枪 30/30", ammo_info.text, "步枪 30/30")

	inv_before = _inv_signal_count
	_press_shop_button("pistol")
	_expect_int("pause[pistol]: inventory_changed emitted once", _inv_signal_count - inv_before, 1)
	_expect_str("pause[pistol]: shop message", shop_message.text, "已购买：手枪")
	_expect_int("pause[pistol]: gold 4480", RunState.gold, 4480)
	_expect_str("pause[pistol]: HUD gold 4480", gold_label.text, "金币 4480")
	_expect_str("pause[pistol]: shop gold 4480", shop_gold.text, "金币：4480")
	_expect_int("pause[pistol]: pistol auto-selected in freed slot 4", RunState.get_selected_slot(), 3)
	var p4 := _state(4)
	_expect_str("pause[pistol]: slot4 item", str(p4.get("item_id", "")), "pistol")
	_expect_bool("pause[pistol]: slot4 selected", bool(p4.get("selected", false)), true)
	_expect_str("pause[pistol]: slot4 style selected", str(p4.get("style", "")), "selected")
	_expect_bool("pause[pistol]: slot4 has icon", bool(p4.get("has_icon", false)), true)
	_expect_str("pause[pistol]: slot4 icon_item", str(p4.get("icon_item", "")), "pistol")
	_expect_bool("pause[pistol]: slot4 icon not fallback", bool(p4.get("icon_is_fallback", true)), false)
	_expect_str("pause[pistol]: slot5 style normal", str(_state(5).get("style", "")), "normal")
	_expect_bool("pause[pistol]: slot5 not selected", bool(_state(5).get("selected", true)), false)
	_expect_int("pause[pistol]: 5 icons", _count_icons(_hud), 5)
	_expect_int("pause[pistol]: 5 subviewports", _count_subviewports(_hud), 5)
	_expect_str("pause[pistol]: ItemInfo pistol", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["pistol"])
	_expect_bool("pause[pistol]: AmmoInfo visible", ammo_info.visible, true)
	_expect_str("pause[pistol]: AmmoInfo text 手枪 6/6 while paused", ammo_info.text, "手枪 6/6")
	_expect_bool("pause[pistol]: still paused", get_tree().paused, true)

	# ---- 腾出槽 3（移除胡萝卜种子）后买医疗包：角标消失/槽 3 选中；AmmoInfo 因选中非枪械立即隐藏
	inv_before = _inv_signal_count
	var removed_seed := RunState.remove_item_at(2)
	_expect_int("pause[free slot 3]: remove carrot_seed emits once", _inv_signal_count - inv_before, 1)
	_expect_str("pause[free slot 3]: removed carrot_seed", str(removed_seed.get("item_id", "")), "carrot_seed")
	_expect_int("pause[free slot 3]: selected stays pistol slot 4", RunState.get_selected_slot(), 3)
	var s3_empty := _state(3)
	_expect_bool("pause[free slot 3]: slot3 empty", bool(s3_empty.get("empty", false)), true)
	_expect_bool("pause[free slot 3]: slot3 badge hidden", bool(s3_empty.get("seed_badge_visible", true)), false)
	_expect_bool("pause[free slot 3]: slot3 icon released", bool(s3_empty.get("has_icon", true)), false)
	_expect_bool("pause[free slot 3]: slot3 Icon node removed", _icon_node(3) == null, true)
	_expect_int("pause[free slot 3]: 4 icons", _count_icons(_hud), 4)
	_expect_int("pause[free slot 3]: 4 subviewports", _count_subviewports(_hud), 4)
	_expect_str("pause[free slot 3]: AmmoInfo stays 手枪 6/6", ammo_info.text, "手枪 6/6")

	inv_before = _inv_signal_count
	_press_shop_button("medkit")
	_expect_int("pause[medkit]: inventory_changed emitted once", _inv_signal_count - inv_before, 1)
	_expect_str("pause[medkit]: shop message", shop_message.text, "已购买：医疗包")
	_expect_int("pause[medkit]: gold 4450", RunState.gold, 4450)
	_expect_str("pause[medkit]: HUD gold 4450", gold_label.text, "金币 4450")
	_expect_str("pause[medkit]: shop gold 4450", shop_gold.text, "金币：4450")
	_expect_int("pause[medkit]: medkit auto-selected in freed slot 3", RunState.get_selected_slot(), 2)
	var m3 := _state(3)
	_expect_str("pause[medkit]: slot3 item", str(m3.get("item_id", "")), "medkit")
	_expect_bool("pause[medkit]: slot3 selected", bool(m3.get("selected", false)), true)
	_expect_str("pause[medkit]: slot3 style selected", str(m3.get("style", "")), "selected")
	_expect_bool("pause[medkit]: slot3 has icon", bool(m3.get("has_icon", false)), true)
	_expect_str("pause[medkit]: slot3 icon_item", str(m3.get("icon_item", "")), "medkit")
	_expect_bool("pause[medkit]: slot3 is_seed false", bool(m3.get("is_seed", true)), false)
	_expect_bool("pause[medkit]: slot3 badge hidden", bool(m3.get("seed_badge_visible", true)), false)
	_expect_bool("pause[medkit]: slot3 icon not fallback", bool(m3.get("icon_is_fallback", true)), false)
	_expect_str("pause[medkit]: slot4 style normal", str(_state(4).get("style", "")), "normal")
	_expect_str("pause[medkit]: slot5 style normal", str(_state(5).get("style", "")), "normal")
	_expect_int("pause[medkit]: 5 icons", _count_icons(_hud), 5)
	_expect_int("pause[medkit]: 5 subviewports", _count_subviewports(_hud), 5)
	_expect_str("pause[medkit]: ItemInfo medkit", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["medkit"])
	_expect_bool("pause[medkit]: AmmoInfo hidden immediately on non-gun selection", ammo_info.visible, false)
	_expect_str("pause[medkit]: AmmoInfo text cleared", ammo_info.text, "")
	_expect_bool("pause[medkit]: still paused", get_tree().paused, true)
	_expect_bool("pause[medkit]: shop still visible", _shop.visible, true)

	# ---- 关闭商店：取消暂停；暂停中手工 emit inventory_changed 也能刷新
	_shop.call("close")
	_expect_bool("pause: close() hides shop", _shop.visible, false)
	_expect_bool("pause: close() unpauses tree", get_tree().paused, false)
	await get_tree().process_frame

	RunState.add_gold(100)
	get_tree().paused = true
	_expect_bool("manual emit: HUD paused again", not _hud.can_process(), true)
	_expect_str("manual emit: gold label stale while paused (no _process)", gold_label.text, "金币 4450")
	RunState.inventory_changed.emit()
	_expect_str("manual emit: inventory_changed refreshes gold immediately", gold_label.text, "金币 4550")
	_expect_str("manual emit: inventory_changed refreshes ItemInfo", str(_hud.call("get_item_info_text")), ITEM_INFO_TEXT["medkit"])
	_expect_bool("manual emit: tree still paused", get_tree().paused, true)
	get_tree().paused = false
	await get_tree().process_frame

	# 订阅关系：仅 inventory_changed + health_changed
	_expect_bool("refresh: HUD connected to inventory_changed", RunState.inventory_changed.is_connected(Callable(_hud, "_on_inventory_changed")), true)
	_expect_bool("refresh: HUD connected to health_changed", RunState.health_changed.is_connected(Callable(_hud, "_on_health_changed")), true)
	RunState.reset_run()
	_expect_int("pause cleanup: reset clears icons", _count_icons(_hud), 0)
	_expect_int("pause cleanup: reset clears subviewports", _count_subviewports(_hud), 0)
	_expect_str("pause cleanup: reset clears ItemInfo", str(_hud.call("get_item_info_text")), EMPTY_INFO_TEXT)
	_expect_str("pause cleanup: reset clears HUD gold", gold_label.text, "金币 0")
	_expect_bool("pause cleanup: reset selects slot 1", RunState.get_selected_slot() == 0, true)
	await get_tree().process_frame


# ================================================================ G) AmmoInfo（PlayerTool 驱动）

func _test_ammo_info() -> void:
	get_tree().paused = false
	RunState.reset_run()
	await get_tree().process_frame
	await get_tree().physics_frame
	var ammo_info := _hud.get_node("Root/AmmoInfo") as Label
	_expect_bool("ammo: hidden on empty inventory", ammo_info.visible, false)
	_expect_str("ammo: empty text on empty inventory", ammo_info.text, "")

	# 非枪械 12 类物品：选中时 AmmoInfo 均隐藏（立即 + 物理帧后）
	for item_id in NON_GUN_ITEMS:
		RunState.reset_run()
		_expect_int("ammo[%s]: add returns slot 0" % item_id, RunState.add_item(item_id), 0)
		_expect_bool("ammo[%s]: hidden immediately on selection" % item_id, ammo_info.visible, false)
		_expect_str("ammo[%s]: empty text immediately" % item_id, ammo_info.text, "")
		await get_tree().physics_frame
		_expect_bool("ammo[%s]: hidden after physics frame" % item_id, ammo_info.visible, false)

	# 手枪：选中即显示「手枪 6/6」（先由信号立即刷新，再经物理帧保持）
	RunState.reset_run()
	RunState.add_gold(150)
	_expect_str("ammo[pistol]: buy ok", RunState.buy_item("pistol"), "")
	_expect_bool("ammo[pistol]: visible immediately on purchase", ammo_info.visible, true)
	_expect_str("ammo[pistol]: text 手枪 6/6 immediately", ammo_info.text, "手枪 6/6")
	await get_tree().physics_frame
	_expect_bool("ammo[pistol]: visible after physics frame", ammo_info.visible, true)
	_expect_str("ammo[pistol]: text 手枪 6/6 after physics frame", ammo_info.text, "手枪 6/6")

	# 步枪：选中即显示「步枪 30/30」
	RunState.reset_run()
	RunState.add_gold(300)
	_expect_int("ammo[rifle]: base_core to slot 0", RunState.add_item("base_core", 150), 0)
	_expect_str("ammo[rifle]: buy ok", RunState.buy_item("rifle"), "")
	_expect_bool("ammo[rifle]: visible immediately on purchase", ammo_info.visible, true)
	_expect_str("ammo[rifle]: text 步枪 30/30 immediately", ammo_info.text, "步枪 30/30")
	await get_tree().physics_frame
	_expect_bool("ammo[rifle]: visible after physics frame", ammo_info.visible, true)
	_expect_str("ammo[rifle]: text 步枪 30/30 after physics frame", ammo_info.text, "步枪 30/30")

	# 切格：手枪 ↔ 步枪 ↔ 肥料 ↔ 空槽；AmmoInfo 跟随选中物品即时/逐帧切换
	RunState.reset_run()
	_expect_int("ammo[switch]: pistol to slot 0", RunState.add_item("pistol"), 0)
	_expect_int("ammo[switch]: rifle to slot 1", RunState.add_item("rifle"), 1)
	_expect_int("ammo[switch]: fertilizer to slot 2", RunState.add_item("fertilizer"), 2)
	await get_tree().physics_frame
	_expect_bool("ammo[switch]: slot1 pistol selected by default shows", ammo_info.visible, true)
	_expect_str("ammo[switch]: default slot1 pistol text", ammo_info.text, "手枪 6/6")
	RunState.select_slot(1)
	_expect_bool("ammo[switch]: rifle visible immediately on select", ammo_info.visible, true)
	_expect_str("ammo[switch]: rifle text immediately on select", ammo_info.text, "步枪 30/30")
	await get_tree().physics_frame
	_expect_str("ammo[switch]: rifle text stays after physics frame", ammo_info.text, "步枪 30/30")
	RunState.select_slot(2)
	_expect_bool("ammo[switch]: hidden immediately on fertilizer select", ammo_info.visible, false)
	_expect_str("ammo[switch]: empty text on fertilizer select", ammo_info.text, "")
	await get_tree().physics_frame
	_expect_bool("ammo[switch]: hidden after frame on fertilizer", ammo_info.visible, false)
	RunState.select_slot(3)
	_expect_bool("ammo[switch]: hidden on empty selected slot", ammo_info.visible, false)
	await get_tree().physics_frame
	_expect_bool("ammo[switch]: hidden after frame on empty slot", ammo_info.visible, false)
	RunState.select_slot(0)
	_expect_bool("ammo[switch]: visible again on pistol", ammo_info.visible, true)
	_expect_str("ammo[switch]: pistol text again 6/6", ammo_info.text, "手枪 6/6")
	await get_tree().physics_frame

	# 逐帧同步：静默改弹药后，下一物理帧显示 手枪 0/6
	RunState.reset_run()
	_expect_int("ammo[reload]: pistol to slot 0", RunState.add_item("pistol"), 0)
	await get_tree().physics_frame
	_expect_str("ammo[reload]: setup text 手枪 6/6", ammo_info.text, "手枪 6/6")
	_expect_bool("ammo[reload]: set ammo 0 accepted", RunState.set_slot_ammo(0, 0), true)
	await get_tree().physics_frame
	_expect_str("ammo[reload]: per-frame sync shows 手枪 0/6", ammo_info.text, "手枪 0/6")
	_expect_bool("ammo[reload]: still visible at 0 ammo", ammo_info.visible, true)

	# 空弹仓按左键：进入换弹 → 文案「手枪 换弹中…」；1.2s 后回满 6/6；再开火 → 5/6
	_expect_bool("ammo[reload]: debug_use_tool triggers reload on empty magazine", bool(_player_tool.call("debug_use_tool")), true)
	await get_tree().physics_frame
	_expect_bool("ammo[reload]: AmmoInfo visible during reload", ammo_info.visible, true)
	_expect_str("ammo[reload]: reload text 手枪 换弹中…", ammo_info.text, "手枪 换弹中…")
	var reloaded := false
	for _frame in range(100):
		await get_tree().physics_frame
		if ammo_info.text == "手枪 6/6":
			reloaded = true
			break
	_expect_bool("ammo[reload]: reload completes to 6/6", reloaded, true)
	_expect_int("ammo[reload]: slot ammo restored to 6", int(RunState.get_slot(0).get("ammo", -1)), 6)
	_expect_bool("ammo[reload]: debug_use_tool fires after reload", bool(_player_tool.call("debug_use_tool")), true)
	await get_tree().physics_frame
	_expect_str("ammo[reload]: ammo decrements to 5/6", ammo_info.text, "手枪 5/6")
	_expect_int("ammo[reload]: slot ammo now 5", int(RunState.get_slot(0).get("ammo", -1)), 5)
	_expect_bool("ammo[reload]: visible after firing", ammo_info.visible, true)

	# 收起：reset 后隐藏
	RunState.reset_run()
	await get_tree().physics_frame
	_expect_bool("ammo: hidden after reset", ammo_info.visible, false)
	_expect_str("ammo: empty text after reset", ammo_info.text, "")
	await get_tree().process_frame


# ================================================================ H) 旧 HUD 清理 / InputMap / 静态扫描

func _test_cleanup_and_inputmap() -> void:
	RunState.reset_run()
	await get_tree().process_frame

	# 1) 运行时旧节点/旧 API 不存在；新 API 在位
	_expect_bool("runtime: no old toolbar node", _hud.get_node_or_null("Root/" + OLD_TOOLBAR) == null and _hud.find_child(OLD_TOOLBAR, true, false) == null, true)
	_expect_bool("runtime: no old seed bar node", _hud.get_node_or_null("Root/" + OLD_SEEDBAR) == null and _hud.find_child(OLD_SEEDBAR, true, false) == null, true)
	_expect_bool("runtime: no old seed slot node", _hud.find_child(OLD_SEEDSLOT, true, false) == null, true)
	_expect_bool("runtime: no old seed hint node", _hud.find_child(OLD_SEEDHINT, true, false) == null, true)
	_expect_bool("runtime: old HUD read-only APIs removed", not _hud.has_method(OLD_TOOL_SLOT_STATE) and not _hud.has_method(OLD_SEED_SLOT_STATE) and not _hud.has_method(OLD_SEED_INFO_TEXT), true)
	_expect_bool("runtime: new HUD read-only APIs present", _hud.has_method("get_item_slot_state") and _hud.has_method("get_item_info_text") and _hud.has_method("get_controls_text"), true)
	_expect_bool("runtime: ItemBar/ItemInfo/Controls nodes present", _hud.get_node_or_null("Root/ItemBar") != null and _hud.get_node_or_null("Root/ItemInfo") != null and _hud.get_node_or_null("Root/Controls") != null, true)

	# 2) HUD 运行时标签：无旧操作行/旧物品栏键位/占位文案
	var labels := _collect_label_text(_hud)
	var old_runtime_fragments: Array[String] = [OLD_TAB, OLD_TEXT_TOOL_SWITCH, OLD_TEXT_SEED_CYCLE, OLD_TEXT_FERTILIZE, OLD_TEXT_SEED_HINT, OLD_TEXT_TAB, OLD_TEXT_M1]
	for fragment_index in range(old_runtime_fragments.size()):
		_expect_bool("runtime labels have no old fragment #%d" % (fragment_index + 1), not labels.contains(old_runtime_fragments[fragment_index]), true)
	_expect_bool("runtime labels have no old seed bar hint", not labels.contains("按Q") and not labels.contains("×"), true)
	var bar_text := _collect_label_text(_hud.get_node("Root/ItemBar"))
	_expect_bool("ItemBar labels have no placeholder text (未购买/空/霸主)", not bar_text.contains("未购买") and not bar_text.contains("空") and not bar_text.contains("霸主"), true)
	_expect_bool("Controls runtime text is new exact text", (_hud.get_node("Root/Controls") as Label).text == CONTROLS_TEXT, true)
	_expect_bool("HUD runtime has no old seed hint label", _hud.find_child(OLD_SEEDHINT, true, false) == null, true)

	# 3) 静态扫描：HUD.gd / HUD.tscn / ItemIcon3D.gd / ShopPanel.gd 无旧标识符与旧文案
	var hud_script := FileAccess.get_file_as_string("res://Scripts/ui/HUD.gd")
	var hud_scene := FileAccess.get_file_as_string("res://Scenes/UI/HUD.tscn")
	var icon_script := FileAccess.get_file_as_string("res://Scripts/ui/ItemIcon3D.gd")
	var shop_script := FileAccess.get_file_as_string("res://Scripts/ui/ShopPanel.gd")
	_expect_bool("HUD.gd readable", hud_script != "", true)
	_expect_bool("HUD.tscn readable", hud_scene != "", true)
	_expect_bool("ItemIcon3D.gd readable", icon_script != "", true)
	_expect_bool("ShopPanel.gd readable", shop_script != "", true)
	for entry in [["HUD.gd", hud_script], ["HUD.tscn", hud_scene], ["ItemIcon3D.gd", icon_script], ["ShopPanel.gd", shop_script]]:
		var file_label := str(entry[0])
		var offenders := _scan_offenders(str(entry[1]), OLD_SCAN_TOKENS)
		_expect_bool("%s has no old HUD identifiers/text %s" % [file_label, ",".join(offenders)], offenders.is_empty(), true)
		for offender in offenders:
			print("[m5_hud_test]   offender: %s -> %s" % [file_label, offender])

	# 4) 新结构/新 API 在源码中确实存在
	_expect_bool("HUD.gd uses ItemBar", hud_script.contains("ItemBar"), true)
	_expect_bool("HUD.gd uses ItemInfo", hud_script.contains("ItemInfo"), true)
	_expect_bool("HUD.gd uses SeedBadge", hud_script.contains("SeedBadge"), true)
	_expect_bool("HUD.gd defines get_item_slot_state", hud_script.contains("func get_item_slot_state"), true)
	_expect_bool("HUD.gd defines get_item_info_text", hud_script.contains("func get_item_info_text"), true)
	_expect_bool("HUD.gd defines get_controls_text", hud_script.contains("func get_controls_text"), true)
	_expect_bool("HUD.gd subscribes inventory_changed", hud_script.contains("RunState.inventory_changed.connect"), true)
	_expect_bool("HUD.gd subscribes health_changed", hud_script.contains("RunState.health_changed.connect"), true)
	_expect_bool("HUD.gd uses RunState.get_item_use_hint", hud_script.contains("get_item_use_hint"), true)
	_expect_bool("HUD.gd defines empty ItemInfo text", hud_script.contains(EMPTY_INFO_TEXT), true)
	_expect_bool("HUD.gd defines badge text 种", hud_script.contains("SEED_BADGE_TEXT"), true)
	_expect_bool("HUD.gd does not handle mouse GUI input", not hud_script.contains("_gui_input") and not hud_script.contains("InputEventMouse"), true)
	_expect_bool("HUD.gd defines new controls text", hud_script.contains(CONTROLS_TEXT), true)
	_expect_bool("HUD.tscn declares ItemBar", hud_scene.contains("ItemBar"), true)
	for index in range(1, 6):
		_expect_bool("HUD.tscn declares ItemSlot%d" % index, hud_scene.contains("ItemSlot%d" % index), true)
	_expect_bool("HUD.tscn declares ItemInfo", hud_scene.contains("ItemInfo"), true)
	_expect_bool("HUD.tscn declares Controls", hud_scene.contains("Controls"), true)
	_expect_bool("HUD.tscn declares Controls new exact text", hud_scene.contains(CONTROLS_TEXT), true)
	_expect_bool("HUD.tscn declares SeedBadge", hud_scene.contains("SeedBadge"), true)
	_expect_bool("HUD.tscn declares badge text 种", hud_scene.contains("text = \"种\""), true)
	_expect_bool("HUD.tscn keeps layer 10", hud_scene.contains("layer = 10"), true)
	_expect_bool("HUD.tscn declares slot 92x92 minimum size", hud_scene.contains("custom_minimum_size = Vector2(92, 92)"), true)
	_expect_bool("HUD.tscn declares ItemBar separation 10", hud_scene.contains("theme_override_constants/separation = 10"), true)
	_expect_bool("ItemIcon3D.gd declares ITEM_CONFIGS", icon_script.contains("ITEM_CONFIGS"), true)
	_expect_bool("ShopPanel.gd exposes read-only APIs", shop_script.contains("func get_item_button") and shop_script.contains("func get_item_state") and shop_script.contains("func get_item_text"), true)
	_expect_bool("ShopPanel.gd has no old inventory-panel mutex method", shop_script.contains(OLD_INVENTORY_PANEL_SNAKE) == false, true)

	# 5) 旧物品栏面板文件已删除（脚本/场景/目录内均无）
	_expect_bool("old inventory panel script file removed", not FileAccess.file_exists("res://Scripts/ui/" + OLD_INVENTORY_PANEL_CAMEL + ".gd"), true)
	_expect_bool("old inventory panel scene file removed", not FileAccess.file_exists("res://Scenes/UI/" + OLD_INVENTORY_PANEL_CAMEL + ".tscn"), true)
	for dir_path in ["res://Scripts/ui", "res://Scenes/UI"]:
		var dir := DirAccess.open(dir_path)
		var name_hits: Array[String] = []
		if dir != null:
			for file_name in dir.get_files():
				if file_name.contains(OLD_INVENTORY_PANEL_CAMEL):
					name_hits.append(file_name)
		_expect_bool("no old inventory panel file in " + dir_path, name_hits.is_empty(), true)

	# 6) InputMap：新动作/键位存在；旧动作删除
	var required_actions: Array[String] = [
		"move_forward", "move_backward", "move_left", "move_right", "sprint", "jump",
		"interact", "tool_use", "restart",
		"hotbar_1", "hotbar_2", "hotbar_3", "hotbar_4", "hotbar_5",
		"drop_item", "deliver",
	]
	for action in required_actions:
		_expect_bool("InputMap has action " + action, InputMap.has_action(action), true)
	_expect_bool("InputMap removed old seed-cycle action", InputMap.has_action(OLD_ACTION_SEED_CYCLE), false)
	_expect_bool("InputMap removed old fertilizer action", InputMap.has_action(OLD_ACTION_FERTILIZE), false)
	_expect_bool("InputMap removed old inventory action", InputMap.has_action(OLD_ACTION_INVENTORY), false)
	_expect_bool("drop_item bound to Q (physical 81)", _action_has_physical_key("drop_item", KEY_Q), true)
	_expect_bool("deliver bound to F (physical 70)", _action_has_physical_key("deliver", KEY_F), true)
	_expect_bool("interact bound to E (physical 69)", _action_has_physical_key("interact", KEY_E), true)
	_expect_bool("restart bound to R (physical 82)", _action_has_physical_key("restart", KEY_R), true)
	for slot in range(1, 6):
		_expect_bool("hotbar_%d bound to key %d" % [slot, 48 + slot], _action_has_physical_key("hotbar_%d" % slot, KEY_0 + slot), true)

	# 7) project.godot：新动作存在、旧动作与旧物品栏键位绑定不存在
	var project_text := FileAccess.get_file_as_string("res://project.godot")
	_expect_bool("project.godot readable", project_text != "", true)
	_expect_bool("project.godot declares drop_item", project_text.contains("drop_item={"), true)
	_expect_bool("project.godot declares deliver", project_text.contains("deliver={"), true)
	_expect_bool("project.godot declares hotbar_5", project_text.contains("hotbar_5={"), true)
	_expect_bool("project.godot drops old seed-cycle action", not project_text.contains(OLD_ACTION_SEED_CYCLE + "="), true)
	_expect_bool("project.godot drops old fertilizer action", not project_text.contains(OLD_ACTION_FERTILIZE + "="), true)
	_expect_bool("project.godot drops old inventory action", not project_text.contains(OLD_ACTION_INVENTORY + "="), true)
	_expect_bool("project.godot binds no key to Tab", not project_text.contains(str(KEY_TAB)), true)
	_expect_bool("D-029 project.godot main scene is MainMenu", project_text.contains("run/main_scene=\"res://Scenes/UI/MainMenu.tscn\""), true)
	_expect_bool("D-029 project.godot registers GameSettings autoload", project_text.contains("GameSettings=\"*res://Scripts/autoload/GameSettings.gd\""), true)

	await get_tree().process_frame


# ================================================================ 工具函数

func _slot_node(slot: int, child: String) -> Node:
	return _hud.get_node_or_null("Root/ItemBar/ItemSlot%d/%s" % [slot, child])


func _hud_slot(slot: int) -> Panel:
	return _hud.get_node_or_null("Root/ItemBar/ItemSlot%d" % slot) as Panel


func _icon_node(slot: int) -> Control:
	return _hud.get_node_or_null("Root/ItemBar/ItemSlot%d/Icon" % slot) as Control


func _state(slot: int) -> Dictionary:
	return _hud.call("get_item_slot_state", slot) as Dictionary


func _slot_style(slot: int) -> StyleBoxFlat:
	var slot_node := _hud_slot(slot)
	if slot_node == null:
		return null
	return slot_node.get_theme_stylebox("panel") as StyleBoxFlat


func _config_path(item_id: String) -> String:
	var configs: Dictionary = ICON_SCRIPT.ITEM_CONFIGS
	return str((configs.get(item_id, {}) as Dictionary).get("path", ""))


func _config_symbol(item_id: String) -> String:
	var configs: Dictionary = ICON_SCRIPT.ITEM_CONFIGS
	return str((configs.get(item_id, {}) as Dictionary).get("symbol", ""))


func _model_expected(item_id: String) -> bool:
	var path := _config_path(item_id)
	if path.is_empty():
		return false
	return ResourceLoader.exists(path)


func _press_shop_button(item_id: String) -> void:
	var button := _shop.call("get_item_button", item_id) as Button
	_expect_bool("shop button exists for " + item_id, button != null, true)
	if button != null:
		button.pressed.emit()


func _action_has_physical_key(action: String, keycode: int) -> bool:
	if not InputMap.has_action(action):
		return false
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key_event := event as InputEventKey
			if key_event.physical_keycode == keycode or key_event.keycode == keycode:
				return true
	return false


func _has_playing_animation(root: Node) -> bool:
	for node in root.find_children("*", "AnimationPlayer", true, false):
		if (node as AnimationPlayer).is_playing():
			return true
	return false


func _count_icons(root: Node) -> int:
	var count := 0
	for node in root.find_children("*", "Control", true, false):
		if node.get_script() == ICON_SCRIPT:
			count += 1
	return count


func _count_subviewports(root: Node) -> int:
	return root.find_children("*", "SubViewport", true, false).size()


func _subviewport_ids(root: Node) -> Array:
	var ids: Array = []
	for node in root.find_children("*", "SubViewport", true, false):
		ids.append(node.get_instance_id())
	ids.sort()
	return ids


func _icon_instance_ids(root: Node) -> Array:
	var ids: Array = []
	for node in root.find_children("*", "Control", true, false):
		if node.get_script() == ICON_SCRIPT:
			ids.append(node.get_instance_id())
	ids.sort()
	return ids


func _collect_label_text(root: Node) -> String:
	var parts: Array[String] = []
	if root is Label:
		parts.append((root as Label).text)
	for node in root.find_children("*", "Label", true, false):
		parts.append((node as Label).text)
	return "\n".join(parts)


func _scan_offenders(text: String, tokens: Array) -> Array[String]:
	var offenders: Array[String] = []
	for token in tokens:
		if text.contains(str(token)):
			offenders.append(str(token))
	return offenders


func _expect_mouse_ignore(label: String, root: Node = null) -> void:
	var host: Node = root if root != null else _hud
	var bad: Array[String] = []
	for node in host.find_children("*", "Control", true, false):
		if (node as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			bad.append(str(host.get_path_to(node)))
	_expect_bool(label + " " + ",".join(bad), bad.is_empty(), true)


func _expect_config(label: String, cfg: Dictionary, expected: Dictionary) -> void:
	_expect_str(label + " path", str(cfg.get("path", "")), str(expected["path"]))
	_expect_float(label + " yaw", float(cfg.get("yaw", 0.0)), float(expected["yaw"]), 0.0001)
	_expect_float(label + " pitch", float(cfg.get("pitch", 0.0)), float(expected["pitch"]), 0.0001)
	_expect_float(label + " roll", float(cfg.get("roll", 0.0)), float(expected["roll"]), 0.0001)
	_expect_float(label + " fill", float(cfg.get("fill", 0.0)), float(expected["fill"]), 0.0001)
	_expect_float(label + " exposure", float(cfg.get("exposure", 0.0)), float(expected["exposure"]), 0.0001)
	_expect_str(label + " symbol", str(cfg.get("symbol", "")), str(expected["symbol"]))


func _expect_rect(label: String, actual: Rect2, expected: Rect2, tolerance: float = 0.6) -> void:
	var ok := absf(actual.position.x - expected.position.x) <= tolerance and absf(actual.position.y - expected.position.y) <= tolerance and absf(actual.size.x - expected.size.x) <= tolerance and absf(actual.size.y - expected.size.y) <= tolerance
	if not ok:
		_failed = true
	print("[m5_hud_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, str(actual), str(expected)])


func _expect_bool(label: String, actual: bool, expected: bool) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m5_hud_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_int(label: String, actual: int, expected: int) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m5_hud_test] %s %s: %d (expected %d)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_str(label: String, actual: String, expected: String) -> void:
	var ok := actual == expected
	if not ok:
		_failed = true
	print("[m5_hud_test] %s %s: %s (expected %s)" % ["OK  " if ok else "FAIL", label, actual, expected])


func _expect_float(label: String, actual: float, expected: float, tolerance: float) -> void:
	var ok := absf(actual - expected) <= tolerance
	if not ok:
		_failed = true
	print("[m5_hud_test] %s %s: %.4f (expected %.4f +- %.4f)" % ["OK  " if ok else "FAIL", label, actual, expected, tolerance])
