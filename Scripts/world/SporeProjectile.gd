class_name SporeProjectile
extends Node3D
## 霸主孢子弹：直线 7.5 m/s、寿命 3.5s、命中半径 0.7m、10 伤害，穿墙且不可被攻击。

const SPEED := 7.5
const LIFETIME := 3.5
const HIT_RADIUS := 0.7
const DAMAGE := 10
const PLAYER_CENTER_OFFSET := Vector3(0.0, 0.9, 0.0)

var velocity: Vector3 = Vector3.ZERO
var age: float = 0.0


func setup(origin: Vector3, direction: Vector3) -> void:
	global_position = origin
	var dir := direction
	if dir.length() < 0.001:
		dir = Vector3.FORWARD
	velocity = dir.normalized() * SPEED


func _ready() -> void:
	add_to_group("spores")
	var visual := Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	var body := ModelUtil.make_sphere_mesh(0.18, Color(0.72, 0.95, 0.22), 0.3)
	body.name = "SporeVisual"
	visual.add_child(body)
	var core := ModelUtil.make_sphere_mesh(0.09, Color(1.0, 0.55, 0.15), 0.14)
	core.position = Vector3(0, 0.05, 0)
	visual.add_child(core)


func _physics_process(delta: float) -> void:
	age += delta
	global_position += velocity * delta
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null:
		var player_center := player.global_position + PLAYER_CENTER_OFFSET
		if global_position.distance_to(player_center) <= HIT_RADIUS:
			if player.has_method("take_damage"):
				player.call("take_damage", DAMAGE)
			queue_free()
			return
	if age >= LIFETIME:
		queue_free()


func capture_state() -> Dictionary:
	return {
		"pos": [global_position.x, global_position.y, global_position.z],
		"velocity": [velocity.x, velocity.y, velocity.z],
		"age": age,
	}


func restore_state(data: Dictionary) -> void:
	var pos: Variant = data.get("pos", null)
	if pos is Array and (pos as Array).size() == 3:
		global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
	var vel: Variant = data.get("velocity", null)
	if vel is Array and (vel as Array).size() == 3:
		velocity = Vector3(float(vel[0]), float(vel[1]), float(vel[2]))
	age = float(data.get("age", 0.0))
