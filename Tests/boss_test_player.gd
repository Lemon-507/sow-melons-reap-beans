extends CharacterBody3D
## 测试用假玩家（D-030 更新）：记录受到的伤害；带胶囊碰撞与简单重力，可放在测试 StaticBody3D 地面/高台上
## 让 CharacterBody3D.is_on_floor() 真实成立（震地安全判定/怪物近战垂直容差测试用）。

var damage_taken: int = 0
## 每次受击：{"amount": int, "knockback": Vector3}
var damage_events: Array = []
## false 时不受重力/不 move_and_slide（同步 debug_step 场景下保持位置）
var auto_physics: bool = true


func _ready() -> void:
	add_to_group("player")
	if get_node_or_null("CollisionShape3D") == null:
		var collision := CollisionShape3D.new()
		collision.name = "CollisionShape3D"
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.35
		capsule.height = 1.8
		collision.shape = capsule
		add_child(collision)


func _physics_process(delta: float) -> void:
	if not auto_physics:
		return
	if is_on_floor() and velocity.y <= 0.0:
		velocity.y = 0.0
	else:
		velocity += get_gravity() * delta
	move_and_slide()


func take_damage(amount: int, knockback: Vector3 = Vector3.ZERO) -> void:
	damage_taken += amount
	damage_events.append({"amount": amount, "knockback": knockback})


func reset_damage() -> void:
	damage_taken = 0
	damage_events.clear()


func last_damage_amount() -> int:
	if damage_events.is_empty():
		return 0
	return int((damage_events[damage_events.size() - 1] as Dictionary).get("amount", 0))


func last_knockback() -> Vector3:
	if damage_events.is_empty():
		return Vector3.ZERO
	return (damage_events[damage_events.size() - 1] as Dictionary).get("knockback", Vector3.ZERO)
