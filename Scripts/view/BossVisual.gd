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

var entity: Node3D = null

var _model: Node3D = null
var _material: StandardMaterial3D = null
var _phase := 1
var _exposed := false
var _flash_timer := 0.0
var _line: MeshInstance3D = null
var _circles: Array[MeshInstance3D] = []
var _circle_mesh: CylinderMesh = null


func _ready() -> void:
	_model = get_node_or_null("Model") as Node3D
	_create_telegraph_visuals()
	if _model != null:
		var placeholder := _model.get_node_or_null("Placeholder") as MeshInstance3D
		if placeholder != null and placeholder.material_override is StandardMaterial3D:
			_material = (placeholder.material_override as StandardMaterial3D).duplicate(true) as StandardMaterial3D
			placeholder.material_override = _material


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
		return
	if _exposed:
		_material.albedo_color = EXPOSED_COLOR
	elif _phase == 2:
		_material.albedo_color = PHASE_TWO_COLOR
	else:
		_material.albedo_color = BASE_COLOR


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
