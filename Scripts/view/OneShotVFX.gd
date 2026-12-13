extends GPUParticles3D
## 一次性粒子特效（M2 四件套 #4；纯视觉层，无逻辑 / 无碰撞）。
## 由视觉层实例化（如怪物死亡），播完自动释放；不要挂到会被立刻释放的逻辑实体上。

@export var auto_free_after: float = 1.2


func _ready() -> void:
	emitting = true
	var timer := get_tree().create_timer(auto_free_after)
	timer.timeout.connect(queue_free)
