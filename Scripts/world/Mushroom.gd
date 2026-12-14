extends Interactable
## 小蘑菇（M3 改版经济，D-015；D-018 起改为靠近后按 E 采集，不再自动拾取）：
## 地上随机刷新，背包计数（RunState.mushroom_count），D-021 起交给 NPC 阿豆（F 交付）每朵 20 金。
## 三层拆分：逻辑根 Area3D（碰撞层 2，可被瞄准/不影响移动）+ Visual 灰盒蘑菇（无碰撞）；
## 继承 Interactable 接入玩家 InteractionComponent 的 E 交互（interaction_range 在场景里配置）。

var _visual: Node3D = null
var _collected: bool = false


func _ready() -> void:
	super._ready()
	add_to_group("mushrooms")
	# 碰撞层/不主动监测等 Area3D 原生属性在 Mushroom.tscn 中配置（逻辑根仍为 Area3D、layer 2）
	_visual = get_node_or_null("Visual") as Node3D


func _process(delta: float) -> void:
	# 纯视觉旋转（不影响逻辑/判定）
	if _visual != null:
		_visual.rotation.y += delta * 1.5


## HUD 交互提示（由 InteractionComponent 在玩家进入 interaction_range 时读取）
func get_prompt(_player: Node) -> String:
	return "按 E 采集蘑菇（交给阿豆每朵 %d 金）" % RunState.MUSHROOM_PRICE


## 按 E 采集：进背包并移除实体（D-018；不再靠近自动拾取）
func interact(_player: Node) -> void:
	if _collected:
		return
	_collected = true
	RunState.add_mushroom(1)
	# 立即退出分组，避免同一帧内被交互组件/刷新器重复计数
	remove_from_group("mushrooms")
	remove_from_group("interactables")
	show_toast("采集蘑菇 +1（背包 %d 朵，交给阿豆每朵 %d 金）" % [
		RunState.mushroom_count,
		RunState.MUSHROOM_PRICE,
	])
	queue_free()
