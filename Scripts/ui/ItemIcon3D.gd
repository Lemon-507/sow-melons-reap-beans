class_name ItemIcon3D
extends Control
## HUD 物品 3D 图标：懒创建 256×256 SubViewport，正交相机一次性渲染；失败回退 2D 符号面板。

const MODEL_ROOT := "res://Assets/Models/"
const VIEWPORT_SIZE := 256
const CAMERA_YAW_DEG := 32.0
const CAMERA_ELEVATION_DEG := 22.0
const CAMERA_DISTANCE := 6.0
const FALLBACK_BG := Color(0.135, 0.15, 0.185, 1.0)
const FALLBACK_BORDER := Color(0.36, 0.40, 0.46, 1.0)

const ITEM_ICONS := {
	"pitchfork": {"path": "Weapons/Pitchfork/Pitchfork.glb", "fill": 0.90, "symbol": "叉", "yaw": 18.0, "pitch": 8.0},
	"watering_can": {"path": "Weapons/WateringCan/WaterCan.glb", "fill": 0.86, "symbol": "壶", "yaw": -18.0},
	"pistol": {"path": "Weapons/Pistol/Pistol.glb", "fill": 0.88, "symbol": "枪", "yaw": 8.0, "pitch": 6.0},
	"rifle": {"path": "Weapons/AssaultRifle/Assault_Rifle.glb", "fill": 0.88, "symbol": "步", "yaw": -75.0, "pitch": 14.0},
	"carrot_seed": {"path": "Crops/Carrot/Carrot.glb", "fill": 0.68, "symbol": "萝种", "yaw": 24.0, "roll": 18.0},
	"pumpkin_seed": {"path": "Crops/Pumpkin/Pumpkin.glb", "fill": 0.68, "symbol": "瓜种", "yaw": 20.0},
	"boss_seed": {"path": "Boss/Pumpkin/Pumpkin.glb", "fill": 0.70, "symbol": "霸种", "yaw": 20.0},
	"carrot": {"path": "Crops/Carrot/Carrot.glb", "fill": 0.88, "symbol": "萝", "yaw": 20.0, "roll": 16.0},
	"pumpkin": {"path": "Crops/Pumpkin/Pumpkin.glb", "fill": 0.88, "symbol": "瓜", "yaw": 14.0},
	"mushroom": {"path": "Items/Mushroom/Mushrooms.glb", "fill": 0.88, "symbol": "菇", "yaw": 20.0},
	"base_core": {"path": "Items/BaseCore/Gem.glb", "fill": 0.84, "symbol": "核", "yaw": 18.0},
	"elite_core": {"path": "Items/EliteCore/GemGreen.glb", "fill": 0.86, "symbol": "强", "yaw": 18.0},
	"boss_core": {"path": "Items/BossCore/Jewel.glb", "fill": 0.86, "symbol": "霸核", "yaw": 16.0},
	"fertilizer": {"path": "Items/Fertilizer/FertilizerBag.glb", "fill": 0.80, "symbol": "肥", "yaw": 20.0},
	"medkit": {"path": "Items/Medkit/FirstAidKit.glb", "fill": 0.80, "symbol": "医", "yaw": 20.0},
}

var _current_item: String = ""
var _fallback_symbol: String = ""
var _viewport: SubViewport
var _texture_rect: TextureRect
var _content: Node3D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	_ensure_viewport()
	set_item("")


func _ensure_viewport() -> void:
	if _viewport != null:
		return
	_viewport = SubViewport.new()
	_viewport.name = "IconViewport"
	_viewport.size = Vector2i(VIEWPORT_SIZE, VIEWPORT_SIZE)
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_texture_rect = TextureRect.new()
	_texture_rect.name = "IconTexture"
	_texture_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texture_rect.texture = _viewport.get_texture()
	_texture_rect.visible = false
	add_child(_texture_rect)


func set_item(item_id: String) -> void:
	if item_id == _current_item:
		return
	_current_item = item_id
	_ensure_viewport()
	_reset_content()
	_fallback_symbol = ""
	if item_id.is_empty() or not ITEM_ICONS.has(item_id):
		if not item_id.is_empty():
			_fallback_symbol = "?"
		_texture_rect.visible = false
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		queue_redraw()
		return
	var spec: Dictionary = ITEM_ICONS[item_id]
	if _build_icon_world(item_id, spec):
		_texture_rect.visible = true
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		queue_redraw()
		return
	_fallback_symbol = str(spec.get("symbol", "?"))
	_texture_rect.visible = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	queue_redraw()


func _reset_content() -> void:
	if _content != null and is_instance_valid(_content):
		_content.queue_free()
	_content = null


func _build_icon_world(item_id: String, spec: Dictionary) -> bool:
	_content = Node3D.new()
	_content.name = "IconWorld"
	_viewport.add_child(_content)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.background_color = Color(0.0, 0.0, 0.0, 0.0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.80, 0.85, 0.96, 1.0)
	environment.ambient_light_energy = 0.5
	environment.ambient_light_sky_contribution = 0.0
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world_env := WorldEnvironment.new()
	world_env.name = "IconEnvironment"
	world_env.environment = environment
	_content.add_child(world_env)
	var camera := Camera3D.new()
	camera.name = "IconCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.1
	camera.far = 40.0
	camera.size = 2.0
	var yaw_rad := deg_to_rad(CAMERA_YAW_DEG)
	var elevation_rad := deg_to_rad(CAMERA_ELEVATION_DEG)
	var offset := Vector3(
		sin(yaw_rad) * cos(elevation_rad),
		sin(elevation_rad),
		cos(yaw_rad) * cos(elevation_rad)
	) * CAMERA_DISTANCE
	_content.add_child(camera)
	camera.position = offset
	camera.look_at(Vector3.ZERO, Vector3.UP)
	camera.current = true
	_add_directional_light(Vector3(-0.45, -0.80, -0.55), 1.0, Color(1.0, 0.96, 0.9))
	_add_directional_light(Vector3(0.65, -0.25, 0.55), 0.5, Color(0.72, 0.82, 1.0))
	_add_directional_light(Vector3(-0.15, 0.55, 0.75), 0.5, Color(1.0, 0.86, 0.68))
	var model := ModelUtil.create_model(_content, MODEL_ROOT + str(spec["path"]), {
		"name": "IconModel",
		"target_longest": 1.0,
		"center_all": true,
		"bottom": false,
		"yaw": float(spec.get("yaw", 0.0)),
		"pitch": float(spec.get("pitch", 0.0)),
		"roll": float(spec.get("roll", 0.0)),
	})
	if model == null:
		return false
	var measured := ModelUtil.visible_aabb(model)
	if not bool(measured.get("valid", false)):
		return false
	var box: AABB = measured["aabb"]
	var right := camera.basis.x.normalized()
	var up := camera.basis.y.normalized()
	var forward := camera.basis.z.normalized()
	var min_r := INF
	var max_r := -INF
	var min_u := INF
	var max_u := -INF
	var corners := [
		box.position,
		box.position + Vector3(box.size.x, 0, 0),
		box.position + Vector3(0, box.size.y, 0),
		box.position + Vector3(0, 0, box.size.z),
		box.position + Vector3(box.size.x, box.size.y, 0),
		box.position + Vector3(box.size.x, 0, box.size.z),
		box.position + Vector3(0, box.size.y, box.size.z),
		box.end,
	]
	for corner in corners:
		var point: Vector3 = corner
		var r := point.dot(right)
		var u := point.dot(up)
		var f := point.dot(forward)
		min_r = minf(min_r, r)
		max_r = maxf(max_r, r)
		min_u = minf(min_u, u)
		max_u = maxf(max_u, u)
		# forward 投影仅用于保持相机方向一致，不参与尺寸计算。
		if not is_finite(f):
			return false
	var width := max_r - min_r
	var height := max_u - min_u
	var max_extent := maxf(width, maxf(height, 0.0001))
	var fit_scale := 2.0 / max_extent
	model.scale *= fit_scale
	var fill := clampf(float(spec.get("fill", 0.85)), 0.5, 0.97)
	camera.size = 2.0 / fill
	return true


func _add_directional_light(direction: Vector3, energy: float, color: Color) -> void:
	var light := DirectionalLight3D.new()
	light.light_energy = energy
	light.light_color = color
	light.shadow_enabled = false
	_content.add_child(light)
	var dir := direction.normalized()
	var up := Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	light.look_at_from_position(Vector3.ZERO, dir, up)


func get_current_item() -> String:
	return _current_item


func _draw() -> void:
	if _fallback_symbol.is_empty():
		return
	var rect := Rect2(Vector2.ZERO, size)
	var style := StyleBoxFlat.new()
	style.bg_color = FALLBACK_BG
	style.border_color = FALLBACK_BORDER
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	draw_style_box(style, rect)
	var font := get_theme_default_font()
	var font_size := int(clampf(minf(size.x, size.y) * 0.34, 10.0, 40.0))
	var text_size := font.get_string_size(_fallback_symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline := Vector2((size.x - text_size.x) * 0.5, (size.y + text_size.y * 0.62) * 0.5)
	draw_string(font, baseline, _fallback_symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.92, 0.92, 0.9))


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
