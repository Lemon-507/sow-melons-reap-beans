class_name ControlsPanel
extends Control
## 操作说明子面板（12 行逐字文案）。

signal opened
signal closed

const LINES := [
	"移动：WASD",
	"视角：鼠标",
	"冲刺：Shift",
	"跳跃：Space",
	"交互 / 拾取 / 收获：E",
	"使用选中物品：鼠标左键",
	"选择物品栏：1-5",
	"丢弃选中物品：Q",
	"交付选中物品：F（靠近阿豆）",
	"暂停 / 关闭面板：ESC",
	"重开整局（失败 / 通关后）：R",
	"调试信息：F3",
]


func _ready() -> void:
	name = "ControlsPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_ui()


func _build_ui() -> void:
	add_child(UiKit.make_dim(Color(0.0, 0.0, 0.0, 0.72)))
	var center := UiKit.make_center_container()
	add_child(center)
	var card := UiKit.make_card(700.0, 32.0, 28.0)
	center.add_child(card)
	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)
	vbox.add_child(UiKit.make_title("操作说明"))
	var body := UiKit.make_label("\n".join(LINES), 18, UiKit.TEXT)
	body.name = "BodyLabel"
	body.add_theme_constant_override("line_spacing", 6)
	body.autowrap_mode = TextServer.AUTOWRAP_OFF
	vbox.add_child(body)
	var back_button := Button.new()
	back_button.name = "BackButton"
	back_button.text = "返回"
	back_button.custom_minimum_size = Vector2(170.0, 44.0)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiKit.style_button(back_button, 20, 44.0, 170.0)
	back_button.pressed.connect(func() -> void: close())
	vbox.add_child(back_button)


func open() -> void:
	if visible:
		return
	visible = true
	opened.emit()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible
