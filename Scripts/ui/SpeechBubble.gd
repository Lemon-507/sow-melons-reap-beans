extends CanvasLayer
## 阿豆 2D 头顶气泡（D-023）：纯展示、不可点击、不暂停、不改鼠标。
##
## - 只含三个 Label：名字标（阿豆）+ 正文 + 提示（按 E 继续 ▸ / 按 E 结算 ▸）；无标题/页码/菜单/按钮/页脚。
## - 由 GuideNPC 调用 show_bubble()/hide_bubble()；CanvasLayer.visible = 逻辑显示（气泡状态），
##   内层 Root 的可见性 = 当前能否投影显示（无相机/headless/相机后方/目标离开视口 → 安全隐藏）。
## - 每帧把目标（GuideNPC）的 BubbleAnchor 世界坐标用 Camera3D.unproject_position 投到屏幕；
##   气泡底边在锚点上方，靠屏幕边缘夹取；底部预留 HUD 交互提示区域（HUD 在更高 CanvasLayer，永不遮挡）。
## - 属 UI 层（非实体，D-008 三层契约不涉及）；不读/写任何逻辑状态（目标只读 global_position）。

## 气泡层：低于 HUD(10)，高于场景；自动售货机(20)/物品栏(28)/结算等暂停面板始终在其上。
const BUBBLE_LAYER := 9
const BUBBLE_WIDTH := 600.0
## 投影点距屏幕边缘的夹取边距
const SCREEN_MARGIN := 14.0
const TOP_MARGIN := 24.0
## 底部预留 HUD 交互提示区域（避免气泡盖住 HUD 交互提示）。
## D-024：底部新增 4 格工具栏（92 高）+ 操作行（22 高）+ 上移的 Prompt（顶边距底 172 逻辑 px），
## 原 150 不够；调大到 184（比 Prompt 顶边多留 12px），气泡底边不会压到 Prompt/工具栏/操作行。
const BOTTOM_RESERVED := 184.0
## 气泡底边与头顶锚点的间距（像素）
const ANCHOR_GAP := 16.0
## 缺失 BubbleAnchor 时的回退高度（GuideNPC 场景中带锚点，正常不走到这里）
const FALLBACK_ANCHOR_HEIGHT := 2.3

@onready var _root: Control = $Root
@onready var _bubble: PanelContainer = $Root/Bubble
@onready var _speaker: Label = $Root/Bubble/VBox/Speaker
@onready var _body: Label = $Root/Bubble/VBox/Body
@onready var _hint: Label = $Root/Bubble/VBox/Hint

## 投影目标（GuideNPC 逻辑根；只读位置，不操作其逻辑）
var _target: Node3D = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("speech_bubble")
	layer = BUBBLE_LAYER
	visible = false
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	_apply_mouse_ignore(self)
	# 首帧前就定位一次（真正投影要等相机就绪，之后每帧更新）
	set_process(true)


func _process(_delta: float) -> void:
	if not visible:
		return
	_update_projection()


# ================================================================ 公共 API（GuideNPC / 测试）

## 显示气泡：名字标、正文、提示即时替换；target = GuideNPC（读取其 BubbleAnchor 世界坐标跟随）
func show_bubble(speaker_text: String, body_text: String, hint_text: String, target: Node3D = null) -> void:
	_speaker.text = speaker_text
	_body.text = body_text
	_hint.text = hint_text
	_target = target
	visible = true
	_update_projection()


## 隐藏气泡（纯展示；不改任何游戏状态）
func hide_bubble() -> void:
	visible = false
	_root.visible = false
	_target = null


## 气泡是否逻辑显示（与 GuideNPC.is_bubble_visible() 一致；headless 下仍为 true）
func is_open() -> bool:
	return visible


## 当前内层内容是否真的被投影显示（headless/无相机/相机后方/离开视口 → false）
func is_projected_visible() -> bool:
	return _root != null and _root.visible


func get_speaker_text() -> String:
	return _speaker.text


func get_body_text() -> String:
	return _body.text


func get_hint_text() -> String:
	return _hint.text


## 气泡内全部 Label 文本（顺序：名字标、正文、提示；测试用）
func get_label_texts() -> Array[String]:
	return [_speaker.text, _body.text, _hint.text]


## 气泡内所有可见控件（含按钮）类型名；用于守卫“纯展示、无按钮”
func get_interactive_control_count() -> int:
	var count := 0
	for node in _find_controls(_root):
		if node is BaseButton:
			count += 1
	return count


# ================================================================ 投影

func _update_projection() -> void:
	if not visible or DisplayServer.get_name() == "headless":
		_root.visible = false
		return
	# 任何暂停面板（自动售货机/物品栏/结算）打开期间都不显示；GuideNPC 同时会把逻辑气泡状态收起
	if is_inside_tree() and get_tree().paused:
		_root.visible = false
		return
	if _target == null or not is_instance_valid(_target):
		_root.visible = false
		return
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		_root.visible = false
		return
	var anchor_node := _target.get_node_or_null("BubbleAnchor") as Node3D
	var anchor_world := _target.global_position + Vector3(0.0, FALLBACK_ANCHOR_HEIGHT, 0.0)
	if anchor_node != null:
		anchor_world = anchor_node.global_position
	var npc_center := _target.global_position + Vector3(0.0, 1.0, 0.0)
	# 相机后方 → 隐藏
	if camera.is_position_behind(anchor_world) or camera.is_position_behind(npc_center):
		_root.visible = false
		return
	var view_size := get_viewport().get_visible_rect().size
	if view_size.x <= 0.0 or view_size.y <= 0.0:
		_root.visible = false
		return
	var anchor_screen := camera.unproject_position(anchor_world)
	var center_screen := camera.unproject_position(npc_center)
	# NPC 本体不在镜头内（含少量容差）→ 隐藏
	if not Rect2(Vector2.ZERO, view_size).grow(48.0).has_point(center_screen):
		_root.visible = false
		return
	# 宽度固定 600；高度按当前正文自动换行后的最小高度（延后一帧收敛）
	var min_size := _bubble.get_combined_minimum_size()
	_bubble.size = Vector2(BUBBLE_WIDTH, min_size.y)
	var bubble_h := maxf(min_size.y, 1.0)
	var x := anchor_screen.x - BUBBLE_WIDTH * 0.5
	var y := anchor_screen.y - ANCHOR_GAP - bubble_h
	x = clampf(x, SCREEN_MARGIN, maxf(SCREEN_MARGIN, view_size.x - BUBBLE_WIDTH - SCREEN_MARGIN))
	var max_y := view_size.y - BOTTOM_RESERVED - bubble_h
	y = clampf(y, TOP_MARGIN, maxf(TOP_MARGIN, max_y))
	_bubble.position = Vector2(roundf(x), roundf(y))
	_root.visible = true


# ================================================================ 内部工具

func _apply_mouse_ignore(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_apply_mouse_ignore(child)


func _find_controls(node: Node) -> Array:
	var found: Array = []
	for child in node.get_children():
		if child is Control:
			found.append(child)
		found.append_array(_find_controls(child))
	return found
