class_name Interactable
extends Node3D
## 可交互对象基类（MVP_SPEC §5 的 E 交互）
##
## 交互组件（Scripts/player/interaction_component.gd）会在玩家周围寻找最近的
## Interactable，把 get_prompt() 显示在 HUD 上，按 E 时调用 interact()。
## 子类（地块/阿豆/自动售货机/收割等）只需覆写 get_prompt / interact 即可；可选实现 secondary_interact() 供 F 次级交互（D-021）。
## M1 阶段全部是占位实现，真实逻辑在 M2/M3/M4 接入。

## 默认提示文本（子类可覆盖 get_prompt 做动态提示）
@export var prompt_text: String = "按 E 交互"
## 玩家进入该距离内即可交互（米）
@export var interaction_range: float = 2.5


func _ready() -> void:
	add_to_group("interactables")


## 当前是否允许交互（例如地块已被占用时返回 false，M2 使用）
func can_interact(_player: Node) -> bool:
	return true


## HUD 上显示的交互提示
func get_prompt(_player: Node) -> String:
	return prompt_text


## 按 E 时触发（子类实现真实逻辑；M1 只有占位反馈）
func interact(_player: Node) -> void:
	pass


## 供子类在 HUD 上弹一条短提示（避免各子类自己找 HUD）
func show_toast(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_toast"):
		hud.call("show_toast", text)
