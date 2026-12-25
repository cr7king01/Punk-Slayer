## Leuchtende Spur hinter der Klinge, als Mesh in Weltkoordinaten aufgebaut.
class_name SwordTrail
extends MeshInstance3D

const LIFETIME: float = 0.2
const DEGREES_PER_STEP: float = 5.0
const SHADER: Shader = preload("res://vfx/shader/schwertspur.gdshader")

@export var tint: Color = Palette.GOLD

var _inner: PackedVector3Array = PackedVector3Array()
var _outer: PackedVector3Array = PackedVector3Array()
var _ages: PackedFloat32Array = PackedFloat32Array()
var _mesh: ImmediateMesh = ImmediateMesh.new()
var _material: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shader = SHADER
	_material.set_shader_parameter(&"tint", tint)
	mesh = _mesh


func set_intensity(value: float) -> void:
	_material.set_shader_parameter(&"intensity", value)


func clear() -> void:
	_inner.clear()
	_outer.clear()
	_ages.clear()


## Fügt den Bogen zwischen zwei Klingenstellungen (Gier, Neigung in Grad) ein.
func add_arc(origin: Vector3, body: Basis, from: Vector2, to: Vector2, near: float, far: float) -> void:
	var steps: int = maxi(ceili(from.distance_to(to) / DEGREES_PER_STEP), 1)
	for i: int in range(1, steps + 1):
		var pose: Vector2 = from.lerp(to, float(i) / float(steps))
		var direction: Vector3 = body * CharacterRig.blade_basis(pose) * Vector3.FORWARD
		_inner.append(origin + direction * near)
		_outer.append(origin + direction * far)
		_ages.append(0.0)


func _physics_process(delta: float) -> void:
	for i: int in _ages.size():
		_ages[i] += delta
	while not _ages.is_empty() and _ages[0] >= LIFETIME:
		_ages.remove_at(0)
		_inner.remove_at(0)
		_outer.remove_at(0)
	_mesh.clear_surfaces()
	if _ages.size() < 2:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _material)
	for i: int in _ages.size():
		var age: float = _ages[i] / LIFETIME
		_mesh.surface_set_uv(Vector2(age, 0.0))
		_mesh.surface_add_vertex(_inner[i])
		_mesh.surface_set_uv(Vector2(age, 1.0))
		_mesh.surface_add_vertex(_outer[i])
	_mesh.surface_end()
