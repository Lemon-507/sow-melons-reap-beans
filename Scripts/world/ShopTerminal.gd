extends Interactable
## 自动售货机终端（M3-S2；D-023 术语统一）：靠近按 E 打开自动售货机面板（暂停游戏，ESC 关闭）。


func _ready() -> void:
	super._ready()
	if prompt_text == "按 E 交互":
		prompt_text = "自动售货机：按 E 打开（购买种子/武器/补给）"


func interact(_player: Node) -> void:
	var panel := get_tree().get_first_node_in_group("shop_panel")
	if panel and panel.has_method("open"):
		panel.call("open")
	else:
		show_toast("自动售货机面板未加载（场景缺少 ShopPanel）")
