class_name KillBurst
extends Node3D
## 击杀粒子（28 粒、0.45s，1.2s 后自动释放）。

const LIFETIME := 0.45
const AMOUNT := 28
const FREE_AFTER := 1.2
const SPARK_PATH := "res://Assets/Textures/VFX/spark_04.png"

var _age: float = 0.0


static func spawn_at(parent: Node, world_position: Vector3) -> KillBurst:
	var burst := KillBurst.new()
	burst.name = "KillBurst"
	parent.add_child(burst)
	burst.global_position = world_position
	return burst


func _ready() -> void:
	var particles := GPUParticles3D.new()
	particles.name = "Particles"
	particles.amount = AMOUNT
	particles.lifetime = LIFETIME
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.emitting = true
	var process_material := ParticleProcessMaterial.new()
	process_material.direction = Vector3.UP
	process_material.spread = 180.0
	process_material.initial_velocity_min = 2.5
	process_material.initial_velocity_max = 6.0
	process_material.gravity = Vector3(0, -6.0, 0)
	process_material.color = Color(1.0, 0.72, 0.25, 1.0)
	particles.process_material = process_material
	var quad := QuadMesh.new()
	quad.size = Vector2(0.22, 0.22)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	if ResourceLoader.exists(SPARK_PATH):
		var texture: Resource = ResourceLoader.load(SPARK_PATH)
		if texture is Texture2D:
			material.albedo_texture = texture as Texture2D
	quad.material = material
	particles.draw_pass_1 = quad
	add_child(particles)


func _process(delta: float) -> void:
	_age += delta
	if _age >= FREE_AFTER:
		queue_free()
