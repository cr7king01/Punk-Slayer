## Autoload "Vfx": Funken, Druckwellen und Schadenszahlen aus festen Vorräten.
extends Node

var _sparks: NodePool
var _rings: NodePool
var _numbers: NodePool


func _ready() -> void:
	_sparks = NodePool.new(self, 16, _make_sparks)
	_rings = NodePool.new(self, 12, FxRing.new)
	_numbers = NodePool.new(self, 32, FxNumber.new)


## `strength` von 0 bis 1 bestimmt Menge, Tempo und Größe.
func sparks(at: Vector3, direction: Vector3, color: Color, strength: float) -> void:
	var node: GPUParticles3D = _sparks.take() as GPUParticles3D
	var process: ParticleProcessMaterial = node.process_material as ParticleProcessMaterial
	process.direction = (direction + Vector3.UP * 0.5).normalized()
	process.initial_velocity_min = lerpf(3.0, 6.0, strength)
	process.initial_velocity_max = lerpf(7.0, 15.0, strength)
	process.color = color
	node.amount_ratio = lerpf(0.3, 1.0, strength)
	node.global_position = at
	node.restart()


func ring(at: Vector3, radius: float, color: Color, duration: float = 0.35) -> void:
	(_rings.take() as FxRing).play(at, radius, color, duration)


func number(at: Vector3, value: float, color: Color, big: bool = false) -> void:
	(_numbers.take() as FxNumber).play(at, str(maxi(roundi(value), 1)), color, 92 if big else 56)


func word(at: Vector3, content: String, color: Color) -> void:
	(_numbers.take() as FxNumber).play(at + Vector3.UP * 0.5, content, color, 60)


func _make_sparks() -> GPUParticles3D:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.spread = 48.0
	process.gravity = Vector3(0.0, -18.0, 0.0)
	process.damping_min = 2.0
	process.damping_max = 5.0
	process.scale_min = 0.5
	process.scale_max = 1.4
	process.particle_flag_align_y = true
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	var shrink_texture: CurveTexture = CurveTexture.new()
	shrink_texture.curve = shrink
	process.scale_curve = shrink_texture

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	var streak: BoxMesh = BoxMesh.new()
	streak.size = Vector3(0.045, 0.3, 0.045)
	streak.material = mat

	var node: GPUParticles3D = GPUParticles3D.new()
	node.amount = 36
	node.lifetime = 0.45
	node.one_shot = true
	node.explosiveness = 1.0
	node.emitting = false
	node.process_material = process
	node.draw_pass_1 = streak
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return node
