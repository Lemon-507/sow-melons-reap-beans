class_name PlotAimArea
extends Area3D
## 地块瞄准区域（layer 4）：供相机射线读取作物/仪式状态。

var plot_ref: Node = null


func get_aim_plot() -> Node:
	return plot_ref
