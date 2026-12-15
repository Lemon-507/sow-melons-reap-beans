extends CharacterBody3D
## BOSS 两阶段战斗（M4-S2；D-030 招式中度重做，用户拍板 2026-12-15）
##
## 一阶段（HP 100%~50%）：冲撞 ↔ 地刺（ATTACKS_P1）；每招后核心暴露 3.0s，再追击 1.2s。
##   冲撞：1.0s 红线预警 → 15m/s 直线冲撞（2.4m 命中、20 伤害；站在 y>1.8 可躲）。
##   地刺：0.8s 红圈预警（3 个表面点、红圈 1.3m）→ 落点 1.2m 内、同表面 15 伤害；
##         点表面由向下射线解析，可生成在高台/台阶/掩体上；跳跃不免疫；只要求水平走出红圈。
## 二阶段（HP ≤ 50%）：转阶段中断当前招式/预警 → 1.0s SHIFT 空档（无攻击/无位移/可被普通伤害）→
##   追击 1.2s → 固定循环 地刺 → 孢子弹幕 → 震地（ATTACKS_P2），每招后核心暴露 1.8s；
##   转阶段仅一次召唤 2 只强化萝卜怪（carrot_monster_elite，HP 200；挂 Boss 父节点，无地块/无掉落）。
##   孢子弹幕：0.8s 扇面前摇 → 5 发、7.5m/s、10 伤害、寿命 3.5s（SporeProjectile）。
##   震地：3.0s 预警（HUD 屏幕中间字幕 3.0s + 全地面红区），Boss 根节点（碰撞/视觉一起）跳起 4m 后砸回；
##         落地瞬间只结算玩家：站在两座高台顶面（is_on_floor 且脚下表面 ≥1.5-0.05）安全，否则 50 伤害；
##         跳起期间无额外无敌、可被伤害；不伤害强化萝卜怪；沿用玩家 0.35s 无敌帧。
## 红线：初始手枪也能打赢——所有招式都有预警与躲避方式（M5 验证）。
##
## 分层（D-008）：本脚本只做逻辑（状态机/伤害/召唤），视觉在 Scenes/Props/Visual/BossVisual.tscn，
## 通过信号经 VisualController 驱动；D-030 新增信号 spikes_telegraph(points) / spikes_emerged(points)，
## 红圈/Antler 地刺/孢子扇形/全地面红区/高台安全标记全部由 BossVisual 处理（逻辑不直接操作视觉节点）。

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
## D-030：转阶段空档（无攻击/无位移/无重力角力；可被普通伤害）
const PHASE_SHIFT_TIME := 1.0
## D-030：二阶段震地（跳跃高度 = 根节点相对地面抬升；落地伤害；预警字幕逐字）
const QUAKE_JUMP_HEIGHT := 4.0
const QUAKE_DAMAGE := 50
const QUAKE_WARNING_TEXT := "霸主南瓜高高跃起 —— 登上高台躲避震地！"
## D-030：震地安全高度阈值（= 高台顶面 1.5m - 0.05 容差）
const QUAKE_SAFE_HEIGHT := 1.5 - 0.05
## D-030：震地跳跃时间轴（相对预警 3.0s：0→1.0s 起跳、1.0→2.5s 滞空、2.5→3.0s 砸回地面）
const QUAKE_RISE_TIME := 1.0
const QUAKE_HANG_END_TIME := 2.5
## D-030：地刺（一二阶段共用）
const SPIKE_OFFSETS := [Vector3(0, 0, 0), Vector3(1.3, 0, 0.6), Vector3(-0.9, 0, 1.2)]
const SPIKE_HIT_RADIUS := 1.2
const SPIKE_DAMAGE := 15
## 同层容差：玩家当前脚下表面与刺点表面高度差 ≤ 0.25m 才命中（不同层安全）
const SPIKE_SURFACE_TOLERANCE := 0.25
## 地刺 HUD 屏幕中间字幕（用户只逐字规定震地字幕；地刺为执行会话补充的短提示）
const SPIKE_WARNING_TEXT := "地刺来袭 —— 离开红圈，跳跃无效！"
## 调试 --boss-telegraph 的屏幕字幕保持时长（探针截图用，不实际进入战斗）
const DEBUG_WARNING_TIME := 9999.0
## 二阶段 toast（D-030 逐字；旧文案废弃）
const PHASE_TWO_TOAST := "霸主南瓜进入二阶段：召唤强化萝卜怪 + 地刺 + 孢子弹幕 + 震地！"
## 二阶段召唤的强化萝卜怪（沿用 D-019 数值：HP 200 / 伤害 20 / 冷却 1.0s / 移速 2.6 / 近战 1.5m）
const PHASE_TWO_MONSTER_KIND := "carrot_monster_elite"
const PHASE_TWO_MONSTER_HP := 200
const PHASE_TWO_SUMMON_OFFSETS := [Vector3(3, 1.0, 0), Vector3(-3, 1.0, 0)]

## D-030 招式表/时序（名称固定，测试读取）
const ATTACKS_P1: Array[String] = ["charge", "spikes"]
const ATTACKS_P2: Array[String] = ["spikes", "spores", "quake"]
const TELEGRAPH_TIME := {"charge": 1.0, "spikes": 0.8, "spores": 0.8, "quake": 3.0}
const ACTIVE_TIME := {"charge": 0.7, "spikes": 0.1, "spores": 0.1, "quake": 0.1}

## 逻辑 → 视觉层事件（D-008）
signal phase_changed(phase: int)
signal exposed_changed(exposed: bool)
signal hurt(amount: int, hp_left: int)
signal died()
signal telegraph_requested(kind: String, charge_dir: Vector3, target_pos: Vector3)
signal telegraph_cleared()
## D-030：地刺预警（各点表面坐标）与破土冒出（ACTIVE 开始、结算伤害同时）
signal spikes_telegraph(points: Array)
signal spikes_emerged(points: Array)

enum State { CHASE, TELEGRAPH, ACTIVE, EXPOSED, SHIFT }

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
## D-030：地刺表面点（x, 表面 y, z）与震地状态
var _spike_points: Array[Vector3] = []
var _quake_ground_y: float = 0.0
var _quake_elapsed: float = 0.0
var _debug_telegraph: bool = false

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
	return ["CHASE", "TELEGRAPH", "ACTIVE", "EXPOSED", "SHIFT"][_state]


## 当前招式（空串表示未在招式/预警中；测试与调试只读）
func get_pending_attack() -> String:
	return _pending


## 地刺各表面点（测试与调试只读副本）
func get_spike_points() -> Array[Vector3]:
	return _spike_points.duplicate()


func _physics_process(delta: float) -> void:
	_update_state(delta)
	if _is_quake_airborne():
		# 震地跳跃由 _update_state 直接驱动根节点（碰撞/视觉一起升降），跳过常规重力与水平移动
		return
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
			if _pending == "quake" and not _debug_telegraph:
				_quake_elapsed += delta
				global_position.y = _quake_ground_y + _quake_jump_height(_quake_elapsed)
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
		State.SHIFT:
			# D-030：转阶段 1.0s 空档——无攻击、无位移；结束后先追击 1.2s 再从 ATTACKS_P2[0] 起手
			velocity.x = 0.0
			velocity.z = 0.0
			_timer -= delta
			if _timer <= 0.0:
				_state = State.CHASE
				_timer = CHASE_TIME


func _begin_telegraph() -> void:
	var attacks := ATTACKS_P1 if phase == 1 else ATTACKS_P2
	_pending = attacks[_attack_index % attacks.size()]
	_attack_index += 1
	_state = State.TELEGRAPH
	_timer = float(TELEGRAPH_TIME[_pending])
	_hit_done = false
	_debug_telegraph = false
	## 攻击开始前清掉旧 HUD 警告；清空上一招的预警视觉
	_clear_hud_warning()
	telegraph_cleared.emit()
	_spike_points.clear()
	_target_pos = global_position
	if _player:
		_target_pos = _player.global_position
		var to_player := _player.global_position - global_position
		to_player.y = 0.0
		if to_player.length() > 0.05:
			_charge_dir = to_player.normalized()
	match _pending:
		"spikes":
			_spike_points = _compute_spike_points(_target_pos)
			spikes_telegraph.emit(_spike_points)
			_show_hud_warning(SPIKE_WARNING_TEXT, float(TELEGRAPH_TIME["spikes"]))
		"quake":
			_quake_ground_y = global_position.y
			_quake_elapsed = 0.0
			_show_hud_warning(QUAKE_WARNING_TEXT, float(TELEGRAPH_TIME["quake"]))
	telegraph_requested.emit(_pending, _charge_dir, _target_pos)


func _begin_active() -> void:
	_debug_telegraph = false
	_state = State.ACTIVE
	_timer = float(ACTIVE_TIME[_pending])
	if _pending == "quake":
		# 落地瞬间：根节点 y 精确恢复地面值（碰撞/视觉一起回到地面）
		global_position.y = _quake_ground_y
		velocity = Vector3.ZERO
		_quake_elapsed = float(TELEGRAPH_TIME["quake"])
	telegraph_cleared.emit()
	_clear_hud_warning()
	match _pending:
		"spores":
			_spawn_spores()
		"spikes":
			_spike_damage()
		"quake":
			_quake_damage()


func _begin_exposed() -> void:
	_state = State.EXPOSED
	_is_exposed = true
	_timer = PHASE_ONE_EXPOSE if phase == 1 else PHASE_TWO_EXPOSE
	telegraph_cleared.emit()
	_clear_hud_warning()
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


# ================================================================ D-030 地刺（一二阶段共用）

## 地刺 3 个表面点：目标点（玩家预警瞬间 x/z）+ 固定偏移；每点分别用射线解析脚下表面高度
func _compute_spike_points(target: Vector3) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for offset in SPIKE_OFFSETS:
		var offset_vec: Vector3 = offset
		var x := target.x + offset_vec.x
		var z := target.z + offset_vec.z
		points.append(Vector3(x, _floor_height_at(x, z), z))
	return points


## 玩家当前表面高度（腾空不影响该值：跳跃不免疫；也用于震地安全判定）
func _floor_height_at(x: float, z: float) -> float:
	if not is_inside_tree():
		return 0.0
	var world := get_world_3d()
	if world == null:
		return 0.0
	var space := world.direct_space_state
	if space == null:
		return 0.0
	var query := PhysicsRayQueryParameters3D.create(Vector3(x, 20.0, z), Vector3(x, -5.0, z))
	query.collision_mask = 1
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = _floor_ray_excludes()
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		# 无命中（headless 测试/无物理地板）回退 0.0
		return 0.0
	var hit_position: Vector3 = hit.get("position", Vector3.ZERO)
	return hit_position.y


## 表面射线排除：Boss 自身、玩家、所有 "monsters" 组节点（避免把角色当成"地面"）
func _floor_ray_excludes() -> Array[RID]:
	var exclude: Array[RID] = []
	if self is CollisionObject3D:
		exclude.append((self as CollisionObject3D).get_rid())
	if _player != null and is_instance_valid(_player) and _player is CollisionObject3D:
		exclude.append((_player as CollisionObject3D).get_rid())
	for monster in get_tree().get_nodes_in_group("monsters"):
		if monster is CollisionObject3D:
			var rid := (monster as CollisionObject3D).get_rid()
			if not exclude.has(rid):
				exclude.append(rid)
	return exclude


## ACTIVE 开始：发出 spikes_emerged(points)，并按「水平距离 ≤1.2 且同表面（高度差 ≤0.25）」结算一次 15 伤害
func _spike_damage() -> void:
	if _spike_points.is_empty():
		_spike_points = _compute_spike_points(_target_pos)
	spikes_emerged.emit(_spike_points)
	if _player == null:
		return
	var player_floor := _floor_height_at(_player.global_position.x, _player.global_position.z)
	for point in _spike_points:
		var spike_pos: Vector3 = point
		var flat := _player.global_position - spike_pos
		flat.y = 0.0
		if flat.length() <= SPIKE_HIT_RADIUS and absf(player_floor - spike_pos.y) <= SPIKE_SURFACE_TOLERANCE:
			if _player.has_method("take_damage"):
				_player.call("take_damage", SPIKE_DAMAGE, Vector3.ZERO)
			return


# ================================================================ D-030 震地（二阶段第三招）

func _quake_jump_height(elapsed: float) -> float:
	var total := float(TELEGRAPH_TIME["quake"])
	if elapsed <= 0.0 or elapsed >= total:
		return 0.0
	if elapsed < QUAKE_RISE_TIME:
		var rise_t := elapsed / QUAKE_RISE_TIME
		return QUAKE_JUMP_HEIGHT * (1.0 - (1.0 - rise_t) * (1.0 - rise_t))
	if elapsed <= QUAKE_HANG_END_TIME:
		return QUAKE_JUMP_HEIGHT
	var fall_t := (elapsed - QUAKE_HANG_END_TIME) / (total - QUAKE_HANG_END_TIME)
	return QUAKE_JUMP_HEIGHT * (1.0 - fall_t * fall_t)


## 是否处于震地跳跃（预警 3.0s + 落地 ACTIVE 0.1s 期间跳过常规重力/水平移动）
func _is_quake_airborne() -> bool:
	return _pending == "quake" and not _debug_telegraph and (_state == State.TELEGRAPH or _state == State.ACTIVE)


## 落地结算（仅玩家）：is_on_floor() 且脚下表面为高台顶面（≥ 1.5-0.05）安全；否则 50 伤害（沿用玩家无敌帧）
## 不伤害/不影响召唤的强化萝卜怪。
func _quake_damage() -> void:
	if _player == null:
		return
	var on_floor := false
	if _player.has_method("is_on_floor"):
		on_floor = bool(_player.call("is_on_floor"))
	if on_floor:
		var floor_y := _floor_height_at(_player.global_position.x, _player.global_position.z)
		if floor_y >= QUAKE_SAFE_HEIGHT:
			return
	if _player.has_method("take_damage"):
		_player.call("take_damage", QUAKE_DAMAGE, Vector3.ZERO)


# ================================================================ 孢子 / HUD 警告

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


## HUD 屏幕中间字幕（BossWarning）；缺失 HUD/方法时安全跳过
func _show_hud_warning(text: String, duration: float) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_boss_warning"):
		hud.call("show_boss_warning", text, duration)


func _clear_hud_warning() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("clear_boss_warning"):
		hud.call("clear_boss_warning")


# ================================================================ 伤害 / 阶段 / 死亡

## 武器伤害入口；暴露窗口内 ×3（MVP_SPEC §9）；D-030：致命伤害直接死亡（不触发转阶段/召唤）
func take_damage(amount: int, _is_weak_point: bool = false) -> void:
	if hp <= 0 or amount <= 0:
		return
	var final_damage := amount * EXPOSED_DAMAGE_MULTIPLIER if _is_exposed else amount
	hp = maxi(hp - final_damage, 0)
	hurt.emit(final_damage, hp)
	if hp <= 0:
		_die()
		return
	if phase == 1 and hp <= int(MAX_HP * PHASE_TWO_RATIO):
		_enter_phase_two()


## D-030 转阶段：中断当前招式/预警 → 结束破绽(如适用) → phase=2 + phase_changed(2) → 重置攻击序列 →
## SHIFT 1.0s → 仅一次召唤 2 只强化萝卜怪 → 新 toast。HP≤0 的致命伤害不会走到这里（_die 优先）。
func _enter_phase_two() -> void:
	if phase == 2:
		return
	phase = 2
	phase_changed.emit(phase)
	if _is_exposed:
		_is_exposed = false
		exposed_changed.emit(false)
	_pending = ""
	_spike_points.clear()
	_attack_index = 0
	_debug_telegraph = false
	telegraph_cleared.emit()
	_clear_hud_warning()
	_state = State.SHIFT
	_timer = PHASE_SHIFT_TIME
	velocity = Vector3.ZERO
	_summon_phase_two_elites()
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_toast"):
		hud.call("show_toast", PHASE_TWO_TOAST)


## 二阶段召唤：恰好 2 只强化萝卜怪（守卫仅一次）；挂 Boss 父节点（不在 plot 名下 → 击杀无掉落）
func _summon_phase_two_elites() -> void:
	if _summoned_phase_two:
		return
	_summoned_phase_two = true
	var parent := get_parent()
	if parent == null:
		return
	for offset in PHASE_TWO_SUMMON_OFFSETS:
		var offset_vec: Vector3 = offset
		var beast := MONSTER_SCENE.instantiate()
		parent.add_child(beast)
		beast.global_position = global_position + offset_vec
		beast.call("setup", PHASE_TWO_MONSTER_KIND, PHASE_TWO_MONSTER_HP, null)


func _die() -> void:
	_is_exposed = false
	_pending = ""
	_spike_points.clear()
	_debug_telegraph = false
	telegraph_cleared.emit()
	_clear_hud_warning()
	died.emit()
	if plot and plot.has_method("on_boss_defeated"):
		# D-033：传入死亡瞬间位置（核心落点 = 死亡 xz 对应地面 +0.35；空中被击败按 xz 落地）
		plot.call("on_boss_defeated", global_position)
	queue_free()


# ---------------------------------------------------------------- 调试/截图
## 截图用：只显示某招式的预警范围（不进入战斗状态）
## kind: charge / spikes（红圈在表面）/ spores（扇面前摇）/ quake（全地面红区 + 屏幕字幕 + 高台安全标记）
func debug_show_telegraph(kind: String) -> void:
	_pending = kind
	_debug_telegraph = true
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
	_target_pos = global_position
	if _player:
		_target_pos = _player.global_position
		var to_player := _player.global_position - global_position
		to_player.y = 0.0
		if to_player.length() > 0.05:
			_charge_dir = to_player.normalized()
	_clear_hud_warning()
	telegraph_cleared.emit()
	_spike_points.clear()
	if kind == "spikes":
		_spike_points = _compute_spike_points(_target_pos)
		spikes_telegraph.emit(_spike_points)
		_show_hud_warning(SPIKE_WARNING_TEXT, DEBUG_WARNING_TIME)
	elif kind == "quake":
		_quake_ground_y = global_position.y
		_quake_elapsed = 0.0
		_show_hud_warning(QUAKE_WARNING_TEXT, DEBUG_WARNING_TIME)
	telegraph_requested.emit(kind, _charge_dir, _target_pos)
	_state = State.TELEGRAPH
	_timer = 9999.0


## 截图用：强制进入二阶段（走同一转阶段路径：SHIFT / 召唤 / 重置 / 新 toast）
func debug_enter_phase_two() -> void:
	if phase == 1:
		_enter_phase_two()


## 截图/探针用：立即让当前地刺预警"破土冒出"（_begin_active 路径：结算伤害并发出 spikes_emerged）
func debug_trigger_active() -> void:
	if _state == State.TELEGRAPH:
		_begin_active()
