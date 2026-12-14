extends CanvasLayer
## D-024 HUD（用户拍板）：左上 HP/用时/F3 调试行、底部 4 格工具快捷栏 + 基础操作行、
## 右侧单槽种子栏（选中种子微缩模型 + ×N + 条件性「按Q切换种子」提示）。
##
## - 工具快捷栏：固定顺序 1 草叉 / 2 喷壶 / 3 手枪 / 4 步枪；初始 1/2 有 3D 微缩图标，3/4 为空槽（仅数字）；
##   购买后立即出现图标并自动高亮新武器；未拥有按 1–4 仍走现有 toast，HUD 不高亮。工具栏不响应鼠标。
## - 种子栏：只显示当前选中种子（胡萝卜/南瓜）的 3D 微缩图标 + 右下角 ×N；空槽仅暗底描边、无数字/文字；
##   两种库存都有时槽下方显示「按Q切换种子」；霸主种子不在此栏显示。
## - 3D 图标由 ItemIcon3D 组件懒创建（4 工具 + 2 种子缓存，最多 6 个 SubViewport；只渲染一次）。
## - 刷新：订阅 RunState.seed_changed / tools_changed（暂停面板购买时也立即刷新），不靠 _process 轮询状态。
## - 保留：HP/计时/受击红闪、AmmoInfo、GoldLabel、BossBar、CropInfo、Crosshair、Toast、HitFlash 等接口与路径。
## - 旧底部种子信息长文本已删除；基础/强化核心、蘑菇、肥料数量改由 Tab 物品栏查看。

const ITEM_ICON_SCRIPT := preload("res://Scripts/ui/ItemIcon3D.gd")

## 操作行文案（逐字使用；空格 + 中点 + 空格分隔；单行居中小号灰字）
const CONTROLS_TEXT := "WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互 · 左键 使用工具 · 1-4 切换工具 · Q 切换种子 · F 施肥/交付 · Tab 物品栏"
## 种子栏提示文案（逐字使用；仅胡萝卜和南瓜库存都 >0 时显示）
const SEED_HINT_TEXT := "按Q切换种子"
## 种子栏只展示 Q 循环内的两种种子（霸主种子不参与）
const SEED_IDS: Array[String] = ["carrot", "pumpkin"]

## 槽位样式（用代码生成，保证工具栏/种子栏一致；选中 = 橙金描边 + 略亮底）
const COLOR_SELECTED := Color(1.0, 0.88, 0.4, 1.0)
const COLOR_NORMAL_BG := Color(0.055, 0.068, 0.092, 0.90)
const COLOR_NORMAL_BORDER := Color(0.78, 0.84, 0.94, 0.55)
const COLOR_EMPTY_BG := Color(0.04, 0.048, 0.064, 0.78)
const COLOR_EMPTY_BORDER := Color(0.72, 0.78, 0.88, 0.34)
const COLOR_SELECTED_BG := Color(0.17, 0.15, 0.10, 0.96)

const TOOL_ICON_MARGIN := 4.0
const SEED_ICON_MARGIN := 3.0

@onready var _prompt: Label = $Root/Prompt
@onready var _toast: Label = $Root/Toast
@onready var _debug: Label = $Root/Debug
@onready var _crop_info: Label = $Root/CropInfo
@onready var _hp_bar: ProgressBar = $Root/HPBar
@onready var _hp_text: Label = $Root/HPBar/HPText
@onready var _ammo_info: Label = $Root/AmmoInfo
@onready var _gold_label: Label = $Root/GoldLabel
@onready var _hit_flash: ColorRect = $Root/HitFlash
@onready var _timer_label: Label = $Root/TimerLabel
@onready var _boss_bar: ProgressBar = $Root/BossBar
@onready var _boss_text: Label = $Root/BossBar/BossText
@onready var _controls: Label = $Root/Controls
@onready var _seed_slot: Panel = $Root/SeedBar/SeedSlot
@onready var _seed_count: Label = $Root/SeedBar/SeedSlot/Count
@onready var _seed_hint: Label = $Root/SeedBar/SeedHint

var _toast_timer: float = 0.0
var _flash_timer: float = 0.0
var _last_hp: int = RunState.MAX_HP
var _player: CharacterBody3D = null

var _tool_slots: Array[Panel] = []
## 槽位 1..4 的 ItemIcon3D（空槽为 null；懒创建）
var _tool_icons: Array = [null, null, null, null]
## 种子 id → ItemIcon3D（首次有库存时创建并缓存；同一时间最多两个）
var _seed_icons: Dictionary = {}
var _style_empty: StyleBoxFlat
var _style_normal: StyleBoxFlat
var _style_selected: StyleBoxFlat


func _ready() -> void:
	add_to_group("hud")
	_prompt.visible = false
	_toast.visible = false
	_crop_info.visible = false
	# 调试信息按规格默认隐藏，F3 可切换显示（开发用；D-024 移至用时下方）
	_debug.visible = false
	_build_slot_styles()
	_tool_slots = [
		$Root/ToolBar/ToolSlot1 as Panel,
		$Root/ToolBar/ToolSlot2 as Panel,
		$Root/ToolBar/ToolSlot3 as Panel,
		$Root/ToolBar/ToolSlot4 as Panel,
	]
	_controls.text = CONTROLS_TEXT
	_seed_hint.text = SEED_HINT_TEXT
	_seed_hint.visible = false
	RunState.health_changed.connect(_on_health_changed)
	RunState.seed_changed.connect(_on_seed_changed)
	RunState.tools_changed.connect(_on_tools_changed)
	_on_health_changed(RunState.hp, RunState.MAX_HP)
	_refresh_gold()
	_refresh_toolbar()
	_refresh_seed_bar()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F3:
		_debug.visible = not _debug.visible
		get_viewport().set_input_as_handled()


## 受击红闪 + HP 条（M3-S1；D-024 仅移到左上，逻辑/样式不变）
func _on_health_changed(current: int, max_hp: int) -> void:
	if max_hp <= 0:
		return
	_hp_bar.max_value = max_hp
	_hp_bar.value = current
	_hp_text.text = "HP %d/%d" % [current, max_hp]
	if current < _last_hp:
		_flash_timer = 0.25
	_last_hp = current


## 弹药/武器信息（右下）
func set_ammo_info(text: String) -> void:
	_ammo_info.text = text
	_ammo_info.visible = not text.is_empty()


## 霸主南瓜血条（有 boss 时顶部显示）
func _update_boss_bar() -> void:
	var boss := get_tree().get_first_node_in_group("boss")
	if boss and boss.has_method("get_hp"):
		var current: int = int(boss.call("get_hp"))
		var maximum: int = int(boss.call("get_max_hp"))
		_boss_bar.visible = true
		_boss_bar.max_value = maximum
		_boss_bar.value = current
		_boss_text.text = "霸主南瓜 %d/%d" % [current, maximum]
	else:
		_boss_bar.visible = false


func set_prompt(text: String) -> void:
	_prompt.text = text
	_prompt.visible = not text.is_empty()


## 瞄准作物时顶部显示水量/施肥/虫害（M2-S2）
func set_crop_info(text: String) -> void:
	_crop_info.text = text
	_crop_info.visible = not text.is_empty()


func show_toast(text: String) -> void:
	_toast.text = text
	_toast.visible = true
	_toast.modulate.a = 1.0
	_toast_timer = 1.5


func _process(delta: float) -> void:
	# 本局计时（自动售货机暂停时 HUD 不 process，计时自然暂停）+ BOSS 血条
	if RunState.run_active:
		RunState.run_time += delta
	_timer_label.text = "用时 %s" % RunState.format_run_time()
	_update_boss_bar()
	# 受击红闪衰减
	if _flash_timer > 0.0:
		_flash_timer = maxf(_flash_timer - delta, 0.0)
		_hit_flash.color.a = clampf(_flash_timer / 0.25, 0.0, 1.0) * 0.35
	elif _hit_flash.color.a != 0.0:
		_hit_flash.color.a = 0.0

	if _toast_timer > 0.0:
		_toast_timer = maxf(_toast_timer - delta, 0.0)
		_toast.modulate.a = clampf(_toast_timer / 0.4, 0.0, 1.0)
		if _toast_timer <= 0.0:
			_toast.visible = false

	# 调试行：M1 用来验证走/冲刺速度是否达到规格（M5 前会移除或改成可选）
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if _player and _debug and _debug.visible:
		# D-023 健壮性：调试行隐藏时不做读取；测试桩玩家缺少 is_sprinting 时按 false 处理，不抛类型转换错误
		var sprinting: bool = _player.get("is_sprinting") == true
		_debug.text = "FPS %d | %s | %.1f m/s" % [
			Engine.get_frames_per_second(),
			"冲刺" if sprinting else "行走",
			_player.velocity.length(),
		]

	# 金币仍在右下；种子/工具状态由 RunState 信号即时刷新（D-024）
	_refresh_gold()


# ================================================================ D-024 工具快捷栏 / 种子栏

## RunState 种子状态变化（含暂停面板内购买）：立即刷新种子栏与金币
func _on_seed_changed() -> void:
	_refresh_seed_bar()
	_refresh_gold()


## RunState 装备/当前工具变化（含暂停面板内购买武器）：立即刷新工具栏与金币
func _on_tools_changed() -> void:
	_refresh_toolbar()
	_refresh_gold()


func _refresh_gold() -> void:
	if _gold_label != null:
		_gold_label.text = "金币 %d" % RunState.gold


func _build_slot_styles() -> void:
	_style_empty = _make_slot_style(COLOR_EMPTY_BG, COLOR_EMPTY_BORDER, 1)
	_style_normal = _make_slot_style(COLOR_NORMAL_BG, COLOR_NORMAL_BORDER, 1)
	_style_selected = _make_slot_style(COLOR_SELECTED_BG, COLOR_SELECTED, 2)


func _make_slot_style(bg: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.border_width_left = border_width
	style.border_width_top = border_width
	style.border_width_right = border_width
	style.border_width_bottom = border_width
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_right = 10
	style.corner_radius_bottom_left = 10
	return style


## 刷新 4 个工具槽：懒创建图标、空槽清理图标、选中/普通/空样式与数字
func _refresh_toolbar() -> void:
	for index in range(_tool_slots.size()):
		var slot: Panel = _tool_slots[index]
		var tool_id: String = RunState.TOOL_SLOTS[index]
		var owned: bool = RunState.owned_tools.has(tool_id)
		var selected: bool = owned and RunState.current_tool_id == tool_id
		var icon: Variant = _tool_icons[index]
		if owned:
			if icon == null or not is_instance_valid(icon):
				icon = _create_icon(tool_id, slot, int(TOOL_ICON_MARGIN), "Icon")
				_tool_icons[index] = icon
			(icon as Control).visible = true
		else:
			if icon != null and is_instance_valid(icon):
				var icon_control := icon as Control
				slot.remove_child(icon_control)
				icon_control.queue_free()
			_tool_icons[index] = null
		var style: StyleBoxFlat = _style_empty
		if selected:
			style = _style_selected
		elif owned:
			style = _style_normal
		slot.add_theme_stylebox_override("panel", style)
		slot.set_meta("owned", owned)
		slot.set_meta("selected", selected)
		slot.set_meta("tool_id", tool_id)
		slot.set_meta("slot", index + 1)
		var number := slot.get_node_or_null("Number") as Label
		if number != null:
			number.text = str(index + 1)


## 刷新右侧单槽种子栏：当前选中种子 + ×N；两种都有库存时显示 Q 提示；空槽无数字/提示
func _refresh_seed_bar() -> void:
	var carrot_count: int = RunState.seed_count("carrot")
	var pumpkin_count: int = RunState.seed_count("pumpkin")
	# 懒创建：该种子首次有库存时才创建 3D 图标并缓存（霸主种子不建）
	for seed_id in SEED_IDS:
		if RunState.seed_count(seed_id) > 0 and not _seed_icons.has(seed_id):
			var seed_icon: Control = _create_icon(seed_id, _seed_slot, int(SEED_ICON_MARGIN), "Icon_%s" % seed_id)
			_seed_icons[seed_id] = seed_icon
	# 当前选中且还有库存 → 显示它；否则兜底显示唯一有库存的种子（Q 循环内）；都没有 → 空槽
	var display_id := ""
	if RunState.selected_seed_id in SEED_IDS and RunState.seed_count(RunState.selected_seed_id) > 0:
		display_id = RunState.selected_seed_id
	elif carrot_count > 0:
		display_id = "carrot"
	elif pumpkin_count > 0:
		display_id = "pumpkin"
	# 图标显示/隐藏（缓存两种，同一时间只显示当前种）
	for seed_id in SEED_IDS:
		if _seed_icons.has(seed_id):
			var cached_icon: Variant = _seed_icons[seed_id]
			if cached_icon != null and is_instance_valid(cached_icon):
				(cached_icon as Control).visible = seed_id == display_id
	if display_id.is_empty():
		_seed_slot.add_theme_stylebox_override("panel", _style_empty)
		_seed_count.text = ""
		_seed_count.visible = false
	else:
		_seed_slot.add_theme_stylebox_override("panel", _style_normal)
		_seed_count.text = "×%d" % RunState.seed_count(display_id)
		_seed_count.visible = true
	# Q 提示：仅当胡萝卜和南瓜都有库存（Q 确实能切换）时显示；空槽/只有一种时隐藏
	_seed_hint.text = SEED_HINT_TEXT
	_seed_hint.visible = carrot_count > 0 and pumpkin_count > 0
	_seed_slot.set_meta("empty", display_id.is_empty())
	_seed_slot.set_meta("seed_id", display_id)


## 懒创建 ItemIcon3D 并铺满父槽位（留 margin）；图标永远在 Number/Count 之下（数字角标最后绘制）
func _create_icon(item_id: String, parent: Control, margin: int, node_name: String) -> Control:
	var icon = ITEM_ICON_SCRIPT.new()
	icon.name = node_name
	parent.add_child(icon)
	if parent.get_child_count() > 1:
		parent.move_child(icon, 0)
	icon.anchor_left = 0.0
	icon.anchor_top = 0.0
	icon.anchor_right = 1.0
	icon.anchor_bottom = 1.0
	icon.offset_left = float(margin)
	icon.offset_top = float(margin)
	icon.offset_right = -float(margin)
	icon.offset_bottom = -float(margin)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.call("setup", item_id)
	return icon as Control


# ================================================================ D-024 只读状态（测试/自动化用）

## 工具槽状态（slot 1..4）；返回实际节点/样式/图标状态，不改动 UI
func get_tool_slot_state(slot: int) -> Dictionary:
	if slot < 1 or slot > _tool_slots.size():
		return {}
	var slot_node: Panel = _tool_slots[slot - 1]
	var tool_id: String = RunState.TOOL_SLOTS[slot - 1]
	var icon: Variant = _tool_icons[slot - 1]
	var has_icon: bool = icon != null and is_instance_valid(icon) and (icon as Control).visible
	var style_name := "empty"
	if bool(slot_node.get_meta("selected", false)):
		style_name = "selected"
	elif bool(slot_node.get_meta("owned", false)):
		style_name = "normal"
	var number_text := ""
	var number := slot_node.get_node_or_null("Number") as Label
	if number != null:
		number_text = number.text
	return {
		"slot": slot,
		"tool_id": tool_id,
		"owned": bool(slot_node.get_meta("owned", false)),
		"selected": bool(slot_node.get_meta("selected", false)),
		"has_icon": has_icon,
		"icon_item": str(icon.call("get_item_id")) if has_icon else "",
		"icon_is_fallback": bool(icon.call("is_fallback")) if has_icon else false,
		"number": number_text,
		"style": style_name,
	}


## 种子栏状态；返回实际节点/图标/提示状态，不改动 UI
func get_seed_slot_state() -> Dictionary:
	var display_id := str(_seed_slot.get_meta("seed_id", ""))
	var icon: Variant = _seed_icons.get(display_id) if not display_id.is_empty() else null
	var has_icon: bool = icon != null and is_instance_valid(icon) and (icon as Control).visible
	var cached_ids: Array = []
	for seed_id in _seed_icons.keys():
		cached_ids.append(str(seed_id))
	cached_ids.sort()
	return {
		"selected_seed_id": RunState.selected_seed_id,
		"seed_id": display_id,
		"count": RunState.seed_count(display_id) if not display_id.is_empty() else 0,
		"empty": display_id.is_empty(),
		"has_icon": has_icon,
		"icon_item": str(icon.call("get_item_id")) if has_icon else "",
		"icon_is_fallback": bool(icon.call("is_fallback")) if has_icon else false,
		"q_hint_visible": _seed_hint.visible,
		"q_hint_text": _seed_hint.text,
		"style": "empty" if display_id.is_empty() else "normal",
		"cached_icon_ids": cached_ids,
		"boss_shown": false,
	}


## 基础操作行当前文本（测试用）
func get_controls_text() -> String:
	return _controls.text
