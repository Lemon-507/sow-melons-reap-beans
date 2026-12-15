extends CanvasLayer
## D-025 HUD：左上 HP/用时/F3 调试行、底部 5 格实体物品栏（1–5，无背包）、左下当前物品说明、底部基础操作行。
##
## - 物品栏：固定 5 格，所有物品占 1 格、不堆叠；初始 5 格空、第 1 格选中；空槽也显示序号、也可被选中（选中空槽 = 橙金描边）。
## - 每格最多 1 个 ItemIcon3D（懒创建）：空槽移除并释放图标（不留可见视口）；同槽非空换物复用同一图标再 setup(new_id)；
##   图标永远在 Number / SeedBadge 之下；Number 常驻显示序号 1..5。
## - 种子角标：仅胡萝卜种子/南瓜种子/霸主种子显示右上角「种」；其它物品隐藏。
## - 左下 ItemInfo：当前选中物品名 + RunState.get_item_use_hint 第二行；空槽显示「当前物品：空」。
## - 刷新：只订阅 RunState.inventory_changed（购买/拾取/使用/丢弃/交付/reset 后立即刷新，暂停中购买同样即时生效）
##   与 health_changed；不靠 _process 轮询物品状态（金币仍保留 _process 兜底）。
## - 保留：HP/计时/受击红闪、AmmoInfo、GoldLabel、BossBar、CropInfo、Crosshair、Toast、HitFlash 等接口与路径。
## - 物品栏不响应鼠标（全部 Control mouse_filter=IGNORE）；HUD 不做拖拽/点击。
## - D-030：Root/BossWarning 屏幕中间 Boss 字幕（默认隐藏、mouse_filter=IGNORE、不拦截输入）：
##   show_boss_warning(text, duration=3.0) 用 delta 计时显示满 duration 秒；clear_boss_warning() 立即隐藏；
##   show_toast 独立，不会覆盖或提前隐藏 BossWarning。HUD layer 仍 10。

const ITEM_ICON_SCRIPT := preload("res://Scripts/ui/ItemIcon3D.gd")

## 基础操作行文案（逐字使用；空格 + 中点 + 空格分隔；单行居中小号灰字）
const CONTROLS_TEXT := "WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付"
## 种子角标文案（仅种子物品显示；逐字）
const SEED_BADGE_TEXT := "种"
## 当前选中槽为空时的左下说明文案
const EMPTY_ITEM_INFO_TEXT := "当前物品：空"

## 槽位样式（沿用 D-024 色值；选中 = 橙金描边(2) + 略亮底；空槽暗底细描边）
const COLOR_SELECTED := Color(1.0, 0.88, 0.4, 1.0)
const COLOR_NORMAL_BG := Color(0.055, 0.068, 0.092, 0.90)
const COLOR_NORMAL_BORDER := Color(0.78, 0.84, 0.94, 0.55)
const COLOR_EMPTY_BG := Color(0.04, 0.048, 0.064, 0.78)
const COLOR_EMPTY_BORDER := Color(0.72, 0.78, 0.88, 0.34)
const COLOR_SELECTED_BG := Color(0.17, 0.15, 0.10, 0.96)

## 图标铺满槽位时四周留白（逻辑 px）
const ITEM_ICON_MARGIN := 4.0

@onready var _prompt: Label = $Root/Prompt
@onready var _toast: Label = $Root/Toast
@onready var _boss_warning: Label = $Root/BossWarning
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
@onready var _item_info: Label = $Root/ItemInfo

var _toast_timer: float = 0.0
## D-030：BossWarning 剩余显示时间（秒，delta 计时；0 = 不显示）
var _boss_warning_timer: float = 0.0
var _flash_timer: float = 0.0
var _last_hp: int = RunState.MAX_HP
var _player: CharacterBody3D = null

## 槽位 1..5 的 Panel 节点
var _item_slots: Array[Panel] = []
## 槽位 1..5 的 ItemIcon3D（空槽为 null；懒创建；每槽最多 1 个）
var _item_icons: Array = [null, null, null, null, null]
var _style_empty: StyleBoxFlat
var _style_normal: StyleBoxFlat
var _style_selected: StyleBoxFlat


func _ready() -> void:
	add_to_group("hud")
	_prompt.visible = false
	_toast.visible = false
	_boss_warning.visible = false
	_boss_warning_timer = 0.0
	_crop_info.visible = false
	# 调试信息按规格默认隐藏，F3 可切换显示（开发用）
	_debug.visible = false
	_build_slot_styles()
	_item_slots = [
		$Root/ItemBar/ItemSlot1 as Panel,
		$Root/ItemBar/ItemSlot2 as Panel,
		$Root/ItemBar/ItemSlot3 as Panel,
		$Root/ItemBar/ItemSlot4 as Panel,
		$Root/ItemBar/ItemSlot5 as Panel,
	]
	_controls.text = CONTROLS_TEXT
	RunState.health_changed.connect(_on_health_changed)
	RunState.inventory_changed.connect(_on_inventory_changed)
	_on_health_changed(RunState.hp, RunState.MAX_HP)
	_refresh_gold()
	_refresh_inventory()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F3:
		_debug.visible = not _debug.visible
		get_viewport().set_input_as_handled()


## 受击红闪 + HP 条（M3-S1）
func _on_health_changed(current: int, max_hp: int) -> void:
	if max_hp <= 0:
		return
	_hp_bar.max_value = max_hp
	_hp_bar.value = current
	_hp_text.text = "HP %d/%d" % [current, max_hp]
	if current < _last_hp:
		_flash_timer = 0.25
	_last_hp = current


## 弹药/武器信息（右下；由 PlayerTool 更新，不归 HUD 物品栏逻辑）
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


## D-030：屏幕中间 Boss 字幕（震地 3.0s 逐字提示 / 地刺短提示）；显示满 duration 秒后自动隐藏。
## 不暂停游戏、不改鼠标、不拦截输入；与 show_toast 互不覆盖（各自计时/各自节点）。
func show_boss_warning(text: String, duration: float = 3.0) -> void:
	_boss_warning.text = text
	_boss_warning.visible = true
	_boss_warning.modulate.a = 1.0
	_boss_warning_timer = maxf(duration, 0.0)


## D-030：立即隐藏 Boss 字幕（Boss 死亡 / 转阶段 / 招式开始前清理）
func clear_boss_warning() -> void:
	_boss_warning_timer = 0.0
	_boss_warning.visible = false
	_boss_warning.text = ""


## D-030：当前 Boss 字幕文本（测试/探针只读；隐藏时仍返回节点文本）
func get_boss_warning_text() -> String:
	return _boss_warning.text


## D-030：Boss 字幕是否可见（测试/探针只读）
func is_boss_warning_visible() -> bool:
	return _boss_warning.visible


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

	# D-030：Boss 屏幕中间字幕（delta 计时；显示满 duration 秒后隐藏，不被 toast 影响）
	if _boss_warning_timer > 0.0:
		_boss_warning_timer = maxf(_boss_warning_timer - delta, 0.0)
		if _boss_warning_timer <= 0.0 and _boss_warning.visible:
			_boss_warning.visible = false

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

	# 金币仍在右下；物品栏/说明由 RunState.inventory_changed 信号即时刷新（D-025），这里只做兜底
	_refresh_gold()


# ================================================================ D-025 5 格物品栏 / 左下说明

## RunState 物品栏变化（购买、拾取、使用、丢弃、交付、选格、reset；含暂停中购买）：立即刷新 5 格与金币
func _on_inventory_changed() -> void:
	_refresh_inventory()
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


## 刷新 5 格：槽位样式、选中高亮、图标（懒创建/复用/空槽释放）、序号、种子角标与左下说明
func _refresh_inventory() -> void:
	var selected_index: int = RunState.get_selected_slot()
	for index in range(_item_slots.size()):
		var slot: Panel = _item_slots[index]
		var item: Dictionary = RunState.get_slot(index)
		var empty: bool = item.is_empty()
		var item_id: String = "" if empty else str(item.get("item_id", ""))
		var selected: bool = index == selected_index
		_refresh_slot_icon(slot, index, item_id, empty)
		var style_name := "empty"
		if selected:
			style_name = "selected"
		elif not empty:
			style_name = "normal"
		slot.add_theme_stylebox_override("panel", _style_for(style_name))
		slot.set_meta("selected", selected)
		slot.set_meta("empty", empty)
		slot.set_meta("item_id", item_id)
		slot.set_meta("style", style_name)
		var number := slot.get_node_or_null("Number") as Label
		if number != null:
			number.text = str(index + 1)
			number.visible = true
		var badge := slot.get_node_or_null("SeedBadge") as Label
		if badge != null:
			badge.text = SEED_BADGE_TEXT
			badge.visible = (not empty) and RunState.is_seed_item(item_id)
	_refresh_item_info()


func _style_for(style_name: String) -> StyleBoxFlat:
	match style_name:
		"selected":
			return _style_selected
		"normal":
			return _style_normal
	return _style_empty


## 单槽图标：空槽 → 移除并释放图标（SubViewport 随节点释放，不保留可见视口）；
## 非空槽 → 懒创建图标；同槽换物复用同一图标再 setup(new_id)；图标始终位于 Number/SeedBadge 之下。
func _refresh_slot_icon(slot: Panel, index: int, item_id: String, empty: bool) -> void:
	var icon: Variant = _item_icons[index]
	if icon != null and not is_instance_valid(icon):
		icon = null
		_item_icons[index] = null
	if empty:
		_remove_slot_icon(slot, index)
		return
	var icon_control: Control = icon as Control
	if icon_control != null and icon_control.get_parent() != slot:
		# 防御：图标不在本槽（不应发生）→ 释放旧节点后重建
		if icon_control.get_parent() != null:
			icon_control.get_parent().remove_child(icon_control)
		icon_control.queue_free()
		icon_control = null
		_item_icons[index] = null
	if icon_control == null:
		_item_icons[index] = _create_icon(item_id, slot, int(ITEM_ICON_MARGIN), "Icon")
		return
	if str(icon.call("get_item_id")) != item_id:
		icon.call("setup", item_id)
	icon_control.visible = true
	if icon_control.get_index() != 0:
		slot.move_child(icon_control, 0)


## 移除并释放槽位图标（连同其 SubViewport；立即摘出子树，树内不保留空槽视口）
func _remove_slot_icon(slot: Panel, index: int) -> void:
	var icon: Variant = _item_icons[index]
	_item_icons[index] = null
	if icon == null or not is_instance_valid(icon):
		return
	var icon_control := icon as Control
	if icon_control == null:
		return
	if icon_control.get_parent() == slot:
		slot.remove_child(icon_control)
	icon_control.queue_free()


## 左下当前物品说明：空槽「当前物品：空」；非空「当前物品：<名>」+ 换行 + 使用提示（RunState.get_item_use_hint）
func _refresh_item_info() -> void:
	var selected_index: int = RunState.get_selected_slot()
	var item: Dictionary = {}
	if selected_index >= 0 and selected_index < _item_slots.size():
		item = RunState.get_slot(selected_index)
	if item.is_empty():
		_item_info.text = EMPTY_ITEM_INFO_TEXT
		return
	var item_id: String = str(item.get("item_id", ""))
	var item_name: String = str(item.get("name", ""))
	if item_name.is_empty():
		item_name = RunState.get_item_name(item_id)
	_item_info.text = "当前物品：%s\n%s" % [item_name, RunState.get_item_use_hint(item_id, int(item.get("value", -1)))]


## 懒创建 ItemIcon3D 并铺满父槽位（留 margin）；图标永远在 Number/SeedBadge 之下（数字/角标后绘制、在上层）
func _create_icon(item_id: String, parent: Control, margin: int = 4, node_name: String = "Icon") -> Control:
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


# ================================================================ D-025 只读状态（测试/自动化用）

## 物品槽状态（slot 1..5）；返回实际节点/样式/图标/角标/说明状态，不改动 UI。
## `seed_badge_text` 约定：SeedBadge 节点文本恒为「种」（非种子只隐藏、不改文本），因此这里返回节点实际文本「种」；
## 是否显示看 `seed_badge_visible`（仅 carrot_seed / pumpkin_seed / boss_seed 且非空槽为 true）。
func get_item_slot_state(slot: int) -> Dictionary:
	if slot < 1 or slot > _item_slots.size():
		return {}
	var index := slot - 1
	var slot_node: Panel = _item_slots[index]
	var item: Dictionary = RunState.get_slot(index)
	var empty: bool = item.is_empty()
	var item_id: String = "" if empty else str(item.get("item_id", ""))
	var item_name := ""
	if not empty:
		item_name = str(item.get("name", ""))
		if item_name.is_empty():
			item_name = RunState.get_item_name(item_id)
	var icon: Variant = _item_icons[index]
	if icon != null and not is_instance_valid(icon):
		icon = null
	var icon_control: Control = icon as Control
	var has_icon: bool = icon_control != null and icon_control.get_parent() == slot_node and icon_control.visible
	var number := slot_node.get_node_or_null("Number") as Label
	var badge := slot_node.get_node_or_null("SeedBadge") as Label
	return {
		"slot": slot,
		"item_id": item_id,
		"item_name": item_name,
		"empty": empty,
		"selected": bool(slot_node.get_meta("selected", false)),
		"has_icon": has_icon,
		"icon_item": str(icon.call("get_item_id")) if has_icon else "",
		"icon_is_fallback": bool(icon.call("is_fallback")) if has_icon else false,
		"number": number.text if number != null else "",
		"style": str(slot_node.get_meta("style", "empty")),
		"is_seed": (not empty) and RunState.is_seed_item(item_id),
		"seed_badge_visible": badge != null and badge.visible,
		"seed_badge_text": badge.text if badge != null else "",
	}


## 左下当前物品说明当前文本（测试用）
func get_item_info_text() -> String:
	return _item_info.text


## 基础操作行当前文本（测试用）
func get_controls_text() -> String:
	return _controls.text
