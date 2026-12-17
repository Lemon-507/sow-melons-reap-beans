class_name PlayerController
extends CharacterBody3D
## 第一人称玩家：移动、跳跃、视角、相机与受伤/死亡。

const WALK_SPEED := 4.5
const SPRINT_MULTIPLIER := 1.6
const SPRINT_SPEED := 7.2
const JUMP_HEIGHT := 1.2
const GRAVITY := 9.8 * 2.2
const FALL_GRAVITY_MULTIPLIER := 1.15
const JUMP_VELOCITY := 7.193
const COYOTE_TIME := 0.1
const JUMP_BUFFER_TIME := 0.1
const INVULNERABLE_TIME := 0.35
const MOUSE_SENSITIVITY := 0.0025
const PITCH_LIMIT := 1.5533430342749532  # 89°
const FOV_BASE := 70.0
const FOV_SPRINT := 76.0
const FOV_LERP_SPEED := 8.0
const LANDING_DIP_FACTOR := 0.012
const LANDING_DIP_MAX := 0.12
const LANDING_DIP_RECOVER := 12.0
const WALK_FOOTSTEP_INTERVAL := 0.45
const SPRINT_FOOTSTEP_RATE := 1.25

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _invulnerable_timer: float = 0.0
var _landing_dip: float = 0.0
var _was_on_floor: bool = true
var _fall_speed: float = 0.0
var _sprinting: bool = false
var _dead: bool = false
var _footstep_timer: float = 0.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D


func _ready() -> void:
	add_to_group("player")
	camera.current = true
	camera.fov = FOV_BASE
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not get_tree().paused:
		var motion := event as InputEventMouseMotion
		rotate_y(-motion.relative.x * MOUSE_SENSITIVITY)
		head.rotation.x = clampf(
			head.rotation.x - motion.relative.y * MOUSE_SENSITIVITY,
			-PITCH_LIMIT,
			PITCH_LIMIT
		)


func _physics_process(delta: float) -> void:
	_invulnerable_timer = maxf(0.0, _invulnerable_timer - delta)
	_dead = RunState.hp <= 0
	if _dead:
		velocity = Vector3.ZERO
		return

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var has_move := input_vector.length() > 0.001
	if has_move:
		input_vector = input_vector.normalized()
	_sprinting = has_move and Input.is_action_pressed("sprint")
	var move_dir := (global_transform.basis * Vector3(input_vector.x, 0.0, input_vector.y))
	move_dir.y = 0.0
	if move_dir.length() > 0.001:
		move_dir = move_dir.normalized()
	var speed := SPRINT_SPEED if _sprinting else WALK_SPEED
	velocity.x = move_dir.x * speed
	velocity.z = move_dir.z * speed

	if is_on_floor():
		_coyote_timer = COYOTE_TIME
		_was_on_floor = true
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = JUMP_BUFFER_TIME
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = JUMP_VELOCITY
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		_was_on_floor = false
	elif not is_on_floor():
		var gravity := GRAVITY
		if velocity.y < 0.0:
			gravity *= FALL_GRAVITY_MULTIPLIER
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	_fall_speed = maxf(0.0, -velocity.y)
	move_and_slide()
	_update_footsteps(delta, has_move and is_on_floor() and Vector2(velocity.x, velocity.z).length() > 0.1)
	if is_on_floor() and not _was_on_floor:
		_landing_dip = clampf(_fall_speed * LANDING_DIP_FACTOR, 0.0, LANDING_DIP_MAX)
	_was_on_floor = is_on_floor()
	_landing_dip = lerpf(_landing_dip, 0.0, clampf(LANDING_DIP_RECOVER * delta, 0.0, 1.0))
	camera.position.y = -_landing_dip

	var target_fov := FOV_SPRINT if _sprinting else FOV_BASE
	camera.fov = lerpf(camera.fov, target_fov, clampf(FOV_LERP_SPEED * delta, 0.0, 1.0))


func _update_footsteps(delta: float, moving: bool) -> void:
	if _dead or not moving:
		_footstep_timer = 0.0
		return
	_footstep_timer -= delta * (SPRINT_FOOTSTEP_RATE if _sprinting else 1.0)
	if _footstep_timer <= 0.0:
		Sfx.play_footstep()
		_footstep_timer = WALK_FOOTSTEP_INTERVAL


func take_damage(amount: int, knockback: Vector3 = Vector3.ZERO) -> bool:
	if amount <= 0 or _invulnerable_timer > 0.0 or not RunState.run_active:
		return false
	RunState.damage(amount)
	velocity += knockback
	_invulnerable_timer = INVULNERABLE_TIME
	Sfx.play_hurt()
	if RunState.hp <= 0:
		velocity = Vector3.ZERO
		RunState.run_active = false
		var panel := get_tree().get_first_node_in_group("result_panel")
		if panel != null and panel.has_method("open_failure"):
			panel.call("open_failure")
	return true


func is_invulnerable() -> bool:
	return _invulnerable_timer > 0.0


func get_invulnerable_timer() -> float:
	return _invulnerable_timer


func is_sprinting_now() -> bool:
	return _sprinting


func get_horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func get_pitch() -> float:
	return head.rotation.x


func set_pitch(angle: float) -> void:
	head.rotation.x = clampf(angle, -PITCH_LIMIT, PITCH_LIMIT)


func capture_state() -> Dictionary:
	return {
		"pos": [global_position.x, global_position.y, global_position.z],
		"yaw": rotation.y,
		"pitch": head.rotation.x,
		"invulnerable_timer": _invulnerable_timer,
	}


func restore_state(data: Dictionary) -> void:
	var pos: Variant = data.get("pos", [0.0, 1.05, 13.0])
	if pos is Array and (pos as Array).size() == 3:
		global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
	rotation.y = float(data.get("yaw", 0.0))
	head.rotation.x = clampf(float(data.get("pitch", 0.0)), -PITCH_LIMIT, PITCH_LIMIT)
	_invulnerable_timer = maxf(0.0, float(data.get("invulnerable_timer", 0.0)))
	velocity = Vector3.ZERO
	_landing_dip = 0.0
	_was_on_floor = true
	camera.position.y = 0.0
	camera.fov = FOV_BASE
	_footstep_timer = 0.0
	_dead = RunState.hp <= 0
