## Ringförmige Druckwelle am Boden.
class_name FxRing
extends MeshInstance3D

const SHADER: Shader = preload("res://vfx/shader/ring.gdshader")

var _time: float = 0.0
var _duration: float = 0.0


func _init() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	mesh = plane
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADER
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false


func play(at: Vector3, radius: float, color: Color, duration: float) -> void:
	global_position = Vector3(at.x, 0.05, at.z)
	scale = Vector3(radius, 1.0, radius)
	_duration = duration
	_time = 0.0
	set_instance_shader_parameter(&"tint", color)
	set_instance_shader_parameter(&"progress", 0.0)
	visible = true


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	set_instance_shader_parameter(&"progress", _time / _duration)
	if _time >= _duration:
		visible = false
