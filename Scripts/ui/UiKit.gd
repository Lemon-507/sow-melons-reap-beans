class_name UiKit
extends RefCounted
## 界面公共样式与控件工厂（统一暗色卡片、金色标题与按钮）。

const GOLD := Color(1.0, 0.9, 0.4, 1.0)
const TEXT := Color(0.97, 0.95, 0.88, 1.0)
const ORANGE := Color(1.0, 0.68, 0.28, 1.0)
const MUTED := Color(0.68, 0.72, 0.78, 1.0)
const ERROR_RED := Color(1.0, 0.35, 0.35, 1.0)
const TITLE_SIZE := 36


static func make_dim(color: Color) -> ColorRect:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = color
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return dim


static func make_label(text: String, font_size: int, color: Color, alignment: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = alignment
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func make_title(text: String, font_size: int = TITLE_SIZE) -> Label:
	var title := make_label(text, font_size, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	title.name = "TitleLabel"
	return title


static func style_button(button: Button, font_size: int, min_height: float = 0.0, min_width: float = 0.0) -> void:
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.75))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.9, 0.55))
	button.add_theme_color_override("font_focus_color", TEXT)
	button.add_theme_color_override("font_disabled_color", Color(0.64, 0.66, 0.70, 0.95))
	if min_height > 0.0 or min_width > 0.0:
		button.custom_minimum_size = Vector2(min_width, min_height)
	var normal := _button_style(Color(0.12, 0.145, 0.19, 0.92), Color(0.28, 0.32, 0.38, 0.75))
	var hover := _button_style(Color(0.19, 0.225, 0.28, 0.96), Color(0.55, 0.5, 0.36, 0.9))
	var pressed := _button_style(Color(0.085, 0.1, 0.13, 0.96), GOLD)
	var focus := _button_style(Color(0.0, 0.0, 0.0, 0.0), Color(1.0, 0.85, 0.45, 0.7))
	var disabled := _button_style(Color(0.09, 0.1, 0.125, 0.85), Color(0.2, 0.22, 0.26, 0.6))
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_stylebox_override("disabled", disabled)


static func _button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


static func make_card(min_width: float = 0.0, padding_h: float = 28.0, padding_v: float = 24.0, bg_alpha: float = 0.95) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Card"
	if min_width > 0.0:
		card.custom_minimum_size = Vector2(min_width, 0.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.065, 0.077, 0.1, bg_alpha)
	style.border_color = Color(0.34, 0.39, 0.47, 0.6)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.content_margin_left = padding_h
	style.content_margin_right = padding_h
	style.content_margin_top = padding_v
	style.content_margin_bottom = padding_v
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	style.shadow_size = 8
	card.add_theme_stylebox_override("panel", style)
	return card


static func make_center_container() -> CenterContainer:
	var center := CenterContainer.new()
	center.name = "CenterContainer"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return center


static func make_fullscreen_root(name: String = "Root") -> Control:
	var root := Control.new()
	root.name = name
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return root


static func ignore_mouse_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		ignore_mouse_recursive(child)
