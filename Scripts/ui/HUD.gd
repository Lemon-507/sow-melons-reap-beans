class_name HUD
extends CanvasLayer
## HUD（layer 10）：生命、计时、Boss 条、弹药、金币、提示、Toast、物品栏与调试行。

const HP_RECT := Rect2(16, 12, 232, 30)
const SLOT_SIZE := 92.0
const SLOT_GAP := 10.0
const TOAST_DURATION := 1.5
const TOAST_FADE_TIME := 0.4
const BOSS_WARNING_DEFAULT := 3.0
const HIT_FLASH_DURATION := 0.25
const HIT_FLASH_ALPHA := 0.35
const CONTROLS_TEXT := "WASD 移动 · Shift 冲刺 · Space 跳跃 · E 交互/拾取 · 左键 使用物品 · 1-5 选择物品栏 · Q 丢弃 · F 交付"
const SEED_IDS := ["carrot_seed", "pumpkin_seed", "boss_seed"]

var _root: Control
var _hit_flash: ColorRect
var _hp_bar: Panel
var _hp_text: Label
var _timer_label: Label
var _debug_label: Label
var _boss_bar: Panel
var _boss_text: Label
var _crosshair: Label
var _ammo_info: Label
var _gold_label: Label
var _prompt: Label
var _toast: Label
var _boss_warning: Label
var _crop_info: Label
var _item_bar: HBoxContainer
var _item_info: Label
var _controls: Label

var _slot_panels: Array[Panel] = []
var _slot_icons: Array = []
var _seed_badges: Array[Label] = []
var _debug_visible: bool = false
var _toast_remaining: float = 0.0
var _boss_warning_remaining: float = 0.0
var _hit_flash_remaining: float = 0.0
var _last_hp: int = RunState.MAX_HP


func _ready() -> void:
	layer = 10
	add_to_group("hud")
	_build_ui()
	RunState.inventory_changed.connect(_on_inventory_changed)
	RunState.health_changed.connect(_on_health_changed)
	_last_hp = RunState.hp
	_refresh_item_bar()
	_refresh_item_info()
	_refresh_hp()
	_refresh_gold()
	_refresh_timer()


func _build_ui() -> void:
	_root = UiKit.make_fullscreen_root("HUDRoot")
	add_child(_root)
	_hit_flash = ColorRect.new()
	_hit_flash.name = "HitFlash"
	_hit_flash.color = Color(1.0, 0.12, 0.1, 0.0)
	_hit_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hit_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hit_flash)

	_hp_bar = Panel.new()
	_hp_bar.name = "HPBar"
	_place_top_left(_hp_bar, HP_RECT.position.x, HP_RECT.position.y, HP_RECT.size.x, HP_RECT.size.y)
	_hp_bar.add_theme_stylebox_override("panel", _bar_style(Color(0.58, 0.6, 0.64, 0.45), 6))
	_root.add_child(_hp_bar)
	_hp_text = UiKit.make_label("HP 100/100", 14, Color(0.96, 0.96, 0.96, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_hp_text.name = "HPText"
	_hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hp_bar.add_child(_hp_text)

	_timer_label = UiKit.make_label("用时 00:00", 16, Color(0.92, 0.93, 0.95, 1.0))
	_timer_label.name = "TimerLabel"
	_place_top_left(_timer_label, 16, 48, 304, 24)
	_root.add_child(_timer_label)

	_debug_label = UiKit.make_label("", 14, Color(0.85, 0.9, 0.95, 1.0))
	_debug_label.name = "DebugLabel"
	_debug_label.visible = false
	_place_top_left(_debug_label, 16, 78, 484, 24)
	_root.add_child(_debug_label)

	_boss_bar = Panel.new()
	_boss_bar.name = "BossBar"
	_boss_bar.add_theme_stylebox_override("panel", _bar_style(Color(0.58, 0.6, 0.64, 0.45), 6))
	_boss_bar.anchor_left = 0.5
	_boss_bar.anchor_right = 0.5
	_boss_bar.anchor_top = 0.0
	_boss_bar.anchor_bottom = 0.0
	_boss_bar.offset_left = -320.0
	_boss_bar.offset_right = 320.0
	_boss_bar.offset_top = 10.0
	_boss_bar.offset_bottom = 34.0
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.visible = false
	_root.add_child(_boss_bar)
	_boss_text = UiKit.make_label("霸主南瓜 3000/3000", 14, Color(0.96, 0.96, 0.96, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_boss_text.name = "BossText"
	_boss_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_boss_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_boss_bar.add_child(_boss_text)

	_crosshair = UiKit.make_label("+", 22, Color(1.0, 1.0, 1.0, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	_crosshair.name = "Crosshair"
	_crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_crosshair.anchor_left = 0.5
	_crosshair.anchor_right = 0.5
	_crosshair.anchor_top = 0.5
	_crosshair.anchor_bottom = 0.5
	_crosshair.offset_left = -12.0
	_crosshair.offset_right = 12.0
	_crosshair.offset_top = -18.0
	_crosshair.offset_bottom = 18.0
	_root.add_child(_crosshair)

	_ammo_info = UiKit.make_label("", 15, Color(0.95, 0.95, 0.95, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	_ammo_info.name = "AmmoInfo"
	_place_bottom_right(_ammo_info, -260, -140, -16, -110)
	_root.add_child(_ammo_info)

	_gold_label = UiKit.make_label("金币 0", 17, Color(1.0, 0.85, 0.35, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	_gold_label.name = "GoldLabel"
	_place_bottom_right(_gold_label, -260, -104, -16, -74)
	_root.add_child(_gold_label)

	_prompt = UiKit.make_label("", 20, Color(1.0, 0.84, 0.36, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_prompt.name = "Prompt"
	_prompt.visible = false
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place_bottom_center(_prompt, -400, -172, 400, -142)
	_root.add_child(_prompt)

	_toast = UiKit.make_label("", 20, Color(1.0, 0.72, 0.28, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_toast.name = "Toast"
	_toast.visible = false
	_toast.autowrap_mode = TextServer.AUTOWRAP_OFF
	_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place_bottom_center(_toast, -320, -276, 320, -240)
	_root.add_child(_toast)

	_boss_warning = UiKit.make_label("", 26, Color(1.0, 0.7, 0.25, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_boss_warning.name = "BossWarning"
	_boss_warning.visible = false
	_boss_warning.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02, 1.0))
	_boss_warning.add_theme_constant_override("outline_size", 6)
	_boss_warning.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place_bottom_center(_boss_warning, -480, -424, 480, -370)
	_root.add_child(_boss_warning)

	_crop_info = UiKit.make_label("", 15, Color(0.95, 0.95, 0.95, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	_crop_info.name = "CropInfo"
	_crop_info.anchor_left = 1.0
	_crop_info.anchor_right = 1.0
	_crop_info.offset_left = -560.0
	_crop_info.offset_right = -16.0
	_crop_info.offset_top = 12.0
	_crop_info.offset_bottom = 40.0
	_root.add_child(_crop_info)

	_item_bar = HBoxContainer.new()
	_item_bar.name = "ItemBar"
	_item_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_item_bar.add_theme_constant_override("separation", int(SLOT_GAP))
	_item_bar.anchor_left = 0.5
	_item_bar.anchor_right = 0.5
	_item_bar.anchor_top = 1.0
	_item_bar.anchor_bottom = 1.0
	_item_bar.offset_left = -250.0
	_item_bar.offset_right = 250.0
	_item_bar.offset_top = -128.0
	_item_bar.offset_bottom = -36.0
	_item_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_item_bar)
	for index in range(RunState.INVENTORY_SIZE):
		_create_slot(index)

	_item_info = UiKit.make_label("当前物品：空", 14, Color(0.94, 0.94, 0.94, 1.0))
	_item_info.name = "ItemInfo"
	_item_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_item_info.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_item_info.anchor_top = 1.0
	_item_info.anchor_bottom = 1.0
	_item_info.offset_left = 16.0
	_item_info.offset_top = -138.0
	_item_info.offset_right = 316.0
	_item_info.offset_bottom = -44.0
	_root.add_child(_item_info)

	_controls = UiKit.make_label(CONTROLS_TEXT, 13, Color(0.88, 0.9, 0.92, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	_controls.name = "Controls"
	_controls.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place_bottom_center(_controls, -560, -30, 560, -8)
	_root.add_child(_controls)
	UiKit.ignore_mouse_recursive(_root)


func _create_slot(index: int) -> void:
	var panel := Panel.new()
	panel.name = "ItemSlot%d" % (index + 1)
	panel.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	panel.size = Vector2(SLOT_SIZE, SLOT_SIZE)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_item_bar.add_child(panel)
	_slot_panels.append(panel)
	_slot_icons.append(null)
	var number_label := Label.new()
	number_label.name = "SlotNumber"
	number_label.text = str(index + 1)
	number_label.add_theme_font_size_override("font_size", 14)
	number_label.add_theme_color_override("font_color", Color(0.96, 0.96, 0.96, 1.0))
	number_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03, 1.0))
	number_label.add_theme_constant_override("outline_size", 4)
	number_label.position = Vector2(6, 2)
	number_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(number_label)
	var seed_badge := Label.new()
	seed_badge.name = "SeedBadge"
	seed_badge.text = "种"
	seed_badge.add_theme_font_size_override("font_size", 13)
	seed_badge.add_theme_color_override("font_color", Color(1.0, 0.72, 0.25, 1.0))
	seed_badge.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.02, 1.0))
	seed_badge.add_theme_constant_override("outline_size", 3)
	seed_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	seed_badge.anchor_left = 1.0
	seed_badge.anchor_right = 1.0
	seed_badge.offset_left = -38.0
	seed_badge.offset_right = -6.0
	seed_badge.offset_top = 3.0
	seed_badge.offset_bottom = 24.0
	seed_badge.visible = false
	seed_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(seed_badge)
	_seed_badges.append(seed_badge)


func _slot_style(index: int, item_id: String) -> StyleBoxFlat:
	var selected := index == RunState.selected_slot
	var style := StyleBoxFlat.new()
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	if selected:
		style.bg_color = Color(0.17, 0.15, 0.10, 0.96)
		style.border_color = Color(1.0, 0.88, 0.4, 1.0)
		style.set_border_width_all(2)
	elif not item_id.is_empty():
		style.bg_color = Color(0.055, 0.068, 0.092, 0.9)
		style.border_color = Color(0.78, 0.84, 0.94, 0.55)
		style.set_border_width_all(1)
	else:
		style.bg_color = Color(0.04, 0.048, 0.064, 0.78)
		style.border_color = Color(0.72, 0.78, 0.88, 0.34)
		style.set_border_width_all(1)
	return style


func _refresh_item_bar() -> void:
	if _item_bar == null:
		return
	for index in range(RunState.INVENTORY_SIZE):
		var item_id := ""
		if not RunState._is_empty_slot(index):
			item_id = str((RunState.inventory[index] as Dictionary).get("item_id", ""))
		var panel := _slot_panels[index]
		panel.add_theme_stylebox_override("panel", _slot_style(index, item_id))
		var icon: ItemIcon3D = _slot_icons[index] as ItemIcon3D
		if item_id.is_empty():
			if icon != null and is_instance_valid(icon):
				panel.remove_child(icon)
				icon.queue_free()
			_slot_icons[index] = null
		else:
			if icon == null or not is_instance_valid(icon):
				icon = ItemIcon3D.new()
				icon.name = "ItemIcon3D"
				panel.add_child(icon)
				panel.move_child(icon, 0)
				icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				icon.offset_left = 4.0
				icon.offset_top = 4.0
				icon.offset_right = -4.0
				icon.offset_bottom = -4.0
				icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_slot_icons[index] = icon
			icon.set_item(item_id)
		_seed_badges[index].visible = SEED_IDS.has(item_id)


func _refresh_item_info() -> void:
	if _item_info != null:
		_item_info.text = RunState.get_slot_info_text()


func _refresh_hp() -> void:
	if _hp_text != null:
		_hp_text.text = "HP %d/%d" % [RunState.hp, RunState.MAX_HP]


func _refresh_gold() -> void:
	if _gold_label != null:
		_gold_label.text = "金币 %d" % RunState.gold


func _refresh_timer() -> void:
	if _timer_label != null:
		_timer_label.text = "用时 %s" % RunState.format_run_time()


func _on_inventory_changed() -> void:
	_refresh_item_bar()
	_refresh_item_info()


func _on_health_changed(current: int, _max_hp: int) -> void:
	if current < _last_hp and not SaveManager.is_restoring():
		_hit_flash_remaining = HIT_FLASH_DURATION
	_last_hp = current
	_refresh_hp()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_F3 or key.physical_keycode == KEY_F3:
			_debug_visible = not _debug_visible
			_debug_label.visible = _debug_visible
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if RunState.run_active and not get_tree().paused:
		RunState.run_time += delta
	_refresh_timer()
	_refresh_hp()
	_refresh_gold()
	_update_ammo_info()
	_update_boss_bar()
	_update_debug_label()
	_update_toast(delta)
	_update_boss_warning(delta)
	_update_hit_flash(delta)


func _update_ammo_info() -> void:
	var item_id := RunState.get_selected_item_id()
	if item_id != "pistol" and item_id != "rifle":
		if _ammo_info.visible:
			_ammo_info.visible = false
		return
	_ammo_info.visible = true
	var item_name := RunState.get_item_name(item_id)
	var tool := _get_player_tool()
	if tool != null and tool.has_method("is_reloading_selected") and bool(tool.call("is_reloading_selected")):
		_ammo_info.text = "%s 换弹中…" % item_name
		return
	var slot: Dictionary = RunState.get_selected_item()
	var ammo := int(slot.get("ammo", 0))
	var max_ammo := int(RunState.WEAPON_MAX_AMMO.get(item_id, 0))
	_ammo_info.text = "%s %d/%d" % [item_name, ammo, max_ammo]


func _update_boss_bar() -> void:
	var boss := get_tree().get_first_node_in_group("boss") as Node3D
	if boss == null:
		if _boss_bar.visible:
			_boss_bar.visible = false
		return
	_boss_bar.visible = true
	_boss_text.text = "霸主南瓜 %d/%d" % [int(boss.get("hp")), int(boss.get("max_hp"))]


func _update_debug_label() -> void:
	if not _debug_visible:
		return
	var player := get_tree().get_first_node_in_group("player")
	var sprinting := false
	var speed := 0.0
	if player != null:
		if player.has_method("is_sprinting_now"):
			sprinting = bool(player.call("is_sprinting_now"))
		if player.has_method("get_horizontal_speed"):
			speed = float(player.call("get_horizontal_speed"))
		elif player is CharacterBody3D:
			var body := player as CharacterBody3D
			speed = Vector2(body.velocity.x, body.velocity.z).length()
	var mode_text := "冲刺" if sprinting else "行走"
	_debug_label.text = "FPS %d | %s | %.1f m/s" % [int(Engine.get_frames_per_second()), mode_text, speed]


func _update_toast(delta: float) -> void:
	if not _toast.visible:
		return
	_toast_remaining -= delta
	if _toast_remaining <= 0.0:
		_toast.visible = false
		_toast_remaining = 0.0
		_toast.modulate = Color(1, 1, 1, 1)
		return
	var alpha := 1.0
	if _toast_remaining < TOAST_FADE_TIME:
		alpha = clampf(_toast_remaining / TOAST_FADE_TIME, 0.0, 1.0)
	_toast.modulate = Color(1, 1, 1, alpha)


func _update_boss_warning(delta: float) -> void:
	if not _boss_warning.visible:
		return
	_boss_warning_remaining -= delta
	if _boss_warning_remaining <= 0.0:
		_boss_warning.visible = false
		_boss_warning.text = ""


func _update_hit_flash(delta: float) -> void:
	if _hit_flash_remaining > 0.0:
		_hit_flash_remaining = maxf(0.0, _hit_flash_remaining - delta)
		var alpha := HIT_FLASH_ALPHA * (_hit_flash_remaining / HIT_FLASH_DURATION)
		_hit_flash.color = Color(1.0, 0.12, 0.1, alpha)
	elif _hit_flash.color.a != 0.0:
		_hit_flash.color = Color(1.0, 0.12, 0.1, 0.0)


func _get_player_tool() -> Node:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return null
	return player.get_node_or_null("PlayerTool")


# ---------------------------------------------------------------- 外部接口

func set_prompt(text: String) -> void:
	if _prompt == null:
		return
	_prompt.text = text
	_prompt.visible = not text.is_empty()


func set_crop_info(text: String) -> void:
	if _crop_info != null:
		_crop_info.text = text


func toast(text: String) -> void:
	if _toast == null or text.is_empty():
		return
	_toast.text = text
	_toast.visible = true
	_toast.modulate = Color(1, 1, 1, 1)
	_toast_remaining = TOAST_DURATION


func show_boss_warning(text: String, duration: float = BOSS_WARNING_DEFAULT) -> void:
	if _boss_warning == null:
		return
	_boss_warning.text = text
	_boss_warning.visible = true
	_boss_warning_remaining = duration


func clear_boss_warning() -> void:
	if _boss_warning == null:
		return
	_boss_warning.visible = false
	_boss_warning.text = ""
	_boss_warning_remaining = 0.0


func clear_toast() -> void:
	if _toast == null:
		return
	_toast.visible = false
	_toast.text = ""
	_toast_remaining = 0.0


func is_debug_visible() -> bool:
	return _debug_visible


func get_toast_text() -> String:
	return _toast.text if _toast != null else ""


func get_boss_warning_text() -> String:
	return _boss_warning.text if _boss_warning != null else ""


func _place_top_left(control: Control, x: float, y: float, w: float, h: float) -> void:
	control.anchor_left = 0.0
	control.anchor_right = 0.0
	control.anchor_top = 0.0
	control.anchor_bottom = 0.0
	control.offset_left = x
	control.offset_top = y
	control.offset_right = x + w
	control.offset_bottom = y + h
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _place_bottom_right(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	control.anchor_left = 1.0
	control.anchor_right = 1.0
	control.anchor_top = 1.0
	control.anchor_bottom = 1.0
	control.offset_left = left
	control.offset_top = top
	control.offset_right = right
	control.offset_bottom = bottom
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _place_bottom_center(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	control.anchor_left = 0.5
	control.anchor_right = 0.5
	control.anchor_top = 1.0
	control.anchor_bottom = 1.0
	control.offset_left = left
	control.offset_top = top
	control.offset_right = right
	control.offset_bottom = bottom
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _bar_style(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	return style
