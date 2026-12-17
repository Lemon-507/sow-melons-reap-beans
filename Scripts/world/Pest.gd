class_name Pest
extends StaticBody3D
## 害虫：绕地块固定轨道（半径 0.55m，角速度 0.8 rad/s），HP 5，不追人不攻击。

const MODEL_PATH := "res://Assets/Models/Props/Pest/Ladybug.glb"
const ORBIT_CENTER_OFFSET := Vector3(0.0, 0.3, 0.0)
const ORBIT_RADIUS := 0.55
const ORBIT_HEIGHT := 0.35
const ANGULAR_SPEED := 0.8
const MAX_HP := 5
const MODEL_LONGEST := 0.30

var plot_ref: Node3D = null
var angle: float = 0.0
var hp: int = MAX_HP
var max_hp: int = MAX_HP
var _visual: Node3D


func setup(plot: Node3D, start_angle: float) -> void:
	plot_ref = plot
	angle = start_angle


func _ready() -> void:
	add_to_group("pests")
	collision_layer = 2
	collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	var sphere := SphereShape3D.new()
	sphere.radius = 0.16
	shape.shape = sphere
	add_child(shape)
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	var model := ModelUtil.create_model(_visual, MODEL_PATH, {
		"name": "LadybugModel",
		"target_longest": MODEL_LONGEST,
		"center_all": true,
		"bottom": false,
	})
	if model == null:
		var body := ModelUtil.make_sphere_mesh(0.1, Color(0.85, 0.12, 0.1), 0.2)
		body.name = "Body"
		_visual.add_child(body)
	_update_orbit_position()


func _physics_process(delta: float) -> void:
	angle += ANGULAR_SPEED * delta
	_update_orbit_position()


func _update_orbit_position() -> void:
	if plot_ref == null or not is_instance_valid(plot_ref):
		return
	var center := plot_ref.global_position + ORBIT_CENTER_OFFSET
	global_position = Vector3(
		center.x + cos(angle) * ORBIT_RADIUS,
		plot_ref.global_position.y + ORBIT_HEIGHT,
		center.z + sin(angle) * ORBIT_RADIUS
	)


func take_damage(amount: int, _knockback: Vector3 = Vector3.ZERO) -> void:
	if amount <= 0 or hp <= 0:
		return
	hp -= amount
	if hp <= 0:
		_die()


func _die() -> void:
	var plot := plot_ref
	if plot != null and is_instance_valid(plot) and plot.has_method("on_pest_killed"):
		plot.call("on_pest_killed", self)
	queue_free()


func capture_state() -> Dictionary:
	return {
		"plot_id": str(plot_ref.get("plot_id")) if plot_ref != null and is_instance_valid(plot_ref) else "",
		"angle": angle,
		"hp": hp,
		"max_hp": max_hp,
		"pos": [global_position.x, global_position.y, global_position.z],
	}
