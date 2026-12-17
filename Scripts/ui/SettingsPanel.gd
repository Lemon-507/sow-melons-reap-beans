class_name SettingsPanel
extends Control
## 设置子面板：三路音量、全屏偏好与恢复默认（不自行暂停/改鼠标）。

signal opened
signal closed

var _refreshing: bool = false
var _sliders: Dictionary = {}
var _value_labels: Dictionary = {}
var _fullscreen_check: CheckButton


func _ready() -> void:
	name = "SettingsPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_ui()
	refresh()


func _build_ui() -> void:
	add_child(UiKit.make_dim(Color(0.0, 0.0, 0.0, 0.72)))
	var center := UiKit.make_center_container()
	add_child(center)
	var card := UiKit.make_card(760.0, 32.0, 28.0)
	center.add_child(card)
	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)
	vbox.add_child(UiKit.make_title("设置"))
	var rows := [
		{"key": "master", "name": "Master"},
		{"key": "music", "name": "Music"},
		{"key": "sfx", "name": "Sfx"},
	]
	for row in rows:
		var key := str(row["key"])
		var hbox := HBoxContainer.new()
		hbox.name = "Row_" + key
		hbox.add_theme_constant_override("separation", 16)
		hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_child(hbox)
		var slider := HSlider.new()
		slider.name = "Slider_" + str(row["name"])
		slider.min_value = 0.0
		slider.max_value = 100.0
		slider.step = 1.0
		slider.value = 100.0
		slider.custom_minimum_size = Vector2(430.0, 0.0)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(_on_slider_changed.bind(key))
		hbox.add_child(slider)
		_sliders[key] = slider
		var value_label := UiKit.make_label("", 18, UiKit.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		value_label.name = "Label_" + str(row["name"])
		value_label.custom_minimum_size = Vector2(170.0, 0.0)
		hbox.add_child(value_label)
		_value_labels[key] = value_label
	_fullscreen_check = CheckButton.new()
	_fullscreen_check.name = "FullscreenCheck"
	_fullscreen_check.text = "全屏"
	_fullscreen_check.add_theme_font_size_override("font_size", 18)
	_fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	vbox.add_child(_fullscreen_check)
	var button_row := HBoxContainer.new()
	button_row.name = "ButtonRow"
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	button_row.add_theme_constant_override("separation", 18)
	vbox.add_child(button_row)
	var reset_button := Button.new()
	reset_button.name = "ResetButton"
	reset_button.text = "恢复默认"
	UiKit.style_button(reset_button, 20, 44.0, 170.0)
	reset_button.pressed.connect(_on_reset_pressed)
	button_row.add_child(reset_button)
	var back_button := Button.new()
	back_button.name = "BackButton"
	back_button.text = "返回"
	UiKit.style_button(back_button, 20, 44.0, 170.0)
	back_button.pressed.connect(func() -> void: close())
	button_row.add_child(back_button)


func open() -> void:
	if visible:
		return
	visible = true
	refresh()
	opened.emit()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


func refresh() -> void:
	if _sliders.is_empty():
		return
	_refreshing = true
	for key in ["master", "music", "sfx"]:
		var percent := GameSettings.get_volume_percent(key)
		(_sliders[key] as HSlider).value = float(percent)
		(_value_labels[key] as Label).text = "%s音量：%d%%" % [_volume_label(key), percent]
	_fullscreen_check.button_pressed = GameSettings.is_fullscreen()
	_refreshing = false


func _volume_label(key: String) -> String:
	match key:
		"master":
			return "主"
		"music":
			return "音乐"
		"sfx":
			return "音效"
	return ""


func _on_slider_changed(value: float, key: String) -> void:
	if _refreshing:
		return
	GameSettings.set_volume_percent(key, int(round(value)))
	var percent := GameSettings.get_volume_percent(key)
	(_value_labels[key] as Label).text = "%s音量：%d%%" % [_volume_label(key), percent]


func _on_fullscreen_toggled(enabled: bool) -> void:
	if _refreshing:
		return
	GameSettings.set_fullscreen(enabled)


func _on_reset_pressed() -> void:
	GameSettings.reset_to_defaults()
	refresh()
