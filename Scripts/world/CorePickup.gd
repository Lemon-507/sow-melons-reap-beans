extends Area3D
## 回收核心（M3-S1；D-019 区分基础 / 强化；D-023 术语统一）：怪物死亡掉落，靠近自动吸附，进入拾取半径后加入背包。
## - 基础核心 kind="normal"：萝卜怪掉落（基础 100）；进 RunState.core_values（步枪门槛 / 交给阿豆换钱）
## - 强化核心 kind="elite"：强化萝卜怪掉落（基础 300）；进 RunState.elite_core_values（霸主南瓜仪式 / 交给阿豆换钱）
## 正式表现（发光/音效差异化）留 M5 打磨；当前用颜色/大小区分（青=基础，橙金=强化）。

const ATTRACT_RADIUS := 4.0
const PICKUP_RADIUS := 0.9
const ATTRACT_SPEED := 8.0
const KIND_NORMAL := "normal"
const KIND_ELITE := "elite"
## 基础核心外观（青）
const NORMAL_COLOR := Color(0.3, 0.95, 0.95, 1)
const NORMAL_EMISSION := Color(0.2, 0.9, 0.9, 1)
## 强化核心外观（橙金）
const ELITE_COLOR := Color(1.0, 0.62, 0.12, 1)
const ELITE_EMISSION := Color(1.0, 0.45, 0.05, 1)
const ELITE_SCALE := 1.35

var _player: Node3D = null
var _mesh: MeshInstance3D = null
## 核心价值（掉落时由地块按品质算好，拾取后进背包）
var value: int = 0
## 核心类型："normal"（默认，兼容旧调用）/ "elite"
var kind: String = KIND_NORMAL


## 由地块在 add_child 前/后调用：setup(value) 默认基础核心；setup(value, "elite") 强化核心
func setup(core_value: int, core_kind: String = KIND_NORMAL) -> void:
	value = maxi(core_value, 0)
	kind = KIND_ELITE if core_kind == KIND_ELITE else KIND_NORMAL
	if is_inside_tree():
		_apply_kind_visual()


func _ready() -> void:
	add_to_group("cores")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	_mesh = get_node_or_null("Mesh") as MeshInstance3D
	_apply_kind_visual()


## 视觉区分：基础=青色小球；强化=更大橙金球（只改视觉，不动碰撞/吸附逻辑）
func _apply_kind_visual() -> void:
	if _mesh == null:
		return
	var material := StandardMaterial3D.new()
	material.emission_enabled = true
	if kind == KIND_ELITE:
		material.albedo_color = ELITE_COLOR
		material.emission = ELITE_EMISSION
		material.emission_energy_multiplier = 2.6
		_mesh.scale = Vector3.ONE * ELITE_SCALE
	else:
		material.albedo_color = NORMAL_COLOR
		material.emission = NORMAL_EMISSION
		material.emission_energy_multiplier = 2.0
		_mesh.scale = Vector3.ONE
	_mesh.material_override = material


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _mesh:
		_mesh.rotation.y += delta * 2.0
	if _player == null:
		return
	var target := _player.global_position + Vector3(0.0, 0.8, 0.0)
	var distance := global_position.distance_to(target)
	if distance <= ATTRACT_RADIUS:
		global_position = global_position.move_toward(target, ATTRACT_SPEED * delta)
	if distance <= PICKUP_RADIUS:
		var hud := get_tree().get_first_node_in_group("hud")
		if kind == KIND_ELITE:
			RunState.add_elite_core(value)
			if hud and hud.has_method("show_toast"):
				hud.call("show_toast", "拾取强化核心：价值 %d 金（背包 %d 个，用于霸主南瓜仪式）" % [
					value,
					RunState.elite_core_count(),
				])
		else:
			RunState.add_core(value)
			if hud and hud.has_method("show_toast"):
				hud.call("show_toast", "拾取基础核心：价值 %d 金（背包 %d 个）" % [
					value,
					RunState.core_count(),
				])
		Sfx.play_recycle()
		queue_free()
