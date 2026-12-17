class_name Boss
extends CharacterBody3D
## 霸主南瓜（HP 3000，两阶段）：CHASE → TELEGRAPH → ACTIVE → EXPOSED → CHASE。

const MAX_HP := 3000
const PHASE_TWO_THRESHOLD := 1500
const MOVE_SPEED := 1.6
const CHARGE_SPEED := 15.0
const CHARGE_HIT_RADIUS := 2.4
const CHARGE_DAMAGE := 20
const CHARGE_KNOCKBACK := 8.0
const CHARGE_TELEGRAPH := 1.0
const CHARGE_ACTIVE := 0.7
const CHARGE_PLAYER_HEIGHT_SKIP := 1.8
const SPIKES_TELEGRAPH := 0.8
const SPIKES_ACTIVE := 0.05
const SPIKES_OFFSETS := [Vector3(0.0, 0.0, 0.0), Vector3(1.3, 0.0, 0.6), Vector3(-0.9, 0.0, 1.2)]
const SPIKES_HIT_RADIUS := 1.2
const SPIKES_VISUAL_RADIUS := 1.3
const SPIKES_DAMAGE := 15
const SPIKES_SURFACE_TOLERANCE := 0.25
const SPORES_TELEGRAPH := 0.8
const SPORES_ACTIVE := 0.05
const SPORE_COUNT := 5
const SPORE_FAN_STEP := 0.09
const QUAKE_TELEGRAPH := 3.0
const QUAKE_ACTIVE := 0.05
const QUAKE_JUMP_HEIGHT := 4.0
const QUAKE_SAFE_HEIGHT := 1.45
const QUAKE_DAMAGE := 50
const EXPOSE_TIME_PHASE1 := 3.0
const EXPOSE_TIME_PHASE2 := 1.8
const SHIFT_TIME := 1.0
const CHASE_TIME := 1.2
const PHASE1_ATTACKS := ["charge", "spikes"]
const PHASE2_ATTACKS := ["spikes", "spores", "quake"]
const SPIKES_WARNING := "地刺来袭 —— 离开红圈，跳跃无效！"
const QUAKE_WARNING := "霸主南瓜高高跃起 —— 登上高台躲避震地！"
const MODEL_PATH := "res://Assets/Models/Boss/Pumpkin/Pumpkin.glb"
const MODEL_HEIGHT := 2.6
const MODEL_BOTTOM_LOCAL := -1.6
const HIT_FLASH_TIME := 0.1
const HURT_TINT := Color(1.0, 0.5, 0.5)
const HURT_TINT_STRENGTH := 0.75
const PHASE_TWO_TINT_STRENGTH := 0.32
const EXPOSED_TINT_STRENGTH := 0.45

const PINK_RED := Color(1.0, 0.35, 0.45)
const EXPOSED_GOLD := Color(1.0, 0.82, 0.25)
const STATE_CHASE := "CHASE"
const STATE_TELEGRAPH := "TELEGRAPH"
const STATE_ACTIVE := "ACTIVE"
const STATE_EXPOSED := "EXPOSED"
const STATE_SHIFT := "SHIFT"
const STATE_DEAD := "DEAD"

var hp: int = MAX_HP
var max_hp: int = MAX_HP
var phase: int = 1
var state: String = STATE_CHASE
var state_timer: float = CHASE_TIME
var attack_kind: String = ""
var attack_index: int = 0
var plot_ref: Node3D = null
var _charge_dir: Vector3 = Vector3.FORWARD
var _charge_hit_done: bool = false
var _spike_points: Array[Vector3] = []
var _phase_two_summoned: bool = false
var _flash_timer: float = 0.0
var _visual_root: Node3D
var _model_holder: Node3D
var _tint_materials: Array[Dictionary] = []
var _fx_nodes: Array[Node3D] = []
var _spike_fields: Array[Node3D] = []


func _ready() -> void:
	add_to_group("boss")
	collision_layer = 1
	collision_mask = 1
	var shape_node := CollisionShape3D.new()
	shape_node.name = "CollisionShape3D"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 1.2
	capsule.height = 3.2
	shape_node.shape = capsule
	add_child(shape_node)
	_build_visual()
	state = STATE_CHASE
	state_timer = CHASE_TIME
	_update_model_tint()


func _build_visual() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "Visual"
	add_child(_visual_root)
	_model_holder = Node3D.new()
	_model_holder.name = "BossModel"
	_visual_root.add_child(_model_holder)
	var model := ModelUtil.create_model(_model_holder, MODEL_PATH, {
		"name": "PumpkinModel",
		"target_height": MODEL_HEIGHT,
		"yaw": 180.0,
		"bottom": true,
	})
	if model != null:
		model.position = Vector3(0.0, MODEL_BOTTOM_LOCAL, 0.0)
	else:
		var fallback := MeshInstance3D.new()
		fallback.name = "FallbackCapsule"
		var capsule_mesh := CapsuleMesh.new()
		capsule_mesh.radius = 1.2
		capsule_mesh.height = 3.2
		fallback.mesh = capsule_mesh
		fallback.material_override = ModelUtil.make_standard_material(Color(0.72, 0.14, 0.1))
		fallback.position = Vector3(0.0, 0.0, 0.0)
		_model_holder.add_child(fallback)
	_tint_materials = ModelUtil.collect_tint_materials(_model_holder)


func _physics_process(delta: float) -> void:
	if state == STATE_DEAD:
		return
	_flash_timer = maxf(0.0, _flash_timer - delta)
	var player := _get_player()
	match state:
		STATE_CHASE:
			_tick_chase(delta, player)
		STATE_TELEGRAPH:
			state_timer -= delta
			velocity = Vector3.ZERO
			if state_timer <= 0.0:
				_enter_active(player)
		STATE_ACTIVE:
			_tick_active(delta, player)
		STATE_EXPOSED:
			state_timer -= delta
			velocity = Vector3.ZERO
			if state_timer <= 0.0:
				_enter_chase()
		STATE_SHIFT:
			state_timer -= delta
			velocity = Vector3.ZERO
			if state_timer <= 0.0:
				_enter_chase()
	_update_visuals(delta)


func _tick_chase(delta: float, player: Node3D) -> void:
	state_timer -= delta
	if player == null:
		velocity = Vector3.ZERO
		return
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	if to_player.length() > 0.001:
		var dir := to_player.normalized()
		velocity = Vector3(dir.x * MOVE_SPEED, 0.0, dir.z * MOVE_SPEED)
		# 模型正面沿逻辑根 -Z（Pumpkin 在包装层转 180° 对齐）。
		rotation.y = atan2(-dir.x, -dir.z)
	else:
		velocity = Vector3.ZERO
	move_and_slide()
	if state_timer <= 0.0:
		_choose_next_attack(player)


func _tick_active(delta: float, player: Node3D) -> void:
	state_timer -= delta
	if attack_kind == "charge":
		velocity = Vector3(_charge_dir.x * CHARGE_SPEED, 0.0, _charge_dir.z * CHARGE_SPEED)
		move_and_slide()
		if player != null and not _charge_hit_done and player.global_position.y <= CHARGE_PLAYER_HEIGHT_SKIP:
			var delta_pos := player.global_position - global_position
			var horizontal := Vector2(delta_pos.x, delta_pos.z).length()
			if horizontal <= CHARGE_HIT_RADIUS:
				_charge_hit_done = true
				if player.has_method("take_damage"):
					player.call("take_damage", CHARGE_DAMAGE, _charge_dir * CHARGE_KNOCKBACK)
	else:
		velocity = Vector3.ZERO
	if state_timer <= 0.0:
		_enter_exposed()


func _choose_next_attack(player: Node3D) -> void:
	if player == null or state == STATE_DEAD:
		return
	_enter_chase()
	var sequence: Array = PHASE1_ATTACKS if phase == 1 else PHASE2_ATTACKS
	var kind := str(sequence[attack_index % sequence.size()])
	attack_index += 1
	_start_telegraph(kind)


func _telegraph_duration(kind: String) -> float:
	match kind:
		"charge":
			return CHARGE_TELEGRAPH
		"spikes":
			return SPIKES_TELEGRAPH
		"spores":
			return SPORES_TELEGRAPH
		"quake":
			return QUAKE_TELEGRAPH
	return 0.5


func _active_duration(kind: String) -> float:
	match kind:
		"charge":
			return CHARGE_ACTIVE
		"spikes":
			return SPIKES_ACTIVE
		"spores":
			return SPORES_ACTIVE
		"quake":
			return QUAKE_ACTIVE
	return 0.05


func _start_telegraph(kind: String) -> void:
	if state == STATE_DEAD:
		return
	if not ["charge", "spikes", "spores", "quake"].has(kind):
		return
	_clear_telegraph_fx()
	state = STATE_TELEGRAPH
	attack_kind = kind
	state_timer = _telegraph_duration(kind)
	velocity = Vector3.ZERO
	var player := _get_player()
	match kind:
		"charge":
			_charge_hit_done = false
			_charge_dir = _direction_to_player_horizontal(player)
			if _charge_dir.length() > 0.001:
				rotation.y = atan2(-_charge_dir.x, -_charge_dir.z)
		"spikes":
			_spike_points = _compute_spike_points(player)
			_create_spike_markers(_spike_points)
			_show_hud_warning(SPIKES_WARNING, SPIKES_TELEGRAPH)
		"spores":
			pass
		"quake":
			_create_quake_markers()
			_show_hud_warning(QUAKE_WARNING, QUAKE_TELEGRAPH)
	_visual_root.position.y = 0.0
	_update_model_tint()


func _enter_active(player: Node3D) -> void:
	if state == STATE_DEAD:
		return
	_clear_telegraph_fx()
	state = STATE_ACTIVE
	state_timer = _active_duration(attack_kind)
	velocity = Vector3.ZERO
	match attack_kind:
		"charge":
			Sfx.play_boss_charge()
			velocity = Vector3(_charge_dir.x * CHARGE_SPEED, 0.0, _charge_dir.z * CHARGE_SPEED)
		"spikes":
			Sfx.play_boss_spikes()
			_judge_spikes(player)
			_spawn_spike_field()
		"spores":
			Sfx.play_boss_spores()
			_spawn_spores(player)
		"quake":
			Sfx.play_boss_quake()
			_judge_quake(player)
	_update_model_tint()


func _enter_exposed() -> void:
	if state == STATE_DEAD:
		return
	state = STATE_EXPOSED
	state_timer = EXPOSE_TIME_PHASE1 if phase == 1 else EXPOSE_TIME_PHASE2
	velocity = Vector3.ZERO
	_visual_root.position.y = 0.0
	_clear_hud_warning()
	_toast("霸主南瓜核心暴露！伤害 ×3（%.1fs）" % state_timer)
	_update_model_tint()


func _enter_chase() -> void:
	if state == STATE_DEAD:
		return
	state = STATE_CHASE
	state_timer = CHASE_TIME
	attack_kind = ""
	_charge_hit_done = false
	_spike_points.clear()
	velocity = Vector3.ZERO
	_visual_root.position.y = 0.0
	_update_model_tint()


func _enter_phase_two() -> void:
	if phase != 1 or _phase_two_summoned or state == STATE_DEAD:
		return
	_phase_two_summoned = true
	phase = 2
	attack_index = 0
	attack_kind = ""
	_spike_points.clear()
	_charge_hit_done = false
	_clear_telegraph_fx()
	_clear_spores()
	state = STATE_SHIFT
	state_timer = SHIFT_TIME
	velocity = Vector3.ZERO
	_visual_root.position.y = 0.0
	_summon_phase_two_elites()
	_toast("霸主南瓜进入二阶段：召唤强化萝卜怪 + 地刺 + 孢子弹幕 + 震地！")
	_update_model_tint()


func _summon_phase_two_elites() -> void:
	var level := _get_level_controller()
	var offsets := [Vector3(-3.0, 1.0, 0.0), Vector3(3.0, 1.0, 0.0)]
	for offset in offsets:
		var typed_offset: Vector3 = offset
		var spawn_position: Vector3 = global_position + typed_offset
		if level != null and level.has_method("spawn_monster"):
			level.call("spawn_monster", "carrot_monster_elite", null, spawn_position, 200)
		else:
			var elite := Monster.new()
			elite.setup("carrot_monster_elite", null)
			get_parent().add_child(elite)
			elite.global_position = spawn_position


func take_damage(amount: int, _knockback: Vector3 = Vector3.ZERO) -> void:
	if state == STATE_DEAD or amount <= 0:
		return
	var final_damage := amount
	if state == STATE_EXPOSED:
		final_damage *= 3
	hp -= final_damage
	_flash_timer = HIT_FLASH_TIME
	_update_model_tint()
	if hp <= 0:
		hp = 0
		_die()
		return
	if phase == 1 and hp <= PHASE_TWO_THRESHOLD:
		_enter_phase_two()


func _die() -> void:
	if state == STATE_DEAD:
		return
	state = STATE_DEAD
	velocity = Vector3.ZERO
	_clear_telegraph_fx()
	_clear_spores()
	var death_position := global_position
	Sfx.play_kill_it()
	KillBurst.spawn_at(get_parent(), death_position + Vector3(-0.6, 0.5, 0.0))
	KillBurst.spawn_at(get_parent(), death_position + Vector3(0.6, 0.7, 0.0))
	var plot := plot_ref
	if plot != null and is_instance_valid(plot) and plot.has_method("on_boss_defeated"):
		plot.call("on_boss_defeated", death_position)
	# 核心落地射线必须忽略 Boss 自身的碰撞体：先结算再移出 boss 组。
	remove_from_group("boss")
	queue_free()


func _update_visuals(delta: float) -> void:
	if _visual_root == null:
		return
	var jump := 0.0
	if state == STATE_TELEGRAPH and attack_kind == "quake":
		var elapsed := clampf(QUAKE_TELEGRAPH - state_timer, 0.0, QUAKE_TELEGRAPH)
		if elapsed <= 1.0:
			jump = lerpf(0.0, QUAKE_JUMP_HEIGHT, elapsed / 1.0)
		elif elapsed <= 2.5:
			jump = QUAKE_JUMP_HEIGHT
		elif elapsed <= 3.0:
			jump = lerpf(QUAKE_JUMP_HEIGHT, 0.0, (elapsed - 2.5) / 0.5)
	_visual_root.position.y = jump
	var flash_scale := 1.0 + (0.04 * (_flash_timer / HIT_FLASH_TIME) if _flash_timer > 0.0 else 0.0)
	_visual_root.scale = Vector3.ONE * flash_scale
	_update_model_tint()


func _update_model_tint() -> void:
	var color := Color.WHITE
	var strength := 0.0
	if _flash_timer > 0.0:
		color = HURT_TINT
		strength = HURT_TINT_STRENGTH
	elif state == STATE_EXPOSED:
		color = EXPOSED_GOLD
		strength = EXPOSED_TINT_STRENGTH
	elif phase == 2:
		color = PINK_RED
		strength = PHASE_TWO_TINT_STRENGTH
	ModelUtil.apply_tint_materials(_tint_materials, color, strength)


# ---------------------------------------------------------------- 攻击判定与视觉

func _get_player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D


func _get_level_controller() -> Node:
	if get_tree() == null:
		return null
	return get_tree().get_first_node_in_group("level_controller")


func _direction_to_player_horizontal(player: Node3D) -> Vector3:
	if player == null:
		return -global_transform.basis.z
	var dir := player.global_position - global_position
	dir.y = 0.0
	if dir.length() < 0.001:
		return -global_transform.basis.z
	return dir.normalized()


func _surface_excludes() -> Array[RID]:
	var excludes: Array[RID] = []
	if self is CollisionObject3D:
		excludes.append((self as CollisionObject3D).get_rid())
	for player_node in get_tree().get_nodes_in_group("player"):
		if player_node is CollisionObject3D:
			excludes.append((player_node as CollisionObject3D).get_rid())
	for monster in get_tree().get_nodes_in_group("monsters"):
		if monster is CollisionObject3D:
			excludes.append((monster as CollisionObject3D).get_rid())
	return excludes


func _surface_height_at(x: float, z: float, excludes: Array[RID]) -> float:
	var space := get_world_3d().direct_space_state
	if space == null:
		return 0.0
	var query := PhysicsRayQueryParameters3D.create(Vector3(x, 20.0, z), Vector3(x, -5.0, z), 1, excludes)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return 0.0
	return float((hit["position"] as Vector3).y)


func _compute_spike_points(player: Node3D) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var base := player.global_position if player != null else global_position
	var excludes := _surface_excludes()
	for offset in SPIKES_OFFSETS:
		var typed_offset: Vector3 = offset
		var x: float = base.x + typed_offset.x
		var z: float = base.z + typed_offset.z
		points.append(Vector3(x, _surface_height_at(x, z, excludes), z))
	return points


func _judge_spikes(player: Node3D) -> void:
	if player == null:
		return
	var excludes := _surface_excludes()
	var foot_y := _surface_height_at(player.global_position.x, player.global_position.z, excludes)
	for point in _spike_points:
		var horizontal := Vector2(player.global_position.x - point.x, player.global_position.z - point.z).length()
		if horizontal <= SPIKES_HIT_RADIUS and absf(foot_y - point.y) <= SPIKES_SURFACE_TOLERANCE:
			if player.has_method("take_damage"):
				player.call("take_damage", SPIKES_DAMAGE)
			return


func _judge_quake(player: Node3D) -> void:
	if player == null:
		return
	var excludes := _surface_excludes()
	var foot_y := _surface_height_at(player.global_position.x, player.global_position.z, excludes)
	var safe := player is CharacterBody3D and (player as CharacterBody3D).is_on_floor() and foot_y >= QUAKE_SAFE_HEIGHT
	if not safe and player.has_method("take_damage"):
		player.call("take_damage", QUAKE_DAMAGE)


func _spawn_spores(player: Node3D) -> void:
	var origin := global_position + Vector3(0.0, 2.0, 0.0)
	var target := player.global_position + Vector3(0.0, 0.9, 0.0) if player != null else origin + Vector3(0, -2, -5)
	var base_dir := target - origin
	if base_dir.length() < 0.001:
		base_dir = -global_transform.basis.z
	base_dir = base_dir.normalized()
	for index in range(SPORE_COUNT):
		var angle := float(index - 2) * SPORE_FAN_STEP
		var dir := base_dir.rotated(Vector3.UP, angle)
		var spore := SporeProjectile.new()
		get_parent().add_child(spore)
		spore.setup(origin, dir)


func _spawn_spike_field() -> void:
	if _spike_points.is_empty():
		return
	var field := SpikeField.spawn_at(get_parent(), _spike_points)
	field.add_to_group("boss_fx")
	_spike_fields.append(field)


func _clear_spores() -> void:
	if get_tree() == null:
		return
	for node in get_tree().get_nodes_in_group("spores"):
		if node != null and is_instance_valid(node):
			node.queue_free()


# ---------------------------------------------------------------- 预警视觉 / HUD

func _track_fx(node: Node3D) -> void:
	node.add_to_group("boss_fx")
	_fx_nodes.append(node)


func _make_disc(position_value: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var marker := MeshInstance3D.new()
	marker.name = "SpikeMarker"
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.02
	mesh.radial_segments = 28
	marker.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color, 0.55)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.2
	marker.material_override = material
	marker.position = position_value + Vector3(0.0, 0.045, 0.0)
	get_parent().add_child(marker)
	return marker


func _create_spike_markers(points: Array[Vector3]) -> void:
	for point in points:
		var marker := _make_disc(point, SPIKES_VISUAL_RADIUS, Color(1.0, 0.15, 0.12))
		_track_fx(marker)


func _make_plane_marker(center: Vector3, size: float, color: Color) -> MeshInstance3D:
	var marker := MeshInstance3D.new()
	marker.name = "QuakeMarker"
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(size, size)
	marker.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color, 0.42)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.8
	marker.material_override = material
	marker.position = center
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(marker)
	return marker


func _create_quake_markers() -> void:
	# 全地面红区 + 高台绿区（安全高度 ≥1.45m）。
	var red := _make_plane_marker(Vector3(0.0, 0.085, 0.0), 30.0, Color(1.0, 0.12, 0.12))
	_track_fx(red)
	for platform_z in [-8.0, 8.0]:
		var green := _make_plane_marker(Vector3(5.0, 1.53, platform_z), 2.9, Color(0.15, 1.0, 0.25))
		_track_fx(green)


func _clear_telegraph_fx() -> void:
	for node in _fx_nodes:
		if node != null and is_instance_valid(node):
			node.queue_free()
	_fx_nodes.clear()
	for node in _spike_fields:
		if node != null and is_instance_valid(node):
			node.queue_free()
	_spike_fields.clear()
	_clear_hud_warning()


func _show_hud_warning(text: String, duration: float) -> void:
	if get_tree() == null:
		return
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("show_boss_warning"):
		hud.call("show_boss_warning", text, duration)


func _clear_hud_warning() -> void:
	if get_tree() == null:
		return
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("clear_boss_warning"):
		hud.call("clear_boss_warning")


func _toast(text: String) -> void:
	if text.is_empty() or get_tree() == null:
		return
	var level := _get_level_controller()
	if level != null and level.has_method("toast"):
		level.call("toast", text)
		return
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("toast"):
		hud.call("toast", text)


# ---------------------------------------------------------------- 调试接口

func debug_show_telegraph(kind: String) -> void:
	_start_telegraph(kind)


func debug_enter_phase_two() -> void:
	_enter_phase_two()


# ---------------------------------------------------------------- 快照

func capture_snapshot() -> Dictionary:
	var points: Array = []
	for point in _spike_points:
		points.append([point.x, point.y, point.z])
	return {
		"hp": hp,
		"max_hp": max_hp,
		"phase": phase,
		"state": state,
		"state_timer": state_timer,
		"attack_kind": attack_kind,
		"attack_index": attack_index,
		"charge_dir": [_charge_dir.x, _charge_dir.y, _charge_dir.z],
		"charge_hit_done": _charge_hit_done,
		"spike_points": points,
		"phase_two_summoned": _phase_two_summoned,
		"pos": [global_position.x, global_position.y, global_position.z],
		"yaw": rotation.y,
	}


func restore_snapshot(data: Dictionary) -> void:
	hp = clampi(int(data.get("hp", MAX_HP)), 0, MAX_HP)
	max_hp = maxi(1, int(data.get("max_hp", MAX_HP)))
	phase = 2 if int(data.get("phase", 1)) >= 2 else 1
	state = str(data.get("state", STATE_CHASE))
	state_timer = maxf(0.0, float(data.get("state_timer", CHASE_TIME)))
	attack_kind = str(data.get("attack_kind", ""))
	attack_index = maxi(0, int(data.get("attack_index", 0)))
	_phase_two_summoned = bool(data.get("phase_two_summoned", false))
	_charge_hit_done = bool(data.get("charge_hit_done", false))
	var dir_data: Variant = data.get("charge_dir", null)
	if dir_data is Array and (dir_data as Array).size() == 3:
		_charge_dir = Vector3(float(dir_data[0]), float(dir_data[1]), float(dir_data[2]))
	_spike_points.clear()
	var points_data: Variant = data.get("spike_points", [])
	if points_data is Array:
		for entry in points_data:
			if entry is Array and (entry as Array).size() == 3:
				_spike_points.append(Vector3(float(entry[0]), float(entry[1]), float(entry[2])))
	var pos_data: Variant = data.get("pos", null)
	if pos_data is Array and (pos_data as Array).size() == 3:
		global_position = Vector3(float(pos_data[0]), float(pos_data[1]), float(pos_data[2]))
	rotation.y = float(data.get("yaw", 0.0))
	_visual_root.position.y = 0.0
	_visual_root.scale = Vector3.ONE
	_flash_timer = 0.0
	_clear_telegraph_fx()
	# 重建当前逻辑状态对应的预警视觉（不触发伤害、不重复召唤）。
	if state == STATE_TELEGRAPH:
		match attack_kind:
			"spikes":
				_create_spike_markers(_spike_points)
				_show_hud_warning(SPIKES_WARNING, maxf(state_timer, 0.05))
			"quake":
				_create_quake_markers()
				_show_hud_warning(QUAKE_WARNING, maxf(state_timer, 0.05))
	elif state == STATE_ACTIVE:
		if attack_kind == "spikes" and not _spike_points.is_empty():
			_spawn_spike_field()
	_update_model_tint()
