extends Interactable
## 回收站（M3-S2）：交付背包中全部回收核心，按掉落时算好的价值结算金币。


func _ready() -> void:
	super._ready()
	if prompt_text == "按 E 交互":
		prompt_text = "回收站：交付回收核心"


func interact(_player: Node) -> void:
	var result: Dictionary = RunState.recycle_cores()
	var count: int = int(result.get("count", 0))
	if count <= 0:
		show_toast("背包里没有回收核心（打怪掉落）")
		return
	Sfx.play_recycle()
	show_toast("交付 %d 个回收核心：+%d 金（当前金币 %d）" % [count, int(result.get("gold", 0)), RunState.gold])
