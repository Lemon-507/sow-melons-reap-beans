extends SceneTree
## 把 res://icon.svg 渲染成高分辨率 PNG，供打包 Windows .ico 用。
##
## 用法（不需要打开编辑器）：
##   godot --headless --path . --script res://tools/gen_app_icon.gd
##
## 输出：build/icon_256.png（256x256，透明背景）
## 之后用 Python/Pillow（或 tools/build_exe.ps1）合成多尺寸 icon.ico。

const SVG_PATH := "res://icon.svg"
const OUT_DIR := "res://build"
const OUT_PNG := "res://build/icon_256.png"
## icon.svg 是 128x128；放大 2 倍渲染，得到 256x256 的清晰位图。
const RENDER_SCALE := 2.0


func _initialize() -> void:
	var svg_text := FileAccess.get_file_as_string(SVG_PATH)
	if svg_text.is_empty():
		printerr("[gen_app_icon] 无法读取 ", SVG_PATH)
		quit(1)
		return

	var img := Image.new()
	var err := img.load_svg_from_string(svg_text, RENDER_SCALE)
	if err != OK:
		printerr("[gen_app_icon] SVG 渲染失败: ", err)
		quit(1)
		return

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	err = img.save_png(OUT_PNG)
	if err != OK:
		printerr("[gen_app_icon] 保存 PNG 失败: ", err)
		quit(1)
		return

	print("[gen_app_icon] OK ", OUT_PNG, " ", img.get_width(), "x", img.get_height())
	quit(0)
