extends CharacterBody3D
## 变异怪物 AI（M3-S1）：豆怪 / 瓜怪
##
## 行为（MVP_SPEC §7.1）：追击玩家，近身 1.5m 攻击（冷却 1s / 1.5s）；瓜怪攻击带击退。
## 数值：HP 由 CropData.monster_hp 传入（30 / 80），其余见 STATS 常量表（M5 调平衡）。
## 死亡：通知地块（plot.on_monster_killed）后自行释放，地块负责掉落回收核心。

const STATS := {
	"bean_monster": {
		"damage": 8,
		"speed": 3.5,
		"attack_range": 1.5,
		"attack_cooldown": 1.0,
		"knockback": 0.0,
	},
	"melon_monster": {
		"damage": 15,
		"speed": 2.5,
		"attack_range": 1.5,
		"attack_cooldown": 1.5,
		"knockback": 6.0,
	},
}

const BASE_COLOR := Color(0.75, 0.22, 0.22)
const HURT_COLOR := Color(1.0, 0.45, 0.45)

var kind: String = "bean_monster"
var hp: int = 30
var max_hp: int = 30
var plot: Node = null

var _stats: Dictionary = {}
var _player: Node3D = null
var _attack_timer: float = 0.0
var _hurt_timer: float = 0.0
var _material: StandardMaterial3D = null
var _mesh: MeshInstance3D = null


## 由地块在 add_child 后调用
func setup(monster_kind: String, monster_hp: int, plot_node: Node) -> void:
	kind = monster_kind
	max_hp = maxi(monster_hp, 1)
	hp = max_hp
	plot = plot_node
	_stats = STATS.get(kind, STATS["bean_monster"])


func _ready() -> void:
	add_to_group("monsters")
	_mesh = get_node_or_null("Mesh") as MeshInstance3D
	if _mesh and _mesh.material_override is StandardMaterial3D:
		_material = _mesh.material_override


func get_hp() -> int:
	return hp


func get_max_hp() -> int:
	return max_hp


func _physics_process(delta: float) -> void:
	# 受击闪红
	if _hurt_timer > 0.0:
		_hurt_timer = maxf(_hurt_timer - delta, 0.0)
		if _material:
			_material.albedo_color = HURT_COLOR if _hurt_timer > 0.0 else BASE_COLOR

	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D

	var speed: float = float(_stats.get("speed", 3.5))
	var attack_range: float = float(_stats.get("attack_range", 1.5))
	var attack_cooldown: float = float(_stats.get("attack_cooldown", 1.0))
	var damage: int = int(_stats.get("damage", 8))
	var knockback: float = float(_stats.get("knockback", 0.0))

	if _player:
		var to_player := _player.global_position - global_position
		to_player.y = 0.0
		var distance := to_player.length()
		var direction := Vector3.ZERO
		if distance > 0.05:
			direction = to_player.normalized()
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
			rotation.y = atan2(-direction.x, -direction.z)
		_attack_timer = maxf(_attack_timer - delta, 0.0)
		if distance <= attack_range and _attack_timer <= 0.0:
			_attack_timer = attack_cooldown
			if _player.has_method("take_damage"):
				var push := Vector3.ZERO
				if knockback > 0.0:
					push = direction * knockback
				_player.call("take_damage", damage, push)

	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


## 武器伤害入口（手枪/霰弹枪/测试共用）
func take_damage(amount: int) -> void:
	if hp <= 0 or amount <= 0:
		return
	hp = maxi(hp - amount, 0)
	_hurt_timer = 0.12
	if hp <= 0:
		_die()


func _die() -> void:
	if plot and plot.has_method("on_monster_killed"):
		plot.call("on_monster_killed", self)
	queue_free()
