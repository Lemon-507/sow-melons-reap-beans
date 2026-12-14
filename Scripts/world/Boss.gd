extends CharacterBody3D
## BOSS 两阶段战斗（M4-S2，MVP_SPEC §9）
##
## 一阶段（HP 100%~50%）：冲撞（1s 红线预警 → 直线冲撞）/ 藤蔓拍地（脚下 3m 圆形 AoE）；
##   每次攻击结束后核心暴露 3s，暴露期间受击 ×3。
## 二阶段（HP ≤ 50%）：召唤 2 只萝卜怪 / 孢子弹幕（慢速直线弹）/ 地刺（跳跃躲）；
##   每次攻击后核心暴露 1.8s。
## 红线：初始手枪也能打赢——所有招式都有预警与躲避方式，装备只影响速度（M5 验证）。
##
## 分层（D-008）：本脚本只做逻辑（状态机/伤害/召唤），视觉在 Scenes/Props/Visual/BossVisual.tscn，
## 通过信号经 VisualController 驱动（M3 包装壳：占位胶囊 + 颜色状态 + 贴地预警 + 死亡粒子；
## M4 替换 Model 下的占位模型为正式 BOSS 美术即可，逻辑零改动）。

const MONSTER_SCENE := preload("res://Scenes/Props/Monster.tscn")
const SPORE_SCENE := preload("res://Scenes/Props/SporeProjectile.tscn")

const MAX_HP := 3000
## 暴露破绽期伤害倍率（D-021 教程文案动态引用；行为不变）
const EXPOSED_DAMAGE_MULTIPLIER := 3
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

## 逻辑 → 视觉层事件（D-008）
signal phase_changed(phase: int)
signal exposed_changed(exposed: bool)
signal hurt(amount: int, hp_left: int)
signal died()
signal telegraph_requested(kind: String, charge_dir: Vector3, target_pos: Vector3)
signal telegraph_cleared()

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


func setup(plot_node: Node) -> void:
	plot = plot_node
	hp = MAX_HP
	phase = 1


func _ready() -> void:
	add_to_group("boss")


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
				exposed_changed.emit(false)


func _begin_telegraph() -> void:
	var attacks := ATTACKS_P1 if phase == 1 else ATTACKS_P2
	_pending = attacks[_attack_index % attacks.size()]
	_attack_index += 1
	_state = State.TELEGRAPH
	_timer = float(TELEGRAPH_TIME[_pending])
	_hit_done = false
	telegraph_cleared.emit()
	if _player:
		_target_pos = _player.global_position
		var to_player := _player.global_position - global_position
		to_player.y = 0.0
		if to_player.length() > 0.05:
			_charge_dir = to_player.normalized()
	telegraph_requested.emit(_pending, _charge_dir, _target_pos)


func _begin_active() -> void:
	_state = State.ACTIVE
	_timer = float(ACTIVE_TIME[_pending])
	telegraph_cleared.emit()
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
	telegraph_cleared.emit()
	exposed_changed.emit(true)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_toast"):
		hud.call("show_toast", "霸主南瓜核心暴露！伤害 ×3（%.1fs）" % _timer)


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
	var final_damage := amount * EXPOSED_DAMAGE_MULTIPLIER if _is_exposed else amount
	hp = maxi(hp - final_damage, 0)
	hurt.emit(final_damage, hp)
	if phase == 1 and hp <= int(MAX_HP * PHASE_TWO_RATIO):
		_enter_phase_two()
	if hp <= 0:
		_die()


func _enter_phase_two() -> void:
	phase = 2
	phase_changed.emit(phase)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_toast"):
		hud.call("show_toast", "霸主南瓜进入二阶段：召唤萝卜怪 + 孢子弹幕 + 地刺！")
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
			beast.call("setup", "carrot_monster", 30, null)


func _die() -> void:
	_is_exposed = false
	telegraph_cleared.emit()
	died.emit()
	if plot and plot.has_method("on_boss_defeated"):
		plot.call("on_boss_defeated")
	queue_free()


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
	telegraph_requested.emit(kind, _charge_dir, _target_pos)
	_state = State.TELEGRAPH
	_timer = 9999.0


## 截图用：强制进入二阶段（会召唤萝卜怪）
func debug_enter_phase_two() -> void:
	if phase == 1:
		_enter_phase_two()
