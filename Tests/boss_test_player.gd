extends CharacterBody3D
## 测试用假玩家：只记录受到的伤害，供 M4 boss 测试驱动（不依赖真实玩家场景）

var damage_taken: int = 0


func _ready() -> void:
	add_to_group("player")


func take_damage(amount: int, _knockback: Vector3 = Vector3.ZERO) -> void:
	damage_taken += amount
