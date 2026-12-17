class_name ViewModel
extends Node3D
## 第一人称手持表现：模型切换、Bob、枪械后坐力与使用动画（纯视觉）。

const MODEL_ROOT := "res://Assets/Models/"
const DEFAULT_CENTER := Vector3(0.22, -0.06, -0.30)
const GUN_IDS := ["pistol", "rifle"]
const USE_ANIMATIONS := {
	"pitchfork": {"duration": 0.40, "pitch": 0.0, "displacement": Vector3(0.0, 0.0, -0.34)},
	"watering_can": {"duration": 0.28, "pitch": -30.0, "displacement": Vector3(0.0, -0.015, -0.01)},
	"fertilizer": {"duration": 0.28, "pitch": -30.0, "displacement": Vector3(0.0, -0.015, -0.01)},
	"medkit": {"duration": 0.26, "pitch": 28.0, "displacement": Vector3(0.0, 0.0, 0.04)},
}
const ITEM_SPECS := {
	"pitchfork": {"path": "Weapons/Pitchfork/Pitchfork.glb", "scale": 0.18, "yaw": 180.0, "center": Vector3(0.28, -0.30, -0.45)},
	"watering_can": {"path": "Weapons/WateringCan/WaterCan.glb", "scale": 0.05, "yaw": -90.0, "pitch": -12.0, "center": Vector3(0.15, -0.06, -0.30)},
	"pistol": {"path": "Weapons/Pistol/Pistol.glb", "scale": 0.121, "yaw": 90.0, "center": Vector3.ZERO},
	"rifle": {"path": "Weapons/AssaultRifle/Assault_Rifle.glb", "scale": 0.1945, "center": Vector3.ZERO},
	"carrot_seed": {"path": "Crops/Carrot/Carrot.glb", "norm": 0.10, "yaw": 35.0, "roll": 35.0},
	"pumpkin_seed": {"path": "Crops/Pumpkin/Pumpkin.glb", "norm": 0.10, "yaw": 20.0},
	"boss_seed": {"path": "Boss/Pumpkin/Pumpkin.glb", "norm": 0.12, "yaw": 20.0},
	"carrot": {"path": "Crops/Carrot/Carrot.glb", "norm": 0.19, "yaw": 30.0, "roll": 28.0, "center": Vector3(0.23, -0.07, -0.32)},
	"pumpkin": {"path": "Crops/Pumpkin/Pumpkin.glb", "norm": 0.16, "yaw": 20.0},
	"mushroom": {"path": "Items/Mushroom/Mushrooms.glb", "norm": 0.15, "yaw": 20.0},
	"base_core": {"path": "Items/BaseCore/Gem.glb", "norm": 0.11},
	"elite_core": {"path": "Items/EliteCore/GemGreen.glb", "norm": 0.143},
	"boss_core": {"path": "Items/BossCore/Jewel.glb", "norm": 0.16, "yaw": 50.0, "pitch": -15.0, "roll": 15.0},
	"fertilizer": {"path": "Items/Fertilizer/FertilizerBag.glb", "norm": 0.15, "yaw": 20.0},
	"medkit": {"path": "Items/Medkit/FirstAidKit.glb", "norm": 0.13, "yaw": 20.0},
}

var _base_position: Vector3 = Vector3(0.17, -0.14, -0.31)
var _mount: Node3D
var _current_id: String = ""
var _player: Node3D

var _bob_phase: float = 0.0
var _bob_offset: Vector3 = Vector3.ZERO

var _recoil_velocity: float = 0.0
var _recoil_offset: float = 0.0

var _use_elapsed: float = 0.0
var _use_duration: float = 0.0
var _use_pitch: float = 0.0
var _use_displacement: Vector3 = Vector3.ZERO


func _ready() -> void:
	_base_position = position
	_mount = Node3D.new()
	_mount.name = "Mount"
	add_child(_mount)
	_player = get_tree().get_first_node_in_group("player") as Node3D


func _process(delta: float) -> void:
	if _mount == null:
		return
	var desired := RunState.get_selected_item_id()
	if _use_duration > 0.0:
		_use_elapsed += delta
		var t := clampf(_use_elapsed / _use_duration, 0.0, 1.0)
		var pose := sin(t * PI)
		_mount.position = _use_displacement * pose
		_mount.rotation_degrees = Vector3(_use_pitch * pose, 0.0, 0.0)
		if _use_elapsed >= _use_duration:
			_use_duration = 0.0
			_use_elapsed = 0.0
			_mount.position = Vector3.ZERO
			_mount.rotation_degrees = Vector3.ZERO
			if desired != _current_id:
				_apply_item(desired)
		elif desired == _current_id or desired != _current_id:
			pass
	elif desired != _current_id:
		_apply_item(desired)

	_update_bob(delta)
	_update_recoil(delta)
	var recoil := _recoil_offset if GUN_IDS.has(_current_id) else 0.0
	position = _base_position + _bob_offset + Vector3(0.0, 0.15 * recoil, recoil)
	rotation.x = 0.9 * recoil


func _update_bob(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player == null:
		return
	var speed := 0.0
	if _player.has_method("get_horizontal_speed"):
		speed = float(_player.call("get_horizontal_speed"))
	elif _player is CharacterBody3D:
		var body := _player as CharacterBody3D
		speed = Vector2(body.velocity.x, body.velocity.z).length()
	if speed > 0.2:
		_bob_phase += delta * 7.0 * clampf(speed / 7.2, 0.6, 1.25)
		_bob_offset = Vector3(
			sin(_bob_phase) * 0.008 * 0.4,
			-absf(sin(_bob_phase * 2.0)) * 0.008,
			0.0
		)


func _update_recoil(delta: float) -> void:
	if not GUN_IDS.has(_current_id):
		_recoil_velocity = 0.0
		_recoil_offset = 0.0
		return
	var acceleration := -250.0 * _recoil_offset - 22.0 * _recoil_velocity
	_recoil_velocity += acceleration * delta
	_recoil_offset = clampf(_recoil_offset + _recoil_velocity * delta, 0.0, 0.05)


func _apply_item(item_id: String) -> void:
	for child in _mount.get_children():
		child.free()
	_current_id = item_id
	_mount.position = Vector3.ZERO
	_mount.rotation_degrees = Vector3.ZERO
	_recoil_velocity = 0.0
	_recoil_offset = 0.0
	_use_duration = 0.0
	_use_elapsed = 0.0
	if not ITEM_SPECS.has(item_id):
		_mount.visible = false
		return
	var spec: Dictionary = ITEM_SPECS[item_id]
	var opts := {
		"name": "HeldModel",
		"yaw": float(spec.get("yaw", 0.0)),
		"pitch": float(spec.get("pitch", 0.0)),
		"roll": float(spec.get("roll", 0.0)),
		"center_all": true,
		"bottom": false,
	}
	if spec.has("norm"):
		opts["target_longest"] = float(spec["norm"])
	else:
		opts["scale"] = float(spec.get("scale", 1.0))
	var model := ModelUtil.create_model(_mount, MODEL_ROOT + str(spec["path"]), opts)
	if model == null:
		_mount.visible = false
		return
	model.position = spec.get("center", DEFAULT_CENTER)
	_mount.visible = true


func on_tool_used() -> void:
	if USE_ANIMATIONS.has(_current_id):
		var cfg: Dictionary = USE_ANIMATIONS[_current_id]
		_use_duration = float(cfg["duration"])
		_use_elapsed = 0.0
		_use_pitch = float(cfg["pitch"])
		_use_displacement = cfg["displacement"]
	elif GUN_IDS.has(_current_id):
		_recoil_velocity = minf(_recoil_velocity + 1.0, 3.0)


func get_current_item_id() -> String:
	return _current_id
