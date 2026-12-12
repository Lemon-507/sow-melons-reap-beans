extends Area3D
## 回收核心（M3-S1）：怪物死亡掉落，靠近自动吸附，进入拾取半径后加入背包。
## 正式表现（发光/音效差异化）留 M5 打磨。

const ATTRACT_RADIUS := 4.0
const PICKUP_RADIUS := 0.9
const ATTRACT_SPEED := 8.0

var _player: Node3D = null
var _mesh: MeshInstance3D = null
## 核心价值（掉落时由地块按品质算好，拾取后进背包）
var value: int = 0


## 由地块在 add_child 后调用
func setup(core_value: int) -> void:
	value = maxi(core_value, 0)


func _ready() -> void:
	add_to_group("cores")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	_mesh = get_node_or_null("Mesh") as MeshInstance3D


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
		RunState.add_core(value)
		Sfx.play_recycle()
		var hud := get_tree().get_first_node_in_group("hud")
		if hud and hud.has_method("show_toast"):
			hud.call("show_toast", "拾取回收核心：价值 %d 金（背包 %d 个）" % [value, RunState.core_count()])
		queue_free()
