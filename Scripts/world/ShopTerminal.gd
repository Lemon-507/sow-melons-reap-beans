extends Interactable
## 商店终端（M3-S2）：靠近按 E 打开商店面板（暂停游戏，ESC 关闭）。


func _ready() -> void:
	super._ready()
	if prompt_text == "按 E 交互":
		prompt_text = "商店：按 E 打开（购买种子/武器/补给）"


func interact(_player: Node) -> void:
	var panel := get_tree().get_first_node_in_group("shop_panel")
	if panel and panel.has_method("open"):
		panel.call("open")
	else:
		show_toast("商店面板未加载（场景缺少 ShopPanel）")
