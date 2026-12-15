extends Node3D
## BOSS 视觉子场景（D-008 Visual 层；纯视觉：无碰撞 / 无逻辑判定）。
##
## 内容：正式 BOSS 模型（Pumpkin，运行时按 AABB 归一；缺失回退占位胶囊）+ 阶段/暴露/受击染色 +
## 死亡粒子 + 预警视觉（D-030 更新）：
## - 冲撞：红色长条（1.0s）；孢子：5 条贴地扇形红条（0.8s 前摇）；
## - 地刺：由 Boss 的 spikes_telegraph(points) 按各点表面高度画红圈（1.3m），
##   spikes_emerged(points) 隐藏红圈并在每点播放 Antler.glb 从地下冒出（D-030 新美术；纯视觉，无碰撞）；
## - 震地：telegraph_requested("quake") 显示全地面红区（按关卡 StaticBody3D 盒体顶部判定：
##   地面铺红、台阶/掩体等低矮表面铺红；两座高台顶面不铺红并加绿色安全标记；高障碍物顶面不铺红）；
## - 删除旧拍地预警分支；旧地刺在 y=0 固定画圈的分支已删除（改由 spikes_telegraph 按表面绘制）。
## 预警贴地绘制：top_level=true，只用 x/z（+ 表面 y）定位（BOOTSTRAP 坑 #5）。
## Antler 加载：ResourceLoader.exists + load + instantiate 安全回退（缺失/失败时不生成 Antler，0 SCRIPT ERROR）。

const VFX_SCENE := preload("res://Scenes/VFX/KillBurst.tscn")
const BASE_COLOR := Color(0.6, 0.15, 0.15, 1)
const PHASE_TWO_COLOR := Color(0.75, 0.2, 0.45, 1)
const HURT_COLOR := Color(1.0, 0.5, 0.5, 1)
const EXPOSED_COLOR := Color(1.0, 0.7, 0.15, 1)

## M3：正式 BOSS 模型（霸主植物 = Pumpkin）运行时加载；资产缺失时回退占位胶囊（干净 clone 也能启动）
@export var model_path := "res://Assets/Models/Boss/Pumpkin/Pumpkin.glb"
## 视觉目标高度（米）；逻辑碰撞胶囊高 3.2m（半径 1.2），视觉略小避免穿帮
@export var target_height := 2.6
## 实体原点（胶囊中心）距地面 1.6m → 模型底部对齐到 -1.6
@export var bottom_offset := -1.6
## D-020：Pumpkin 脸在模型局部 +Z；逻辑根 -Z 朝向玩家（Boss.gd 转向），故包装层转 180° 让表情对准玩家
@export var model_yaw_degrees := 180.0

## D-030：Antler 地刺美术（来自 Assets/_inbox/Antler by Poly by Google - bZJwq9J1glX.glb；CC-BY 3.0）
const ANTLER_PATH := "res://Assets/Models/Props/Antler/Antler.glb"
## Antler 归一目标高度（米；按网格 AABB 高度归一，底部对齐地刺点表面，水平居中）
const ANTLER_TARGET_HEIGHT := 1.2
## 冒出/停留/缩回时长（秒）：0.12 + 0.35 + 0.18 = 0.65s < 1.0s（不残留到下一招，不影响 1.8s 破绽）
const ANTLER_EMERGE_TIME := 0.12
const ANTLER_HOLD_TIME := 0.35
const ANTLER_RETRACT_TIME := 0.18
const ANTLER_TOTAL_LIFE := ANTLER_EMERGE_TIME + ANTLER_HOLD_TIME + ANTLER_RETRACT_TIME
## 每个地刺点的 Antler 朝向（度；按 3 个点轮换；实拍后如需微调只改这里）
const ANTLER_YAW_DEGREES := [25.0, 105.0, -65.0]

## D-030：地刺预警红圈视觉半径（逻辑命中半径 1.2m；红圈 1.3m）
const SPIKE_WARNING_RADIUS := 1.3
## D-030：孢子 5 条扇形贴地警示（与 SporeProjectile 的 5 发 / 散布 (index-2)*0.09 对应）
const SPORE_WARNING_COUNT := 5
const SPORE_WARNING_SPREAD := 0.09
const SPORE_WARNING_LENGTH := 10.0
const SPORE_WARNING_WIDTH := 0.4
const SPORE_WARNING_START_OFFSET := 0.6
## D-030：震地全地面红区（按 StaticBody3D 盒体分类；不新增素材，只用现有图元/材质）
const QUAKE_GROUND_EPSILON := 0.05
const QUAKE_LOW_SURFACE_MAX := 1.0
const QUAKE_WALKABLE_SURFACE_MIN := 1.45
const QUAKE_WALKABLE_SURFACE_MAX := 1.6
const QUAKE_SAFE_MARKER_COLOR := Color(0.25, 1.0, 0.35, 0.55)

## 测试/调试用：Antler 路径覆盖（空 = 使用 ANTLER_PATH）
@export var antler_path_override := ""

var entity: Node3D = null

var _model: Node3D = null
var _material: StandardMaterial3D = null
var _phase := 1
var _exposed := false
var _flash_timer := 0.0
var _line: MeshInstance3D = null
var _circles: Array[MeshInstance3D] = []
var _circle_mesh: CylinderMesh = null
var _spore_strips: Array[MeshInstance3D] = []
var _quake_warning: Node3D = null
var _warning_material: StandardMaterial3D = null
var _safe_material: StandardMaterial3D = null
var _antler_scene: PackedScene = null
var _antler_scene_checked := false
var _model_materials: Array[StandardMaterial3D] = []
var _model_base_colors: Array[Color] = []


func _ready() -> void:
	_model = get_node_or_null("Model") as Node3D
	_create_telegraph_visuals()
	if _model != null:
		var placeholder := _model.get_node_or_null("Placeholder") as MeshInstance3D
		if placeholder != null and placeholder.material_override is StandardMaterial3D:
			_material = (placeholder.material_override as StandardMaterial3D).duplicate(true) as StandardMaterial3D
			placeholder.material_override = _material
		_load_model(placeholder)


## 运行时加载正式 BOSS 模型并按 AABB 自动缩放/对齐（模型内部单位差异由这里归一）
func _load_model(placeholder: Node3D) -> void:
	if _model == null or not ResourceLoader.exists(model_path):
		return
	var scene := load(model_path) as PackedScene
	if scene == null:
		return
	var instance := scene.instantiate() as Node3D
	if instance == null:
		return
	if placeholder != null:
		placeholder.visible = false  # 先隐藏占位，避免参与尺寸测量
	instance.rotation_degrees = Vector3(0.0, model_yaw_degrees, 0.0)
	_model.add_child(instance)
	var box := _aabb_in_space(instance, _model)
	if box.size.y <= 0.0001:
		return
	var scale_factor := target_height / box.size.y
	instance.scale = Vector3.ONE * scale_factor
	# 重新测量（含缩放）后把“脚底”对齐实体原点下方 bottom_offset、水平居中
	var box2 := _aabb_in_space(instance, _model)
	instance.position = Vector3(
		-(box2.position.x + box2.size.x * 0.5),
		bottom_offset - box2.position.y,
		-(box2.position.z + box2.size.z * 0.5)
	)


## 指定子树在 parent 空间下的合并包围盒（只量正式模型，不含隐藏占位）
func _aabb_in_space(root: Node, space: Node3D) -> AABB:
	var box := AABB()
	var has_box := false
	var inverse := space.global_transform.affine_inverse()
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				var local_box: AABB = inverse * mi.global_transform * mi.mesh.get_aabb()
				if not has_box:
					box = local_box
					has_box = true
				else:
					box = box.merge(local_box)
		for child in node.get_children():
			stack.append(child)
	return box


## 由 VisualController 注入逻辑实体（只读：global_position 用于预警贴地定位）
func visual_setup(owner_entity: Node, _controller: VisualController) -> void:
	entity = owner_entity as Node3D


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(_flash_timer - delta, 0.0)
	else:
		_refresh_color()


func on_phase_changed(phase: int) -> void:
	_phase = phase
	_refresh_color()


func on_exposed_changed(exposed: bool) -> void:
	_exposed = exposed
	_refresh_color()


func on_hurt(_amount: int = 0, _hp_left: int = 0) -> void:
	_flash_timer = 0.1
	if _material != null:
		_material.albedo_color = HURT_COLOR


func on_died() -> void:
	if _model != null:
		_model.visible = false
	_spawn_death_bursts()


## D-030：按招式类型显示预警（charge 红线 / spores 扇形红条 / quake 全地面红区）
## 地刺红圈改由 spikes_telegraph(points) 按表面绘制；旧拍地分支已删除。
func on_telegraph_requested(kind: String, charge_dir: Vector3, _target_pos: Vector3) -> void:
	match kind:
		"charge":
			_line.visible = true
			var origin := global_position
			_line.global_position = Vector3(origin.x + charge_dir.x * 8.0, 0.06, origin.z + charge_dir.z * 8.0)
			_line.rotation.y = atan2(-charge_dir.x, -charge_dir.z)
		"spores":
			_show_spore_fan(charge_dir)
		"quake":
			_show_quake_warning()


func on_telegraph_cleared() -> void:
	_line.visible = false
	for circle in _circles:
		circle.visible = false
	for strip in _spore_strips:
		strip.visible = false
	_hide_quake_warning()


## D-030：地刺预警——在每个表面点画红圈（半径 1.3m；点 y 已是表面高度，_show_circle 再 +0.03）
func on_spikes_telegraph(points: Array) -> void:
	_ensure_circle_count(points.size())
	for index in range(_circles.size()):
		if index < points.size():
			var point: Vector3 = points[index]
			_show_circle(index, point, SPIKE_WARNING_RADIUS)
		else:
			_circles[index].visible = false


## D-030：地刺破土——隐藏红圈，在每个地刺点表面播放 Antler 冒出（模型缺失时不生成，红圈预警仍正常）
func on_spikes_emerged(points: Array) -> void:
	for circle in _circles:
		circle.visible = false
	var scene := _get_antler_scene()
	if scene == null:
		return
	var index := 0
	for point in points:
		var surface: Vector3 = point
		_spawn_antler(surface, scene, index)
		index += 1


func _refresh_color() -> void:
	if _material == null:
		return
	if _flash_timer > 0.0:
		_apply_model_tint(HURT_COLOR, 0.7)
		return
	if _exposed:
		_material.albedo_color = EXPOSED_COLOR
		_apply_model_tint(EXPOSED_COLOR, 0.55)
	elif _phase == 2:
		_material.albedo_color = PHASE_TWO_COLOR
		_apply_model_tint(PHASE_TWO_COLOR, 0.35)
	else:
		_material.albedo_color = BASE_COLOR
		_apply_model_tint(Color.WHITE, 0.0)


## 递归收集正式模型材质（副本），用于阶段/暴露/受击染色
func _collect_model_materials(root: Node) -> void:
	for child in root.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.mesh != null:
				for surface in range(mi.mesh.get_surface_count()):
					var active := mi.get_active_material(surface)
					if active is StandardMaterial3D:
						var material := (active as StandardMaterial3D).duplicate(true) as StandardMaterial3D
						mi.set_surface_override_material(surface, material)
						_model_materials.append(material)
						_model_base_colors.append(material.albedo_color)
		_collect_model_materials(child)


func _apply_model_tint(tint: Color, strength: float) -> void:
	for index in range(_model_materials.size()):
		var material := _model_materials[index]
		var base: Color = _model_base_colors[index]
		material.albedo_color = base if strength <= 0.0 else base.lerp(tint, strength)


func _spawn_death_bursts() -> void:
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return
	for offset in [Vector3(-0.8, 1.2, 0.0), Vector3(0.8, 1.6, 0.2)]:
		var offset_vec: Vector3 = offset
		var burst := VFX_SCENE.instantiate()
		scene_root.add_child(burst)
		if burst is Node3D:
			(burst as Node3D).global_position = global_position + offset_vec


# ================================================================ D-030 Antler 地刺美术

## Antler 场景加载（缓存；缺失/失败返回 null，不抛错、不打印 ERROR）
func _get_antler_scene() -> PackedScene:
	if not _antler_scene_checked:
		_antler_scene_checked = true
		_antler_scene = _try_load_antler(_get_antler_path())
	return _antler_scene


func _get_antler_path() -> String:
	return ANTLER_PATH if antler_path_override.is_empty() else antler_path_override


## 运行时加载 GLB：ResourceLoader.exists + load + as PackedScene；任何一步失败返回 null
func _try_load_antler(path: String) -> PackedScene:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var resource: Resource = ResourceLoader.load(path)
	if resource == null:
		return null
	var scene := resource as PackedScene
	if scene == null:
		return null
	return scene


## 测试/调试：切换 Antler 路径并清缓存（用于验证缺失回退；正常运行时 path 为空）
func debug_set_antler_path(path: String) -> void:
	antler_path_override = path
	_antler_scene = null
	_antler_scene_checked = false


## 当前是否已成功加载 Antler（测试/探针只读）
func has_antler_scene() -> bool:
	return _get_antler_scene() != null


## 在 surface 表面生成 1 个 Antler：从地下快速升到表面之上（底部对齐表面）→ 停留 → 缩回 → queue_free
func _spawn_antler(surface: Vector3, scene: PackedScene, index: int) -> Node3D:
	var holder := Node3D.new()
	holder.name = "AntlerSpike"
	holder.set_meta("antler_spike", true)
	holder.top_level = true
	add_child(holder)
	holder.global_position = surface
	holder.rotation = Vector3(0.0, deg_to_rad(float(ANTLER_YAW_DEGREES[index % ANTLER_YAW_DEGREES.size()])), 0.0)
	var instance := scene.instantiate()
	var model := instance as Node3D
	if model == null:
		if instance != null:
			instance.free()
		holder.queue_free()
		return null
	holder.add_child(model)
	var bounds := _aabb_in_space(model, holder)
	if bounds.size.y <= 0.0001:
		holder.queue_free()
		return null
	# 按 AABB 高度归一到 ANTLER_TARGET_HEIGHT；底部对齐 holder 原点（= 地刺点表面）、水平居中
	var scale_factor := ANTLER_TARGET_HEIGHT / bounds.size.y
	model.scale = Vector3.ONE * scale_factor
	var box2 := _aabb_in_space(model, holder)
	var rest_y := -box2.position.y
	model.position = Vector3(
		-(box2.position.x + box2.size.x * 0.5),
		rest_y,
		-(box2.position.z + box2.size.z * 0.5)
	)
	# 初始埋在地下（整株低于表面，避免提前露出）
	model.position.y = rest_y - (box2.size.y + 0.25)
	var tween := holder.create_tween()
	tween.tween_property(model, "position:y", rest_y, ANTLER_EMERGE_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_interval(ANTLER_HOLD_TIME)
	tween.tween_property(model, "position:y", rest_y - box2.size.y * 0.95, ANTLER_RETRACT_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_callback(holder.queue_free)
	return holder


# ================================================================ D-030 预警视觉构建

func _create_telegraph_visuals() -> void:
	_warning_material = StandardMaterial3D.new()
	_warning_material.albedo_color = Color(1, 0.15, 0.1, 0.55)
	_warning_material.emission_enabled = true
	_warning_material.emission = Color(1, 0.1, 0.05, 1)
	_warning_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var line_mesh := BoxMesh.new()
	line_mesh.size = Vector3(0.6, 0.05, 16)
	line_mesh.material = _warning_material
	_line = MeshInstance3D.new()
	_line.mesh = line_mesh
	_line.top_level = true
	_line.visible = false
	add_child(_line)

	_circle_mesh = CylinderMesh.new()
	_circle_mesh.top_radius = 1.0
	_circle_mesh.bottom_radius = 1.0
	_circle_mesh.height = 0.05
	_circle_mesh.material = _warning_material
	for index in range(3):
		_add_circle()

	# D-030：孢子 5 条扇形贴地警示（与 5 发弹幕一一对应，telegraph_cleared 时隐藏）
	var strip_mesh := BoxMesh.new()
	strip_mesh.size = Vector3(SPORE_WARNING_WIDTH, 0.04, SPORE_WARNING_LENGTH)
	strip_mesh.material = _warning_material
	for index in range(SPORE_WARNING_COUNT):
		var strip := MeshInstance3D.new()
		strip.name = "SporeWarning%d" % (index + 1)
		strip.mesh = strip_mesh
		strip.top_level = true
		strip.visible = false
		add_child(strip)
		_spore_strips.append(strip)

	# D-030：高台安全标记材质（绿色半透明；不新增素材）
	_safe_material = StandardMaterial3D.new()
	_safe_material.albedo_color = QUAKE_SAFE_MARKER_COLOR
	_safe_material.emission_enabled = true
	_safe_material.emission = Color(0.15, 0.8, 0.25, 1)
	_safe_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _add_circle() -> void:
	var circle := MeshInstance3D.new()
	circle.mesh = _circle_mesh
	circle.top_level = true
	circle.visible = false
	add_child(circle)
	_circles.append(circle)


func _ensure_circle_count(count: int) -> void:
	while _circles.size() < count:
		_add_circle()


func _show_circle(index: int, world_pos: Vector3, radius: float) -> void:
	if index < 0 or index >= _circles.size():
		return
	var circle := _circles[index]
	circle.visible = true
	circle.global_position = world_pos + Vector3(0, 0.03, 0)
	circle.scale = Vector3(radius, 1.0, radius)


## D-030：孢子 5 条贴地扇形红条（沿 Boss → 玩家水平方向，按 (index-2)*0.09 弧度散开）
func _show_spore_fan(charge_dir: Vector3) -> void:
	var origin := global_position
	# 逻辑根（胶囊中心）距地面 1.6m；红条贴地 y = 地面 + 0.06
	var ground_y := origin.y - 1.6 + 0.06
	var base_dir := Vector3(charge_dir.x, 0.0, charge_dir.z)
	if base_dir.length() < 0.01:
		base_dir = Vector3(0.0, 0.0, -1.0)
	base_dir = base_dir.normalized()
	for index in range(_spore_strips.size()):
		var spread := (float(index) - 2.0) * SPORE_WARNING_SPREAD
		var direction := base_dir.rotated(Vector3.UP, spread)
		var strip := _spore_strips[index]
		strip.visible = true
		strip.global_position = Vector3(
			origin.x + direction.x * (SPORE_WARNING_LENGTH * 0.5 + SPORE_WARNING_START_OFFSET),
			ground_y,
			origin.z + direction.z * (SPORE_WARNING_LENGTH * 0.5 + SPORE_WARNING_START_OFFSET)
		)
		strip.rotation = Vector3(0.0, atan2(-direction.x, -direction.z), 0.0)


## D-030：震地全地面红区——按关卡 StaticBody3D 盒体（CollisionShape3D + BoxShape3D，物理层 1）：
## 最大 XZ 盒体 = 地面（整面铺红）；高于地面 ≤1.0m 的低矮表面（台阶/掩体）顶面铺红；
## 1.45~1.6m 的高台顶面不铺红并加绿色安全标记；>1.6m 的高障碍物顶面不铺红。全部只用现有图元/材质。
func _show_quake_warning() -> void:
	_hide_quake_warning()
	var boxes := _collect_ground_boxes()
	if boxes.is_empty():
		return
	var ground_index := _pick_ground_box(boxes)
	if ground_index < 0:
		return
	var ground: AABB = boxes[ground_index]["aabb"]
	var ground_top := ground.end.y
	var holder := Node3D.new()
	holder.name = "QuakeGroundWarning"
	holder.top_level = true
	add_child(holder)
	holder.global_transform = Transform3D.IDENTITY
	_quake_warning = holder
	# 地面整面红（平台/台阶/掩体盒体本身遮挡其内部与顶面）
	_add_warning_plane(holder, Vector3(ground.get_center().x, ground_top + 0.03, ground.get_center().z), Vector2(ground.size.x, ground.size.z), _warning_material)
	for index in range(boxes.size()):
		if index == ground_index:
			continue
		var box: AABB = boxes[index]["aabb"]
		var center := box.get_center()
		if center.x < ground.position.x or center.x > ground.end.x or center.z < ground.position.z or center.z > ground.end.z:
			continue
		var top := box.end.y
		var height := top - ground_top
		if height <= QUAKE_GROUND_EPSILON:
			continue
		if height <= QUAKE_LOW_SURFACE_MAX:
			# 台阶 / 掩体等低矮可行走表面：顶面铺红（仍不安全）
			_add_warning_plane(holder, Vector3(center.x, top + 0.03, center.z), Vector2(box.size.x, box.size.z), _warning_material)
		elif height >= QUAKE_WALKABLE_SURFACE_MIN and height <= QUAKE_WALKABLE_SURFACE_MAX:
			# 高台顶面：不红 + 绿色安全标记（只有高台可躲震地）
			_add_warning_plane(holder, Vector3(center.x, top + 0.03, center.z), Vector2(box.size.x, box.size.z), _safe_material)


func _hide_quake_warning() -> void:
	if _quake_warning != null and is_instance_valid(_quake_warning):
		_quake_warning.queue_free()
	_quake_warning = null


## 收集当前场景中物理层 1 的 StaticBody3D 盒体形状（世界空间 AABB）
func _collect_ground_boxes() -> Array[Dictionary]:
	var boxes: Array[Dictionary] = []
	var scene_root := get_tree().current_scene
	if scene_root == null:
		scene_root = get_tree().root
	if scene_root == null:
		return boxes
	for node in scene_root.find_children("*", "StaticBody3D", true, false):
		var body := node as StaticBody3D
		if body == null or (body.collision_layer & 1) == 0:
			continue
		for child in body.find_children("*", "CollisionShape3D", true, false):
			var collision := child as CollisionShape3D
			if collision == null or collision.disabled or collision.shape == null:
				continue
			var box_shape := collision.shape as BoxShape3D
			if box_shape == null:
				continue
			boxes.append({
				"aabb": _transformed_box_aabb(box_shape.size, collision.global_transform),
			})
	return boxes


## 盒体（以原点为中心）经全局变换后的世界空间 AABB
func _transformed_box_aabb(size: Vector3, xform: Transform3D) -> AABB:
	var half := size * 0.5
	var result := AABB()
	var first := true
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var corner: Vector3 = xform * Vector3(half.x * sx, half.y * sy, half.z * sz)
				if first:
					result = AABB(corner, Vector3.ZERO)
					first = false
				else:
					result = result.expand(corner)
	return result


## 地面 = XZ 面积最大的盒体
func _pick_ground_box(boxes: Array[Dictionary]) -> int:
	var best := -1
	var best_area := -1.0
	for index in range(boxes.size()):
		var box: AABB = boxes[index]["aabb"]
		var area := box.size.x * box.size.z
		if area > best_area:
			best_area = area
			best = index
	return best


func _add_warning_plane(parent: Node3D, world_center: Vector3, size_xz: Vector2, material: Material) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size_xz
	plane.material = material
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	parent.add_child(mi)
	mi.position = world_center
	return mi
