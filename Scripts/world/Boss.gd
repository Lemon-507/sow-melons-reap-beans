extends CharacterBody3D
## BOSS 两阶段战斗（M4-S2，MVP_SPEC §9）
##
## 一阶段（HP 100%~50%）：冲撞（1s 红线预警 → 直线冲撞）/ 藤蔓拍地（脚下 3m 圆形 AoE）；
##   每次攻击结束后核心暴露 3s，暴露期间受击 ×3。
## 二阶段（HP ≤ 50%）：召唤 2 只豆怪 / 孢子弹幕（慢速直线弹）/ 地刺（跳跃躲）；
##   每次攻击后核心暴露 1.8s。
## 红线：初始手枪也能打赢——所有招式都有预警与躲避方式，装备只影响速度（M5 验证）。

const MONSTER_SCENE := preload("res://Scenes/Props/Monster.tscn")
const SPORE_SCENE := preload("res://Scenes/Props/SporeProjectile.tscn")

const MAX_HP := 3000
const PHASE_TWO_RATIO := 0.5
const SPEED := 1.6
const CHARGE_SPEED := 15.0
const CHARGE_RANGE_HIT := 2.4
const PHASE_ONE_EXPOSE := 3.0
const PHASE_TWO_EXPOSE := 1.8
const CHASE_TIME := 1.2

const ATTACKS_P1: Array[String] = ["charge", "slam"]
const ATTACKS_P2: Array[String] = ["spores", "spikes"]
const TELEGRAPH_TIME := {"charge": 1.0, "slam": 0.8, "spores": 0.8, "spikes": 0.8}
const ACTIVE_TIME := {"charge": 0.7, "slam": 0.1, "spores": 0.1, "spikes": 0.1}

const BASE_COLOR := Color(0.6, 0.15, 0.15, 1)
const PHASE_TWO_COLOR := Color(0.75, 0.2, 0.45, 1)
const HURT_COLOR := Color(1.0, 0.5, 0.5, 1)
const EXPOSED_COLOR := Color(1.0, 0.7, 0.15, 1)

enum State { CHASE, TELEGRAPH, ACTIVE, EXPOSED }

var hp: int = MAX_HP
var phase: int = 1
var plot: Node = null

var _state: State = State.CHASE
var _timer: float = CHASE_TIME
var _attack_index: int = 0
var _pending: String = ""
var _target_pos: Vector3 = Vector3.ZERO
var _charge_dir: Vector3 = Vector3.ZERO
var _hit_done: bool = false
var _is_exposed: bool = false
var _summoned_phase_two: bool = false

var _player: Node3D = null
var _hurt_timer: float = 0.0
var _material: StandardMaterial3D = null
var _mesh: MeshInstance3D = null
var _line_visual: MeshInstance3D = null
var _circle_visuals: Array[MeshInstance3D] = []
var _circle_mesh: CylinderMesh = null


func setup(plot_node: Node) -> void:
	plot = plot_node
	hp = MAX_HP
	phase = 1


func _ready() -> void:
	add_to_group("boss")
	_mesh = get_node_or_null("Mesh") as MeshInstance3D
	if _mesh and _mesh.material_override is StandardMaterial3D:
		_material = _mesh.material_override
	_create_visuals()


func get_hp() -> int:
	return hp


func get_max_hp() -> int:
	return MAX_HP


func get_phase() -> int:
	return phase


func is_exposed() -> bool:
	return _is_exposed


func get_exposure_duration() -> float:
	if _is_exposed:
		return _timer
	return PHASE_ONE_EXPOSE if phase == 1 else PHASE_TWO_EXPOSE


func get_state_name() -> String:
	return ["CHASE", "TELEGRAPH", "ACTIVE", "EXPOSED"][_state]


func _physics_process(delta: float) -> void:
	_update_state(delta)
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


## 测试用：只推进状态机/伤害判定，不跑物理（headless 同步测试）
func debug_step(delta: float) -> void:
	_update_state(delta)
	if _state == State.ACTIVE and _pending == "charge":
		global_position += _charge_dir * CHARGE_SPEED * delta


func _update_state(delta: float) -> void:
	_update_hurt_flash(delta)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D

	match _state:
		State.CHASE:
			velocity.x = 0.0
			velocity.z = 0.0
			if _player:
				var to_player := _player.global_position - global_position
				to_player.y = 0.0
				if to_player.length() > 0.05:
					var direction := to_player.normalized()
					velocity.x = direction.x * SPEED
					velocity.z = direction.z * SPEED
					rotation.y = atan2(-direction.x, -direction.z)
			_timer -= delta
			if _timer <= 0.0:
				_begin_telegraph()
		State.TELEGRAPH:
			velocity.x = 0.0
			velocity.z = 0.0
			_timer -= delta
			if _timer <= 0.0:
				_begin_active()
		State.ACTIVE:
			if _pending == "charge":
				velocity.x = _charge_dir.x * CHARGE_SPEED
				velocity.z = _charge_dir.z * CHARGE_SPEED
				_charge_hit_check()
			else:
				velocity.x = 0.0
				velocity.z = 0.0
			_timer -= delta
			if _timer <= 0.0:
				_begin_exposed()
		State.EXPOSED:
			velocity.x = 0.0
			velocity.z = 0.0
			_timer -= delta
			if _timer <= 0.0:
				_is_exposed = false
				_state = State.CHASE
				_timer = CHASE_TIME
				_restore_color()


func _begin_telegraph() -> void:
	var attacks := ATTACKS_P1 if phase == 1 else ATTACKS_P2
	_pending = attacks[_attack_index % attacks.size()]
	_attack_index += 1
	_state = State.TELEGRAPH
	_timer = float(TELEGRAPH_TIME[_pending])
	_hit_done = false
	_hide_visuals()
	if _player:
		_target_pos = _player.global_position
		var to_player := _player.global_position - global_position
		to_player.y = 0.0
		if to_player.length() > 0.05:
			_charge_dir = to_player.normalized()
	_show_telegraph()


func _begin_active() -> void:
	_state = State.ACTIVE
	_timer = float(ACTIVE_TIME[_pending])
	_hide_visuals()
	match _pending:
		"slam":
			_slam_damage()
		"spores":
			_spawn_spores()
		"spikes":
			_spike_damage()


func _begin_exposed() -> void:
	_state = State.EXPOSED
	_is_exposed = true
	_timer = PHASE_ONE_EXPOSE if phase == 1 else PHASE_TWO_EXPOSE
	_hide_visuals()
	if _material:
		_material.albedo_color = EXPOSED_COLOR
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_toast"):
		hud.call("show_toast", "BOSS 核心暴露！伤害 ×3（%.1fs）" % _timer)


func _charge_hit_check() -> void:
	if _hit_done or _player == null:
		return
	# 站在 1.5m 高台上（离地 > 1.2m）可躲冲撞
	if _player.global_position.y > 1.8:
		return
	var flat := _player.global_position - global_position
	flat.y = 0.0
	if flat.length() <= CHARGE_RANGE_HIT:
		_hit_done = true
		if _player.has_method("take_damage"):
			_player.call("take_damage", 20, _charge_dir * 8.0)


func _slam_damage() -> void:
	if _player == null:
		return
	var flat := _player.global_position - _target_pos
	flat.y = 0.0
	var airborne_height := _player.global_position.y - _target_pos.y
	if flat.length() <= 3.0 and airborne_height <= 0.5:
		if _player.has_method("take_damage"):
			_player.call("take_damage", 20, Vector3.ZERO)


func _spawn_spores() -> void:
	if _player == null:
		return
	var parent := get_parent()
	if parent == null:
		return
	var base_dir := (_player.global_position + Vector3(0, 0.9, 0) - (global_position + Vector3(0, 2.0, 0))).normalized()
	for index in range(5):
		var spore := SPORE_SCENE.instantiate()
		parent.add_child(spore)
		spore.global_position = global_position + Vector3(0, 2.0, 0)
		var spread := (index - 2) * 0.09
		var direction := base_dir.rotated(Vector3.UP, spread)
		spore.call("setup", direction)


func _spike_damage() -> void:
	if _player == null:
		return
	var airborne_height := _player.global_position.y - 0.9
	if airborne_height > 0.5:
		return
	for offset in _spike_offsets():
		var offset_vec: Vector3 = offset
		var spike_point := _target_pos + offset_vec
		var flat := _player.global_position - spike_point
		flat.y = 0.0
		if flat.length() <= 1.2:
			if _player.has_method("take_damage"):
				_player.call("take_damage", 15, Vector3.ZERO)
			return


func _spike_offsets() -> Array:
	return [Vector3(0, 0, 0), Vector3(1.3, 0, 0.6), Vector3(-0.9, 0, 1.2)]


## 武器伤害入口；暴露窗口内 ×3（MVP_SPEC §9）
func take_damage(amount: int, _is_weak_point: bool = false) -> void:
	if hp <= 0 or amount <= 0:
		return
	var final_damage := amount * 3 if _is_exposed else amount
	hp = maxi(hp - final_damage, 0)
	if _material and not _is_exposed:
		_material.albedo_color = HURT_COLOR
		_hurt_timer = 0.1
	if phase == 1 and hp <= int(MAX_HP * PHASE_TWO_RATIO):
		_enter_phase_two()
	if hp <= 0:
		_die()


func _enter_phase_two() -> void:
	phase = 2
	_restore_color()
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_toast"):
		hud.call("show_toast", "BOSS 进入二阶段：召唤豆怪 + 孢子弹幕 + 地刺！")
	if _summoned_phase_two:
		return
	_summoned_phase_two = true
	var parent := get_parent()
	if parent:
		for offset in [Vector3(3, 0, 0), Vector3(-3, 0, 0)]:
			var offset_vec: Vector3 = offset
			var beast := MONSTER_SCENE.instantiate()
			parent.add_child(beast)
			beast.global_position = global_position + offset_vec + Vector3(0, 1.0, 0)
			beast.call("setup", "bean_monster", 30, null)


func _die() -> void:
	_is_exposed = false
	_hide_visuals()
	if plot and plot.has_method("on_boss_defeated"):
		plot.call("on_boss_defeated")
	queue_free()


func _update_hurt_flash(delta: float) -> void:
	if _hurt_timer <= 0.0:
		return
	_hurt_timer = maxf(_hurt_timer - delta, 0.0)
	if _hurt_timer <= 0.0:
		_restore_color()


func _restore_color() -> void:
	if _material == null:
		return
	if _is_exposed:
		_material.albedo_color = EXPOSED_COLOR
	elif phase == 2:
		_material.albedo_color = PHASE_TWO_COLOR
	else:
		_material.albedo_color = BASE_COLOR


# ---------------------------------------------------------------- 预警视觉
func _create_visuals() -> void:
	var line_material := StandardMaterial3D.new()
	line_material.albedo_color = Color(1, 0.15, 0.1, 0.55)
	line_material.emission_enabled = true
	line_material.emission = Color(1, 0.1, 0.05, 1)
	line_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var line_mesh := BoxMesh.new()
	line_mesh.size = Vector3(0.6, 0.05, 16)
	line_mesh.material = line_material
	_line_visual = MeshInstance3D.new()
	_line_visual.mesh = line_mesh
	_line_visual.top_level = true
	_line_visual.visible = false
	add_child(_line_visual)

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
		_circle_visuals.append(circle)


func _show_telegraph() -> void:
	match _pending:
		"charge":
			_line_visual.visible = true
			# 红线贴地绘制（用 x/z 跟随 boss，Y 固定 0.06，避免从摄像机高度穿过）
			_line_visual.global_position = Vector3(
				global_position.x + _charge_dir.x * 8.0,
				0.06,
				global_position.z + _charge_dir.z * 8.0
			)
			_line_visual.rotation.y = atan2(-_charge_dir.x, -_charge_dir.z)
		"slam":
			_show_circle(0, Vector3(_target_pos.x, 0.0, _target_pos.z), 3.0)
		"spikes":
			var offsets := _spike_offsets()
			for index in range(mini(offsets.size(), _circle_visuals.size())):
				var offset_vec: Vector3 = offsets[index]
				var point := _target_pos + offset_vec
				_show_circle(index, Vector3(point.x, 0.0, point.z), 1.3)


func _show_circle(index: int, world_pos: Vector3, radius: float) -> void:
	if index < 0 or index >= _circle_visuals.size():
		return
	var circle := _circle_visuals[index]
	circle.visible = true
	circle.global_position = world_pos + Vector3(0, 0.03, 0)
	circle.scale = Vector3(radius, 1.0, radius)


func _hide_visuals() -> void:
	_line_visual.visible = false
	for circle in _circle_visuals:
		circle.visible = false


# ---------------------------------------------------------------- 调试/截图
## 截图用：只显示某招式的预警范围（不进入战斗状态）
func debug_show_telegraph(kind: String) -> void:
	_pending = kind
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player:
		_target_pos = _player.global_position
		var to_player := _player.global_position - global_position
		to_player.y = 0.0
		if to_player.length() > 0.05:
			_charge_dir = to_player.normalized()
	_show_telegraph()
	_state = State.TELEGRAPH
	_timer = 9999.0


## 截图用：强制进入二阶段（会召唤豆怪）
func debug_enter_phase_two() -> void:
	if phase == 1:
		_enter_phase_two()
