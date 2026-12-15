class_name ItemIcon3D
extends Control
## HUD 3D 微缩图标组件（D-024 引入；D-025 扩展到 14 个 item_id；D-026 扩展到 15 个并接入 4 个新模型；
## 纯 UI 展示，不属于实体/玩法层；不改任何玩法数值/逻辑）
##
## 用途：HUD 5 格物品栏槽位内显示物品的静态 3D 小图标。父级用 anchors 把本控件铺满槽位内边距；
## 本控件不设置自身尺寸、不拦截输入（自身与全部子 Control 均 MOUSE_FILTER_IGNORE）。
##
## 懒加载：只有 HUD 调用 setup(item_id) 时才 load 模型并创建 SubViewport / 相机 / 灯光；
## _ready 不预加载任何模型。一个组件最多一个 SubViewport；同一 item 重复 setup 幂等（不重复建节点），
## 切换 item 时立即移除旧 SubViewport / 旧模型。
##
## 渲染：SubViewport 256×256，transparent_bg=true、own_world_3d=true（与主世界隔离）；
## setup 后只渲染一次（render_target_update_mode = UPDATE_ONCE，不每帧更新、不使用 UPDATE_ALWAYS）。
## 4.8 实测：UPDATE_ONCE 渲染一帧后属性值仍保持 UPDATE_ONCE，但引擎不会继续重渲
## （探针改动相机后多帧读回纹素不变、再显式置 UPDATE_ONCE 才重渲可证）；不要依赖属性自动回写 DISABLED。
## 取景：按变换后模型真实顶点的紧致投影包围（等价于旋转后几何的精确 AABB 投影）自动居中/归一，
## 统一 3/4 正交相机 + 每件物品 yaw/pitch/roll + fill 留边；方形槽位里自动留少量边距。
## 静态姿势（模型自带 AnimationPlayer 会被停止/暂停，不播放）。
## 缺失/加载失败/未知 item：不建 SubViewport，显示 2D 占位 Fallback（暗色圆角块 + Label，不依赖外部资源）；
## 正常模型时 Fallback 隐藏。headless 下模型文件存在也返回 true（不因 headless 退化为 fallback）。
##
## 子节点：IconTexture（TextureRect，整铺父矩形）、Fallback（Panel + Label，占位）、
## IconViewport（SubViewport：Environment / KeyLight / FillLight / RimLight / Camera3D / Model/<glb 实例>）。

## 渲染分辨率固定 256×256（显示尺寸由父级槽位决定，TextureRect 随父矩形缩放）。
const RENDER_SIZE: int = 256
## 统一 3/4 视角：相机从 +Z 方向绕 Y 偏 +X 32°、抬高 22° 看向取景中心（各物品只调自身模型朝向）。
const CAMERA_YAW_DEGREES: float = 32.0
const CAMERA_ELEVATION_DEGREES: float = 22.0
const CAMERA_DISTANCE: float = 6.0
const CAMERA_NEAR: float = 0.1
const CAMERA_FAR: float = 40.0
## 正交相机取景目标：归一后模型最大投影边正好占 2.0 世界单位。
const FIT_EXTENT: float = 2.0
## 默认填充率：最大投影边占视口 86%（四周各留 7% 边距）。
const DEFAULT_FILL: float = 0.86

## 占位节点命名（HUD / 测试依赖）
const FALLBACK_NODE_NAME: String = "Fallback"
const FALLBACK_LABEL_NAME: String = "Label"
const TEXTURE_NODE_NAME: String = "IconTexture"
const VIEWPORT_NODE_NAME: String = "IconViewport"
const MODEL_PIVOT_NAME: String = "Model"
const FALLBACK_SYMBOL: String = "?"

## 占位块配色（暗色圆角块 + 浅色符号；不依赖外部资源）
const FALLBACK_BG_COLOR := Color(0.135, 0.15, 0.185, 0.96)
const FALLBACK_BORDER_COLOR := Color(0.36, 0.40, 0.46, 0.95)
const FALLBACK_TEXT_COLOR := Color(0.82, 0.86, 0.92, 1.0)

## 灯光（平色低模：环境光托底 + 主光塑形 + 冷色补光 + 背后轮廓光，不用阴影，保证固有色清楚且不过曝）
const AMBIENT_COLOR := Color(0.80, 0.85, 0.96, 1.0)
const AMBIENT_ENERGY: float = 0.50
const KEY_LIGHT_COLOR := Color(1.0, 0.97, 0.92, 1.0)
const KEY_LIGHT_ENERGY: float = 1.00
## 方向光“行进方向”（从右上前方照向原点）
const KEY_LIGHT_TRAVEL := Vector3(-0.45, -0.80, -0.55)
const FILL_LIGHT_COLOR := Color(0.72, 0.82, 1.0, 1.0)
const FILL_LIGHT_ENERGY: float = 0.50
## 补光从左前方照向原点（压低暗部，避免背面全黑）
const FILL_LIGHT_TRAVEL := Vector3(0.80, -0.25, -0.70)
## 轮廓光从后上方勾边（深色枪械在深色槽位上仍有清晰轮廓）
const RIM_LIGHT_COLOR := Color(0.82, 0.88, 1.0, 1.0)
const RIM_LIGHT_ENERGY: float = 0.50
const RIM_LIGHT_TRAVEL := Vector3(0.50, -0.60, 0.70)

## 物品 → 静态姿势与取景配置（D-026：15 个 item_id；全部有模型路径，模型缺失/未知 item 才走 2D Fallback）。
## 字段：
##   path     模型 res:// 路径（运行时 ResourceLoader.exists + load 检查，失败/空路径走 Fallback）
##   yaw      模型绕 Y 旋转（度）——调整物品在统一 3/4 视角下的正面朝向
##   pitch    模型绕 X 旋转（度）——枪械轻微俯仰 / 让长枪斜向更饱满
##   roll     模型绕 Z 旋转（度）——画面内斜放/倾斜
##   fill     最大投影边占视口比例（留白 = (1 - fill) / 2；种子明显小于收获物）
##   exposure 该物品的灯光增益（只补偿深色材质：手枪/步枪固有色偏暗，提亮后与其它图标观感一致）
##   symbol   2D 占位块里显示的简单符号/文字（仅模型加载失败/缺失 override/未知 item 时显示；
##            mushroom=菇 / base_core=核 / elite_core=强 / boss_core=霸核）
## 既有 4 武器与 carrot/pumpkin 的原配置保持不变；新素材原始 AABB 极小（FirstAidKit≈0.008m、FertilizerBag≈0.002m），
## 由取景逻辑按实际投影包围自动归一缩放，不依赖原始模型单位。
const ITEM_CONFIGS: Dictionary = {
	# 草叉：模型长轴原沿 Z、平放；利用统一 3/4 视角直接斜放（不额外旋转），叉齿朝左下、握柄朝右上。
	"pitchfork": {
		"path": "res://Assets/Models/Weapons/Pitchfork/Pitchfork.glb",
		"yaw": 0.0,
		"pitch": 0.0,
		"roll": 0.0,
		"fill": 0.90,
		"exposure": 1.05,
		"symbol": "叉",
	},
	# 喷壶：壶嘴原沿 -X、壶身在 +X；yaw=0 即 3/4 侧视（壶嘴朝左前、壶身朝右）。
	"watering_can": {
		"path": "res://Assets/Models/Weapons/WateringCan/WaterCan.glb",
		"yaw": 0.0,
		"pitch": 0.0,
		"roll": 0.0,
		"fill": 0.86,
		"exposure": 1.0,
		"symbol": "壶",
	},
	# 手枪：枪口原沿 +X、枪身沿 X；yaw=0 时枪口朝画面右侧，从统一 3/4 相机看到枪身侧面 + 枪口前脸；
	# 模型固有色偏暗（金属 0.16–0.33），exposure 提亮后与其它图标观感一致。
	"pistol": {
		"path": "res://Assets/Models/Weapons/Pistol/Pistol.glb",
		"yaw": 0.0,
		"pitch": 0.0,
		"roll": 0.0,
		"fill": 0.88,
		"exposure": 1.38,
		"symbol": "枪",
	},
	# 步枪：模型长轴原沿 Z、枪口朝 -Z；yaw=-75° 把枪身转到画面横向、枪口朝右，pitch=+14° 让枪口微微上扬
	# （斜向 3/4 侧视，画面占比更饱满）。
	"rifle": {
		"path": "res://Assets/Models/Weapons/AssaultRifle/Assault_Rifle.glb",
		"yaw": -75.0,
		"pitch": 14.0,
		"roll": 0.0,
		"fill": 0.88,
		"exposure": 1.45,
		"symbol": "步",
	},
	# 胡萝卜：模型原本竖直（+Y 向上）；仅绕 Y 微转展示体积，保持竖直。
	"carrot": {
		"path": "res://Assets/Models/Crops/Carrot/Carrot.glb",
		"yaw": 24.0,
		"pitch": 0.0,
		"roll": 0.0,
		"fill": 0.88,
		"exposure": 1.0,
		"symbol": "萝",
	},
	# 南瓜：脸在局部 +Z；相机本身略俯视（22°），yaw=10° 保留 3/4 角度；橙色高光偏亮故曝光略降。
	"pumpkin": {
		"path": "res://Assets/Models/Crops/Pumpkin/Pumpkin.glb",
		"yaw": 10.0,
		"pitch": 0.0,
		"roll": 0.0,
		"fill": 0.88,
		"exposure": 0.86,
		"symbol": "瓜",
	},
	# 胡萝卜种子（D-025）：复用胡萝卜模型，朝向/曝光与 carrot 一致；fill 0.68 明显小于收获物 0.88（槽内更小 + 角标「种」区分）。
	"carrot_seed": {
		"path": "res://Assets/Models/Crops/Carrot/Carrot.glb",
		"yaw": 24.0,
		"pitch": 0.0,
		"roll": 0.0,
		"fill": 0.68,
		"exposure": 1.0,
		"symbol": "萝种",
	},
	# 南瓜种子（D-025）：复用南瓜模型，朝向/曝光与 pumpkin 一致；fill 0.68 明显小于收获物 0.88。
	"pumpkin_seed": {
		"path": "res://Assets/Models/Crops/Pumpkin/Pumpkin.glb",
		"yaw": 10.0,
		"pitch": 0.0,
		"roll": 0.0,
		"fill": 0.68,
		"exposure": 0.86,
		"symbol": "瓜种",
	},
	# 霸主种子（D-025）：霸主南瓜模型（Boss/Pumpkin）；Y 向上、朝向近似作物南瓜（+Z 为正面），
	# yaw=10° 保留 3/4 角度；fill 0.70（种子类，明显小于收获物 0.88）。
	"boss_seed": {
		"path": "res://Assets/Models/Boss/Pumpkin/Pumpkin.glb",
		"yaw": 10.0,
		"pitch": 0.0,
		"roll": 0.0,
		"fill": 0.70,
		"exposure": 1.0,
		"symbol": "霸种",
	},
	# 肥料袋（D-025 新素材）：原始 AABB 约 0.002m，按 AABB 自动归一；yaw 微转露出袋口与正面。
	"fertilizer": {
		"path": "res://Assets/Models/Items/Fertilizer/FertilizerBag.glb",
		"yaw": 20.0,
		"pitch": 0.0,
		"roll": 0.0,
		"fill": 0.80,
		"exposure": 1.0,
		"symbol": "肥",
	},
	# 医疗包（D-025 新素材）：原始 AABB 约 0.008m，按 AABB 自动归一；yaw 微转展示急救箱正面。
	"medkit": {
		"path": "res://Assets/Models/Items/Medkit/FirstAidKit.glb",
		"yaw": 20.0,
		"pitch": 0.0,
		"roll": 0.0,
		"fill": 0.80,
		"exposure": 1.0,
		"symbol": "医",
	},
	# 蘑菇（D-026 新素材）：Mushrooms.glb（蘑菇丛，3 材质/无贴图）；按投影包围自动归一，略微偏转展示蘑菇群。
	"mushroom": {
		"path": "res://Assets/Models/Items/Mushroom/Mushrooms.glb",
		"yaw": 18.0,
		"pitch": 0.0,
		"roll": 0.0,
		"fill": 0.88,
		"exposure": 1.0,
		"symbol": "菇",
	},
	# 基础核心（D-026 新素材）：Gem.glb（1 材质/无贴图）；按投影包围自动归一。
	"base_core": {
		"path": "res://Assets/Models/Items/BaseCore/Gem.glb",
		"yaw": 0.0,
		"pitch": 0.0,
		"roll": 0.0,
		"fill": 0.84,
		"exposure": 1.0,
		"symbol": "核",
	},
	# 强化核心（D-026 新素材）：GemGreen.glb（1 材质/1 贴图）；按投影包围自动归一。
	"elite_core": {
		"path": "res://Assets/Models/Items/EliteCore/GemGreen.glb",
		"yaw": 0.0,
		"pitch": 0.0,
		"roll": 0.0,
		"fill": 0.86,
		"exposure": 1.0,
		"symbol": "强",
	},
	# 霸主核心（D-026 新物品/新素材）：Jewel.glb（红宝石，1 材质/无贴图）；按投影包围自动归一。
	"boss_core": {
		"path": "res://Assets/Models/Items/BossCore/Jewel.glb",
		"yaw": 0.0,
		"pitch": 0.0,
		"roll": 0.0,
		"fill": 0.86,
		"exposure": 1.0,
		"symbol": "霸核",
	},
}

var _item_id: String = ""
var _model_path: String = ""
var _built: bool = false
var _fallback_active: bool = false
var _model: Node3D = null
var _viewport: SubViewport = null
var _camera: Camera3D = null
var _texture_rect: TextureRect = null
var _fallback: Panel = null
var _fallback_label: Label = null
var _fallback_style: StyleBoxFlat = null
## setup 完成但组件当时还不在场景树里：等 _ready 再让相机生效并触发一次性渲染。
var _pending_render: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	set_process(false)
	_ensure_fallback()


func _ready() -> void:
	_ensure_fallback()
	_update_fallback_layout()
	_start_pending_render()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_update_fallback_layout()


# ================================================================ 公共 API（HUD / 测试依赖）

## 为 item 构建/更新显示。override_path 非空时用它替代配置路径（缺失路径测试用）。
## 返回 true = 3D 模型加载成功并作为主显示（headless 下模型文件存在也返回 true）；
## 返回 false = 使用了 2D 占位 Fallback（未知 item 或路径缺失/加载失败）。
## 同一 item + 同一路径重复调用幂等（不重复创建节点）；切换 item/路径时清理旧模型。
func setup(item_id: String, override_path: String = "") -> bool:
	_ensure_fallback()
	var config: Dictionary = ITEM_CONFIGS.get(item_id, {})
	var has_config := not config.is_empty()
	var path := override_path
	if path.is_empty() and has_config:
		path = str(config.get("path", ""))
	if _built and _item_id == item_id and _model_path == path:
		return not _fallback_active
	_clear_viewport()
	_item_id = item_id
	_model_path = path
	_built = true
	_fallback_active = false
	if not has_config:
		_show_fallback(FALLBACK_SYMBOL)
		return false
	var model := _try_load_model(path)
	if model == null:
		_show_fallback(str(config.get("symbol", FALLBACK_SYMBOL)))
		return false
	if not _build_viewport(model, config):
		# 模型节点存在但没有任何可测量网格（异常资产）：安全回退，不留半成品节点。
		if model.get_parent() != null:
			model.get_parent().remove_child(model)
		model.free()
		_show_fallback(str(config.get("symbol", FALLBACK_SYMBOL)))
		return false
	_fallback_active = false
	if _fallback != null:
		_fallback.visible = false
	if _texture_rect != null:
		_texture_rect.visible = true
	if is_inside_tree():
		_start_pending_render()
	return true


func has_model() -> bool:
	return _model != null and is_instance_valid(_model)


func is_fallback() -> bool:
	return _fallback_active


func get_item_id() -> String:
	return _item_id


## 最近一次 setup 实际使用的路径（override_path 非空时为 override；未知 item 且无 override 时为空）。
func get_model_path() -> String:
	return _model_path


## 当前显示中的模型根节点（GLB 实例）；无模型（未 setup / fallback）时返回 null。
func get_model() -> Node3D:
	if _model != null and is_instance_valid(_model):
		return _model
	return null


## 当前 SubViewport；fallback / 未 setup 时返回 null。正常时 transparent_bg=true、own_world_3d=true。
func get_subviewport() -> SubViewport:
	if _viewport != null and is_instance_valid(_viewport):
		return _viewport
	return null


# ================================================================ 内部：占位 Fallback

func _ensure_fallback() -> void:
	if _fallback != null and is_instance_valid(_fallback):
		return
	_fallback = Panel.new()
	_fallback.name = FALLBACK_NODE_NAME
	_fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fallback.focus_mode = Control.FOCUS_NONE
	_fallback.visible = false
	_fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fallback_style = StyleBoxFlat.new()
	_fallback_style.bg_color = FALLBACK_BG_COLOR
	_fallback_style.border_color = FALLBACK_BORDER_COLOR
	_fallback_style.anti_aliasing = true
	_fallback.add_theme_stylebox_override("panel", _fallback_style)
	add_child(_fallback)
	_fallback_label = Label.new()
	_fallback_label.name = FALLBACK_LABEL_NAME
	_fallback_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fallback_label.focus_mode = Control.FOCUS_NONE
	_fallback_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fallback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fallback_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fallback_label.text = FALLBACK_SYMBOL
	_fallback_label.add_theme_color_override("font_color", FALLBACK_TEXT_COLOR)
	_fallback_label.add_theme_font_size_override("font_size", 26)
	_fallback.add_child(_fallback_label)
	_update_fallback_layout()
	_raise_fallback()


## 占位块圆角/字号随槽位尺寸缩放（78–84px 槽位里圆角约 11px、字号约 28px）。
func _update_fallback_layout() -> void:
	if _fallback_style == null:
		return
	var side := minf(size.x, size.y)
	if side <= 0.0:
		side = 78.0
	var corner := int(clampf(side * 0.14, 5.0, 30.0))
	_fallback_style.set_corner_radius_all(corner)
	_fallback_style.set_border_width_all(int(clampf(side * 0.02, 1.0, 3.0)))
	if _fallback_label != null:
		_fallback_label.add_theme_font_size_override("font_size", int(clampf(side * 0.36, 12.0, 96.0)))


func _raise_fallback() -> void:
	if _fallback != null and is_instance_valid(_fallback) and _fallback.get_parent() == self:
		move_child(_fallback, get_child_count() - 1)


func _show_fallback(symbol: String) -> void:
	_ensure_fallback()
	_fallback_active = true
	if _fallback_label != null:
		_fallback_label.text = symbol if not symbol.is_empty() else FALLBACK_SYMBOL
	if _texture_rect != null:
		_texture_rect.texture = null
		_texture_rect.visible = false
	_fallback.visible = true
	_raise_fallback()


func _ensure_texture_rect() -> void:
	if _texture_rect != null and is_instance_valid(_texture_rect):
		return
	_texture_rect = TextureRect.new()
	_texture_rect.name = TEXTURE_NODE_NAME
	_texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texture_rect.focus_mode = Control.FOCUS_NONE
	_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_texture_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_texture_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_texture_rect.visible = false
	add_child(_texture_rect)
	_raise_fallback()


# ================================================================ 内部：加载 / 构建

## 运行时加载：exists 检查 + load + instantiate；任何一步失败返回 null（不抛错、不打印错误）。
func _try_load_model(path: String) -> Node3D:
	if path.is_empty():
		return null
	if not ResourceLoader.exists(path):
		return null
	var resource: Resource = ResourceLoader.load(path)
	if resource == null:
		return null
	var scene := resource as PackedScene
	if scene == null:
		return null
	var instance: Node = scene.instantiate()
	if instance == null:
		return null
	var model := instance as Node3D
	if model == null:
		instance.free()
		return null
	return model


## 建立唯一 SubViewport（环境光 + 三盏方向光[主光/补光/轮廓光] + 正交 3/4 相机 + Model 枢轴/<模型实例>），
## 按紧致投影包围自动居中/归一取景。成功返回 true；模型没有可用网格返回 false（释放半成品，调用方回退 Fallback）。
func _build_viewport(model: Node3D, config: Dictionary) -> bool:
	var yaw := deg_to_rad(CAMERA_YAW_DEGREES)
	var elev := deg_to_rad(CAMERA_ELEVATION_DEGREES)
	var view_dir := Vector3(sin(yaw) * cos(elev), sin(elev), cos(yaw) * cos(elev)).normalized()
	var x_axis := Vector3.UP.cross(view_dir).normalized()
	var y_axis := view_dir.cross(x_axis).normalized()

	var rot := Vector3(
		deg_to_rad(float(config.get("pitch", 0.0))),
		deg_to_rad(float(config.get("yaw", 0.0))),
		deg_to_rad(float(config.get("roll", 0.0)))
	)
	var rot_basis := Basis.from_euler(rot)

	var viewport := SubViewport.new()
	viewport.name = VIEWPORT_NODE_NAME
	viewport.size = Vector2i(RENDER_SIZE, RENDER_SIZE)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.disable_3d = false
	viewport.gui_disable_input = true
	viewport.handle_input_locally = false
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

	# 该物品的灯光增益：只用来补偿固有色偏暗的模型（手枪/步枪），默认 1.0。
	var exposure := clampf(float(config.get("exposure", 1.0)), 0.5, 2.0)

	# 环境：BG_CLEAR_COLOR + 透明底；颜色环境光托底（不依赖天空/环境贴图）。
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = AMBIENT_COLOR
	environment.ambient_light_energy = AMBIENT_ENERGY * exposure
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world_env := WorldEnvironment.new()
	world_env.name = "Environment"
	world_env.environment = environment
	viewport.add_child(world_env)

	# 主光 + 补光 + 轮廓光（无阴影，低模平色固有色清楚；三盏均为方向光）
	var key_light := DirectionalLight3D.new()
	key_light.name = "KeyLight"
	key_light.light_color = KEY_LIGHT_COLOR
	key_light.light_energy = KEY_LIGHT_ENERGY * exposure
	key_light.shadow_enabled = false
	key_light.transform = Transform3D(Basis.looking_at(KEY_LIGHT_TRAVEL, Vector3.UP), Vector3.ZERO)
	viewport.add_child(key_light)
	var fill_light := DirectionalLight3D.new()
	fill_light.name = "FillLight"
	fill_light.light_color = FILL_LIGHT_COLOR
	fill_light.light_energy = FILL_LIGHT_ENERGY * exposure
	fill_light.shadow_enabled = false
	fill_light.transform = Transform3D(Basis.looking_at(FILL_LIGHT_TRAVEL, Vector3.UP), Vector3.ZERO)
	viewport.add_child(fill_light)
	var rim_light := DirectionalLight3D.new()
	rim_light.name = "RimLight"
	rim_light.light_color = RIM_LIGHT_COLOR
	rim_light.light_energy = RIM_LIGHT_ENERGY * exposure
	rim_light.shadow_enabled = false
	rim_light.transform = Transform3D(Basis.looking_at(RIM_LIGHT_TRAVEL, Vector3.UP), Vector3.ZERO)
	viewport.add_child(rim_light)

	# 模型枢轴：先只施加旋转量测投影包围，再归一缩放 + 居中，最后一次性定位。
	var pivot := Node3D.new()
	pivot.name = MODEL_PIVOT_NAME
	pivot.transform = Transform3D(rot_basis, Vector3.ZERO)
	viewport.add_child(pivot)
	_freeze_animations(model)
	pivot.add_child(model)

	var bounds := _projected_bounds(pivot, x_axis, y_axis)
	if not bool(bounds.get("valid", false)):
		_abort_viewport_build(viewport, pivot, model)
		return false
	var width: float = float(bounds["max_u"]) - float(bounds["min_u"])
	var height: float = float(bounds["max_v"]) - float(bounds["min_v"])
	var max_extent := maxf(width, height)
	if max_extent <= 0.0001:
		_abort_viewport_build(viewport, pivot, model)
		return false
	var fit_scale := FIT_EXTENT / max_extent
	var center_offset := -(
		(float(bounds["min_u"]) + float(bounds["max_u"])) * 0.5 * x_axis
		+ (float(bounds["min_v"]) + float(bounds["max_v"])) * 0.5 * y_axis
	) * fit_scale
	pivot.transform = Transform3D(
		rot_basis * Basis.from_scale(Vector3.ONE * fit_scale),
		center_offset
	)

	var fill := clampf(float(config.get("fill", DEFAULT_FILL)), 0.5, 0.97)
	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = FIT_EXTENT / fill
	camera.near = CAMERA_NEAR
	camera.far = CAMERA_FAR
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.current = true
	camera.transform = Transform3D(Basis(x_axis, y_axis, view_dir), view_dir * CAMERA_DISTANCE)
	viewport.add_child(camera)

	_viewport = viewport
	_camera = camera
	_model = model
	_ensure_texture_rect()
	add_child(viewport)
	_texture_rect.texture = viewport.get_texture()
	_texture_rect.visible = true
	_raise_fallback()
	_pending_render = true
	return true


## 取景失败时释放尚未入树的半成品 SubViewport（先摘出模型，交由 setup 释放，避免孤立节点泄漏）。
func _abort_viewport_build(viewport: SubViewport, pivot: Node3D, model: Node3D) -> void:
	if model.get_parent() == pivot:
		pivot.remove_child(model)
	if viewport != null and is_instance_valid(viewport):
		viewport.free()


## 统计枢轴子树里所有可见网格在相机平面（x_axis=画面右 / y_axis=画面上）上的紧致投影包围范围。
## 直接投影真实顶点（等价于旋转后几何的精确 AABB 投影）：圆锥（胡萝卜）/球状（南瓜）若只用局部 AABB
## 角点会因空角而多留 20–45% 边距导致图标偏小；顶点数组取不到时退回局部 AABB 角点。
func _projected_bounds(pivot: Node3D, x_axis: Vector3, y_axis: Vector3) -> Dictionary:
	var min_u := INF
	var max_u := -INF
	var min_v := INF
	var max_v := -INF
	var found := false
	var stack: Array = [{"node": pivot, "xform": pivot.transform}]
	while not stack.is_empty():
		var entry: Dictionary = stack.pop_back()
		var node: Node = entry["node"]
		var xform: Transform3D = entry["xform"]
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			var mesh := mi.mesh
			if mesh != null and mi.visible:
				var used_vertices := false
				for surface in range(mesh.get_surface_count()):
					var arrays: Array = mesh.surface_get_arrays(surface)
					if arrays.size() <= Mesh.ARRAY_VERTEX:
						continue
					var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
					if vertices.is_empty():
						continue
					for vertex in vertices:
						var point: Vector3 = xform * vertex
						var u := point.dot(x_axis)
						var v := point.dot(y_axis)
						min_u = minf(min_u, u)
						max_u = maxf(max_u, u)
						min_v = minf(min_v, v)
						max_v = maxf(max_v, v)
						used_vertices = true
				if not used_vertices:
					var box: AABB = xform * mesh.get_aabb()
					for corner_index in range(8):
						var point := box.position + Vector3(
							box.size.x if (corner_index & 1) != 0 else 0.0,
							box.size.y if (corner_index & 2) != 0 else 0.0,
							box.size.z if (corner_index & 4) != 0 else 0.0
						)
						var u := point.dot(x_axis)
						var v := point.dot(y_axis)
						min_u = minf(min_u, u)
						max_u = maxf(max_u, u)
						min_v = minf(min_v, v)
						max_v = maxf(max_v, v)
						used_vertices = true
				if used_vertices:
					found = true
		for child in node.get_children():
			if child is Node3D:
				stack.append({"node": child, "xform": xform * (child as Node3D).transform})
	return {
		"valid": found,
		"min_u": min_u,
		"max_u": max_u,
		"min_v": min_v,
		"max_v": max_v,
	}


## 静态姿势：模型自带 AnimationPlayer 一律停止/暂停/停用，绝不播放（清空 autoplay，避免入树自动播放）。
func _freeze_animations(root: Node) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is AnimationPlayer:
			var player := node as AnimationPlayer
			player.autoplay = ""
			if player.is_inside_tree():
				player.stop()
				player.pause()
			player.active = false
		for child in node.get_children():
			stack.append(child)


## setup 时组件尚未入树的话，等 _ready（相机/视口已在树内）再触发唯一一次渲染。
func _start_pending_render() -> void:
	if not _pending_render or not is_inside_tree():
		return
	_pending_render = false
	if _model != null and is_instance_valid(_model):
		_freeze_animations(_model)
	if _camera != null and is_instance_valid(_camera) and _camera.is_inside_tree():
		_camera.make_current()
	if _viewport != null and is_instance_valid(_viewport) and _viewport.is_inside_tree():
		# 只渲染一次：UPDATE_ONCE（4.8 实测渲染一帧后属性仍为 ONCE，但引擎不再重渲；不每帧更新）
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


## 移除旧 SubViewport（连同其下模型/相机/灯光）并清空纹理引用；立即 remove_child 保证树内永远最多一个。
func _clear_viewport() -> void:
	if _viewport != null and is_instance_valid(_viewport):
		if _viewport.get_parent() == self:
			remove_child(_viewport)
		_viewport.queue_free()
	_viewport = null
	_camera = null
	_model = null
	_pending_render = false
	if _texture_rect != null and is_instance_valid(_texture_rect):
		_texture_rect.texture = null
		_texture_rect.visible = false
