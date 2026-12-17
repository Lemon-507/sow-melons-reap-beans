class_name Monster
extends CharacterBody3D
## 萝卜怪 / 强化萝卜怪：水平追击、近战、受击与核心掉落通知。

signal hurt(amount: int)
signal died(monster: Monster)

const MODEL_PATH := "res://Assets/Models/Monsters/CarrotCharacter/CarrotCharacter.glb"
const KIND_CARROT := "carrot_monster"
const KIND_ELITE := "carrot_monster_elite"
const GRAVITY := 21.56
const CARROT_HP := 30
const ELITE_HP := 200
const CARROT_SPEED := 3.5
const ELITE_SPEED := 2.6
const CARROT_DAMAGE := 8
const ELITE_DAMAGE := 20
const ATTACK_RANGE := 1.5
const ATTACK_VERTICAL_TOLERANCE := 1.0
const ATTACK_COOLDOWN := 1.0
const CARROT_FOOT_OFFSET := -0.8
const BASE_MODEL_SCALE := 0.24
const ELITE_MODEL_SCALE := 0.30
const ELITE_TINT := Color(1.0, 0.28, 0.10)
const HURT_TINT := Color(1.0, 0.35, 0.30)
const HURT_TINT_STRENGTH := 0.75
const ELITE_HURT_TINT_STRENGTH := 0.90

var kind: String = KIND_CARROT
var hp: int = CARROT_HP
var max_hp: int = CARROT_HP
var speed: float = CARROT_SPEED
var attack_damage: int = CARROT_DAMAGE
var attack_cooldown_timer: float = 0.0
var plot_ref: Node3D = null
var plot_id: String = ""
var _dead: bool = false
var _visual: Node3D
var _model_holder: Node3D
var _flash_timer: float = 0.0
var _flash_materials: Array[Dictionary] = []
var _flash_active: bool = false
var _bob_phase: float = 0.0
var _hurt_sound_played: bool = false


func setup(new_kind: String, new_plot: Node3D = null) -> void:
	kind = new_kind
	plot_ref = new_plot
	plot_id = str(new_plot.get("plot_id")) if new_plot != null else ""
	if kind == KIND_ELITE:
		hp = ELITE_HP
		max_hp = ELITE_HP
		speed = ELITE_SPEED
		attack_damage = ELITE_DAMAGE
	else:
		hp = CARROT_HP
		max_hp = CARROT_HP
		speed = CARROT_SPEED
		attack_damage = CARROT_DAMAGE


func _ready() -> void:
	add_to_group("monsters")
	collision_layer = 1
	collision_mask = 1
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.6
	shape.shape = capsule
	add_child(shape)
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_model_holder = Node3D.new()
	_model_holder.name = "ModelHolder"
	_visual.add_child(_model_holder)
	_bob_phase = float(get_instance_id() % 1000) * 0.01
	var scale_value := ELITE_MODEL_SCALE if kind == KIND_ELITE else BASE_MODEL_SCALE
	var model := ModelUtil.create_model(_model_holder, MODEL_PATH, {
		"name": "MonsterModel",
		"scale": scale_value,
		"yaw": 90.0,
		"bottom": false,
		"center_all": false,
	})
	if model != null:
		# 模型脚底对齐胶囊底部（根节点 y=-0.8）。
		model.position = Vector3(0, CARROT_FOOT_OFFSET, 0)
		if kind == KIND_ELITE:
			ModelUtil.tint_meshes(model, ELITE_TINT, 0.5)
	else:
		_build_fallback()
	_flash_materials = ModelUtil.collect_tint_materials(_model_holder)


func _build_fallback() -> void:
	var body_mesh := ModelUtil.make_sphere_mesh(0.38, Color(0.9, 0.42, 0.12), 1.2)
	body_mesh.name = "FallbackBody"
	body_mesh.position = Vector3(0, 0.0, 0)
	_model_holder.add_child(body_mesh)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	attack_cooldown_timer = maxf(0.0, attack_cooldown_timer - delta)
	_flash_timer = maxf(0.0, _flash_timer - delta)
	_update_hit_flash()
	_animate_visual(delta)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var horizontal_dir := Vector3.ZERO
	if player != null:
		var to_player := player.global_position - global_position
		to_player.y = 0.0
		if to_player.length() > 0.001:
			horizontal_dir = to_player.normalized()
		# 模型正面沿逻辑根 -Z（CarrotCharacter 在包装层转 +90° 对齐）。
		rotation.y = atan2(-horizontal_dir.x, -horizontal_dir.z)
	velocity.x = horizontal_dir.x * speed
	velocity.z = horizontal_dir.z * speed
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	if player != null and attack_cooldown_timer <= 0.0:
		var delta_pos := player.global_position - global_position
		var horizontal_distance := Vector2(delta_pos.x, delta_pos.z).length()
		if horizontal_distance <= ATTACK_RANGE and absf(delta_pos.y) <= ATTACK_VERTICAL_TOLERANCE:
			attack_cooldown_timer = ATTACK_COOLDOWN
			if player.has_method("take_damage"):
				player.call("take_damage", attack_damage)


func _animate_visual(delta: float) -> void:
	if _model_holder == null:
		return
	_bob_phase += delta * 2.2
	_model_holder.position.y = sin(_bob_phase) * 0.035


func _update_hit_flash() -> void:
	var active := _flash_timer > 0.0
	if active == _flash_active:
		return
	_flash_active = active
	if active:
		var strength := ELITE_HURT_TINT_STRENGTH if kind == KIND_ELITE else HURT_TINT_STRENGTH
		ModelUtil.apply_tint_materials(_flash_materials, HURT_TINT, strength)
	else:
		ModelUtil.apply_tint_materials(_flash_materials, Color.WHITE, 0.0)


func take_damage(amount: int, _knockback: Vector3 = Vector3.ZERO) -> void:
	if _dead or amount <= 0:
		return
	hp -= amount
	_flash_timer = 0.18 if kind == KIND_ELITE else 0.12
	_update_hit_flash()
	hurt.emit(amount)
	if hp <= 0:
		hp = 0
		_die()


func _die() -> void:
	if _dead:
		return
	_dead = true
	died.emit(self)
	var death_position := global_position
	Sfx.play_kill_it()
	KillBurst.spawn_at(get_parent(), death_position + Vector3(0, 0.4, 0))
	var plot := plot_ref
	if plot != null and is_instance_valid(plot) and plot.has_method("on_monster_died"):
		plot.call("on_monster_died", self)
	if _visual != null:
		_visual.visible = false
	queue_free()


func capture_state() -> Dictionary:
	return {
		"kind": kind,
		"hp": hp,
		"max_hp": max_hp,
		"pos": [global_position.x, global_position.y, global_position.z],
		"yaw": rotation.y,
		"attack_cooldown": attack_cooldown_timer,
		"plot_id": plot_id,
	}


func restore_state(data: Dictionary) -> void:
	hp = clampi(int(data.get("hp", max_hp)), 0, max_hp)
	attack_cooldown_timer = maxf(0.0, float(data.get("attack_cooldown", 0.0)))
	rotation.y = float(data.get("yaw", rotation.y))
	_dead = false
