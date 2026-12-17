class_name SavePanel
extends CanvasLayer
## 存档面板（layer 50，ALWAYS）：自动槽 + 3 个手动槽，保存/覆盖/读取/返回。

signal opened
signal closed

const HINT_TEXT := "自动存档由种植或召唤霸主触发 · 手动存档最多 3 个"
const SLOT_ORDER := ["auto", "manual_1", "manual_2", "manual_3"]

var _read_only: bool = false
var _rows: Dictionary = {}
var _message_label: Label


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("save_panel")
	visible = false
	_build_ui()
	_refresh()


func _build_ui() -> void:
	var root := UiKit.make_fullscreen_root("Root")
	add_child(root)
	root.add_child(UiKit.make_dim(Color(0.0, 0.0, 0.0, 0.72)))
	var center := UiKit.make_center_container()
	root.add_child(center)
	var card := UiKit.make_card(900.0, 28.0, 26.0)
	center.add_child(card)
	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)
	vbox.add_child(UiKit.make_title("存档"))
	for slot_id in SLOT_ORDER:
		vbox.add_child(_create_slot_row(slot_id))
	_message_label = UiKit.make_label("", 15, Color(1.0, 0.85, 0.4, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_message_label.name = "Message"
	_message_label.custom_minimum_size = Vector2(0.0, 24.0)
	vbox.add_child(_message_label)
	var hint := UiKit.make_label(HINT_TEXT, 13, UiKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	hint.name = "HintLabel"
	vbox.add_child(hint)
	var back_button := Button.new()
	back_button.name = "BackButton"
	back_button.text = "返回"
	back_button.custom_minimum_size = Vector2(170.0, 42.0)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiKit.style_button(back_button, 20, 42.0, 170.0)
	back_button.pressed.connect(close)
	vbox.add_child(back_button)


func _create_slot_row(slot_id: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Row_" + slot_id
	row.add_theme_constant_override("separation", 12)
	var name_label := UiKit.make_label(SaveManager.slot_display_name(slot_id), 20, UiKit.TEXT)
	name_label.name = "Name_" + slot_id
	name_label.custom_minimum_size = Vector2(150.0, 0.0)
	row.add_child(name_label)
	var summary_label := UiKit.make_label("空", 18, Color(0.86, 0.88, 0.92, 1.0))
	summary_label.name = "Summary_" + slot_id
	summary_label.custom_minimum_size = Vector2(310.0, 0.0)
	summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary_label.clip_text = true
	row.add_child(summary_label)
	var read_button := Button.new()
	read_button.name = "Read_" + slot_id
	read_button.text = "读取"
	UiKit.style_button(read_button, 18, 40.0, 96.0)
	read_button.pressed.connect(_on_read_pressed.bind(slot_id))
	row.add_child(read_button)
	var save_button: Button = null
	if slot_id == "auto":
		var spacer := Control.new()
		spacer.name = "AutoSavePlaceholder"
		spacer.custom_minimum_size = Vector2(110.0, 0.0)
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(spacer)
	else:
		save_button = Button.new()
		save_button.name = "Save_" + slot_id
		save_button.text = "保存"
		UiKit.style_button(save_button, 18, 40.0, 110.0)
		save_button.pressed.connect(_on_save_pressed.bind(slot_id))
		row.add_child(save_button)
	_rows[slot_id] = {
		"name": name_label,
		"summary": summary_label,
		"read": read_button,
		"save": save_button,
	}
	return row


func open(save_allowed: bool = true) -> void:
	if visible:
		return
	_read_only = not save_allowed
	visible = true
	_refresh()
	if _read_only and not SaveManager.has_any_save():
		_message_label.text = SaveManager.MSG_NONE
	else:
		_message_label.text = ""
	opened.emit()


func open_read_only() -> void:
	open(false)


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func close_for_load() -> void:
	visible = false


func is_open() -> bool:
	return visible


func is_read_only() -> bool:
	return _read_only


func _refresh() -> void:
	for slot_id in SLOT_ORDER:
		var row: Dictionary = _rows[slot_id]
		var info := SaveManager.get_slot_summary(slot_id)
		(row["name"] as Label).text = SaveManager.slot_display_name(slot_id)
		(row["summary"] as Label).text = str(info.get("summary_text", "空"))
		var save_button: Button = row["save"] as Button
		if save_button != null:
			save_button.visible = not _read_only
			save_button.text = "覆盖" if bool(info.get("exists", false)) else "保存"


func _on_save_pressed(slot_id: String) -> void:
	if not visible or _read_only or slot_id == "auto":
		return
	var result := SaveManager.save_to_slot(slot_id)
	if result.is_empty():
		_message_label.text = SaveManager.MSG_SAVED % SaveManager.slot_display_name(slot_id)
	else:
		_message_label.text = result
	_refresh()


func _on_read_pressed(slot_id: String) -> void:
	if not visible:
		return
	if not SaveManager.slot_exists(slot_id):
		_message_label.text = SaveManager.MSG_EMPTY
		return
	var result := SaveManager.load_from_slot(slot_id)
	if not result.is_empty() and visible:
		_message_label.text = result
		_refresh()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func get_message_text() -> String:
	return _message_label.text if _message_label != null else ""


func get_summary_label(slot_id: String) -> Label:
	if _rows.has(slot_id):
		return (_rows[slot_id] as Dictionary).get("summary") as Label
	return null


func get_save_button(slot_id: String) -> Button:
	if _rows.has(slot_id):
		return (_rows[slot_id] as Dictionary).get("save") as Button
	return null


func get_read_button(slot_id: String) -> Button:
	if _rows.has(slot_id):
		return (_rows[slot_id] as Dictionary).get("read") as Button
	return null
