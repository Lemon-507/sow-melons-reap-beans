extends Node
## D-024 HUD 界面优化 专项回归测试（第 15 个测试）：HUD 结构/布局、工具栏、种子栏、ItemIcon3D、
## 暂停期间信号即时刷新、买种自动选中修复、旧 HUD 断言/文本清理。
##
## 运行：powershell -ExecutionPolicy Bypass -File tools/dev.ps1 check `
##          -Scene res://Tests/m5_hud_test.tscn -Frames 900 -NoImport
##
## 覆盖（对应用户 D-024 §4）：
## 1) 结构/布局：HUD 可实例化；layer 10 / SpeechBubble layer 9；保留节点齐全、新增 ToolBar/Controls/SeedBar；
##    旧种子信息节点不存在；Controls 逐字文案、位于工具栏下方并水平居中、单行小号低对比、宽度不截断；
##    HPBar 左上且在 TimerLabel 上方；Debug 在用时下方且默认隐藏；Prompt 在工具栏上方且不遮工具栏/操作行/种子栏；
##    按实际视口尺寸校验新元素（ToolBar/Controls/SeedBar/SeedHint）不与旧元素重叠；HUD 下所有 Control mouse_filter=IGNORE。
## 2) 工具栏：初始草叉/喷壶图标、3/4 空槽仅数字；默认选中槽 1；select_tool 高亮切换/未拥有不切换不 emit；
##    买手枪/步枪后图标出现并自动选中；暂停期间购买立即刷新；reset_run 恢复初始（无手枪/步枪图标）。
## 3) 种子栏：空槽/单种/两种+Q 提示/数量 ×N/图标切换/用尽自动切换/霸主种子不显示/陈旧 selected 兜底；
##    买种自动选中修复；Q 只在胡萝卜↔南瓜循环；Count 右下角、×1 也显示；空槽隐藏 Count。
## 4) ItemIcon3D：6 键映射与 ITEM_CONFIGS 路径；正常路径（按 ResourceLoader.exists 判定模型存在）/
##    缺失路径 override 的 fallback；Fallback 可见；SubViewport 非 UPDATE_ALWAYS/透明/独立世界；静态无动画播放。
## 5) 图标视口懒加载上限：新建 HUD 初始 2 个（草叉+喷壶）；逐件购买递增（种子 2 个、武器 2 个）最多 6 个；
##    切换/隐藏/用尽/霸主种子不新建视口（缓存）。
## 6) 信号：seed_changed / tools_changed 计数；select_tool/select_tool_by_id 仅当前工具变化时 emit；
##    买手枪/步枪/三种种子各恰好一次；reset_run 各一次；consume_seed ≥1；暂停时买武器/种子同步刷新 HUD。
## 7) 清理：旧 RunState 种子信息文本 API / 旧 HUD 种子信息节点无残留；生产脚本/场景/测试无旧 API 调用与旧文案。
##
## 说明：布局断言全部基于 get_viewport().get_visible_rect().size 动态计算（headless 视口与真实窗口不同，
## 不写死 1280×720）；模型存在性用 ResourceLoader.exists(ITEM_CONFIGS[id]["path"]) 判定，干净 clone 无 Assets
## 时自动走 fallback 分支；不使用纹理像素/真实窗口渲染作为断言。随机性控制：核心价值固定 108/324。

const HUD_SCENE := preload("res://Scenes/UI/HUD.tscn")
const BUBBLE_SCENE := preload("res://Scenes/UI/SpeechBubble.tscn")
const ICON_SCRIPT := preload("res://Scripts/ui/ItemIcon3D.gd")

## 操作行逐字文案（空格 + 中点 + 空格分隔）
const CONTROLS_TEXT := "WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互 · 左键 使用工具 · 1-4 切换工具 · Q 切换种子 · F 施肥/交付 · Tab 物品栏"
## 种子栏提示逐字文案
const SEED_HINT_TEXT := "按Q切换种子"
## 选中槽边框色（橙金）
const SELECTED_BORDER := Color(1.0, 0.88, 0.4, 1.0)
const TOOL_IDS: Array[String] = ["pitchfork", "watering_can", "pistol", "rifle"]
const SEED_IDS: Array[String] = ["carrot", "pumpkin"]
const ICON_IDS: Array[String] = ["pitchfork", "watering_can", "pistol", "rifle", "carrot", "pumpkin"]

## 旧接口 / 旧节点名 / 旧文案：拼接构造，使“无残留”扫描时本测试源码自身不出现旧字面量
const OLD_SEED_INFO_NAME := "Seed" + "Info"
const OLD_SEED_INFO_NODE := "Root/" + OLD_SEED_INFO_NAME
const OLD_SEED_INFO_API := "get_seed_info" + "_text"
const OLD_M1_TEXT := "M1 " + "灰盒"
const OLD_TAB_HINT := "[Tab] " + "物品栏"

var _failed: bool = false
var _hud: Node = null
var _seed_signal_count: int = 0
var _tools_signal_count: int = 0


func _ready() -> void:
	_hud = HUD_SCENE.instantiate()
	add_child(_hud)
	RunState.seed_changed.connect(_on_seed_changed)
	RunState.tools_changed.connect(_on_tools_changed)
	await get_tree().process_frame
	await get_tree().process_frame

	await _test_hud_structure_and_layout()
	await _test_toolbar()
	await _test_seed_bar()
	_test_seed_autoselect_and_signals()
	await _test_pause_refresh()
	await _test_item_icon_component()
	await _test_icon_viewport_lazy_cache()
	_test_old_hud_cleanup()

	# 清理：恢复 paused、断开自建信号连接（HUD 自身连接随节点释放）；用例间均已 reset_run/清理节点
	get_tree().paused = false
	RunState.seed_changed.disconnect(_on_seed_changed)
	RunState.tools_changed.disconnect(_on_tools_changed)
	print("[m5_hud_test] frames_used=%d" % Engine.get_process_frames())
	print("[m5_hud_test] RESULT: " + ("FAIL" if _failed else "PASS"))
	get_tree().quit(1 if _failed else 0)


func _on_seed_changed() -> void:
	_seed_signal_count += 1


func _on_tools_changed() -> void:
	_tools_signal_count += 1


# ================================================================ 1) 结构 / 布局

func _test_hud_structure_and_layout() -> void:
	RunState.reset_run()
	await get_tree().process_frame

	_expect_bool("HUD instantiable and in tree", is_instance_valid(_hud) and _hud.is_inside_tree(), true)
	_expect_bool("HUD is CanvasLayer", _hud is CanvasLayer, true)
	_expect_int("HUD layer 10", (_hud as CanvasLayer).layer, 10)
	_expect_bool("HUD in hud group", _hud.is_in_group("hud"), true)
	_expect_bool("HUD exposes read-only slot APIs", _hud.has_method("get_tool_slot_state") and _hud.has_method("get_seed_slot_state") and _hud.has_method("get_controls_text"), true)

	# SpeechBubble 仍 layer 9（低于 HUD 10）：从场景实例化确认，不改层级约定
	var bubble: Node = BUBBLE_SCENE.instantiate()
	add_child(bubble)
	_expect_bool("SpeechBubble is CanvasLayer", bubble is CanvasLayer, true)
	if bubble is CanvasLayer:
		_expect_int("SpeechBubble layer 9", (bubble as CanvasLayer).layer, 9)
		_expect_bool("SpeechBubble below HUD layer", (bubble as CanvasLayer).layer < (_hud as CanvasLayer).layer, true)
	bubble.queue_free()

	# 保留节点 + 新增节点齐全
	var required_paths: Array[String] = [
		"Root/Prompt", "Root/Toast", "Root/HPBar", "Root/HPBar/HPText", "Root/TimerLabel",
		"Root/AmmoInfo", "Root/GoldLabel", "Root/BossBar", "Root/BossBar/BossText",
		"Root/CropInfo", "Root/Crosshair", "Root/HitFlash", "Root/Debug",
		"Root/ToolBar", "Root/ToolBar/ToolSlot1", "Root/ToolBar/ToolSlot2",
		"Root/ToolBar/ToolSlot3", "Root/ToolBar/ToolSlot4",
		"Root/Controls", "Root/SeedBar", "Root/SeedBar/SeedSlot",
		"Root/SeedBar/SeedSlot/Count", "Root/SeedBar/SeedHint",
	]
	for path in required_paths:
		_expect_bool("HUD has " + path, _hud.get_node_or_null(path) != null, true)
	var root := _hud.get_node("Root") as Control
	_expect_bool("Root is Control", root != null, true)
	# 旧种子信息节点删除：根下/任意层级都不存在
	_expect_bool("HUD has no old seed info node", root.get_node_or_null(OLD_SEED_INFO_NODE) == null, true)
	_expect_bool("HUD has no old seed info node anywhere", _hud.find_child(OLD_SEED_INFO_NAME, true, false) == null, true)

	# 节点类型 / 层级
	_expect_bool("TimerLabel is Label", _hud.get_node("Root/TimerLabel") is Label, true)
	_expect_bool("Prompt is Label", _hud.get_node("Root/Prompt") is Label, true)
	_expect_bool("Toast is Label", _hud.get_node("Root/Toast") is Label, true)
	_expect_bool("Debug is Label", _hud.get_node("Root/Debug") is Label, true)
	_expect_bool("HPBar is ProgressBar", _hud.get_node("Root/HPBar") is ProgressBar, true)
	_expect_bool("HPBar/HPText is Label", _hud.get_node("Root/HPBar/HPText") is Label, true)
	_expect_bool("BossBar is ProgressBar", _hud.get_node("Root/BossBar") is ProgressBar, true)
	_expect_bool("BossBar/BossText is Label", _hud.get_node("Root/BossBar/BossText") is Label, true)
	_expect_bool("AmmoInfo is Label", _hud.get_node("Root/AmmoInfo") is Label, true)
	_expect_bool("GoldLabel is Label", _hud.get_node("Root/GoldLabel") is Label, true)
	_expect_bool("CropInfo is Label", _hud.get_node("Root/CropInfo") is Label, true)
	_expect_bool("Crosshair is Label", _hud.get_node("Root/Crosshair") is Label, true)
	_expect_bool("HitFlash is ColorRect", _hud.get_node("Root/HitFlash") is ColorRect, true)
	_expect_bool("ToolBar is HBoxContainer", _hud.get_node("Root/ToolBar") is HBoxContainer, true)
	_expect_bool("Controls is Label", _hud.get_node("Root/Controls") is Label, true)
	_expect_bool("SeedBar is Control", _hud.get_node("Root/SeedBar") is Control, true)
	_expect_bool("SeedSlot is Panel", _hud.get_node("Root/SeedBar/SeedSlot") is Panel, true)
	_expect_bool("SeedBar/SeedSlot/Count is Label", _hud.get_node("Root/SeedBar/SeedSlot/Count") is Label, true)
	_expect_bool("SeedBar/SeedHint is Label", _hud.get_node("Root/SeedBar/SeedHint") is Label, true)

	# 工具栏结构：4 个 92×92 Panel 槽，固定顺序，每槽 Number 常驻
	var toolbar := _hud.get_node("Root/ToolBar") as HBoxContainer
	_expect_int("ToolBar has 4 slots", toolbar.get_child_count(), 4)
	var last_slot_right := -1.0
	for index in range(1, 5):
		var slot := _hud.get_node("Root/ToolBar/ToolSlot%d" % index) as Panel
		_expect_bool("ToolSlot%d is Panel" % index, slot != null, true)
		if slot == null:
			continue
		var number_label := slot.get_node_or_null("Number") as Label
		_expect_bool("ToolSlot%d has Number Label" % index, number_label != null, true)
		if number_label != null:
			_expect_str("ToolSlot%d Number text" % index, number_label.text, str(index))
		var slot_rect := slot.get_global_rect()
		_expect_bool("ToolSlot%d is 92x92" % index, absf(slot_rect.size.x - 92.0) <= 0.5 and absf(slot_rect.size.y - 92.0) <= 0.5, true)
		_expect_bool("ToolSlot%d laid out left to right" % index, slot_rect.position.x > last_slot_right, true)
		last_slot_right = slot_rect.end.x
	# 初始草叉/喷壶有图标，3/4 空槽仅数字（无 Icon 节点）
	for tool_index in range(1, 5):
		var has_icon_node := _hud.get_node_or_null("Root/ToolBar/ToolSlot%d/Icon" % tool_index) != null
		_expect_bool("ToolSlot%d Icon node %s initially" % [tool_index, "exists" if tool_index <= 2 else "absent"], has_icon_node, tool_index <= 2)
	for tool_index in [1, 2]:
		var tool_icon := _hud.get_node_or_null("Root/ToolBar/ToolSlot%d/Icon" % tool_index) as Control
		if tool_icon != null:
			_expect_icon_node(tool_icon, "ToolSlot%d initial icon" % tool_index)
			_expect_bool("ToolSlot%d initial icon visible" % tool_index, tool_icon.visible, true)
			_expect_str("ToolSlot%d initial icon item" % tool_index, str(tool_icon.call("get_item_id")), TOOL_IDS[tool_index - 1])

	# 操作行（Controls）：逐字文案、位置/字号/对比度/不截断
	var controls_label := _hud.get_node("Root/Controls") as Label
	_expect_str("Controls label text exact", controls_label.text, CONTROLS_TEXT)
	_expect_str("get_controls_text() exact", str(_hud.call("get_controls_text")), CONTROLS_TEXT)
	_expect_bool("Controls keeps Tab inventory hint", controls_label.text.contains("Tab 物品栏"), true)
	_expect_bool("Controls drops old M1 placeholder text", not controls_label.text.contains(OLD_M1_TEXT), true)
	_expect_bool("Controls drops old bracketed Tab hint", not controls_label.text.contains(OLD_TAB_HINT), true)
	_expect_bool("Controls single line (no newline)", not controls_label.text.contains("\n"), true)
	_expect_bool("Controls autowrap off (no wrap needed)", controls_label.autowrap_mode == TextServer.AUTOWRAP_OFF, true)
	var controls_font := controls_label.get_theme_font("font")
	var controls_font_size := controls_label.get_theme_font_size("font_size")
	var controls_text_width := controls_font.get_string_size(controls_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, controls_font_size).x
	_expect_bool("Controls small font size (<= 14)", controls_font_size <= 14, true)
	_expect_bool("Controls low contrast (font alpha < 0.95)", controls_label.get_theme_color("font_color").a < 0.95, true)

	# 视口尺寸（headless 与真实窗口不同，不写死 1280×720）
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_expect_bool("test viewport is usable", vp.x >= 1024.0 and vp.y >= 640.0, true)
	var root_rect := root.get_global_rect()
	_expect_bool("HUD Root covers viewport", absf(root_rect.position.x) <= 1.0 and absf(root_rect.position.y) <= 1.0 and absf(root_rect.size.x - vp.x) <= 1.0 and absf(root_rect.size.y - vp.y) <= 1.0, true)

	var hp_rect := (_hud.get_node("Root/HPBar") as Control).get_global_rect()
	var timer_rect := (_hud.get_node("Root/TimerLabel") as Control).get_global_rect()
	var debug_rect := (_hud.get_node("Root/Debug") as Control).get_global_rect()
	var toolbar_rect := toolbar.get_global_rect()
	var controls_rect := controls_label.get_global_rect()
	var prompt_rect := (_hud.get_node("Root/Prompt") as Control).get_global_rect()
	var seedbar_rect := (_hud.get_node("Root/SeedBar") as Control).get_global_rect()
	var seed_slot_rect := (_hud.get_node("Root/SeedBar/SeedSlot") as Panel).get_global_rect()
	var seed_hint_rect := (_hud.get_node("Root/SeedBar/SeedHint") as Label).get_global_rect()
	var ammo_rect := (_hud.get_node("Root/AmmoInfo") as Control).get_global_rect()
	var gold_rect := (_hud.get_node("Root/GoldLabel") as Control).get_global_rect()
	var boss_rect := (_hud.get_node("Root/BossBar") as Control).get_global_rect()
	var crop_rect := (_hud.get_node("Root/CropInfo") as Control).get_global_rect()
	var crosshair_rect := (_hud.get_node("Root/Crosshair") as Control).get_global_rect()
	var toast_rect := (_hud.get_node("Root/Toast") as Control).get_global_rect()

	# 左上：HPBar 在 TimerLabel 上方；Debug 移到用时下方、默认隐藏
	_expect_bool("HPBar at top-left", hp_rect.position.x < vp.x * 0.25 and hp_rect.position.y < vp.y * 0.2, true)
	_expect_bool("TimerLabel at top-left", timer_rect.position.x < vp.x * 0.25 and timer_rect.position.y < vp.y * 0.2, true)
	_expect_bool("HPBar above TimerLabel", hp_rect.end.y <= timer_rect.position.y + 0.5, true)
	_expect_bool("HPBar does not overlap TimerLabel", not hp_rect.intersects(timer_rect), true)
	_expect_bool("Debug hidden by default (F3 toggles)", not (_hud.get_node("Root/Debug") as Control).visible, true)
	_expect_bool("Debug below TimerLabel", debug_rect.position.y >= timer_rect.end.y - 0.5, true)
	_expect_bool("Debug does not overlap TimerLabel", not debug_rect.intersects(timer_rect), true)

	# 工具栏：底部居中、在视口内；Controls 位于其正下方、水平居中、不截断
	_expect_bool("ToolBar horizontally centered", absf(toolbar_rect.get_center().x - vp.x * 0.5) <= 2.0, true)
	_expect_bool("ToolBar sits near bottom", toolbar_rect.end.y <= vp.y + 0.5 and toolbar_rect.end.y >= vp.y * 0.75, true)
	_expect_bool("ToolBar inside viewport horizontally", toolbar_rect.position.x >= 0.0 and toolbar_rect.end.x <= vp.x + 0.5, true)
	_expect_bool("Controls below ToolBar", controls_rect.position.y >= toolbar_rect.end.y - 0.5, true)
	_expect_bool("Controls does not overlap ToolBar", not controls_rect.intersects(toolbar_rect), true)
	_expect_bool("Controls horizontally centered", absf(controls_rect.get_center().x - vp.x * 0.5) <= 2.0, true)
	_expect_bool("Controls inside viewport", controls_rect.position.x >= -0.5 and controls_rect.end.x <= vp.x + 0.5 and controls_rect.position.y >= 0.0 and controls_rect.end.y <= vp.y + 0.5, true)
	_expect_bool("Controls text not truncated by its rect", controls_rect.size.x + 0.5 >= controls_text_width, true)
	_expect_bool("Controls text fits logical viewport width with margins", controls_text_width <= vp.x - 16.0, true)

	# Prompt：默认隐藏；在工具栏上方，不遮工具栏/操作行/种子栏
	_expect_bool("Prompt hidden by default", not (_hud.get_node("Root/Prompt") as Control).visible, true)
	_expect_bool("Prompt above ToolBar", prompt_rect.end.y <= toolbar_rect.position.y + 0.5, true)
	_expect_bool("Prompt above Controls", prompt_rect.end.y <= controls_rect.position.y + 0.5, true)
	_expect_bool("Prompt does not overlap ToolBar", not prompt_rect.intersects(toolbar_rect), true)
	_expect_bool("Prompt does not overlap Controls", not prompt_rect.intersects(controls_rect), true)
	_expect_bool("Prompt does not overlap SeedBar area", not prompt_rect.intersects(seedbar_rect) and not prompt_rect.intersects(seed_slot_rect) and not prompt_rect.intersects(seed_hint_rect), true)
	_expect_bool("Prompt horizontally centered", absf(prompt_rect.get_center().x - vp.x * 0.5) <= 2.0, true)
	_expect_bool("Prompt inside viewport", prompt_rect.position.x >= 0.0 and prompt_rect.end.x <= vp.x + 0.5 and prompt_rect.position.y >= 0.0 and prompt_rect.end.y <= vp.y + 0.5, true)

	# 种子栏：右侧中部、右边缘约 16–20 逻辑 px、垂直略偏上；SeedSlot 84×84
	var seed_gap := vp.x - seed_slot_rect.end.x
	_expect_bool("SeedSlot right gap about 16 logical px (10..32)", seed_gap >= 10.0 and seed_gap <= 32.0, true)
	_expect_bool("SeedSlot vertical center slightly above viewport middle", seed_slot_rect.get_center().y < vp.y * 0.5 and seed_slot_rect.get_center().y > vp.y * 0.25, true)
	_expect_bool("SeedSlot is 84x84", absf(seed_slot_rect.size.x - 84.0) <= 0.5 and absf(seed_slot_rect.size.y - 84.0) <= 0.5, true)
	_expect_bool("SeedBar inside viewport", seedbar_rect.position.x >= 0.0 and seedbar_rect.end.x <= vp.x + 0.5 and seedbar_rect.position.y >= 0.0 and seedbar_rect.end.y <= vp.y + 0.5, true)
	_expect_bool("SeedHint inside viewport", seed_hint_rect.position.x >= 0.0 and seed_hint_rect.end.x <= vp.x + 0.5 and seed_hint_rect.position.y >= 0.0 and seed_hint_rect.end.y <= vp.y + 0.5, true)

	# 既有布局定点校验：HPBar 收窄后不与居中 BossBar 重叠；Prompt 上移后不与右下 AmmoInfo/GoldLabel 矩形相交
	# （BossBar 与 CropInfo 的既有权衡重叠保持原样、不在此断言）
	_expect_bool("HPBar does not overlap BossBar", not hp_rect.intersects(boss_rect), true)
	_expect_bool("HPBar right edge stays left of BossBar", hp_rect.end.x <= boss_rect.position.x + 0.5, true)
	_expect_bool("Prompt does not overlap AmmoInfo", not prompt_rect.intersects(ammo_rect), true)
	_expect_bool("Prompt does not overlap GoldLabel", not prompt_rect.intersects(gold_rect), true)

	# 新元素（工具栏/操作行/种子栏/提示）不与保留的旧元素重叠（HitFlash 全屏铺底、Prompt 单独检查，不参与）
	var old_rects := {
		"HPBar": hp_rect, "TimerLabel": timer_rect, "Debug": debug_rect, "AmmoInfo": ammo_rect,
		"GoldLabel": gold_rect, "BossBar": boss_rect, "CropInfo": crop_rect, "Crosshair": crosshair_rect, "Toast": toast_rect,
	}
	var new_rects := {"ToolBar": toolbar_rect, "Controls": controls_rect, "SeedBar": seedbar_rect, "SeedHint": seed_hint_rect}
	var overlap_offenders: Array[String] = []
	for new_name in new_rects.keys():
		for old_name in old_rects.keys():
			if (new_rects[new_name] as Rect2).intersects(old_rects[old_name] as Rect2):
				overlap_offenders.append("%s~%s" % [str(new_name), str(old_name)])
	_expect_bool("new HUD elements do not overlap old elements " + ",".join(overlap_offenders), overlap_offenders.is_empty(), true)
	# 新元素之间也不互相遮挡（Prompt 已单独校验）；SeedHint 位于 SeedBar 容器矩形内（槽正下方），
	# 属同一组件内部布局，故用 SeedSlot 而非 SeedBar 容器参与两两检查
	var visible_new_rects := {"ToolBar": toolbar_rect, "Controls": controls_rect, "SeedSlot": seed_slot_rect, "SeedHint": seed_hint_rect}
	var new_overlap: Array[String] = []
	var new_names: Array = visible_new_rects.keys()
	for i in range(new_names.size()):
		for j in range(i + 1, new_names.size()):
			if (visible_new_rects[new_names[i]] as Rect2).intersects(visible_new_rects[new_names[j]] as Rect2):
				new_overlap.append("%s~%s" % [str(new_names[i]), str(new_names[j])])
	_expect_bool("new HUD elements do not overlap each other " + ",".join(new_overlap), new_overlap.is_empty(), true)

	# 工具栏/种子栏文字：无“未购买/空/霸主”等占位文字；种子提示逐字、初始隐藏
	var bars_text := _collect_label_text(_hud.get_node("Root/ToolBar")) + "\n" + _collect_label_text(_hud.get_node("Root/SeedBar"))
	_expect_bool("tool/seed bars have no placeholder text (未购买/空/霸主)", not bars_text.contains("未购买") and not bars_text.contains("空") and not bars_text.contains("霸主"), true)
	var hint_label := _hud.get_node("Root/SeedBar/SeedHint") as Label
	_expect_str("SeedHint text exact", hint_label.text, SEED_HINT_TEXT)
	_expect_bool("SeedHint hidden initially", not hint_label.visible, true)
	var count_label := _hud.get_node("Root/SeedBar/SeedSlot/Count") as Label
	_expect_bool("Count hidden initially", not count_label.visible, true)
	_expect_str("Count text empty initially", count_label.text, "")

	# HUD 下所有 Control 的 mouse_filter 均为 IGNORE（含 ItemIcon3D 内部控件、动态图标）
	var bad_filters: Array[String] = []
	for node in _hud.find_children("*", "Control", true, false):
		if (node as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			bad_filters.append(str(_hud.get_path_to(node)))
	_expect_bool("all HUD controls mouse_filter IGNORE " + ",".join(bad_filters), bad_filters.is_empty(), true)
	_expect_bool("HUD Root mouse_filter IGNORE", root.mouse_filter == Control.MOUSE_FILTER_IGNORE, true)

	await get_tree().process_frame


# ================================================================ 2) 工具栏

func _test_toolbar() -> void:
	RunState.reset_run()
	await get_tree().process_frame

	# 状态字典键齐全（只读辅助 API）
	var probe_state := _hud.call("get_tool_slot_state", 1) as Dictionary
	for key in ["slot", "tool_id", "owned", "selected", "has_icon", "icon_item", "icon_is_fallback", "number", "style"]:
		_expect_bool("tool slot state has key " + str(key), probe_state.has(key), true)

	# 初始：1/2 拥有（草叉选中、喷壶普通），3/4 空槽；数字常驻
	var expected_initial := [
		{"slot": 1, "tool_id": "pitchfork", "owned": true, "selected": true, "style": "selected", "number": "1"},
		{"slot": 2, "tool_id": "watering_can", "owned": true, "selected": false, "style": "normal", "number": "2"},
		{"slot": 3, "tool_id": "pistol", "owned": false, "selected": false, "style": "empty", "number": "3"},
		{"slot": 4, "tool_id": "rifle", "owned": false, "selected": false, "style": "empty", "number": "4"},
	]
	for item in expected_initial:
		var slot: int = int(item["slot"])
		var tool_id: String = str(item["tool_id"])
		var st := _hud.call("get_tool_slot_state", slot) as Dictionary
		_expect_int("initial slot%d index" % slot, int(st.get("slot", -1)), slot)
		_expect_str("initial slot%d tool_id" % slot, str(st.get("tool_id", "")), tool_id)
		_expect_bool("initial slot%d owned" % slot, bool(st.get("owned", not bool(item["owned"]))), bool(item["owned"]))
		_expect_bool("initial slot%d selected" % slot, bool(st.get("selected", not bool(item["selected"]))), bool(item["selected"]))
		_expect_str("initial slot%d number" % slot, str(st.get("number", "")), str(item["number"]))
		_expect_str("initial slot%d style" % slot, str(st.get("style", "")), str(item["style"]))
		_expect_bool("initial slot%d has_icon" % slot, bool(st.get("has_icon", not bool(item["owned"]))), bool(item["owned"]))
		if bool(item["owned"]):
			_expect_str("initial slot%d icon item" % slot, str(st.get("icon_item", "")), tool_id)
			_expect_bool("initial slot%d icon fallback matches model presence" % slot, bool(st.get("icon_is_fallback", not _model_expected(tool_id))), not _model_expected(tool_id))
			var icon_node := _hud.get_node_or_null("Root/ToolBar/ToolSlot%d/Icon" % slot) as Control
			_expect_bool("initial slot%d Icon node present" % slot, icon_node != null and icon_node.visible, true)
			if icon_node != null:
				_expect_bool("initial slot%d Icon node fallback matches state" % slot, bool(icon_node.call("is_fallback")) == bool(st.get("icon_is_fallback", not bool(icon_node.call("is_fallback")))), true)
		else:
			_expect_str("initial slot%d empty icon_item" % slot, str(st.get("icon_item", "x")), "")
			_expect_bool("initial slot%d empty icon_is_fallback false" % slot, bool(st.get("icon_is_fallback", true)), false)
			_expect_bool("initial slot%d empty has no Icon node" % slot, _hud.get_node_or_null("Root/ToolBar/ToolSlot%d/Icon" % slot) == null, true)
			var number_node := _hud.get_node_or_null("Root/ToolBar/ToolSlot%d/Number" % slot) as Label
			_expect_bool("initial slot%d empty keeps Number" % slot, number_node != null and number_node.text == str(item["number"]), true)

	# 样式：selected 橙金描边（宽 2）；normal/empty 各不同（宽 1）；空槽暗底低透明描边
	var style_selected := _tool_slot_style("ToolSlot1")
	var style_normal := _tool_slot_style("ToolSlot2")
	var style_empty := _tool_slot_style("ToolSlot3")
	_expect_bool("selected slot stylebox is StyleBoxFlat", style_selected != null, true)
	_expect_bool("normal slot stylebox is StyleBoxFlat", style_normal != null, true)
	_expect_bool("empty slot stylebox is StyleBoxFlat", style_empty != null, true)
	if style_selected != null and style_normal != null and style_empty != null:
		_expect_bool("selected border color is orange-gold", style_selected.border_color.is_equal_approx(SELECTED_BORDER), true)
		_expect_int("selected border width 2", style_selected.border_width_left, 2)
		_expect_int("normal border width 1", style_normal.border_width_left, 1)
		_expect_int("empty border width 1", style_empty.border_width_left, 1)
		_expect_bool("normal and empty borders differ", not style_normal.border_color.is_equal_approx(style_empty.border_color), true)
		_expect_bool("normal border is not selected color", not style_normal.border_color.is_equal_approx(SELECTED_BORDER), true)
		_expect_bool("empty border is not selected color", not style_empty.border_color.is_equal_approx(SELECTED_BORDER), true)
		_expect_bool("empty slot border low alpha", style_empty.border_color.a < 0.5, true)
		_expect_bool("empty slot dark translucent background", style_empty.bg_color.a < 1.0 and style_empty.bg_color.v < 0.2, true)
		_expect_bool("selected background brighter than normal", style_selected.bg_color.v > style_normal.bg_color.v, true)
		_expect_bool("selected background brighter than empty", style_selected.bg_color.v > style_empty.bg_color.v, true)

	# select_tool(2)：成功且变化 → 槽 2 selected、槽 1 normal；tools_changed 恰好一次
	var tools_before := _tools_signal_count
	var seeds_before := _seed_signal_count
	_expect_bool("select_tool(2) succeeds", RunState.select_tool(2), true)
	_expect_int("select_tool(2) emits tools_changed once", _tools_signal_count - tools_before, 1)
	_expect_int("select_tool(2) emits no seed_changed", _seed_signal_count - seeds_before, 0)
	_expect_str("current tool after select_tool(2)", RunState.current_tool_id, "watering_can")
	var st1 := _hud.call("get_tool_slot_state", 1) as Dictionary
	var st2 := _hud.call("get_tool_slot_state", 2) as Dictionary
	_expect_bool("slot2 selected after select_tool(2)", bool(st2.get("selected", false)), true)
	_expect_str("slot2 style selected after select_tool(2)", str(st2.get("style", "")), "selected")
	_expect_bool("slot1 not selected after select_tool(2)", bool(st1.get("selected", true)), false)
	_expect_str("slot1 style normal after select_tool(2)", str(st1.get("style", "")), "normal")
	_expect_bool("slot2 border orange-gold after select_tool(2)", _tool_slot_style("ToolSlot2") != null and _tool_slot_style("ToolSlot2").border_color.is_equal_approx(SELECTED_BORDER), true)
	_expect_bool("slot1 border no longer orange-gold", _tool_slot_style("ToolSlot1") != null and not _tool_slot_style("ToolSlot1").border_color.is_equal_approx(SELECTED_BORDER), true)
	_expect_bool("slot1 keeps its icon after losing selection", bool(st1.get("has_icon", false)), true)

	# select_tool 同一工具：返回 true 但不 emit、不改变高亮
	tools_before = _tools_signal_count
	_expect_bool("select_tool(2) again returns true", RunState.select_tool(2), true)
	_expect_int("select_tool same tool emits nothing", _tools_signal_count - tools_before, 0)
	_expect_str("current tool unchanged after same select", RunState.current_tool_id, "watering_can")

	# select_tool 未拥有/非法槽：返回 false、不 emit、不切换、空槽不高亮
	tools_before = _tools_signal_count
	_expect_bool("select_tool(3) unowned returns false", RunState.select_tool(3), false)
	_expect_bool("select_tool(4) unowned returns false", RunState.select_tool(4), false)
	_expect_bool("select_tool(0) invalid returns false", RunState.select_tool(0), false)
	_expect_bool("select_tool(5) invalid returns false", RunState.select_tool(5), false)
	_expect_int("failed select_tool calls emit nothing", _tools_signal_count - tools_before, 0)
	_expect_str("current tool unchanged after failed selects", RunState.current_tool_id, "watering_can")
	var st3 := _hud.call("get_tool_slot_state", 3) as Dictionary
	var st4 := _hud.call("get_tool_slot_state", 4) as Dictionary
	_expect_bool("slot3 not selected after failed select", bool(st3.get("selected", true)), false)
	_expect_str("slot3 style stays empty", str(st3.get("style", "")), "empty")
	_expect_bool("slot3 has no icon after failed select", bool(st3.get("has_icon", true)), false)
	_expect_str("slot4 style stays empty", str(st4.get("style", "")), "empty")
	_expect_bool("slot2 still selected after failed selects", bool((_hud.call("get_tool_slot_state", 2) as Dictionary).get("selected", false)), true)
	_expect_bool("slot2 border still orange-gold", _tool_slot_style("ToolSlot2") != null and _tool_slot_style("ToolSlot2").border_color.is_equal_approx(SELECTED_BORDER), true)

	# select_tool_by_id：成功且变化才 emit；相同/未拥有不 emit
	tools_before = _tools_signal_count
	_expect_bool("select_tool_by_id(pitchfork) succeeds", RunState.select_tool_by_id("pitchfork"), true)
	_expect_int("select_tool_by_id changed emits once", _tools_signal_count - tools_before, 1)
	_expect_bool("slot1 selected after select_tool_by_id", bool((_hud.call("get_tool_slot_state", 1) as Dictionary).get("selected", false)), true)
	_expect_str("slot1 style selected after select_tool_by_id", str((_hud.call("get_tool_slot_state", 1) as Dictionary).get("style", "")), "selected")
	tools_before = _tools_signal_count
	_expect_bool("select_tool_by_id(pitchfork) again returns true", RunState.select_tool_by_id("pitchfork"), true)
	_expect_int("select_tool_by_id same tool emits nothing", _tools_signal_count - tools_before, 0)
	tools_before = _tools_signal_count
	_expect_bool("select_tool_by_id(pistol) unowned returns false", RunState.select_tool_by_id("pistol"), false)
	_expect_int("select_tool_by_id unowned emits nothing", _tools_signal_count - tools_before, 0)

	# 买手枪（150 金）：tools_changed 恰好一次；槽 3 图标懒创建并自动选中高亮；槽 1/2 变 normal
	RunState.reset_run()
	RunState.add_gold(150)
	tools_before = _tools_signal_count
	_expect_str("buy pistol ok", RunState.buy_item("pistol"), "")
	_expect_int("buy pistol emits tools_changed once", _tools_signal_count - tools_before, 1)
	_expect_str("pistol auto selected in RunState", RunState.current_tool_id, "pistol")
	var b1 := _hud.call("get_tool_slot_state", 1) as Dictionary
	var b2 := _hud.call("get_tool_slot_state", 2) as Dictionary
	var b3 := _hud.call("get_tool_slot_state", 3) as Dictionary
	var b4 := _hud.call("get_tool_slot_state", 4) as Dictionary
	_expect_bool("slot3 owned after buying pistol", bool(b3.get("owned", false)), true)
	_expect_bool("slot3 selected after buying pistol", bool(b3.get("selected", false)), true)
	_expect_str("slot3 style selected after buying pistol", str(b3.get("style", "")), "selected")
	_expect_bool("slot3 has icon after buying pistol", bool(b3.get("has_icon", false)), true)
	_expect_str("slot3 icon item pistol", str(b3.get("icon_item", "")), "pistol")
	_expect_bool("slot3 icon fallback matches model presence", bool(b3.get("icon_is_fallback", not _model_expected("pistol"))), not _model_expected("pistol"))
	_expect_str("slot1 style normal after buying pistol", str(b1.get("style", "")), "normal")
	_expect_str("slot2 style normal after buying pistol", str(b2.get("style", "")), "normal")
	_expect_bool("slot1 not selected after buying pistol", bool(b1.get("selected", true)), false)
	_expect_str("slot4 still empty after buying pistol", str(b4.get("style", "")), "empty")
	_expect_bool("slot4 has no icon after buying pistol", bool(b4.get("has_icon", true)), false)
	_expect_bool("slot3 border orange-gold after buying pistol", _tool_slot_style("ToolSlot3") != null and _tool_slot_style("ToolSlot3").border_color.is_equal_approx(SELECTED_BORDER), true)
	_expect_bool("slot1 border no longer orange-gold after buying pistol", _tool_slot_style("ToolSlot1") != null and not _tool_slot_style("ToolSlot1").border_color.is_equal_approx(SELECTED_BORDER), true)
	var pistol_icon := _hud.get_node_or_null("Root/ToolBar/ToolSlot3/Icon") as Control
	_expect_bool("ToolSlot3/Icon node created on purchase", pistol_icon != null, true)
	if pistol_icon != null:
		_expect_icon_node(pistol_icon, "pistol tool icon")
		_expect_bool("pistol tool icon visible", pistol_icon.visible, true)
		_expect_str("pistol tool icon item id", str(pistol_icon.call("get_item_id")), "pistol")
		_expect_bool("pistol tool icon fallback matches model presence", bool(pistol_icon.call("is_fallback")), not _model_expected("pistol"))
		_expect_bool("pistol tool icon has_model matches model presence", bool(pistol_icon.call("has_model")), _model_expected("pistol"))
	_expect_bool("slot3 Number still shows 3", (_hud.get_node_or_null("Root/ToolBar/ToolSlot3/Number") as Label) != null and (_hud.get_node("Root/ToolBar/ToolSlot3/Number") as Label).text == "3", true)

	# 买步枪（300 金 + 1 基础核心）：tools_changed 恰好一次；槽 4 图标出现并自动选中；核心被消耗
	RunState.reset_run()
	RunState.add_gold(450)
	RunState.add_core(108)
	_expect_str("pistol bought before rifle setup", RunState.buy_item("pistol"), "")
	_expect_int("gold after pistol setup", RunState.gold, 300)
	tools_before = _tools_signal_count
	_expect_str("buy rifle ok", RunState.buy_item("rifle"), "")
	_expect_int("buy rifle emits tools_changed once", _tools_signal_count - tools_before, 1)
	_expect_str("rifle auto selected in RunState", RunState.current_tool_id, "rifle")
	_expect_int("rifle consumed base core", RunState.core_count(), 0)
	var c3 := _hud.call("get_tool_slot_state", 3) as Dictionary
	var c4 := _hud.call("get_tool_slot_state", 4) as Dictionary
	_expect_bool("slot4 owned after buying rifle", bool(c4.get("owned", false)), true)
	_expect_bool("slot4 selected after buying rifle", bool(c4.get("selected", false)), true)
	_expect_str("slot4 style selected after buying rifle", str(c4.get("style", "")), "selected")
	_expect_bool("slot4 has icon after buying rifle", bool(c4.get("has_icon", false)), true)
	_expect_str("slot4 icon item rifle", str(c4.get("icon_item", "")), "rifle")
	_expect_str("slot3 style normal after buying rifle", str(c3.get("style", "")), "normal")
	_expect_bool("slot3 not selected after buying rifle", bool(c3.get("selected", true)), false)
	_expect_str("slot1 style normal after buying rifle", str((_hud.call("get_tool_slot_state", 1) as Dictionary).get("style", "")), "normal")
	var rifle_icon := _hud.get_node_or_null("Root/ToolBar/ToolSlot4/Icon") as Control
	_expect_bool("ToolSlot4/Icon node created on purchase", rifle_icon != null, true)
	if rifle_icon != null:
		_expect_icon_node(rifle_icon, "rifle tool icon")
		_expect_bool("rifle tool icon visible", rifle_icon.visible, true)
		_expect_str("rifle tool icon item id", str(rifle_icon.call("get_item_id")), "rifle")
		_expect_bool("rifle tool icon fallback matches model presence", bool(rifle_icon.call("is_fallback")), not _model_expected("rifle"))
	_expect_bool("slot4 border orange-gold after buying rifle", _tool_slot_style("ToolSlot4") != null and _tool_slot_style("ToolSlot4").border_color.is_equal_approx(SELECTED_BORDER), true)

	# reset_run：工具栏恢复初始（无手枪/步枪图标）；tools_changed / seed_changed 各一次
	tools_before = _tools_signal_count
	seeds_before = _seed_signal_count
	RunState.reset_run()
	_expect_int("reset_run emits tools_changed once", _tools_signal_count - tools_before, 1)
	_expect_int("reset_run emits seed_changed once", _seed_signal_count - seeds_before, 1)
	_expect_str("reset current tool pitchfork", RunState.current_tool_id, "pitchfork")
	for slot in [3, 4]:
		var rst := _hud.call("get_tool_slot_state", slot) as Dictionary
		_expect_bool("reset clears slot%d owned" % slot, bool(rst.get("owned", true)), false)
		_expect_bool("reset clears slot%d has_icon" % slot, bool(rst.get("has_icon", true)), false)
		_expect_str("reset slot%d style empty" % slot, str(rst.get("style", "")), "empty")
		_expect_str("reset slot%d icon_item empty" % slot, str(rst.get("icon_item", "x")), "")
		_expect_bool("reset removes ToolSlot%d/Icon node" % slot, _hud.get_node_or_null("Root/ToolBar/ToolSlot%d/Icon" % slot) == null, true)
	var r1 := _hud.call("get_tool_slot_state", 1) as Dictionary
	var r2 := _hud.call("get_tool_slot_state", 2) as Dictionary
	_expect_bool("reset selects slot1", bool(r1.get("selected", false)), true)
	_expect_str("reset slot1 style selected", str(r1.get("style", "")), "selected")
	_expect_str("reset slot2 style normal", str(r2.get("style", "")), "normal")
	_expect_bool("reset keeps slot1 icon", bool(r1.get("has_icon", false)), true)
	_expect_bool("reset keeps slot2 icon", bool(r2.get("has_icon", false)), true)
	_expect_bool("reset slot1 border orange-gold", _tool_slot_style("ToolSlot1") != null and _tool_slot_style("ToolSlot1").border_color.is_equal_approx(SELECTED_BORDER), true)
	# 种子视图在 reset 后为空槽（本用例尚未创建种子图标）
	var reset_seed := _hud.call("get_seed_slot_state") as Dictionary
	_expect_bool("reset seed slot empty", bool(reset_seed.get("empty", false)), true)
	_expect_bool("reset seed slot has_icon false", bool(reset_seed.get("has_icon", true)), false)
	_expect_bool("reset seed hint hidden", bool(reset_seed.get("q_hint_visible", true)), false)
	await get_tree().process_frame


# ================================================================ 3) 种子栏

func _test_seed_bar() -> void:
	RunState.reset_run()
	await get_tree().process_frame
	var seed_bar := _hud.get_node("Root/SeedBar")
	var seed_slot := _hud.get_node("Root/SeedBar/SeedSlot") as Panel
	var count_label := _hud.get_node("Root/SeedBar/SeedSlot/Count") as Label
	var hint := _hud.get_node("Root/SeedBar/SeedHint") as Label

	# 状态字典键齐全
	var st := _hud.call("get_seed_slot_state") as Dictionary
	for key in ["selected_seed_id", "seed_id", "count", "empty", "has_icon", "icon_item", "icon_is_fallback", "q_hint_visible", "q_hint_text", "style", "cached_icon_ids", "boss_shown"]:
		_expect_bool("seed slot state has key " + str(key), st.has(key), true)
	_expect_bool("seed state cached_icon_ids is Array", st.get("cached_icon_ids", null) is Array, true)

	# 初始空槽：无图标/无数字/无提示/无霸主；暗色半透明 + 细低透明描边
	_expect_bool("seed initial empty flag", bool(st.get("empty", false)), true)
	_expect_str("seed initial seed_id empty", str(st.get("seed_id", "x")), "")
	_expect_int("seed initial count 0", int(st.get("count", -1)), 0)
	_expect_bool("seed initial has_icon false", bool(st.get("has_icon", true)), false)
	_expect_str("seed initial icon_item empty", str(st.get("icon_item", "x")), "")
	_expect_bool("seed initial icon_is_fallback false", bool(st.get("icon_is_fallback", true)), false)
	_expect_bool("seed initial q hint hidden", bool(st.get("q_hint_visible", true)), false)
	_expect_str("seed hint text exact", str(st.get("q_hint_text", "")), SEED_HINT_TEXT)
	_expect_str("seed initial style empty", str(st.get("style", "")), "empty")
	_expect_bool("seed initial cached icons empty", (st.get("cached_icon_ids", ["x"]) as Array).is_empty(), true)
	_expect_bool("seed boss_shown fixed false", bool(st.get("boss_shown", true)), false)
	_expect_str("seed initial selected_seed_id carrot", str(st.get("selected_seed_id", "")), "carrot")
	_expect_bool("seed initial no Icon_carrot node", seed_slot.get_node_or_null("Icon_carrot") == null, true)
	_expect_bool("seed initial no Icon_pumpkin node", seed_slot.get_node_or_null("Icon_pumpkin") == null, true)
	_expect_bool("seed initial no boss icon node", seed_slot.get_node_or_null("Icon_boss") == null, true)
	_expect_bool("seed initial Count hidden", not count_label.visible, true)
	_expect_str("seed initial Count text empty", count_label.text, "")
	_expect_bool("seed initial SeedHint hidden", not hint.visible, true)
	_expect_str("SeedHint label text exact", hint.text, SEED_HINT_TEXT)
	var seedbar_text := _collect_label_text(seed_bar)
	_expect_bool("seed bar initial text has no placeholder/boss text", not seedbar_text.contains("未购买") and not seedbar_text.contains("空") and not seedbar_text.contains("霸主"), true)
	var empty_sb := _seed_slot_style()
	_expect_bool("empty seed stylebox is StyleBoxFlat", empty_sb != null, true)
	if empty_sb != null:
		_expect_bool("empty seed background translucent/dark", empty_sb.bg_color.a < 1.0 and empty_sb.bg_color.v < 0.2, true)
		_expect_bool("empty seed border low alpha", empty_sb.border_color.a < 0.5, true)
		_expect_int("empty seed border width 1", empty_sb.border_width_left, 1)

	# 买胡萝卜种子（20 金）→ 胡萝卜图标 + ×1 + 提示隐藏；只创建胡萝卜图标（懒创建）
	RunState.add_gold(20)
	var seeds_before := _seed_signal_count
	_expect_str("buy carrot seed ok", RunState.buy_item("carrot_seed"), "")
	_expect_int("buy carrot seed emits seed_changed once", _seed_signal_count - seeds_before, 1)
	_expect_str("selected seed carrot after buying carrot", RunState.selected_seed_id, "carrot")
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_bool("carrot slot not empty", bool(st.get("empty", true)), false)
	_expect_str("carrot slot seed_id", str(st.get("seed_id", "")), "carrot")
	_expect_int("carrot slot count 1", int(st.get("count", -1)), 1)
	_expect_bool("carrot slot has icon", bool(st.get("has_icon", false)), true)
	_expect_str("carrot slot icon item", str(st.get("icon_item", "")), "carrot")
	_expect_str("carrot slot style normal", str(st.get("style", "")), "normal")
	_expect_bool("carrot only: q hint hidden", bool(st.get("q_hint_visible", true)), false)
	_expect_bool("carrot cached icons [carrot]", (st.get("cached_icon_ids", []) as Array) == ["carrot"], true)
	var carrot_icon := seed_slot.get_node_or_null("Icon_carrot") as Control
	_expect_bool("Icon_carrot created lazily", carrot_icon != null, true)
	if carrot_icon != null:
		_expect_icon_node(carrot_icon, "seed carrot icon")
		_expect_bool("Icon_carrot visible", carrot_icon.visible, true)
		_expect_str("Icon_carrot item id", str(carrot_icon.call("get_item_id")), "carrot")
	_expect_bool("Icon_pumpkin not created with only carrot stock", seed_slot.get_node_or_null("Icon_pumpkin") == null, true)
	_expect_int("tool icon count unchanged by seed purchase", _count_icons(_hud.get_node("Root/ToolBar")), 2)
	_expect_bool("Count visible with stock", count_label.visible, true)
	_expect_str("Count shows ×1 (N>=1 always shown)", count_label.text, "×1")
	_expect_bool("SeedHint hidden with only carrot", not hint.visible, true)
	# Count 右下角、在槽内、右对齐
	var slot_rect := seed_slot.get_global_rect()
	var count_rect := count_label.get_global_rect()
	var count_center := count_rect.get_center()
	_expect_bool("Count in right-bottom quadrant of seed slot", count_center.x > slot_rect.position.x + slot_rect.size.x * 0.5 and count_center.y > slot_rect.position.y + slot_rect.size.y * 0.5, true)
	_expect_bool("Count inside seed slot", count_rect.position.x >= slot_rect.position.x - 0.5 and count_rect.end.x <= slot_rect.end.x + 0.5 and count_rect.position.y >= slot_rect.position.y - 0.5 and count_rect.end.y <= slot_rect.end.y + 0.5, true)
	_expect_bool("Count right aligned", count_label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT, true)
	var normal_sb := _seed_slot_style()
	_expect_bool("non-empty seed stylebox is StyleBoxFlat", normal_sb != null, true)
	if normal_sb != null and empty_sb != null:
		_expect_bool("non-empty seed background differs from empty", not normal_sb.bg_color.is_equal_approx(empty_sb.bg_color), true)
		_expect_bool("non-empty seed border differs from empty", not normal_sb.border_color.is_equal_approx(empty_sb.border_color), true)

	# 解锁并买南瓜种子（30 金）：两种都有 → 保持当前选中胡萝卜 + 数量 + SeedHint 可见；当前只显示一个图标
	RunState.add_core(108)
	_expect_bool("base core unlocks pumpkin seed", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	RunState.add_gold(30)
	seeds_before = _seed_signal_count
	_expect_str("buy pumpkin seed ok", RunState.buy_item("pumpkin_seed"), "")
	_expect_int("buy pumpkin seed emits seed_changed once", _seed_signal_count - seeds_before, 1)
	_expect_str("selected stays carrot while it still has stock", RunState.selected_seed_id, "carrot")
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_str("both kinds: display stays carrot", str(st.get("seed_id", "")), "carrot")
	_expect_int("both kinds: count 1", int(st.get("count", -1)), 1)
	_expect_bool("both kinds: q hint visible", bool(st.get("q_hint_visible", false)), true)
	_expect_bool("both kinds: SeedHint label visible", hint.visible, true)
	_expect_str("both kinds: style normal", str(st.get("style", "")), "normal")
	_expect_bool("both kinds: cached icons sorted [carrot, pumpkin]", (st.get("cached_icon_ids", []) as Array) == ["carrot", "pumpkin"], true)
	_expect_bool("both kinds: carrot icon visible", (seed_slot.get_node_or_null("Icon_carrot") as Control) != null and (seed_slot.get_node("Icon_carrot") as Control).visible, true)
	_expect_bool("both kinds: pumpkin icon exists but hidden", seed_slot.get_node_or_null("Icon_pumpkin") != null and not (seed_slot.get_node("Icon_pumpkin") as Control).visible, true)
	if seed_slot.get_node_or_null("Icon_pumpkin") != null:
		_expect_icon_node(seed_slot.get_node("Icon_pumpkin") as Control, "seed pumpkin icon")
	_expect_str("both kinds: Count still ×1", count_label.text, "×1")

	# cycle_seed() → 切到南瓜：模型/数量/选中同步；提示仍可见
	seeds_before = _seed_signal_count
	RunState.cycle_seed()
	_expect_int("cycle_seed emits seed_changed once", _seed_signal_count - seeds_before, 1)
	_expect_str("cycle_seed selects pumpkin", RunState.selected_seed_id, "pumpkin")
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_str("cycle: seed_id pumpkin", str(st.get("seed_id", "")), "pumpkin")
	_expect_int("cycle: count 1", int(st.get("count", -1)), 1)
	_expect_str("cycle: icon item pumpkin", str(st.get("icon_item", "")), "pumpkin")
	_expect_bool("cycle: q hint still visible", bool(st.get("q_hint_visible", false)), true)
	_expect_bool("cycle: pumpkin icon visible", (seed_slot.get_node("Icon_pumpkin") as Control).visible, true)
	_expect_bool("cycle: carrot icon hidden", not (seed_slot.get_node("Icon_carrot") as Control).visible, true)
	_expect_str("cycle: Count still ×1", count_label.text, "×1")
	_expect_bool("cycle: selected_seed_id synced", str(st.get("selected_seed_id", "")) == "pumpkin", true)
	_expect_bool("cycle: cached icons still both", (st.get("cached_icon_ids", []) as Array) == ["carrot", "pumpkin"], true)

	# select_seed("carrot") → 切回胡萝卜；模型/选中同步
	seeds_before = _seed_signal_count
	_expect_bool("select_seed(carrot) succeeds", RunState.select_seed("carrot"), true)
	_expect_int("select_seed emits seed_changed once", _seed_signal_count - seeds_before, 1)
	_expect_str("select_seed selects carrot", RunState.selected_seed_id, "carrot")
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_str("select_seed: seed_id carrot", str(st.get("seed_id", "")), "carrot")
	_expect_str("select_seed: icon item carrot", str(st.get("icon_item", "")), "carrot")
	_expect_bool("select_seed: carrot icon visible", (seed_slot.get_node("Icon_carrot") as Control).visible, true)
	_expect_bool("select_seed: pumpkin icon hidden", not (seed_slot.get_node("Icon_pumpkin") as Control).visible, true)
	_expect_bool("select_seed: q hint still visible", bool(st.get("q_hint_visible", false)), true)

	# 无库存种子不可选：select_seed 失败、不 emit、HUD 不变
	seeds_before = _seed_signal_count
	_expect_bool("select_seed(boss) without stock fails", RunState.select_seed("boss"), false)
	_expect_int("failed select_seed emits nothing", _seed_signal_count - seeds_before, 0)
	_expect_str("failed select_seed keeps HUD seed carrot", str((_hud.call("get_seed_slot_state") as Dictionary).get("seed_id", "")), "carrot")

	# 数量同步：再买一颗胡萝卜 → ×2；再买一颗南瓜（两种库存都为 2）
	RunState.add_gold(20)
	seeds_before = _seed_signal_count
	_expect_str("buy second carrot seed ok", RunState.buy_item("carrot_seed"), "")
	_expect_int("second carrot emits seed_changed once", _seed_signal_count - seeds_before, 1)
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_int("count updates to 2", int(st.get("count", -1)), 2)
	_expect_str("Count text ×2", count_label.text, "×2")
	RunState.add_gold(30)
	_expect_str("buy second pumpkin seed ok", RunState.buy_item("pumpkin_seed"), "")
	_expect_bool("setup: both stock 2, selected carrot", RunState.seed_count("carrot") == 2 and RunState.seed_count("pumpkin") == 2 and RunState.selected_seed_id == "carrot", true)
	_expect_bool("q hint visible before consuming", bool((_hud.call("get_seed_slot_state") as Dictionary).get("q_hint_visible", false)), true)

	# 用掉一颗（仍有库存）：不切换、数量 ×1、提示仍可见
	seeds_before = _seed_signal_count
	_expect_bool("consume first carrot ok", RunState.consume_seed("carrot"), true)
	_expect_bool("consume_seed emits seed_changed at least once", _seed_signal_count - seeds_before >= 1, true)
	_expect_int("carrot stock 1 after first consume", RunState.seed_count("carrot"), 1)
	_expect_str("selected stays carrot while stock remains", RunState.selected_seed_id, "carrot")
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_int("HUD count 1 after first consume", int(st.get("count", -1)), 1)
	_expect_str("Count ×1 after first consume", count_label.text, "×1")
	_expect_bool("q hint still visible with both stock", bool(st.get("q_hint_visible", false)), true)

	# 用掉最后一种（胡萝卜 0）→ consume_seed 自动切到南瓜并更新；提示隐藏（只剩一种）
	seeds_before = _seed_signal_count
	_expect_bool("consume last carrot ok", RunState.consume_seed("carrot"), true)
	_expect_bool("consume last emits seed_changed at least once", _seed_signal_count - seeds_before >= 1, true)
	_expect_str("auto switch selects pumpkin", RunState.selected_seed_id, "pumpkin")
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_str("carrot used up: seed_id pumpkin", str(st.get("seed_id", "")), "pumpkin")
	_expect_int("carrot used up: count 2", int(st.get("count", -1)), 2)
	_expect_str("carrot used up: Count ×2", count_label.text, "×2")
	_expect_bool("carrot used up: q hint hidden (single kind)", bool(st.get("q_hint_visible", true)), false)
	_expect_bool("carrot used up: SeedHint hidden", not hint.visible, true)
	_expect_bool("carrot used up: pumpkin icon visible", (seed_slot.get_node("Icon_pumpkin") as Control).visible, true)
	_expect_bool("carrot used up: carrot icon hidden", not (seed_slot.get_node("Icon_carrot") as Control).visible, true)

	# 两种都用完 → 空槽（隐藏图标、数字与提示；缓存保留；样式恢复空槽）
	_expect_bool("consume pumpkin 1 ok", RunState.consume_seed("pumpkin"), true)
	_expect_bool("consume pumpkin 2 ok", RunState.consume_seed("pumpkin"), true)
	_expect_int("all q-cycle seeds gone", RunState.seed_count("carrot") + RunState.seed_count("pumpkin"), 0)
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_bool("all gone: empty flag", bool(st.get("empty", false)), true)
	_expect_str("all gone: seed_id empty", str(st.get("seed_id", "x")), "")
	_expect_int("all gone: count 0", int(st.get("count", -1)), 0)
	_expect_bool("all gone: has_icon false", bool(st.get("has_icon", true)), false)
	_expect_str("all gone: icon_item empty", str(st.get("icon_item", "x")), "")
	_expect_bool("all gone: q hint hidden", bool(st.get("q_hint_visible", true)), false)
	_expect_str("all gone: style empty", str(st.get("style", "")), "empty")
	_expect_bool("all gone: Count hidden", not count_label.visible, true)
	_expect_str("all gone: Count text empty", count_label.text, "")
	_expect_bool("all gone: SeedHint hidden", not hint.visible, true)
	_expect_bool("all gone: cached icons remain both", (st.get("cached_icon_ids", []) as Array) == ["carrot", "pumpkin"], true)
	_expect_bool("all gone: cached icons hidden", not (seed_slot.get_node("Icon_carrot") as Control).visible and not (seed_slot.get_node("Icon_pumpkin") as Control).visible, true)
	var empty_again_sb := _seed_slot_style()
	_expect_bool("all gone: empty style restored", empty_again_sb != null and empty_sb != null and empty_again_sb.bg_color.is_equal_approx(empty_sb.bg_color) and empty_again_sb.border_color.is_equal_approx(empty_sb.border_color) and empty_again_sb.border_width_left == empty_sb.border_width_left, true)

	# 陈旧 selected（兜底显示）：只有南瓜有库存、selected 仍是胡萝卜 → 显示南瓜 ×2、提示隐藏
	RunState.reset_run()
	RunState.seed_stock["pumpkin"] = 2
	RunState.selected_seed_id = "carrot"
	RunState.seed_changed.emit()
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_str("stale selected: RunState selected stays carrot", str(st.get("selected_seed_id", "")), "carrot")
	_expect_str("stale selected: display falls back to pumpkin", str(st.get("seed_id", "")), "pumpkin")
	_expect_int("stale selected: count is pumpkin stock 2", int(st.get("count", -1)), 2)
	_expect_str("stale selected: icon item pumpkin", str(st.get("icon_item", "")), "pumpkin")
	_expect_bool("stale selected: hint hidden (single kind)", bool(st.get("q_hint_visible", true)), false)
	_expect_str("stale selected: Count ×2", count_label.text, "×2")
	_expect_bool("stale selected: pumpkin icon visible", (seed_slot.get_node_or_null("Icon_pumpkin") as Control) != null and (seed_slot.get_node("Icon_pumpkin") as Control).visible, true)
	_expect_bool("stale selected: carrot icon hidden", not (seed_slot.get_node("Icon_carrot") as Control).visible, true)
	# 反过来：只有胡萝卜有库存、selected 陈旧为南瓜 → 显示胡萝卜 ×3、提示隐藏
	RunState.reset_run()
	RunState.seed_stock["carrot"] = 3
	RunState.selected_seed_id = "pumpkin"
	RunState.seed_changed.emit()
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_str("stale selected (carrot only): display carrot", str(st.get("seed_id", "")), "carrot")
	_expect_int("stale selected (carrot only): count 3", int(st.get("count", -1)), 3)
	_expect_bool("stale selected (carrot only): hint hidden", bool(st.get("q_hint_visible", true)), false)
	_expect_str("stale selected (carrot only): Count ×3", count_label.text, "×3")

	# reset_run 后种子视图恢复空槽（缓存图标隐藏，不显示残留数字/提示）
	RunState.reset_run()
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_bool("reset seed view: empty", bool(st.get("empty", false)), true)
	_expect_str("reset seed view: seed_id empty", str(st.get("seed_id", "x")), "")
	_expect_bool("reset seed view: has_icon false", bool(st.get("has_icon", true)), false)
	_expect_bool("reset seed view: q hint hidden", bool(st.get("q_hint_visible", true)), false)
	_expect_bool("reset seed view: Count hidden", not count_label.visible, true)
	_expect_bool("reset seed view: cached icons hidden", not (seed_slot.get_node("Icon_carrot") as Control).visible and not (seed_slot.get_node("Icon_pumpkin") as Control).visible, true)

	# 霸主种子不显示在种子栏、不参与 Q、不因它显示 Q 提示
	RunState.reset_run()
	RunState.add_elite_core(324)
	_expect_bool("elite core unlocks boss seed", RunState.is_shop_item_unlocked("boss_seed"), true)
	RunState.add_gold(250)
	seeds_before = _seed_signal_count
	_expect_str("buy boss seed ok", RunState.buy_item("boss_seed"), "")
	_expect_int("buy boss seed emits seed_changed once", _seed_signal_count - seeds_before, 1)
	_expect_int("boss seed stock 1", RunState.seed_count("boss"), 1)
	_expect_str("boss seed does not change selected seed", RunState.selected_seed_id, "carrot")
	_expect_bool("boss seed not auto selected", RunState.selected_seed_id != "boss", true)
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_bool("boss only: seed slot stays empty", bool(st.get("empty", true)), true)
	_expect_str("boss only: seed_id empty", str(st.get("seed_id", "x")), "")
	_expect_int("boss only: count 0", int(st.get("count", -1)), 0)
	_expect_bool("boss only: has_icon false", bool(st.get("has_icon", true)), false)
	_expect_bool("boss only: q hint hidden", bool(st.get("q_hint_visible", true)), false)
	_expect_bool("boss only: boss_shown false", bool(st.get("boss_shown", true)), false)
	_expect_bool("boss only: no boss icon node", seed_slot.get_node_or_null("Icon_boss") == null, true)
	_expect_bool("boss only: cached icons contain no boss", not (st.get("cached_icon_ids", []) as Array).has("boss"), true)
	_expect_bool("boss only: SeedBar labels contain no 霸主", not _collect_label_text(seed_bar).contains("霸主"), true)

	# 胡萝卜 + 霸主：显示胡萝卜 ×1、提示仍隐藏
	RunState.add_gold(20)
	seeds_before = _seed_signal_count
	_expect_str("carrot bought with boss stock", RunState.buy_item("carrot_seed"), "")
	_expect_int("carrot+boss: carrot buy emits seed_changed once", _seed_signal_count - seeds_before, 1)
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_str("carrot+boss: shows carrot", str(st.get("seed_id", "")), "carrot")
	_expect_int("carrot+boss: count 1", int(st.get("count", -1)), 1)
	_expect_bool("carrot+boss: hint hidden (boss not counted)", bool(st.get("q_hint_visible", true)), false)

	# 再加上南瓜（解锁后买）：两种都有 → 提示可见；Q 只在胡萝卜↔南瓜循环，绝不到霸主
	RunState.add_core(108)
	RunState.add_gold(30)
	_expect_str("pumpkin bought with boss stock", RunState.buy_item("pumpkin_seed"), "")
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_bool("carrot+pumpkin+boss: hint visible", bool(st.get("q_hint_visible", false)), true)
	_expect_int("boss stock still 1", RunState.seed_count("boss"), 1)
	var cycle_ok := true
	for step in range(4):
		RunState.cycle_seed()
		var expect_seed := "pumpkin" if step % 2 == 0 else "carrot"
		var cst := _hud.call("get_seed_slot_state") as Dictionary
		var shown_icon := seed_slot.get_node_or_null("Icon_%s" % expect_seed) as Control
		var other_seed := "carrot" if expect_seed == "pumpkin" else "pumpkin"
		var other_icon := seed_slot.get_node_or_null("Icon_%s" % other_seed) as Control
		if RunState.selected_seed_id != expect_seed or str(cst.get("seed_id", "")) != expect_seed or str(cst.get("icon_item", "")) != expect_seed or int(cst.get("count", -1)) != 1:
			cycle_ok = false
		if str(cst.get("seed_id", "")) == "boss" or str(cst.get("icon_item", "")) == "boss" or bool(cst.get("boss_shown", true)):
			cycle_ok = false
		if shown_icon == null or not shown_icon.visible or (other_icon != null and other_icon.visible):
			cycle_ok = false
		if (cst.get("cached_icon_ids", []) as Array).has("boss") or not (cst.get("cached_icon_ids", []) as Array).has("carrot") or not (cst.get("cached_icon_ids", []) as Array).has("pumpkin"):
			cycle_ok = false
	_expect_bool("Q cycles carrot<->pumpkin only (never boss); icons/count synced", cycle_ok, true)
	_expect_bool("boss icon still absent after Q cycles", seed_slot.get_node_or_null("Icon_boss") == null, true)
	_expect_bool("boss stock untouched by Q cycles", RunState.seed_count("boss") == 1, true)
	await get_tree().process_frame


# ================================================================ 4) 买种自动选中修复 / 信号

func _test_seed_autoselect_and_signals() -> void:
	# (a) 当前选中种子库存 0 时买胡萝卜种子 → 自动选中并立即显示
	RunState.reset_run()
	_expect_str("autoselect a: selected default carrot with 0 stock", RunState.selected_seed_id, "carrot")
	RunState.add_gold(20)
	var seeds_before := _seed_signal_count
	_expect_str("autoselect a: buy carrot ok", RunState.buy_item("carrot_seed"), "")
	_expect_int("autoselect a: seed_changed once", _seed_signal_count - seeds_before, 1)
	_expect_str("autoselect a: selected carrot", RunState.selected_seed_id, "carrot")
	var st := _hud.call("get_seed_slot_state") as Dictionary
	_expect_str("autoselect a: HUD shows carrot", str(st.get("seed_id", "")), "carrot")
	_expect_int("autoselect a: HUD count 1", int(st.get("count", -1)), 1)
	_expect_bool("autoselect a: HUD hint hidden", bool(st.get("q_hint_visible", true)), false)

	# (b) 选中胡萝卜（0 库存）时买南瓜种子 → 自动选中南瓜并立即显示（不显示胡萝卜）
	RunState.reset_run()
	RunState.add_core(108)
	RunState.add_gold(30)
	seeds_before = _seed_signal_count
	_expect_str("autoselect b: buy pumpkin ok", RunState.buy_item("pumpkin_seed"), "")
	_expect_int("autoselect b: seed_changed once", _seed_signal_count - seeds_before, 1)
	_expect_str("autoselect b: selected pumpkin", RunState.selected_seed_id, "pumpkin")
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_str("autoselect b: HUD shows pumpkin", str(st.get("seed_id", "")), "pumpkin")
	_expect_int("autoselect b: HUD count 1", int(st.get("count", -1)), 1)
	_expect_bool("autoselect b: HUD hint hidden (single kind)", bool(st.get("q_hint_visible", true)), false)
	_expect_str("autoselect b: HUD icon item pumpkin", str(st.get("icon_item", "")), "pumpkin")

	# (c) 选中陈旧为南瓜（0 库存）时买胡萝卜种子 → 自动选中胡萝卜并立即显示
	RunState.reset_run()
	RunState.selected_seed_id = "pumpkin"
	RunState.add_gold(20)
	seeds_before = _seed_signal_count
	_expect_str("autoselect c: buy carrot ok", RunState.buy_item("carrot_seed"), "")
	_expect_int("autoselect c: seed_changed once", _seed_signal_count - seeds_before, 1)
	_expect_str("autoselect c: selected carrot", RunState.selected_seed_id, "carrot")
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_str("autoselect c: HUD shows carrot", str(st.get("seed_id", "")), "carrot")
	_expect_int("autoselect c: HUD count 1", int(st.get("count", -1)), 1)

	# (d) 当前选中种子仍有库存 → 买另一种后保持当前选中（不被抢走）；新种只有库存、提示可见
	RunState.reset_run()
	RunState.add_gold(50)
	RunState.add_core(108)
	seeds_before = _seed_signal_count
	_expect_str("autoselect d: buy carrot ok", RunState.buy_item("carrot_seed"), "")
	_expect_int("autoselect d: carrot emits once", _seed_signal_count - seeds_before, 1)
	_expect_str("autoselect d: selected carrot", RunState.selected_seed_id, "carrot")
	seeds_before = _seed_signal_count
	_expect_str("autoselect d: buy pumpkin ok", RunState.buy_item("pumpkin_seed"), "")
	_expect_int("autoselect d: pumpkin emits once", _seed_signal_count - seeds_before, 1)
	_expect_str("autoselect d: selected stays carrot", RunState.selected_seed_id, "carrot")
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_str("autoselect d: HUD keeps carrot", str(st.get("seed_id", "")), "carrot")
	_expect_int("autoselect d: HUD count 1", int(st.get("count", -1)), 1)
	_expect_bool("autoselect d: HUD hint visible", bool(st.get("q_hint_visible", false)), true)

	# (e) 买霸主种子：不自动选中、不参与显示；选中种子 0 库存时也不切到 boss
	RunState.reset_run()
	RunState.add_elite_core(324)
	RunState.add_gold(250)
	RunState.selected_seed_id = "pumpkin"
	seeds_before = _seed_signal_count
	_expect_str("autoselect e: buy boss ok", RunState.buy_item("boss_seed"), "")
	_expect_int("autoselect e: boss emits seed_changed once", _seed_signal_count - seeds_before, 1)
	_expect_str("autoselect e: selected stays pumpkin (not boss)", RunState.selected_seed_id, "pumpkin")
	_expect_int("autoselect e: boss stock 1", RunState.seed_count("boss"), 1)
	st = _hud.call("get_seed_slot_state") as Dictionary
	_expect_bool("autoselect e: HUD stays empty", bool(st.get("empty", true)), true)
	_expect_str("autoselect e: HUD seed_id empty", str(st.get("seed_id", "x")), "")
	_expect_bool("autoselect e: HUD hint hidden", bool(st.get("q_hint_visible", true)), false)
	_expect_bool("autoselect e: HUD boss_shown false", bool(st.get("boss_shown", true)), false)
	_expect_bool("autoselect e: no boss icon created", _hud.get_node_or_null("Root/SeedBar/SeedSlot/Icon_boss") == null, true)
	_expect_bool("autoselect e: no boss in cached icons", not (st.get("cached_icon_ids", []) as Array).has("boss"), true)


# ================================================================ 5) 暂停期间信号即时刷新

func _test_pause_refresh() -> void:
	# 模拟商店暂停：get_tree().paused=true 期间买武器/种子，HUD 通过种子/工具信号同步刷新（不靠 _process、不等帧）
	RunState.reset_run()
	RunState.add_gold(500)
	RunState.add_core(108)
	await get_tree().process_frame
	get_tree().paused = true
	_expect_bool("tree paused for shop simulation", get_tree().paused, true)
	var tools_before := _tools_signal_count
	var seeds_before := _seed_signal_count

	# 暂停中买手枪 → 槽 3 图标/高亮立即生效
	_expect_str("paused: buy pistol ok", RunState.buy_item("pistol"), "")
	_expect_int("paused: pistol emits tools_changed once", _tools_signal_count - tools_before, 1)
	var p3 := _hud.call("get_tool_slot_state", 3) as Dictionary
	var p3_icon := _hud.get_node_or_null("Root/ToolBar/ToolSlot3/Icon") as Control
	_expect_bool("paused: slot3 icon appears immediately", bool(p3.get("has_icon", false)) and p3_icon != null and p3_icon.visible, true)
	_expect_bool("paused: slot3 selected immediately", bool(p3.get("selected", false)), true)
	_expect_str("paused: slot3 style selected immediately", str(p3.get("style", "")), "selected")
	_expect_str("paused: slot1 style normal immediately", str((_hud.call("get_tool_slot_state", 1) as Dictionary).get("style", "")), "normal")
	_expect_str("paused: current tool pistol immediately", RunState.current_tool_id, "pistol")
	_expect_bool("paused: still paused after pistol purchase", get_tree().paused, true)

	# 暂停中买步枪（300 金 + 1 基础核心）→ 槽 4 图标/高亮立即生效，槽 3 变回 normal
	_expect_str("paused: buy rifle ok", RunState.buy_item("rifle"), "")
	_expect_int("paused: rifle emits tools_changed once", _tools_signal_count - tools_before, 2)
	var p4 := _hud.call("get_tool_slot_state", 4) as Dictionary
	var p4_icon := _hud.get_node_or_null("Root/ToolBar/ToolSlot4/Icon") as Control
	_expect_bool("paused: slot4 icon appears immediately", bool(p4.get("has_icon", false)) and p4_icon != null and p4_icon.visible, true)
	_expect_bool("paused: slot4 selected immediately", bool(p4.get("selected", false)), true)
	_expect_str("paused: slot4 style selected immediately", str(p4.get("style", "")), "selected")
	_expect_str("paused: slot3 style normal after rifle", str((_hud.call("get_tool_slot_state", 3) as Dictionary).get("style", "")), "normal")
	_expect_str("paused: current tool rifle immediately", RunState.current_tool_id, "rifle")
	_expect_bool("paused: still paused after rifle purchase", get_tree().paused, true)

	# 暂停中买胡萝卜种子 → 种子栏图标/×1 立即生效；提示隐藏
	_expect_str("paused: buy carrot seed ok", RunState.buy_item("carrot_seed"), "")
	_expect_int("paused: carrot emits seed_changed once", _seed_signal_count - seeds_before, 1)
	var seed_state := _hud.call("get_seed_slot_state") as Dictionary
	var count_label := _hud.get_node("Root/SeedBar/SeedSlot/Count") as Label
	var hint_label := _hud.get_node("Root/SeedBar/SeedHint") as Label
	var paused_carrot_icon := _hud.get_node_or_null("Root/SeedBar/SeedSlot/Icon_carrot") as Control
	_expect_str("paused: seedbar shows carrot immediately", str(seed_state.get("seed_id", "")), "carrot")
	_expect_int("paused: seedbar count 1 immediately", int(seed_state.get("count", -1)), 1)
	_expect_bool("paused: carrot icon visible immediately", paused_carrot_icon != null and paused_carrot_icon.visible, true)
	_expect_bool("paused: Count shows ×1 immediately", count_label.visible and count_label.text == "×1", true)
	_expect_bool("paused: seed hint hidden immediately", not bool(seed_state.get("q_hint_visible", true)) and not hint_label.visible, true)

	# 暂停中补基础核心解锁 → 买南瓜种子 → 两种都有，SeedHint 立即出现（仍选中胡萝卜）
	RunState.add_core(108)
	_expect_bool("paused: pumpkin unlocked", RunState.is_shop_item_unlocked("pumpkin_seed"), true)
	_expect_str("paused: buy pumpkin seed ok", RunState.buy_item("pumpkin_seed"), "")
	_expect_int("paused: pumpkin emits seed_changed once", _seed_signal_count - seeds_before, 2)
	seed_state = _hud.call("get_seed_slot_state") as Dictionary
	_expect_bool("paused: q hint visible immediately", bool(seed_state.get("q_hint_visible", false)) and hint_label.visible, true)
	_expect_str("paused: seed stays carrot (selected kept)", str(seed_state.get("seed_id", "")), "carrot")
	_expect_int("paused: seed count still 1", int(seed_state.get("count", -1)), 1)
	_expect_bool("paused: gold label refreshed while paused", str((_hud.get_node("Root/GoldLabel") as Label).text) == "金币 0", true)
	_expect_bool("paused: no tool/seed purchases before unpause (still paused)", get_tree().paused, true)

	get_tree().paused = false
	_expect_bool("tree unpaused after shop simulation", get_tree().paused, false)
	await get_tree().process_frame


# ================================================================ 6) ItemIcon3D 组件

func _test_item_icon_component() -> void:
	_expect_bool("ItemIcon3D script is GDScript", ICON_SCRIPT is GDScript, true)
	var configs: Dictionary = ICON_SCRIPT.ITEM_CONFIGS
	_expect_int("ITEM_CONFIGS has 6 entries", configs.size(), 6)
	var config_keys: Array = configs.keys()
	config_keys.sort()
	var expected_config_keys: Array = ICON_IDS.duplicate()
	expected_config_keys.sort()
	_expect_bool("ITEM_CONFIGS keys are the 6 items", config_keys == expected_config_keys, true)
	for item_id in ICON_IDS:
		_expect_bool("ITEM_CONFIGS has " + item_id, configs.has(item_id), true)
		if configs.has(item_id):
			var cfg: Dictionary = configs[item_id]
			_expect_bool("ITEM_CONFIGS[%s] has path" % item_id, cfg.has("path"), true)
			_expect_bool("ITEM_CONFIGS[%s] path under Assets/Models" % item_id, str(cfg.get("path", "")).begins_with("res://Assets/Models/"), true)

	# 正常路径：模型存在（按 ResourceLoader.exists 判定）→ has_model/true；不存在 → fallback 且无错误
	for item_id in ICON_IDS:
		var icon: Control = ICON_SCRIPT.new()
		add_child(icon)
		var model_path := str((configs[item_id] as Dictionary).get("path", ""))
		var expect_model := ResourceLoader.exists(model_path)
		var ok: bool = bool(icon.call("setup", item_id))
		_expect_str("icon[%s] item id" % item_id, str(icon.call("get_item_id")), item_id)
		_expect_str("icon[%s] model path" % item_id, str(icon.call("get_model_path")), model_path)
		_expect_bool("icon[%s] setup return = model presence" % item_id, ok, expect_model)
		_expect_bool("icon[%s] has_model = model presence" % item_id, bool(icon.call("has_model")), expect_model)
		_expect_bool("icon[%s] is_fallback = not model presence" % item_id, bool(icon.call("is_fallback")), not expect_model)
		var fallback := icon.get_node_or_null("Fallback") as Control
		if expect_model:
			_expect_bool("icon[%s] Fallback hidden/absent when model exists" % item_id, fallback == null or not fallback.visible, true)
			_expect_bool("icon[%s] get_model returns Node3D" % item_id, icon.call("get_model") is Node3D, true)
		else:
			_expect_bool("icon[%s] Fallback exists on missing model" % item_id, fallback != null, true)
			_expect_bool("icon[%s] Fallback visible on missing model" % item_id, fallback != null and fallback.visible, true)
			_expect_bool("icon[%s] get_model null on missing model" % item_id, icon.call("get_model") == null, true)
		var viewport = icon.call("get_subviewport")
		if expect_model:
			_expect_bool("icon[%s] get_subviewport returns SubViewport" % item_id, viewport is SubViewport, true)
		else:
			# 约定：fallback 不建 SubViewport（正常模型才有）；干净 clone 无模型时走这里
			_expect_bool("icon[%s] fallback has no SubViewport" % item_id, viewport == null, true)
		if viewport is SubViewport:
			_expect_bool("icon[%s] subviewport transparent_bg" % item_id, (viewport as SubViewport).transparent_bg, true)
			_expect_bool("icon[%s] subviewport own_world_3d" % item_id, (viewport as SubViewport).own_world_3d, true)
			_expect_bool("icon[%s] subviewport not UPDATE_ALWAYS" % item_id, (viewport as SubViewport).render_target_update_mode != SubViewport.UPDATE_ALWAYS, true)
			_expect_bool("icon[%s] subviewport has size" % item_id, (viewport as SubViewport).size.x > 0 and (viewport as SubViewport).size.y > 0, true)
		# 静态无动画播放（模型若带动画也不自动播放）
		var playing_anim := ""
		for anim_node in icon.find_children("*", "AnimationPlayer", true, false):
			if (anim_node as AnimationPlayer).is_playing():
				playing_anim = str(anim_node.name)
		_expect_str("icon[%s] no animation playing" % item_id, playing_anim, "")
		icon.queue_free()
	await get_tree().process_frame

	# 缺失路径 override → fallback + Fallback 可见 + 不报错；返回尝试路径
	var missing_icon: Control = ICON_SCRIPT.new()
	add_child(missing_icon)
	var missing_path := "res://Assets/Models/__d024_missing__/DoesNotExist.glb"
	_expect_bool("missing override file really absent", not ResourceLoader.exists(missing_path) and not FileAccess.file_exists(missing_path), true)
	var ok_missing: bool = bool(missing_icon.call("setup", "pistol", missing_path))
	_expect_bool("override missing path setup returns false", ok_missing, false)
	_expect_bool("override missing path has_model false", bool(missing_icon.call("has_model")), false)
	_expect_bool("override missing path is_fallback true", bool(missing_icon.call("is_fallback")), true)
	_expect_str("override missing path keeps item id", str(missing_icon.call("get_item_id")), "pistol")
	_expect_str("override missing path get_model_path returns attempted path", str(missing_icon.call("get_model_path")), missing_path)
	_expect_bool("override missing path get_model null", missing_icon.call("get_model") == null, true)
	var missing_fallback := missing_icon.get_node_or_null("Fallback") as Control
	_expect_bool("override missing path Fallback exists", missing_fallback != null, true)
	_expect_bool("override missing path Fallback visible", missing_fallback != null and missing_fallback.visible, true)
	_expect_bool("override missing path has no SubViewport", missing_icon.call("get_subviewport") == null, true)
	# 同一个实例重新 setup 有效物品：从 fallback 恢复到正常路径（不残留旧 Fallback 可见状态）
	var reload_path := str((configs["carrot"] as Dictionary).get("path", ""))
	var reload_expected := ResourceLoader.exists(reload_path)
	_expect_bool("re-setup carrot returns model presence", bool(missing_icon.call("setup", "carrot")), reload_expected)
	_expect_str("re-setup carrot item id", str(missing_icon.call("get_item_id")), "carrot")
	_expect_str("re-setup carrot model path", str(missing_icon.call("get_model_path")), reload_path)
	_expect_bool("re-setup carrot fallback matches model presence", bool(missing_icon.call("is_fallback")), not reload_expected)
	_expect_bool("re-setup carrot has_model matches model presence", bool(missing_icon.call("has_model")), reload_expected)
	_expect_bool("re-setup carrot SubViewport presence matches model presence", (missing_icon.call("get_subviewport") != null), reload_expected)
	var reload_fallback := missing_icon.get_node_or_null("Fallback") as Control
	_expect_bool("re-setup carrot Fallback hidden/visible matches model presence", reload_fallback != null and reload_fallback.visible == (not reload_expected), true)
	missing_icon.queue_free()
	await get_tree().process_frame


# ================================================================ 7) 图标视口懒加载 / 缓存上限

func _test_icon_viewport_lazy_cache() -> void:
	# 用全新 HUD 实例验证“初始 2 个图标 → 逐件懒加载 → 最多 6 个 → 切换/隐藏不新建”。
	# 说明：SubViewport 仅在模型成功加载时创建（fallback 无 SubViewport，见 ItemIcon3D 约定），
	# 因此视口数按“模型存在性”算期望（本机 Assets 齐全时即 2/3/4/5/6）；图标节点数 2→6 不依赖 Assets，始终严格断言。
	RunState.reset_run()
	var probe_hud: Node = HUD_SCENE.instantiate()
	add_child(probe_hud)
	await get_tree().process_frame
	await get_tree().process_frame

	var cumulative: Array = ["pitchfork", "watering_can"]
	_expect_int("fresh HUD initial icon nodes = 2 (pitchfork + watering_can)", _count_icons(probe_hud), 2)
	_expect_int("fresh HUD initial icon viewports = model-backed owned tools", _count_subviewports(probe_hud), _expected_viewports(cumulative))
	_expect_bool("fresh HUD initial viewports <= 2", _count_subviewports(probe_hud) <= 2, true)
	_expect_int("fresh HUD initial tool icon nodes = 2", _count_icons(probe_hud.get_node("Root/ToolBar")), 2)
	_expect_int("fresh HUD has no seed icon nodes yet", _count_icons(probe_hud.get_node("Root/SeedBar")), 0)
	_expect_int("fresh HUD has no seed viewports yet", _count_subviewports(probe_hud.get_node("Root/SeedBar")), 0)
	var fresh_seed := probe_hud.call("get_seed_slot_state") as Dictionary
	_expect_bool("fresh HUD seed cached icons empty", (fresh_seed.get("cached_icon_ids", ["x"]) as Array).is_empty(), true)
	_expect_int("fresh HUD tool slot1/2 icons only", int(probe_hud.call("get_tool_slot_state", 1).get("has_icon", false)) + int(probe_hud.call("get_tool_slot_state", 2).get("has_icon", false)), 2)

	# 逐件购买：胡萝卜种子 → 3 个图标、南瓜种子 → 4、手枪 → 5、步枪 → 6（最多 6）
	RunState.add_gold(600)
	RunState.add_core(108)
	_expect_str("lazy: buy carrot seed ok", RunState.buy_item("carrot_seed"), "")
	cumulative.append("carrot")
	_expect_int("lazy: after carrot seed icon nodes = 3", _count_icons(probe_hud), 3)
	_expect_int("lazy: after carrot seed icon viewports", _count_subviewports(probe_hud), _expected_viewports(cumulative))
	var seed_slot_probe := probe_hud.get_node("Root/SeedBar/SeedSlot") as Panel
	var carrot_probe_icon := seed_slot_probe.get_node_or_null("Icon_carrot") as Control
	_expect_bool("lazy: Icon_carrot created in fresh HUD", carrot_probe_icon != null and carrot_probe_icon.visible, true)
	_expect_bool("lazy: fresh HUD cached icons [carrot]", (probe_hud.call("get_seed_slot_state").get("cached_icon_ids", []) as Array) == ["carrot"], true)
	if carrot_probe_icon != null:
		_expect_icon_node(carrot_probe_icon, "fresh seed carrot icon")

	_expect_str("lazy: buy pumpkin seed ok", RunState.buy_item("pumpkin_seed"), "")
	cumulative.append("pumpkin")
	_expect_int("lazy: after pumpkin seed icon nodes = 4", _count_icons(probe_hud), 4)
	_expect_int("lazy: after pumpkin seed icon viewports", _count_subviewports(probe_hud), _expected_viewports(cumulative))
	_expect_bool("lazy: Icon_pumpkin created in fresh HUD", seed_slot_probe.get_node_or_null("Icon_pumpkin") != null, true)
	_expect_bool("lazy: fresh HUD cached icons [carrot, pumpkin]", (probe_hud.call("get_seed_slot_state").get("cached_icon_ids", []) as Array) == ["carrot", "pumpkin"], true)

	_expect_str("lazy: buy pistol ok", RunState.buy_item("pistol"), "")
	cumulative.append("pistol")
	_expect_int("lazy: after pistol icon nodes = 5", _count_icons(probe_hud), 5)
	_expect_int("lazy: after pistol icon viewports", _count_subviewports(probe_hud), _expected_viewports(cumulative))
	_expect_str("lazy: buy rifle ok", RunState.buy_item("rifle"), "")
	cumulative.append("rifle")
	_expect_int("lazy: after rifle icon nodes = 6", _count_icons(probe_hud), 6)
	_expect_int("lazy: after rifle icon viewports", _count_subviewports(probe_hud), _expected_viewports(cumulative))
	_expect_bool("lazy: icon nodes never exceed 6", _count_icons(probe_hud) <= 6, true)
	_expect_bool("lazy: viewports never exceed 6", _count_subviewports(probe_hud) <= 6, true)
	_expect_bool("lazy: full-set viewport count = full-set model-backed icons", _count_subviewports(probe_hud) == _expected_viewports(ICON_IDS), true)
	for tool_index in range(1, 5):
		var tst := probe_hud.call("get_tool_slot_state", tool_index) as Dictionary
		_expect_bool("lazy: slot%d owned+icon after all purchases" % tool_index, bool(tst.get("owned", false)) and bool(tst.get("has_icon", false)), true)
		_expect_bool("lazy: slot%d icon node exists" % tool_index, probe_hud.get_node_or_null("Root/ToolBar/ToolSlot%d/Icon" % tool_index) != null, true)
	# 每个图标的 SubViewport / fallback 状态都与模型存在性一致
	var icon_state_ok := true
	for node in probe_hud.find_children("*", "Control", true, false):
		if node.get_script() == ICON_SCRIPT:
			var icon_item := str(node.call("get_item_id"))
			if (node.call("get_subviewport") != null) != _model_expected(icon_item):
				icon_state_ok = false
			if bool(node.call("is_fallback")) == _model_expected(icon_item):
				icon_state_ok = false
	_expect_bool("lazy: every icon SubViewport/fallback matches model presence", icon_state_ok, true)

	# 切换/隐藏/缓存：Q 切换、select_seed、1–4 切换工具 → 图标与视口实例都不变、不新建
	var ids_before := _subviewport_ids(probe_hud)
	var icon_ids_before := _hud_icon_instance_ids(probe_hud)
	for step in range(3):
		RunState.cycle_seed()
	RunState.select_seed("pumpkin")
	RunState.select_seed("carrot")
	for tool_index in [2, 3, 4, 1, 3, 1]:
		RunState.select_tool(tool_index)
	_expect_int("cache: icon nodes still 6 after switching", _count_icons(probe_hud), 6)
	_expect_bool("cache: same SubViewport instances after switching", _subviewport_ids(probe_hud) == ids_before, true)
	_expect_bool("cache: same icon instances after switching", _hud_icon_instance_ids(probe_hud) == icon_ids_before, true)
	_expect_bool("cache: viewport count unchanged after switching", _count_subviewports(probe_hud) == _expected_viewports(ICON_IDS), true)
	_expect_bool("cache: cached seed icons still both", (probe_hud.call("get_seed_slot_state").get("cached_icon_ids", []) as Array) == ["carrot", "pumpkin"], true)
	_expect_bool("cache: no boss icon after Q/switch", probe_hud.get_node_or_null("Root/SeedBar/SeedSlot/Icon_boss") == null, true)

	# 买霸主种子：不新建图标/视口、不显示
	var ids_before_boss := _subviewport_ids(probe_hud)
	var icons_before_boss := _hud_icon_instance_ids(probe_hud)
	RunState.add_elite_core(324)
	RunState.add_gold(250)
	_expect_str("lazy: buy boss seed ok", RunState.buy_item("boss_seed"), "")
	_expect_bool("lazy: boss seed adds no icon", _hud_icon_instance_ids(probe_hud) == icons_before_boss and _count_icons(probe_hud) == 6, true)
	_expect_bool("lazy: boss seed adds no viewport", _subviewport_ids(probe_hud) == ids_before_boss, true)
	_expect_bool("lazy: boss seed not shown in seed bar", bool(probe_hud.call("get_seed_slot_state").get("empty", true)) == false and str(probe_hud.call("get_seed_slot_state").get("seed_id", "")) == "carrot", true)
	_expect_bool("lazy: boss icon node absent", probe_hud.get_node_or_null("Root/SeedBar/SeedSlot/Icon_boss") == null, true)

	# 用尽两种种子：图标隐藏但缓存保留（不新建、不丢实例），空槽
	RunState.select_seed("carrot")
	RunState.consume_seed("carrot")
	RunState.consume_seed("pumpkin")
	_expect_int("cache: seeds consumed to 0", RunState.seed_count("carrot") + RunState.seed_count("pumpkin"), 0)
	var empty_probe := probe_hud.call("get_seed_slot_state") as Dictionary
	_expect_bool("cache: empty after consuming all seeds", bool(empty_probe.get("empty", false)), true)
	_expect_bool("cache: icons hidden but cached (no new viewport)", _subviewport_ids(probe_hud) == ids_before_boss and _count_subviewports(probe_hud) == _expected_viewports(ICON_IDS), true)
	_expect_bool("cache: icon nodes remain 6 after empty", _count_icons(probe_hud) == 6 and _hud_icon_instance_ids(probe_hud) == icons_before_boss, true)
	_expect_bool("cache: seed icons hidden after empty", not (seed_slot_probe.get_node("Icon_carrot") as Control).visible and not (seed_slot_probe.get_node("Icon_pumpkin") as Control).visible, true)

	probe_hud.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

	# 主 HUD 的图标/视口数量同样 ≤ 6（经历全部用例后不应泄漏出新图标/新视口）
	_expect_bool("main HUD icon count stays within 6", _count_icons(_hud) <= 6, true)
	_expect_bool("main HUD viewport count stays within 6", _count_subviewports(_hud) <= 6, true)
	RunState.reset_run()


# ================================================================ 8) 旧 HUD 断言 / 文本清理

func _test_old_hud_cleanup() -> void:
	# 1) 旧 API 已从 RunState 移除
	_expect_bool("RunState old seed info API removed", RunState.has_method(OLD_SEED_INFO_API), false)

	# 2) 生产脚本 / 场景 / 全套测试：旧节点名、旧 API 代码调用、旧文案无残留
	#    （旧名拼接后扫描，本测试源码本身不含旧字面量）
	var scripts := _collect_files("res://Scripts", ".gd")
	var scenes := _collect_files("res://Scenes", ".tscn")
	var tests := _collect_files("res://Tests", ".gd", ["_tmp"])
	_expect_bool("scripts scan finds production files", scripts.size() >= 20, true)
	_expect_bool("scenes scan finds scene files", scenes.size() >= 10, true)
	_expect_bool("tests scan finds all test scripts", tests.size() >= 15, true)

	var code_offenders: Array[String] = []
	for path in scripts.keys():
		var text := str(scripts[path])
		for token in [OLD_SEED_INFO_NODE, OLD_SEED_INFO_API + "(", OLD_M1_TEXT, OLD_TAB_HINT]:
			if text.contains(token):
				code_offenders.append("%s -> %s" % [str(path), str(token)])
	_expect_bool("production scripts have no old HUD node/API/text references " + ",".join(code_offenders), code_offenders.is_empty(), true)
	for offender in code_offenders:
		print("[m5_hud_test]   offender: " + offender)

	var scene_offenders: Array[String] = []
	for path in scenes.keys():
		var text := str(scenes[path])
		for token in [OLD_SEED_INFO_NAME, OLD_M1_TEXT, OLD_TAB_HINT]:
			if text.contains(token):
				scene_offenders.append("%s -> %s" % [str(path), str(token)])
	_expect_bool("scenes have no old seed info node / old HUD text " + ",".join(scene_offenders), scene_offenders.is_empty(), true)
	for offender in scene_offenders:
		print("[m5_hud_test]   offender: " + offender)

	var test_offenders: Array[String] = []
	for path in tests.keys():
		var text := str(tests[path])
		for token in [OLD_SEED_INFO_NAME, OLD_SEED_INFO_API, OLD_M1_TEXT, OLD_TAB_HINT]:
			if text.contains(token):
				test_offenders.append("%s -> %s" % [str(path), str(token)])
	_expect_bool("test scripts have no old HUD API/node/text references " + ",".join(test_offenders), test_offenders.is_empty(), true)
	for offender in test_offenders:
		print("[m5_hud_test]   offender: " + offender)

	# 3) HUD 脚本/场景本身：新结构在位、无旧节点/旧文案；旧种子信息 API 不再被 HUD 调用
	var hud_script_text := FileAccess.get_file_as_string("res://Scripts/ui/HUD.gd")
	var hud_scene_text := FileAccess.get_file_as_string("res://Scenes/UI/HUD.tscn")
	_expect_bool("HUD.gd file readable", hud_script_text != "", true)
	_expect_bool("HUD.tscn file readable", hud_scene_text != "", true)
	_expect_bool("HUD.gd has no old seed info node path", not hud_script_text.contains(OLD_SEED_INFO_NODE), true)
	_expect_bool("HUD.gd calls no old seed info API", not hud_script_text.contains(OLD_SEED_INFO_API + "("), true)
	_expect_bool("HUD.gd has no old M1 text", not hud_script_text.contains(OLD_M1_TEXT), true)
	_expect_bool("HUD.gd has no old bracketed Tab hint", not hud_script_text.contains(OLD_TAB_HINT), true)
	_expect_bool("HUD.tscn has no old seed info node", not hud_scene_text.contains(OLD_SEED_INFO_NAME), true)
	_expect_bool("HUD.tscn has no old M1 text", not hud_scene_text.contains(OLD_M1_TEXT), true)
	_expect_bool("HUD.tscn has no old bracketed Tab hint", not hud_scene_text.contains(OLD_TAB_HINT), true)
	_expect_bool("HUD.tscn keeps layer 10", hud_scene_text.contains("layer = 10"), true)
	_expect_bool("HUD.tscn declares ToolBar/ToolSlot1..4", hud_scene_text.contains("ToolBar") and hud_scene_text.contains("ToolSlot1") and hud_scene_text.contains("ToolSlot4"), true)
	_expect_bool("HUD.tscn declares Controls with new exact text", hud_scene_text.contains("Tab 物品栏") and hud_scene_text.contains("WASD 移动"), true)
	_expect_bool("HUD.tscn declares SeedBar/SeedSlot/SeedHint", hud_scene_text.contains("SeedBar") and hud_scene_text.contains("SeedSlot") and hud_scene_text.contains("SeedHint"), true)
	_expect_bool("RunState source has no old seed info API definition", not FileAccess.get_file_as_string("res://Scripts/autoload/RunState.gd").contains("func " + OLD_SEED_INFO_API), true)

	# 4) 运行时 HUD 标签：无旧 M1 文案 / 旧方括号 Tab 提示；种子栏/工具栏无占位/霸主文字
	RunState.reset_run()
	var all_text := _collect_label_text(_hud)
	_expect_bool("HUD runtime labels have no old M1 text", not all_text.contains(OLD_M1_TEXT), true)
	_expect_bool("HUD runtime labels have no old bracketed Tab hint", not all_text.contains(OLD_TAB_HINT), true)
	_expect_bool("HUD runtime labels have no old seed info marker", not all_text.contains(OLD_SEED_INFO_NAME), true)
	var bars_text := _collect_label_text(_hud.get_node("Root/ToolBar")) + "\n" + _collect_label_text(_hud.get_node("Root/SeedBar"))
	_expect_bool("tool/seed bars show no 未购买/空/霸主 text", not bars_text.contains("未购买") and not bars_text.contains("空") and not bars_text.contains("霸主"), true)
	_expect_bool("HUD still has ToolBar/Controls/SeedBar runtime nodes", _hud.get_node_or_null("Root/ToolBar") != null and _hud.get_node_or_null("Root/Controls") != null and _hud.get_node_or_null("Root/SeedBar") != null, true)
	_expect_bool("HUD still has no old seed info node at runtime", _hud.get_node_or_null(OLD_SEED_INFO_NODE) == null, true)


# ================================================================ 工具

func _tool_slot_style(slot_name: String) -> StyleBoxFlat:
	var slot := _hud.get_node_or_null("Root/ToolBar/" + slot_name) as Panel
	if slot == null:
		return null
	return slot.get_theme_stylebox("panel") as StyleBoxFlat


func _seed_slot_style() -> StyleBoxFlat:
	var slot := _hud.get_node_or_null("Root/SeedBar/SeedSlot") as Panel
	if slot == null:
		return null
	return slot.get_theme_stylebox("panel") as StyleBoxFlat


func _model_expected(item_id: String) -> bool:
	var configs: Dictionary = ICON_SCRIPT.ITEM_CONFIGS
	if not configs.has(item_id):
		return false
	return ResourceLoader.exists(str((configs[item_id] as Dictionary).get("path", "")))


## 预期 SubViewport 数：按模型存在性（fallback 不建 SubViewport）；本机 Assets 齐全时即道具数
func _expected_viewports(item_ids: Array) -> int:
	var count := 0
	for item_id in item_ids:
		if _model_expected(str(item_id)):
			count += 1
	return count


## 当前 HUD 下已创建的 ItemIcon3D 节点数（懒加载进度；不依赖模型是否存在）
func _count_icons(root: Node) -> int:
	var count := 0
	for node in root.find_children("*", "Control", true, false):
		if node.get_script() == ICON_SCRIPT:
			count += 1
	return count


## HUD 内图标通用属性：ItemIcon3D 脚本；has_model/is_fallback/SubViewport/Fallback 可见性与模型存在性一致；
## 正常模型的 SubViewport 透明/独立世界/非每帧更新（fallback 无 SubViewport——干净 clone 无 Assets 也通过）
func _expect_icon_node(icon: Control, label: String) -> void:
	_expect_bool(label + ": is ItemIcon3D script", icon.get_script() == ICON_SCRIPT, true)
	var item_id := str(icon.call("get_item_id"))
	var expect_model := _model_expected(item_id)
	_expect_bool(label + ": has_model matches model presence", bool(icon.call("has_model")), expect_model)
	_expect_bool(label + ": is_fallback matches model presence", bool(icon.call("is_fallback")), not expect_model)
	var viewport = icon.call("get_subviewport")
	_expect_bool(label + ": SubViewport presence matches model presence", (viewport != null), expect_model)
	if viewport is SubViewport:
		_expect_bool(label + ": transparent_bg", (viewport as SubViewport).transparent_bg, true)
		_expect_bool(label + ": own_world_3d", (viewport as SubViewport).own_world_3d, true)
		_expect_bool(label + ": render_target not UPDATE_ALWAYS", (viewport as SubViewport).render_target_update_mode != SubViewport.UPDATE_ALWAYS, true)
	var fallback := icon.get_node_or_null("Fallback") as Control
	_expect_bool(label + ": Fallback node exists", fallback != null, true)
	if fallback != null:
		_expect_bool(label + ": Fallback visibility matches fallback state", fallback.visible == (not expect_model), true)


func _collect_label_text(root: Node) -> String:
	var parts: Array[String] = []
	if root is Label:
		parts.append((root as Label).text)
	for node in root.find_children("*", "Label", true, false):
		parts.append((node as Label).text)
	return "\n".join(parts)


func _count_subviewports(root: Node) -> int:
	return root.find_children("*", "SubViewport", true, false).size()


func _subviewport_ids(root: Node) -> Array:
	var ids: Array = []
	for node in root.find_children("*", "SubViewport", true, false):
		ids.append(node.get_instance_id())
	ids.sort()
	return ids


func _hud_icon_instance_ids(root: Node) -> Array:
	var ids: Array = []
	for node in root.find_children("*", "Control", true, false):
		if node.get_script() == ICON_SCRIPT:
			ids.append(node.get_instance_id())
	ids.sort()
	return ids


func _collect_files(root_dir: String, ext: String, skip_dirs: Array = []) -> Dictionary:
	var out: Dictionary = {}
	_walk_dir(root_dir, ext, skip_dirs, out)
	return out


func _walk_dir(dir_path: String, ext: String, skip_dirs: Array, out: Dictionary) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if dir.current_is_dir():
			if not skip_dirs.has(entry) and not entry.begins_with("."):
				_walk_dir(dir_path.path_join(entry), ext, skip_dirs, out)
		elif entry.ends_with(ext):
			var path := dir_path.path_join(entry)
			out[path] = FileAccess.get_file_as_string(path)
		entry = dir.get_next()
	dir.list_dir_end()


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


func _expect_contains(label: String, actual: String, expected_part: String) -> void:
	var ok := actual.contains(expected_part)
	if not ok:
		_failed = true
	print("[m5_hud_test] %s %s: \"%s\" contains \"%s\"" % ["OK  " if ok else "FAIL", label, actual, expected_part])


func _expect(label: String, actual: float, expected: float, tolerance: float) -> void:
	var ok := absf(actual - expected) <= tolerance
	if not ok:
		_failed = true
	print("[m5_hud_test] %s %s: %.3f (expected %.3f +- %.3f)" % ["OK  " if ok else "FAIL", label, actual, expected, tolerance])
