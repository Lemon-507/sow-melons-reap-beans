class_name SpeechBubble
extends CanvasLayer
## 阿豆对话气泡（layer 9，ALWAYS，纯展示）。逻辑显隐由 GuideNPC 控制。

const BUBBLE_WIDTH := 600.0
const BUBBLE_ID := "speech_bubble"
const MAX_HEIGHT_MARGIN := 184.0

var _active: bool = false
var _target: Node3D = null
var _bubble: PanelContainer
var _body: Label
var _hint: Label
var _speaker: Label
var _view_valid: bool = false


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("speech_bubble")
	_build_ui()
	visible = false


func _build_ui() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_bubble = PanelContainer.new()
	_bubble.name = "Bubble"
	_bubble.custom_minimum_size = Vector2(BUBBLE_WIDTH, 0)
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.063, 0.086, 0.95)
	style.border_color = Color(1.0, 0.78, 0.28)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 14
	style.content_margin_bottom = 12
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	style.shadow_size = 10
	_bubble.add_theme_stylebox_override("panel", style)
	root.add_child(_bubble)
	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 5)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_child(vbox)
	_speaker = Label.new()
	_speaker.name = "Speaker"
	_speaker.text = "阿豆"
	_speaker.add_theme_font_size_override("font_size", 15)
	_speaker.add_theme_color_override("font_color", Color(1.0, 0.68, 0.28))
	_speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_speaker)
	_body = Label.new()
	_body.name = "Body"
	_body.custom_minimum_size = Vector2(556, 0)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_font_size_override("font_size", 19)
	_body.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_body)
	_hint = Label.new()
	_hint.name = "Hint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.add_theme_color_override("font_color", Color(1.0, 0.68, 0.28))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_hint)


func show_bubble(text: String, hint: String, target: Node3D) -> void:
	_target = target
	_body.text = text
	_hint.text = hint
	_speaker.text = "阿豆"
	_active = true
	visible = true
	_update_bubble_layout()


func hide_bubble() -> void:
	_active = false
	visible = false
	_bubble.visible = false
	_view_valid = false


func is_active() -> bool:
	return _active


func get_body_text() -> String:
	return _body.text


func get_hint_text() -> String:
	return _hint.text


func get_target() -> Node3D:
	return _target


func _process(_delta: float) -> void:
	if not _active:
		_bubble.visible = false
		_view_valid = false
		return
	if _target == null or not is_instance_valid(_target) or not is_inside_tree():
		_bubble.visible = false
		_view_valid = false
		return
	var headless := DisplayServer.get_name() == "headless" or OS.has_feature("headless")
	var view_valid := is_view_valid_now()
	_view_valid = view_valid
	if get_tree().paused or headless or not view_valid:
		_bubble.visible = false
		return
	_bubble.visible = true
	_update_bubble_layout()


func _update_bubble_layout() -> void:
	if not is_inside_tree():
		return
	var viewport_size := get_viewport().get_visible_rect().size
	_bubble.custom_minimum_size = Vector2(BUBBLE_WIDTH, 0)
	_bubble.size = Vector2(BUBBLE_WIDTH, 0)
	var bubble_size := _bubble.get_combined_minimum_size()
	var height := minf(maxf(bubble_size.y, 60.0), maxf(viewport_size.y - 60.0, 60.0))
	_bubble.size = Vector2(BUBBLE_WIDTH, height)
	if _target == null or not is_instance_valid(_target):
		return
	var anchor := _get_anchor_position()
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var projected := camera.unproject_position(anchor)
	var x := projected.x - BUBBLE_WIDTH * 0.5
	var y := projected.y - 16.0 - height
	x = clampf(x, 14.0, maxf(14.0, viewport_size.x - BUBBLE_WIDTH - 14.0))
	y = clampf(y, 24.0, maxf(24.0, viewport_size.y - MAX_HEIGHT_MARGIN - height))
	_bubble.position = Vector2(x, y)


func is_view_valid_now() -> bool:
	if not is_inside_tree():
		return false
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	if _target == null or not is_instance_valid(_target):
		return false
	var anchor := _get_anchor_position()
	if camera.is_position_behind(anchor):
		return false
	var viewport_size := get_viewport().get_visible_rect().size
	var projected := camera.unproject_position(anchor)
	return projected.x >= 0.0 and projected.y >= 0.0 and projected.x <= viewport_size.x and projected.y <= viewport_size.y


func _get_anchor_position() -> Vector3:
	if _target == null or not is_instance_valid(_target):
		return Vector3.ZERO
	var anchor := _target.get_node_or_null("BubbleAnchor") as Node3D
	if anchor != null:
		return anchor.global_position
	return (_target as Node3D).global_position + Vector3(0.0, 2.3, 0.0)
