extends Node3D
## 怪物视觉子场景（D-008 Visual 层；纯视觉，无碰撞 / 无逻辑判定）。
##
## M2 四件套 #3：豆怪/瓜怪临时共用 Carrot Character 模型（CC-BY）。该模型无骨骼动画，
## 按 BOOTSTRAP §8 风险对策用**程序化动作**：行走上下浮动 + 受击闪红 + 死亡粒子 + 击杀音效
## （音效由 VisualController 的 event_sfx 映射驱动）。
## 逻辑只通过 hurt / died 信号通知；本脚本不修改 HP / 速度 / 判定。

const VFX_SCENE := preload("res://Scenes/VFX/KillBurst.tscn")
## 怪物逻辑根是 CharacterBody3D，静止时原点在地面上方 0.8m（胶囊中心）；
## 模型脚底在自身原点，所以 Visual 要下沉 0.8 让脚底贴地。
const FEET_OFFSET := -0.8
## D-019：CarrotCharacter 脸在模型局部 +X；逻辑根 -Z 朝向玩家（Monster.gd 转向），
## 故在 Model 包装层转 +90° 让脸对准玩家（原 0° 时模型侧对玩家）。
const MODEL_YAW_DEGREES := 90.0

var entity: Node3D = null

var _model: Node3D = null
var _tinted: Array[Dictionary] = []
var _base_colors: Array[Color] = []
var _flash_timer := 0.0
var _phase := 0.0


func _ready() -> void:
	_model = get_node_or_null("Model") as Node3D
	if _model != null:
		_model.rotation_degrees.y = MODEL_YAW_DEGREES
	_collect(self)


## 由 VisualController 注入逻辑实体（只读：velocity / global_position）
func visual_setup(owner_entity: Node, _controller: VisualController) -> void:
	entity = owner_entity as Node3D


func _process(delta: float) -> void:
	_phase += delta
	var speed := 0.0
	if entity != null:
		speed = entity.velocity.length()
	if _model != null:
		var bob := absf(sin(_phase * 9.0)) * 0.05 * clampf(speed / 3.5, 0.0, 1.0)
		_model.position.y = FEET_OFFSET + bob
	if _flash_timer > 0.0:
		_flash_timer = maxf(_flash_timer - delta, 0.0)
		_apply_tint(Color(1.0, 0.35, 0.3) if _flash_timer > 0.0 else Color.WHITE)


func on_hurt(_amount: int = 0, _hp_left: int = 0) -> void:
	_flash_timer = 0.12


func on_died() -> void:
	if _model != null:
		_model.visible = false
	_spawn_kill_burst()


func _spawn_kill_burst() -> void:
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return
	var burst := VFX_SCENE.instantiate()
	scene_root.add_child(burst)
	if burst is Node3D:
		var at := global_position
		(burst as Node3D).global_position = at


## 递归收集模型网格并复制材质（避免多实例共享材质导致互相染色）
func _collect(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.mesh != null:
				for s in range(mi.mesh.get_surface_count()):
					var active := mi.get_active_material(s)
					if active is StandardMaterial3D:
						var dup := (active as StandardMaterial3D).duplicate(true) as StandardMaterial3D
						mi.set_surface_override_material(s, dup)
						_tinted.append({"mesh": mi, "surface": s, "material": dup})
						_base_colors.append(dup.albedo_color)
		_collect(child)


func _apply_tint(tint: Color) -> void:
	for index in range(_tinted.size()):
		var entry: Dictionary = _tinted[index]
		var material: StandardMaterial3D = entry["material"]
		var base: Color = _base_colors[index]
		material.albedo_color = base.lerp(tint, 0.75) if tint != Color.WHITE else base
