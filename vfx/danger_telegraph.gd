## Zeigt die Fläche eines gegnerischen Schlags vor dem Einschlag am Boden.
class_name DangerTelegraph
extends MeshInstance3D

const SHADER: Shader = preload("res://vfx/shader/gefahr.gdshader")
const HALF_SIZE: float = 5.0

var _material: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * HALF_SIZE * 2.0
	mesh = plane
	_material.shader = SHADER
	_material.render_priority = 10
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.y = 0.04
	visible = false


func show_attack(attack: AttackData) -> void:
	_material.set_shader_parameter(&"from_angle", deg_to_rad(minf(attack.start_angle, attack.end_angle)))
	_material.set_shader_parameter(&"to_angle", deg_to_rad(maxf(attack.start_angle, attack.end_angle)))
	set_progress(0.0, attack.reach + attack.lunge)
	visible = true


## `reach` enthält den noch ausstehenden Vorstoß des Gegners.
func set_progress(progress: float, reach: float) -> void:
	_material.set_shader_parameter(&"reach", reach)
	_material.set_shader_parameter(&"progress", progress)
	_material.set_shader_parameter(&"opacity", clampf(progress * 6.0, 0.0, 1.0))
