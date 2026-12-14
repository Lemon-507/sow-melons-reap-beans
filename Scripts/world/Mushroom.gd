extends Interactable
## 小蘑菇（M3 改版经济，D-015；D-025 改为靠近后按 E 拾取实体物品）：
## 地上随机刷新，E 拾取进 5 格物品栏（不堆叠，占 1 格，价值 20 金；D-025 起可交给阿豆 F 交付换钱）。
## 满格/失败：toast 提示、实体留在原地（不移出分组、不 queue_free）；成功才移出 mushrooms/interactables 并 queue_free。
## 三层拆分：逻辑根 Area3D（碰撞层 2，可被瞄准/不影响移动）+ Visual 灰盒蘑菇（无碰撞）；
## 继承 Interactable 接入玩家 InteractionComponent 的 E 交互（interaction_range = 2.0 在场景里配置）。

const FULL_TOAST := "物品栏已满（5/5），无法拾取"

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
## → 按 E 拾取 蘑菇（价值 20 金）
func get_prompt(_player: Node) -> String:
	return RunState.format_pickup_prompt("mushroom", RunState.MUSHROOM_PRICE)


## 按 E 拾取：成功才入物品栏并移除实体（D-025；满格保持实体；重复同帧调用由 _collected 保护）
func interact(_player: Node) -> void:
	if _collected:
		return
	if get_tree().paused:
		return
	var slot := RunState.add_item("mushroom", RunState.MUSHROOM_PRICE)
	if slot < 0:
		show_toast(FULL_TOAST)
		return
	# 成功后才置位并立即退出分组，避免同一帧内被交互组件/刷新器重复计数
	_collected = true
	remove_from_group("mushrooms")
	remove_from_group("interactables")
	show_toast(RunState.format_pickup_toast("mushroom", RunState.MUSHROOM_PRICE))
	queue_free()
