extends Node3D
## BOSS 视觉子场景（D-008 Visual 层；纯视觉：无碰撞 / 无逻辑判定）。
##
## M3 包装壳：占位胶囊模型 + 颜色状态（阶段 / 核心暴露 / 受击）+ 贴地预警（红线/红圈）
## + 死亡粒子。逻辑只发信号；M4 到货正式 BOSS 模型后只需替换 Model 下的占位胶囊并调缩放，
## 逻辑/判定零改动（预警视觉也可在 M4 换成贴花/粒子）。
## 预警贴地绘制：y≈0.06，top_level=true，只用 x/z 定位（BOOTSTRAP 坑 #5）。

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

var entity: Node3D = null

var _model: Node3D = null
var _material: StandardMaterial3D = null
var _phase := 1
var _exposed := false
var _flash_timer := 0.0
var _line: MeshInstance3D = null
var _circles: Array[MeshInstance3D] = []
var _circle_mesh: CylinderMesh = null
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


func on_telegraph_requested(kind: String, charge_dir: Vector3, target_pos: Vector3) -> void:
	match kind:
		"charge":
			_line.visible = true
			var origin := global_position
			_line.global_position = Vector3(origin.x + charge_dir.x * 8.0, 0.06, origin.z + charge_dir.z * 8.0)
			_line.rotation.y = atan2(-charge_dir.x, -charge_dir.z)
		"slam":
			_show_circle(0, Vector3(target_pos.x, 0.0, target_pos.z), 3.0)
		"spikes":
			var offsets := [Vector3(0, 0, 0), Vector3(1.3, 0, 0.6), Vector3(-0.9, 0, 1.2)]
			for index in range(mini(offsets.size(), _circles.size())):
				var offset_vec: Vector3 = offsets[index]
				var point := target_pos + offset_vec
				_show_circle(index, Vector3(point.x, 0.0, point.z), 1.3)


func on_telegraph_cleared() -> void:
	_line.visible = false
	for circle in _circles:
		circle.visible = false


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


func _create_telegraph_visuals() -> void:
	var line_material := StandardMaterial3D.new()
	line_material.albedo_color = Color(1, 0.15, 0.1, 0.55)
	line_material.emission_enabled = true
	line_material.emission = Color(1, 0.1, 0.05, 1)
	line_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var line_mesh := BoxMesh.new()
	line_mesh.size = Vector3(0.6, 0.05, 16)
	line_mesh.material = line_material
	_line = MeshInstance3D.new()
	_line.mesh = line_mesh
	_line.top_level = true
	_line.visible = false
	add_child(_line)

	_circle_mesh = CylinderMesh.new()
	_circle_mesh.top_radius = 1.0
	_circle_mesh.bottom_radius = 1.0
	_circle_mesh.height = 0.05
	_circle_mesh.material = line_material
	for index in range(3):
		var circle := MeshInstance3D.new()
		circle.mesh = _circle_mesh
		circle.top_level = true
		circle.visible = false
		add_child(circle)
		_circles.append(circle)


func _show_circle(index: int, world_pos: Vector3, radius: float) -> void:
	if index < 0 or index >= _circles.size():
		return
	var circle := _circles[index]
	circle.visible = true
	circle.global_position = world_pos + Vector3(0, 0.03, 0)
	circle.scale = Vector3(radius, 1.0, radius)
