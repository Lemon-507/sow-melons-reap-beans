extends CharacterBody3D
## 第一人称移动控制器（MVP_SPEC §5）
##
## 负责：走/冲刺、跳跃（跳跃缓冲 + coyote time）、第一人称视角、
## 冲刺 FOV 拉伸、落地镜头下沉反馈。
## 手感数值集中为 @export，场景里可直接调；不硬编码在逻辑里。
## 输入统一走 InputMap（project.godot），便于以后改键盘/手柄或做输入同步。

@export_group("Movement")
## 走路速度（m/s），MVP_SPEC §5：4.5
@export var walk_speed: float = 4.5
## 冲刺倍率，MVP_SPEC §5：×1.6 ≈ 7.2 m/s
@export var sprint_multiplier: float = 1.6
## 跳跃高度（米），MVP_SPEC §5：约 1.2
@export var jump_height: float = 1.2
## coyote time（秒）：离开地面后仍可起跳的宽限
@export var coyote_time: float = 0.1
## 跳跃缓冲（秒）：落地前提前按跳也算数
@export var jump_buffer_time: float = 0.1
## 重力倍率：越大跳跃弧线越快（跳高不变）；2.2 接近常见 FPS 手感（用户反馈"上升/下降过慢"）
@export var gravity_multiplier: float = 2.2
## 下落阶段额外重力倍率：让落地更干脆
@export var fall_gravity_multiplier: float = 1.15

@export_group("Look")
## 鼠标灵敏度（弧度/像素）
@export var mouse_sensitivity: float = 0.0025
## 俯仰角限制（度）
@export var pitch_limit_deg: float = 89.0

@export_group("Camera Feel")
@export var head: Node3D
@export var camera: Camera3D
## 基础 FOV（用户反馈视角偏大，75→70）
@export var base_fov: float = 70.0
## 冲刺时 FOV 增量（轻微拉伸，用户确认 75→82 幅度合适，按新基准等比例保留）
@export var sprint_fov_delta: float = 6.0
## FOV 过渡速度
@export var fov_lerp_speed: float = 8.0
## 落地镜头下沉：每 1 m/s 下落速度对应的下沉米数
@export var landing_dip_per_mps: float = 0.012
## 落地镜头下沉上限（米）
@export var landing_dip_max: float = 0.12
## 镜头回弹速度
@export var landing_recovery_speed: float = 12.0

## 是否处于冲刺状态（相机 FOV 等表现可读）
var is_sprinting: bool = false

var _jump_velocity: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _pitch: float = 0.0
var _dip_offset: float = 0.0
var _pre_move_velocity_y: float = 0.0
var _camera_base_y: float = 0.0
## 受击后的短暂无敌（秒）
var _invulnerable: float = 0.0


func _ready() -> void:
	add_to_group("player")
	# 由跳高反算起跳初速：v = sqrt(2 * g_eff * h)，g_eff 含重力倍率，保证跳高 1.2m 不变
	var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	_jump_velocity = sqrt(2.0 * gravity * gravity_multiplier * jump_height)
	if camera:
		camera.fov = base_fov
		_camera_base_y = camera.position.y
	if head:
		_pitch = head.rotation.x
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		# 高灵敏、无平滑：水平转身体，垂直转头部（相机挂在头部下）
		rotate_y(-motion.relative.x * mouse_sensitivity)
		_pitch = clampf(
			_pitch - motion.relative.y * mouse_sensitivity,
			deg_to_rad(-pitch_limit_deg),
			deg_to_rad(pitch_limit_deg)
		)
		if head:
			head.rotation.x = _pitch
	elif event.is_action_pressed("seed_cycle"):
		# Q：在已拥有的种子之间循环（HUD 实时显示）
		RunState.cycle_seed()
	elif event.is_action_pressed("ui_cancel"):
		# 临时开发用：M1 还没有 UI，按 ESC 切换鼠标捕获，方便离开窗口。
		# 自动售货机等 UI 接入后由 UI 接管鼠标可见性。
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	# 相机表现：冲刺 FOV + 落地回弹
	if camera:
		var target_fov := base_fov + (sprint_fov_delta if is_sprinting else 0.0)
		camera.fov = lerpf(camera.fov, target_fov, clampf(fov_lerp_speed * delta, 0.0, 1.0))
		_dip_offset = lerpf(_dip_offset, 0.0, clampf(landing_recovery_speed * delta, 0.0, 1.0))
		camera.position.y = _camera_base_y - _dip_offset


func _physics_process(delta: float) -> void:
	if _invulnerable > 0.0:
		_invulnerable = maxf(_invulnerable - delta, 0.0)
	var was_on_floor := is_on_floor()

	# coyote time：刚离开地面的一小段时间内仍允许起跳
	if was_on_floor:
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	# 跳跃缓冲：落地前提前按下跳跃也能生效
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)

	# 重力：上升按 gravity_multiplier，下落再乘 fall_gravity_multiplier（更干脆）
	if not was_on_floor:
		var gravity_scale := gravity_multiplier
		if velocity.y < 0.0:
			gravity_scale *= fall_gravity_multiplier
		velocity += get_gravity() * gravity_scale * delta

	# 水平移动（相对身体朝向；身体 yaw 由鼠标控制）
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	is_sprinting = Input.is_action_pressed("sprint") and input_dir.length() > 0.1
	var target_speed := walk_speed * (sprint_multiplier if is_sprinting else 1.0)
	velocity.x = direction.x * target_speed
	velocity.z = direction.z * target_speed

	# 起跳（缓冲窗口内且在地面/coyote 窗口内）
	if _jump_buffer_timer > 0.0 and (was_on_floor or _coyote_timer > 0.0):
		velocity.y = _jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0

	_pre_move_velocity_y = velocity.y
	move_and_slide()

	# 落地反馈：按下落速度给相机一个下沉脉冲，随后回弹
	if is_on_floor() and not was_on_floor:
		var fall_speed := maxf(-_pre_move_velocity_y, 0.0)
		_dip_offset = clampf(fall_speed * landing_dip_per_mps, 0.0, landing_dip_max)


## 受伤入口（怪物/测试调用）
func take_damage(amount: int, knockback: Vector3 = Vector3.ZERO) -> void:
	if amount <= 0 or _invulnerable > 0.0 or not RunState.run_active:
		return
	RunState.damage(amount)
	velocity.x += knockback.x
	velocity.z += knockback.z
	_invulnerable = 0.35
	Sfx.play_hurt()
	if RunState.hp <= 0:
		_on_death()


## 死亡（M5）：停表 + 暂停并显示失败结算，按 R 重开整局
func _on_death() -> void:
	RunState.run_active = false
	velocity = Vector3.ZERO
	var panel := get_tree().get_first_node_in_group("result_panel")
	if panel and panel.has_method("open_failure"):
		panel.call("open_failure")
