class_name ItemPickup
extends Area3D
## 掉落物 / 核心拾取物：E 拾取、保留 value/ammo，满格不吞实体。

const MODEL_ROOT := "res://Assets/Models/"
const CORE_ITEMS := ["base_core", "elite_core", "boss_core"]
const SYMBOLS := {
	"pitchfork": "叉", "watering_can": "壶", "pistol": "枪", "rifle": "步",
	"carrot_seed": "萝种", "pumpkin_seed": "瓜种", "boss_seed": "霸种",
	"carrot": "萝", "pumpkin": "瓜", "mushroom": "菇",
	"base_core": "核", "elite_core": "强", "boss_core": "霸核",
	"fertilizer": "肥", "medkit": "医",
}
const FALLBACK_COLORS := {
	"pitchfork": Color(0.72, 0.52, 0.28), "watering_can": Color(0.25, 0.55, 0.85),
	"pistol": Color(0.35, 0.38, 0.44), "rifle": Color(0.25, 0.3, 0.28),
	"carrot_seed": Color(0.95, 0.55, 0.2), "pumpkin_seed": Color(0.9, 0.6, 0.2),
	"boss_seed": Color(0.65, 0.22, 0.12), "carrot": Color(1.0, 0.48, 0.12),
	"pumpkin": Color(0.95, 0.55, 0.15), "mushroom": Color(0.9, 0.3, 0.25),
	"base_core": Color(0.2, 0.95, 0.95), "elite_core": Color(1.0, 0.72, 0.18),
	"boss_core": Color(1.0, 0.3, 0.45), "fertilizer": Color(0.55, 0.4, 0.25),
	"medkit": Color(0.85, 0.25, 0.25),
}
const WORLD_MODELS := {
	"pitchfork": {"path": "Weapons/Pitchfork/Pitchfork.glb", "longest": 0.85},
	"watering_can": {"path": "Weapons/WateringCan/WaterCan.glb", "longest": 0.45},
	"pistol": {"path": "Weapons/Pistol/Pistol.glb", "longest": 0.42},
	"rifle": {"path": "Weapons/AssaultRifle/Assault_Rifle.glb", "longest": 0.85},
	"carrot_seed": {"path": "Crops/Carrot/Carrot.glb", "longest": 0.28},
	"pumpkin_seed": {"path": "Crops/Pumpkin/Pumpkin.glb", "longest": 0.28},
	"boss_seed": {"path": "Boss/Pumpkin/Pumpkin.glb", "longest": 0.30},
	"carrot": {"path": "Crops/Carrot/Carrot.glb", "longest": 0.42},
	"pumpkin": {"path": "Crops/Pumpkin/Pumpkin.glb", "longest": 0.45},
	"mushroom": {"path": "Items/Mushroom/Mushrooms.glb", "longest": 0.40},
	"base_core": {"path": "Items/BaseCore/Gem.glb", "longest": 0.32},
	"elite_core": {"path": "Items/EliteCore/GemGreen.glb", "longest": 0.42},
	"boss_core": {"path": "Items/BossCore/Jewel.glb", "longest": 0.38},
	"fertilizer": {"path": "Items/Fertilizer/FertilizerBag.glb", "longest": 0.30},
	"medkit": {"path": "Items/Medkit/FirstAidKit.glb", "longest": 0.30},
}

var item_id: String = ""
var value: int = -1
var ammo: int = -1
var pickup_kind: String = "item"
var interaction_range: float = 2.0

var _visual: Node3D
var _visual_base_y: float = 0.0
var _age: float = 0.0
var _spin_speed: float = 1.2
var _bob_enabled: bool = false
var _built: bool = false


func setup_data(new_item_id: String, new_value: int = -1, new_ammo: int = -1) -> void:
	item_id = new_item_id
	value = new_value
	ammo = new_ammo
	pickup_kind = "core" if CORE_ITEMS.has(item_id) else "item"


func _ready() -> void:
	_build()


func _build() -> void:
	if _built:
		return
	_built = true
	add_to_group("item_pickups")
	add_to_group("interactables")
	if pickup_kind == "core":
		add_to_group("cores")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	var shape := CollisionShape3D.new()
	shape.name = "PickupShape"
	var sphere := SphereShape3D.new()
	sphere.radius = 0.25
	shape.shape = sphere
	add_child(shape)
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_age = 0.0
	if item_id == "base_core" or item_id == "elite_core":
		_spin_speed = 2.0
		_bob_enabled = true
	elif item_id == "boss_core":
		_spin_speed = 2.0
		_bob_enabled = true
	else:
		_spin_speed = 1.2
		_bob_enabled = false
	_build_visual()


func _build_visual() -> void:
	if WORLD_MODELS.has(item_id):
		var spec: Dictionary = WORLD_MODELS[item_id]
		var is_core := CORE_ITEMS.has(item_id)
		var opts := {
			"name": "HeldModel",
			"target_longest": float(spec["longest"]),
			"center_all": is_core,
			"bottom": not is_core,
		}
		var model := ModelUtil.create_model(_visual, MODEL_ROOT + str(spec["path"]), opts)
		if model != null:
			if is_core:
				_visual_base_y = 0.0
				model.position = Vector3.ZERO
			return
	# 回退：彩色符号球。
	var color: Color = FALLBACK_COLORS.get(item_id, Color(0.8, 0.8, 0.8))
	var sphere_mesh := ModelUtil.make_sphere_mesh(0.13, color)
	sphere_mesh.position = Vector3(0, 0.16, 0)
	_visual.add_child(sphere_mesh)
	var label := Label3D.new()
	label.name = "Symbol"
	label.text = str(SYMBOLS.get(item_id, "?"))
	label.font_size = 56
	label.pixel_size = 0.004
	label.position = Vector3(0, 0.36, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = Color(0.1, 0.1, 0.1)
	_visual.add_child(label)


func _process(delta: float) -> void:
	if _visual == null:
		return
	_age += delta
	_visual.rotate_y(delta * _spin_speed)
	if _bob_enabled:
		_visual.position.y = _visual_base_y + sin(_age * 2.5) * 0.05


func get_prompt(_player: Node = null) -> String:
	var item_name := RunState.get_item_name(item_id)
	if value > 0:
		return "按 E 拾取 %s（价值 %d 金）" % [item_name, value]
	return "按 E 拾取 %s" % item_name


func interact(_player: Node = null) -> void:
	if RunState.has_empty_slot() == false:
		_toast("物品栏已满（5/5），无法拾取")
		return
	var added_slot := RunState.add_item(item_id, value, ammo)
	if added_slot < 0:
		_toast("物品栏已满（5/5），无法拾取")
		return
	var item_name := RunState.get_item_name(item_id)
	if value > 0:
		_toast("拾取 %s（价值 %d 金）" % [item_name, value])
	else:
		_toast("拾取 %s" % item_name)
	Sfx.play_recycle()
	queue_free()


func _toast(text: String) -> void:
	if get_tree() == null:
		return
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("toast"):
		hud.call("toast", text)
