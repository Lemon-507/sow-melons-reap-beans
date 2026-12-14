extends Interactable
## 回收站（M3-S2；D-015 改版；D-019 区分普通/强化核心）：
## 一次性交付背包内全部普通核心 + 强化核心 + 全部蘑菇。
## 核心按掉落时算好的品质价值结算；蘑菇每朵 20 金。

const MUSHROOM_PRICE := RunState.MUSHROOM_PRICE


func _ready() -> void:
	super._ready()
	if prompt_text == "按 E 交互":
		prompt_text = "回收站：交付普通/强化核心 / 出售蘑菇"


func interact(_player: Node) -> void:
	var cores: Dictionary = RunState.recycle_cores()
	var elite_cores: Dictionary = RunState.recycle_elite_cores()
	var mushrooms: Dictionary = RunState.sell_mushrooms()
	var core_count := int(cores.get("count", 0))
	var elite_count := int(elite_cores.get("count", 0))
	var mushroom_count := int(mushrooms.get("count", 0))
	if core_count <= 0 and elite_count <= 0 and mushroom_count <= 0:
		show_toast("背包里没有普通核心/强化核心或蘑菇（打怪掉核心 / 地上采蘑菇）")
		return
	var total := int(cores.get("gold", 0)) + int(elite_cores.get("gold", 0)) + int(mushrooms.get("gold", 0))
	Sfx.play_recycle()
	show_toast("交付 普通核心 %d + 强化核心 %d + 蘑菇 %d：+%d 金（当前金币 %d）" % [
		core_count,
		elite_count,
		mushroom_count,
		total,
		RunState.gold,
	])
