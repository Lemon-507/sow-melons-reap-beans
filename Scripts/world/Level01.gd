class_name Level01Controller
extends Node
## Level01 导演（挂在根节点下的 Director）：构建关卡、快照抓取/恢复与动态实体调度。

const KIT_ROOT := "res://Assets/Models/Environment/NatureKit/"
const PLAYER_SPAWN := Vector3(0.0, 1.05, 13.0)
const GUIDE_POSITION := Vector3(-1.8, 0.0, 11.9)
const SHOP_POSITION := Vector3(-5.269635, 0.0, 10.200746)
const SHIP_POSITION := Vector3(-5.8, 0.0, 13.0)
const BOSS_PLOT_POSITION := Vector3(4.8138185, 0.0, 0.0)
const PLOT_POSITIONS := [
	{"name": "Plot01", "id": "plot_01", "pos": Vector3(-10.0, 0.0, -3.0)},
	{"name": "Plot02", "id": "plot_02", "pos": Vector3(-6.0, 0.0, -3.0)},
	{"name": "Plot03", "id": "plot_03", "pos": Vector3(-10.0, 0.0, 1.0)},
	{"name": "Plot04", "id": "plot_04", "pos": Vector3(-6.0, 0.0, 1.0)},
]
const WALL_SEGMENT_COUNT := 11
const WALL_SEGMENT_SPACING := 2.78
const WALL_SEGMENT_WIDTH := 2.85
const WALL_VISUAL_DEPTH := 0.9
const TREE_HEIGHT_MIN := 5.2
const TREE_HEIGHT_MAX := 8.0
const PATH_TILE_SCALE := Vector3(2.0, 0.4, 2.0)
const PATH_TILE_TOP_LOCAL := 0.27
const PATH_TILES := [
	Vector2(0, 12), Vector2(0, 14), Vector2(-2, 12), Vector2(-2, 10), Vector2(-4, 10), Vector2(-5, 10),
	Vector2(-1, 8), Vector2(0, 6), Vector2(2, 4), Vector2(3, 2), Vector2(4, 2),
	Vector2(-3, 8), Vector2(-4, 6), Vector2(-5, 4), Vector2(-6, 2), Vector2(-7, 0), Vector2(-8, 0), Vector2(-9, 2),
	Vector2(2, 12), Vector2(4, 12), Vector2(5, 12), Vector2(4, 5), Vector2(5, 6), Vector2(6, 7),
	Vector2(2, -2), Vector2(4, -3), Vector2(4, -5), Vector2(-11, 8), Vector2(-12, 6), Vector2(10, 4),
]
const TREE_PATHS := [
	"tree_pineTallA.glb", "tree_default.glb", "tree_oak.glb", "tree_pineRoundA.glb",
	"tree_tall.glb", "tree_pineTallB.glb", "tree_detailed.glb", "tree_pineDefaultA.glb",
]
const KIT_STONE_TINTS := [Color(0.42, 0.4, 0.36), Color(0.5, 0.48, 0.44)]

var _root: Node3D
var _player: PlayerController
var _player_tool: PlayerTool
var _camera: Camera3D
var _hud: HUD
var _speech_bubble: SpeechBubble
var _shop_panel: ShopPanel
var _result_panel: ResultPanel
var _pause_menu: PauseMenu
var _guide: GuideNPC
var _shop_terminal: ShopTerminal
var _boss_plot: BossPlot
var _plots: Array[Plot] = []
var _spawner: MushroomSpawner
var _overview_camera: Camera3D
var _geometry: Node3D
var _props: Node3D
var _restoring_snapshot: bool = false


func _ready() -> void:
	add_to_group("level_controller")
	# 场景根是 Director 的父节点；在子节点 _ready 中不能安全给父节点添加兄弟节点，
	# 因此延迟到场景搭建完毕后的 deferred 阶段完成关卡构建与待恢复快照应用。
	call_deferred("_initialize_level")


func _initialize_level() -> void:
	_root = get_parent() as Node3D
	_build_world_environment()
	_build_geometry()
	_build_player()
	_build_props()
	_build_spawner()
	_build_overview_camera()
	_build_ui()
	if SaveManager.has_pending_load():
		var snapshot := SaveManager.consume_pending_snapshot()
		restore_snapshot(snapshot)
		SaveManager.finish_pending_restore()


func get_root() -> Node3D:
	return _root


func get_player() -> PlayerController:
	return _player


func get_hud() -> HUD:
	return _hud


func get_plot_by_id(plot_id: String) -> Plot:
	for plot in _plots:
		if plot != null and is_instance_valid(plot) and plot.plot_id == plot_id:
			return plot
	return null


# ================================================================ 构建：环境

func _build_world_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.36, 0.52, 0.76)
	sky_material.sky_horizon_color = Color(0.66224, 0.67174, 0.68674)
	sky_material.sky_curve = 0.12
	sky_material.ground_bottom_color = Color(0.24, 0.29, 0.22)
	sky_material.ground_horizon_color = Color(0.66224, 0.67174, 0.68674)
	sky_material.ground_curve = 0.1
	sky_material.sun_angle_max = 24.0
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.glow_enabled = true
	environment.glow_intensity = 0.35
	environment.glow_bloom = 0.04
	environment.glow_hdr_threshold = 1.0
	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	world_environment.environment = environment
	_root.add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-60.0, 150.0, 0.0)
	sun.light_color = Color(1.0, 0.95, 0.84, 1.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	_root.add_child(sun)


func _build_geometry() -> void:
	_geometry = Node3D.new()
	_geometry.name = "Geometry"
	_root.add_child(_geometry)
	_build_ground()
	_build_walls()
	_build_platforms_and_steps()
	_build_cover()
	_build_boundary_trees()
	_build_decoration()


func _make_static_box(parent: Node, node_name: String, size: Vector3, center: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	var shape_node := CollisionShape3D.new()
	shape_node.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = size
	shape_node.shape = box
	body.add_child(shape_node)
	var visual := Node3D.new()
	visual.name = "Visual"
	body.add_child(visual)
	parent.add_child(body)
	return body


func _build_ground() -> void:
	var ground := _make_static_box(_geometry, "Ground", Vector3(30.0, 0.5, 30.0), Vector3(0.0, -0.25, 0.0))
	var visual := ground.get_node("Visual") as Node3D
	for gx in range(6):
		for gz in range(6):
			var tile := _spawn_kit_model(visual, "ground_grass.glb", {
				"name": "GrassTile",
				"scale": 1.0,
				"bottom": true,
			})
			if tile != null:
				tile.scale = Vector3(5.0, 1.0, 5.0)
				tile.position = Vector3(-12.5 + float(gx) * 5.0, 0.25, -12.5 + float(gz) * 5.0)
	for index in range(PATH_TILES.size()):
		var point: Vector2 = PATH_TILES[index]
		var tile := _spawn_kit_model(visual, "ground_pathTile.glb", {
			"name": "PathTile",
			"scale": 1.0,
			"bottom": true,
			"yaw": 90.0 if index % 3 == 1 else 0.0,
		})
		if tile != null:
			tile.scale = PATH_TILE_SCALE
			tile.position = Vector3(point.x, PATH_TILE_TOP_LOCAL, point.y)


func _build_walls() -> void:
	var north := _make_static_box(_geometry, "WallNorth", Vector3(30.6, 1.5, 0.3), Vector3(0.0, 0.75, -15.15))
	_build_wall_visual(north, "north")
	var south := _make_static_box(_geometry, "WallSouth", Vector3(30.6, 1.5, 0.3), Vector3(0.0, 0.75, 15.15))
	_build_wall_visual(south, "south")
	var east := _make_static_box(_geometry, "WallEast", Vector3(0.3, 1.5, 30.6), Vector3(15.15, 0.75, 0.0))
	_build_wall_visual(east, "east")
	var west := _make_static_box(_geometry, "WallWest", Vector3(0.3, 1.5, 30.6), Vector3(-15.15, 0.75, 0.0))
	_build_wall_visual(west, "west")


func _build_wall_visual(body: StaticBody3D, edge: String) -> void:
	var visual := body.get_node("Visual") as Node3D
	var horizontal := edge == "north" or edge == "south"
	for index in range(WALL_SEGMENT_COUNT):
		var offset := -13.9 + float(index) * WALL_SEGMENT_SPACING
		var model_name := "cliff_block_rock.glb" if index % 2 == 0 else "cliff_block_stone.glb"
		var block := _spawn_kit_model(visual, model_name, {
			"name": "WallBlock%d" % index,
			"scale": 1.0,
			"bottom": true,
		})
		if block == null:
			continue
		if horizontal:
			block.scale = Vector3(WALL_SEGMENT_WIDTH, 1.5, WALL_VISUAL_DEPTH)
			var z_local := -0.25 if edge == "north" else 0.25
			block.position = Vector3(offset, -0.75, z_local)
		else:
			block.scale = Vector3(WALL_VISUAL_DEPTH, 1.5, WALL_SEGMENT_WIDTH)
			var x_local := 0.25 if edge == "east" else -0.25
			block.position = Vector3(x_local, -0.75, offset)
	# 墙顶少量岩石，形成自然轮廓（纯视觉）。
	for index in range(0, WALL_SEGMENT_COUNT, 3):
		var offset := -13.2 + float(index) * WALL_SEGMENT_SPACING
		var rock_name := "rock_largeA.glb" if index % 4 == 0 else "rock_largeB.glb"
		var rock := _spawn_kit_model(visual, rock_name, {
			"name": "WallTopRock%d" % index,
			"target_longest": 1.8,
			"bottom": true,
			"yaw": float(index) * 31.0,
		})
		if rock == null:
			continue
		if horizontal:
			rock.position = Vector3(offset, 0.72, -0.28 if edge == "north" else 0.28)
		else:
			rock.position = Vector3(0.28 if edge == "east" else -0.28, 0.72, offset)
	# 外侧深色石块压边。
	for index in range(2, WALL_SEGMENT_COUNT, 4):
		var offset := -12.6 + float(index) * WALL_SEGMENT_SPACING
		var block := _spawn_kit_model(visual, "cliff_block_stone.glb", {
			"name": "WallOuterBlock%d" % index,
			"scale": 1.0,
			"bottom": true,
		})
		if block == null:
			continue
		if horizontal:
			block.scale = Vector3(2.85, 1.9, 1.2)
			block.position = Vector3(offset, -0.75, -0.95 if edge == "north" else 0.95)
		else:
			block.scale = Vector3(1.2, 1.9, 2.85)
			block.position = Vector3(0.95 if edge == "east" else -0.95, -0.75, offset)


func _build_platforms_and_steps() -> void:
	for platform_data in [
		{"name": "PlatformA", "center": Vector3(5.0, 0.75, -8.0)},
		{"name": "PlatformB", "center": Vector3(5.0, 0.75, 8.0)},
	]:
		var platform := _make_static_box(_geometry, str(platform_data["name"]), Vector3(3.0, 1.5, 3.0), platform_data["center"])
		var visual := platform.get_node("Visual") as Node3D
		for side in [-0.75, 0.75]:
			var block := _spawn_kit_model(visual, "cliff_block_stone.glb", {
				"name": "PlatformBlock",
				"scale": 1.0,
				"bottom": true,
			})
			if block != null:
				block.scale = Vector3(1.5, 1.5, 3.0)
				block.position = Vector3(float(side), -0.75, 0.0)
		var cap := _spawn_kit_model(visual, "platform_grass.glb", {
			"name": "PlatformTop",
			"scale": 1.0,
			"bottom": true,
		})
		if cap != null:
			# 顶面严格保持 y=1.5（body 中心 y=0.75 + 局部 0.668 + 0.082）。
			cap.scale = Vector3(3.3, 1.0, 4.1)
			cap.position = Vector3(0.0, 0.668, 0.0)
	for step_data in [
		{"name": "StepA", "center": Vector3(5.0, 0.25, -10.25)},
		{"name": "StepB", "center": Vector3(5.0, 0.25, 10.25)},
	]:
		var step := _make_static_box(_geometry, str(step_data["name"]), Vector3(1.5, 0.5, 1.5), step_data["center"])
		var visual := step.get_node("Visual") as Node3D
		var block := _spawn_kit_model(visual, "cliff_block_stone.glb", {
			"name": "StepBlock",
			"scale": 1.0,
			"bottom": true,
		})
		if block != null:
			block.scale = Vector3(1.5, 0.5, 1.5)
			block.position = Vector3(0.0, -0.25, 0.0)


func _build_cover() -> void:
	var cover := _make_static_box(_geometry, "CoverG", Vector3(1.0, 0.6, 1.0), Vector3(-3.0, 0.3, 11.0))
	var visual := cover.get_node("Visual") as Node3D
	var tall := _spawn_kit_model(visual, "rock_tallA.glb", {
		"name": "CoverRock", "target_longest": 0.62, "bottom": true, "yaw": 25.0,
	})
	if tall != null:
		tall.position = Vector3(0.0, -0.3, 0.0)
	var flat_a := _spawn_kit_model(visual, "rock_largeA.glb", {
		"name": "CoverBaseA", "target_longest": 0.85, "bottom": true, "yaw": -15.0,
	})
	if flat_a != null:
		flat_a.position = Vector3(0.25, -0.3, 0.18)
	var flat_b := _spawn_kit_model(visual, "rock_largeC.glb", {
		"name": "CoverBaseB", "target_longest": 0.7, "bottom": true, "yaw": 50.0,
	})
	if flat_b != null:
		flat_b.position = Vector3(-0.28, -0.3, -0.2)
	var log := _spawn_kit_model(visual, "log.glb", {
		"name": "CoverLog", "target_longest": 1.1, "bottom": true, "yaw": 60.0,
	})
	if log != null:
		log.position = Vector3(0.0, -0.3, -0.35)


func _build_boundary_trees() -> void:
	var trees := Node3D.new()
	trees.name = "BoundaryTrees"
	_geometry.add_child(trees)
	var positions: Array[Vector3] = []
	for index in range(8):
		var x := -13.3 + float(index) * 3.8
		positions.append(Vector3(x, 0.0, -17.2))
		positions.append(Vector3(x + 1.1, 0.0, 17.2))
	for index in range(5):
		var z := -11.0 + float(index) * 5.5
		positions.append(Vector3(17.2, 0.0, z))
		positions.append(Vector3(-17.2, 0.0, z + 1.4))
	for index in range(positions.size()):
		var model_name: String = TREE_PATHS[index % TREE_PATHS.size()]
		var height := lerpf(TREE_HEIGHT_MIN, TREE_HEIGHT_MAX, float((index * 37) % 10) / 9.0)
		var tree := _spawn_kit_model(trees, model_name, {
			"name": "BoundaryTree%d" % index,
			"target_height": height,
			"bottom": true,
			"yaw": float((index * 53) % 360),
		})
		if tree != null:
			tree.position = positions[index]


func _build_decoration() -> void:
	var decor := Node3D.new()
	decor.name = "EnvironmentDecor"
	_geometry.add_child(decor)
	# 坠毁点旁营地（避开飞船碰撞盒与交互物）。
	var camp := [
		{"model": "tent_smallClosed.glb", "pos": Vector3(-12.1, 0.0, 12.4), "longest": 2.2, "yaw": 28.0},
		{"model": "campfire_stones.glb", "pos": Vector3(-10.4, 0.0, 13.1), "longest": 1.35, "yaw": 15.0},
		{"model": "log.glb", "pos": Vector3(-10.1, 0.0, 12.0), "longest": 1.5, "yaw": 62.0},
		{"model": "pot_small.glb", "pos": Vector3(-11.3, 0.0, 13.6), "longest": 0.55, "yaw": 10.0},
		{"model": "sign.glb", "pos": Vector3(-3.1, 0.0, 13.5), "height": 1.0, "yaw": -25.0},
		{"model": "tent_smallOpen.glb", "pos": Vector3(-12.6, 0.0, -10.6), "longest": 2.0, "yaw": 150.0},
		{"model": "campfire_logs.glb", "pos": Vector3(-11.2, 0.0, -11.4), "longest": 1.1, "yaw": 0.0},
		{"model": "log_stack.glb", "pos": Vector3(12.4, 0.0, 11.8), "longest": 1.5, "yaw": 90.0},
	]
	for index in range(camp.size()):
		var item: Dictionary = camp[index]
		var opts := {"name": "CampDecor%d" % index, "bottom": true, "yaw": float(item.get("yaw", 0.0))}
		if item.has("height"):
			opts["target_height"] = float(item["height"])
		else:
			opts["target_longest"] = float(item.get("longest", 1.0))
		var node := _spawn_kit_model(decor, str(item["model"]), opts)
		if node != null:
			node.position = item["pos"]
	# 边缘花草与低矮灌木（远离田块/Boss 中心/交互物）。
	var small_decor := [
		Vector3(-13.0, 0, 9.0), Vector3(-12.5, 0, 8.2), Vector3(-13.4, 0, 6.0), Vector3(-12.8, 0, 2.0),
		Vector3(12.6, 0, 9.6), Vector3(13.2, 0, 8.4), Vector3(12.9, 0, 3.5), Vector3(12.4, 0, -2.5),
		Vector3(13.1, 0, -6.0), Vector3(12.5, 0, -9.8), Vector3(11.6, 0, -12.0), Vector3(9.8, 0, -13.1),
		Vector3(5.5, 0, -13.0), Vector3(1.5, 0, -12.8), Vector3(-1.8, 0, -13.2), Vector3(-5.5, 0, -12.9),
		Vector3(-9.5, 0, -13.0), Vector3(-12.7, 0, -8.8), Vector3(-13.2, 0, -5.0), Vector3(-12.4, 0, -1.5),
		Vector3(8.2, 0, 13.0), Vector3(4.6, 0, 12.9), Vector3(0.8, 0, 13.5), Vector3(-8.0, 0, 8.9),
		Vector3(10.2, 0, 5.5), Vector3(11.8, 0, 10.8), Vector3(-10.2, 0, -8.6), Vector3(13.5, 0, -0.5),
	]
	var small_models := [
		"flower_redA.glb", "flower_yellowA.glb", "flower_purpleA.glb", "grass.glb",
		"grass_large.glb", "plant_bush.glb", "plant_bushSmall.glb", "flower_redB.glb",
		"flower_yellowB.glb", "grass_leafs.glb", "plant_bushTriangle.glb", "flower_purpleB.glb",
	]
	for index in range(small_decor.size()):
		var model_name: String = small_models[index % small_models.size()]
		var node := _spawn_kit_model(decor, model_name, {
			"name": "SmallDecor%d" % index,
			"target_longest": 0.55 if "flower" in model_name else 0.65,
			"bottom": true,
			"yaw": float((index * 47) % 360),
		})
		if node != null:
			node.position = small_decor[index]
	# 内沿木栅栏（纯视觉，不挡路；靠近边界）。
	var fence_positions := [
		{"pos": Vector3(-9.0, 0.0, -14.2), "yaw": 0.0},
		{"pos": Vector3(-5.0, 0.0, -14.2), "yaw": 0.0},
		{"pos": Vector3(9.5, 0.0, -14.2), "yaw": 0.0},
		{"pos": Vector3(13.4, 0.0, -3.0), "yaw": 90.0},
		{"pos": Vector3(13.4, 0.0, 3.2), "yaw": 90.0},
		{"pos": Vector3(-13.4, 0.0, 4.8), "yaw": 90.0},
	]
	for index in range(fence_positions.size()):
		var data: Dictionary = fence_positions[index]
		var fence := _spawn_kit_model(decor, "fence_planks.glb", {
			"name": "Fence%d" % index,
			"scale": 1.0,
			"bottom": true,
			"yaw": float(data["yaw"]),
		})
		if fence != null:
			fence.scale = Vector3(2.4, 1.5, 1.4)
			fence.position = data["pos"]


func _spawn_kit_model(parent: Node, model_file: String, opts: Dictionary) -> Node3D:
	var model := ModelUtil.create_model(parent, KIT_ROOT + model_file, opts)
	if model != null:
		model.add_to_group("nature_kit")
	return model


# ================================================================ 构建：玩家 / 道具 / UI

func _build_player() -> void:
	_player = PlayerController.new()
	_player.name = "Player"
	_player.position = PLAYER_SPAWN
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	collision.shape = capsule
	_player.add_child(collision)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, 0.7, 0.0)
	_player.add_child(head)
	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	_camera.fov = 70.0
	_camera.current = true
	head.add_child(_camera)
	var viewmodel := ViewModel.new()
	viewmodel.name = "ViewModel"
	viewmodel.position = Vector3(0.17, -0.14, -0.31)
	_camera.add_child(viewmodel)
	var interaction := InteractionComponent.new()
	interaction.name = "Interaction"
	_player.add_child(interaction)
	_player_tool = PlayerTool.new()
	_player_tool.name = "PlayerTool"
	_player.add_child(_player_tool)
	_root.add_child(_player)
	# 初始朝向 -Z（yaw 0）。
	_player.rotation.y = 0.0


func _build_props() -> void:
	_props = Node3D.new()
	_props.name = "Props"
	_root.add_child(_props)
	_guide = GuideNPC.new()
	_guide.name = "GuideNPC"
	_guide.position = GUIDE_POSITION
	_props.add_child(_guide)
	_shop_terminal = ShopTerminal.new()
	_shop_terminal.name = "ShopTerminal"
	_shop_terminal.position = SHOP_POSITION
	_props.add_child(_shop_terminal)
	for data in PLOT_POSITIONS:
		var plot := Plot.new()
		plot.name = str(data["name"])
		plot.position = data["pos"]
		plot.setup(str(data["id"]))
		_props.add_child(plot)
		_plots.append(plot)
	_boss_plot = BossPlot.new()
	_boss_plot.name = "BossPlot"
	_boss_plot.position = BOSS_PLOT_POSITION
	_props.add_child(_boss_plot)
	var ship := CrashedShip.new()
	ship.name = "CrashedShip"
	ship.position = SHIP_POSITION
	_props.add_child(ship)


func _build_spawner() -> void:
	_spawner = MushroomSpawner.new()
	_spawner.name = "MushroomSpawner"
	_root.add_child(_spawner)


func _build_overview_camera() -> void:
	_overview_camera = Camera3D.new()
	_overview_camera.name = "OverviewCamera"
	_overview_camera.position = Vector3(0.0, 24.0, 0.0)
	_overview_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_overview_camera.fov = 70.0
	_overview_camera.current = false
	_root.add_child(_overview_camera)


func _build_ui() -> void:
	_hud = HUD.new()
	_hud.name = "HUD"
	_root.add_child(_hud)
	_speech_bubble = SpeechBubble.new()
	_speech_bubble.name = "SpeechBubble"
	_root.add_child(_speech_bubble)
	_shop_panel = ShopPanel.new()
	_shop_panel.name = "ShopPanel"
	_root.add_child(_shop_panel)
	_result_panel = ResultPanel.new()
	_result_panel.name = "ResultPanel"
	_root.add_child(_result_panel)
	_pause_menu = PauseMenu.new()
	_pause_menu.name = "PauseMenu"
	_root.add_child(_pause_menu)


# ================================================================ 动态实体生成

func toast(text: String) -> void:
	if _hud != null and is_instance_valid(_hud):
		_hud.toast(text)
		return
	if get_tree() != null:
		var hud := get_tree().get_first_node_in_group("hud")
		if hud != null and hud.has_method("toast"):
			hud.call("toast", text)


func spawn_item_pickup(item_id: String, value: int, ammo: int, position_value: Vector3, _from_drop: bool = false) -> ItemPickup:
	var pickup := ItemPickup.new()
	pickup.setup_data(item_id, value, ammo)
	pickup.name = "CorePickup" if ItemPickup.CORE_ITEMS.has(item_id) else "ItemPickup"
	_root.add_child(pickup)
	pickup.global_position = position_value
	return pickup


func spawn_core_pickup(kind: String, value: int, death_position: Vector3) -> ItemPickup:
	var item_id := "elite_core" if kind == Monster.KIND_ELITE else "base_core"
	var y := _ground_height_for_pickup(death_position.x, death_position.z, death_position.y)
	var pickup := spawn_item_pickup(item_id, value, -1, Vector3(death_position.x, y, death_position.z))
	return pickup


func spawn_boss_core_at(death_position: Vector3) -> ItemPickup:
	var y := _ground_height_for_pickup(death_position.x, death_position.z, death_position.y)
	var pickup := spawn_item_pickup("boss_core", -1, -1, Vector3(death_position.x, y, death_position.z))
	return pickup


func _ground_height_for_pickup(x: float, z: float, _fallback_death_y: float) -> float:
	var space := _root.get_world_3d().direct_space_state
	if space == null:
		return 0.35
	var excludes: Array[RID] = []
	for group_name in ["player", "monsters", "boss"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node is CollisionObject3D:
				excludes.append((node as CollisionObject3D).get_rid())
	# 从足够高而下取地面；不拿死亡高度兜底，保证无论何时死亡都落在地面/平台上。
	var query := PhysicsRayQueryParameters3D.create(Vector3(x, 60.0, z), Vector3(x, -10.0, z), 1, excludes)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return 0.35
	return float((hit["position"] as Vector3).y) + 0.35


func spawn_monster(kind: String, plot: Node3D, position_value: Vector3, hp_override: int = -1) -> Monster:
	var monster := Monster.new()
	monster.setup(kind, plot)
	monster.name = "EliteMonster" if kind == Monster.KIND_ELITE else "CarrotMonster"
	_root.add_child(monster)
	monster.global_position = position_value
	if hp_override > 0:
		monster.hp = clampi(hp_override, 0, monster.max_hp)
	return monster


func spawn_pest(plot: Plot, angle: float) -> Pest:
	var pest := Pest.new()
	pest.setup(plot, angle)
	pest.name = "Pest"
	_root.add_child(pest)
	return pest


func spawn_boss_at(plot: Node3D, position_value: Vector3) -> Boss:
	var boss := Boss.new()
	boss.name = "Boss"
	boss.plot_ref = plot
	_root.add_child(boss)
	boss.global_position = position_value
	if plot != null and plot.has_method("set_boss_node"):
		plot.call("set_boss_node", boss)
	return boss


# ================================================================ 快照

func capture_snapshot() -> Dictionary:
	var plots_data: Array = []
	for plot in _plots:
		plots_data.append(plot.capture_state())
	var boss_node: Node3D = null
	if _boss_plot != null:
		var candidate: Variant = _boss_plot.get("_boss")
		if is_instance_valid(candidate) and candidate is Node3D and (candidate as Node3D).is_inside_tree():
			boss_node = candidate as Node3D
	if boss_node == null:
		var group_boss := get_tree().get_first_node_in_group("boss") as Node3D
		if group_boss != null and is_instance_valid(group_boss):
			boss_node = group_boss
	var mushrooms: Array = []
	for node in get_tree().get_nodes_in_group("mushrooms"):
		if node is Node3D:
			mushrooms.append({"pos": [node.global_position.x, node.global_position.y, node.global_position.z]})
	var pickups: Array = []
	for node in get_tree().get_nodes_in_group("item_pickups"):
		if node is ItemPickup:
			var pickup := node as ItemPickup
			pickups.append({
				"item_id": pickup.item_id,
				"value": pickup.value,
				"ammo": pickup.ammo,
				"pos": [pickup.global_position.x, pickup.global_position.y, pickup.global_position.z],
				"yaw": pickup.rotation.y,
			})
	var monsters: Array = []
	for node in get_tree().get_nodes_in_group("monsters"):
		if node is Monster:
			monsters.append((node as Monster).capture_state())
	var pests: Array = []
	for node in get_tree().get_nodes_in_group("pests"):
		if node is Pest:
			pests.append((node as Pest).capture_state())
	var spores: Array = []
	for node in get_tree().get_nodes_in_group("spores"):
		if node is SporeProjectile:
			spores.append((node as SporeProjectile).capture_state())
	return {
		"run_state": RunState.serialize_state(),
		"player": _player.capture_state(),
		"tool": _player_tool.capture_state(),
		"plots": plots_data,
		"boss_plot": _boss_plot.capture_state(),
		"boss": boss_node.capture_snapshot() if boss_node != null and boss_node.has_method("capture_snapshot") else null,
		"spawner": _spawner.capture_state(),
		"mushrooms": mushrooms,
		"pickups": pickups,
		"monsters": monsters,
		"pests": pests,
		"spores": spores,
		"guide": _guide.capture_state(),
	}


func restore_snapshot(snapshot: Dictionary) -> void:
	if _restoring_snapshot:
		return
	_restoring_snapshot = true
	_despawn_dynamic_entities()
	if _hud != null:
		_hud.clear_toast()
		_hud.clear_boss_warning()
	RunState.restore_state(snapshot.get("run_state", {}))
	_player.restore_state(snapshot.get("player", {}))
	_player_tool.restore_state(snapshot.get("tool", {}))
	# 地块
	var plots_data: Array = snapshot.get("plots", [])
	for index in range(plots_data.size()):
		var plot_data: Dictionary = plots_data[index]
		var plot := get_plot_by_id(str(plot_data.get("plot_id", "")))
		if plot == null and index < _plots.size():
			plot = _plots[index]
		if plot != null:
			plot.restore_state(plot_data)
	_boss_plot.restore_state(snapshot.get("boss_plot", {}))
	_guide.restore_state(snapshot.get("guide", {}))
	# 蘑菇刷新器与蘑菇
	_spawner.restore_state(snapshot.get("spawner", {}))
	for mushroom_data in snapshot.get("mushrooms", []):
		if mushroom_data is Dictionary:
			_spawner.spawn_mushroom_at(_vec3_from(mushroom_data.get("pos"), Vector3.ZERO))
	# 掉落物
	for pickup_data in snapshot.get("pickups", []):
		if not (pickup_data is Dictionary):
			continue
		var data: Dictionary = pickup_data
		var pickup_item_id := str(data.get("item_id", ""))
		var pickup_position := _vec3_from(data.get("pos"), Vector3.ZERO)
		# 兼容旧存档：即使存档里核心被记在空中，读取时也重新贴回地面/平台。
		if ItemPickup.CORE_ITEMS.has(pickup_item_id):
			pickup_position.y = _ground_height_for_pickup(pickup_position.x, pickup_position.z, pickup_position.y)
		var pickup := spawn_item_pickup(
			pickup_item_id,
			int(data.get("value", -1)),
			int(data.get("ammo", -1)),
			pickup_position
		)
		pickup.rotation.y = float(data.get("yaw", 0.0))
	# 怪物（Boss 二阶段精英与地块怪）
	for monster_data in snapshot.get("monsters", []):
		if not (monster_data is Dictionary):
			continue
		var data: Dictionary = monster_data
		var plot_id := str(data.get("plot_id", ""))
		var plot: Plot = get_plot_by_id(plot_id) if not plot_id.is_empty() else null
		var kind := str(data.get("kind", Monster.KIND_CARROT))
		var monster := spawn_monster(kind, plot, _vec3_from(data.get("pos"), Vector3.ZERO), -1)
		monster.restore_state(data)
		if plot != null:
			plot.monster_ref = monster
	# 害虫
	for pest_data in snapshot.get("pests", []):
		if not (pest_data is Dictionary):
			continue
		var data: Dictionary = pest_data
		var plot: Plot = get_plot_by_id(str(data.get("plot_id", "")))
		if plot == null:
			continue
		var pest := spawn_pest(plot, float(data.get("angle", 0.0)))
		pest.hp = clampi(int(data.get("hp", pest.max_hp)), 0, pest.max_hp)
		pest.max_hp = maxi(1, int(data.get("max_hp", pest.max_hp)))
	# 孢子弹
	for spore_data in snapshot.get("spores", []):
		if not (spore_data is Dictionary):
			continue
		var spore := SporeProjectile.new()
		_root.add_child(spore)
		spore.restore_state(spore_data)
	# Boss
	var boss_data: Variant = snapshot.get("boss", null)
	if boss_data is Dictionary:
		var boss := spawn_boss_at(_boss_plot, _vec3_from((boss_data as Dictionary).get("pos"), _boss_plot.global_position + Vector3(0, 1.6, 0)))
		boss.restore_snapshot(boss_data)
	_restoring_snapshot = false
	if get_tree() != null:
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _despawn_dynamic_entities() -> void:
	for group_name in ["boss_fx", "spores", "pests", "monsters", "boss", "item_pickups", "mushrooms"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node == null or not is_instance_valid(node):
				continue
			var parent := node.get_parent()
			if parent != null:
				parent.remove_child(node)
			node.queue_free()
	if _boss_plot != null:
		_boss_plot.set("_boss", null)
	for plot in _plots:
		plot.monster_ref = null
		plot.pest_count = 0


func _vec3_from(value: Variant, fallback: Vector3) -> Vector3:
	if value is Array and (value as Array).size() == 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return fallback
