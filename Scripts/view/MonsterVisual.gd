extends Node3D
## 怪物视觉子场景（D-008 Visual 层；纯视觉，无碰撞 / 无逻辑判定）。
##
## M2 四件套 #3：萝卜怪 / 强化萝卜怪共用 Carrot Character 模型（CC0）。该模型无骨骼动画，
## 按 BOOTSTRAP §8 风险对策用**程序化动作**：行走上下浮动 + 受击闪红 + 死亡粒子 + 击杀音效
## （音效由 VisualController 的 event_sfx 映射驱动）。
## D-019：强化萝卜怪（kind=carrot_monster_elite）外观放大 1.25× + 橙红染色 + 受击闪红更久；
## 仅只读 owner 的 kind，不反向修改逻辑。
## 逻辑只通过 hurt / died 信号通知；本脚本不修改 HP / 速度 / 判定。

const VFX_SCENE := preload("res://Scenes/VFX/KillBurst.tscn")
## 怪物逻辑根是 CharacterBody3D，静止时原点在地面上方 0.8m（胶囊中心）；
## 模型脚底在自身原点，所以 Visual 要下沉 0.8 让脚底贴地。
const FEET_OFFSET := -0.8
## D-020：CarrotCharacter 脸在模型局部 +X；逻辑根 -Z 朝向玩家（Monster.gd 转向），
## 故在 Model 包装层转 +90° 让脸对准玩家（原 0° 时模型侧对玩家）。
const MODEL_YAW_DEGREES := 90.0
## D-019：强化萝卜怪外观参数（只读 kind 决定）
const ELITE_KIND := "carrot_monster_elite"
const ELITE_SCALE := 1.25
const ELITE_TINT := Color(1.0, 0.28, 0.10, 1.0)
const ELITE_TINT_STRENGTH := 0.5
const HURT_TINT := Color(1.0, 0.35, 0.3, 1.0)
const HURT_TINT_STRENGTH := 0.75
const ELITE_HURT_TINT_STRENGTH := 0.9

var entity: Node3D = null

var _model: Node3D = null
var _model_child: Node3D = null
var _model_child_base_scale := Vector3.ONE
var _elite := false
var _tinted: Array[Dictionary] = []
var _base_colors: Array[Color] = []
var _flash_timer := 0.0
var _phase := 0.0


func _ready() -> void:
	_model = get_node_or_null("Model") as Node3D
	if _model != null:
		_model.rotation_degrees.y = MODEL_YAW_DEGREES
		_model_child = _model.get_node_or_null("CarrotCharacter") as Node3D
		if _model_child != null:
			_model_child_base_scale = _model_child.scale
	_collect(self)


## 由 VisualController 注入逻辑实体（只读：velocity / kind）
func visual_setup(owner_entity: Node, _controller: VisualController) -> void:
	entity = owner_entity as Node3D
	_refresh_elite()


func _process(delta: float) -> void:
	_refresh_elite()
	_phase += delta
	var speed := 0.0
	if entity != null:
		speed = entity.velocity.length()
	if _model != null:
		var bob := absf(sin(_phase * 9.0)) * 0.05 * clampf(speed / 3.5, 0.0, 1.0)
		_model.position.y = FEET_OFFSET + bob
	if _flash_timer > 0.0:
		_flash_timer = maxf(_flash_timer - delta, 0.0)
	_update_tint()


func on_hurt(_amount: int = 0, _hp_left: int = 0) -> void:
	_flash_timer = 0.18 if _read_elite() else 0.12
	_update_tint()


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


## 只读 owner.kind 判断是否强化萝卜怪（setup 可能在入树后调用，因此每帧轮询）
func _read_elite() -> bool:
	if entity == null:
		return false
	return str(entity.get("kind")) == ELITE_KIND


func _refresh_elite() -> void:
	var is_elite := _read_elite()
	if is_elite == _elite:
		return
	_elite = is_elite
	if _model_child != null:
		_model_child.scale = _model_child_base_scale * (ELITE_SCALE if _elite else 1.0)
	_update_tint()


func _update_tint() -> void:
	var tint := Color.WHITE
	var strength := 0.0
	if _flash_timer > 0.0:
		tint = HURT_TINT
		strength = ELITE_HURT_TINT_STRENGTH if _elite else HURT_TINT_STRENGTH
	elif _elite:
		tint = ELITE_TINT
		strength = ELITE_TINT_STRENGTH
	_apply_tint(tint, strength)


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


func _apply_tint(tint: Color, strength: float) -> void:
	for index in range(_tinted.size()):
		var entry: Dictionary = _tinted[index]
		var material: StandardMaterial3D = entry["material"]
		var base: Color = _base_colors[index]
		material.albedo_color = base if strength <= 0.0 else base.lerp(tint, strength)
