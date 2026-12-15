extends CharacterBody3D
## 变异怪物 AI（M3-S1；D-019 改名/新增强化萝卜怪）
##
## 行为（MVP_SPEC §7.1）：追击玩家，近身 1.5m 攻击。
## - 萝卜怪 carrot_monster：伤害 8 / 移速 3.5 / 攻击距离 1.5 / 冷却 1.0s / 击退 0（HP 30）
## - 强化萝卜怪 carrot_monster_elite：伤害 20 / 移速 2.6 / 攻击距离 1.5 / 冷却 1.0s / 击退 0（HP 200）
## 数值：HP 由 CropData（monster_hp / co_plant_monster_hp）传入，其余见 STATS 常量表。
## 死亡：通知地块（plot.on_monster_killed）后自行释放，地块负责掉落核心（基础 / 强化）。
##
## 分层（D-008）：本脚本只做逻辑（AI/伤害/死亡），视觉在 Scenes/Props/Visual/MonsterVisual.tscn，
## 通过 hurt / died 信号经 VisualController 驱动（强化怪外观由视觉层只读 kind 区分）。

## D-030：近战垂直容差（米）——玩家与怪物的根节点 y 差超过该值时不攻击（仍继续追击）。
## 地面玩家 y≈0.9、怪物 y≈0.8 → 差 0.1 可被攻击；高台 +1.5m / 跳跃约 +1.2m → 差 >1.0 不被近战命中。
const MELEE_VERTICAL_TOLERANCE := 1.0
const STATS := {
	"carrot_monster": {
		"damage": 8,
		"speed": 3.5,
		"attack_range": 1.5,
		"attack_cooldown": 1.0,
		"knockback": 0.0,
	},
	"carrot_monster_elite": {
		"damage": 20,
		"speed": 2.6,
		"attack_range": 1.5,
		"attack_cooldown": 1.0,
		"knockback": 0.0,
	},
}

## 逻辑 → 视觉层事件（D-008）
signal hurt(amount: int, hp_left: int)
signal died()

var kind: String = "carrot_monster"
var hp: int = 30
var max_hp: int = 30
var plot: Node = null

var _stats: Dictionary = {}
var _player: Node3D = null
var _attack_timer: float = 0.0


## 由地块在 add_child 后调用
func setup(monster_kind: String, monster_hp: int, plot_node: Node) -> void:
	kind = monster_kind
	max_hp = maxi(monster_hp, 1)
	hp = max_hp
	plot = plot_node
	_stats = STATS.get(kind, STATS["carrot_monster"])


func _ready() -> void:
	add_to_group("monsters")


func get_hp() -> int:
	return hp


func get_max_hp() -> int:
	return max_hp


func _physics_process(delta: float) -> void:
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
		# D-030：只按水平距离会隔空咬到高台/跳跃中的玩家；加垂直容差后本次不攻击、继续追击
		var vertical_gap := absf(_player.global_position.y - global_position.y)
		if distance <= attack_range and _attack_timer <= 0.0 and vertical_gap <= MELEE_VERTICAL_TOLERANCE:
			_attack_timer = attack_cooldown
			if _player.has_method("take_damage"):
				var push := Vector3.ZERO
				if knockback > 0.0:
					push = direction * knockback
				_player.call("take_damage", damage, push)

	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


## 武器伤害入口（草叉/手枪/步枪/测试共用）
func take_damage(amount: int) -> void:
	if hp <= 0 or amount <= 0:
		return
	hp = maxi(hp - amount, 0)
	hurt.emit(amount, hp)
	if hp <= 0:
		_die()


func _die() -> void:
	died.emit()
	if plot and plot.has_method("on_monster_killed"):
		plot.call("on_monster_killed", self)
	queue_free()
