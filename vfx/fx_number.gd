## Schadenszahl, die kurz aufsteigt und verblasst.
class_name FxNumber
extends Label3D

const LIFETIME: float = 0.7

var _time: float = LIFETIME
var _drift: Vector3 = Vector3.ZERO


func _init() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	outline_size = 14
	outline_modulate = Color(0.06, 0.04, 0.1)
	pixel_size = 0.008
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false


func play(at: Vector3, content: String, color: Color, font_px: int) -> void:
	global_position = at + Vector3(randf_range(-0.3, 0.3), 0.6, randf_range(-0.3, 0.3))
	_drift = Vector3(randf_range(-0.4, 0.4), 2.2, 0.0)
	text = content
	modulate = color
	font_size = font_px
	_time = 0.0
	visible = true


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_drift.y = maxf(_drift.y - 4.0 * delta, 0.0)
	global_position += _drift * delta
	var fade: float = clampf((LIFETIME - _time) / 0.25, 0.0, 1.0)
	modulate.a = fade
	outline_modulate.a = fade
	if _time >= LIFETIME:
		visible = false
