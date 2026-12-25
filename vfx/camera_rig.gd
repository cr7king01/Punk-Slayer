## Isometrische Kamera: folgt weich, schaut leicht voraus und wackelt bei Treffern.
class_name CameraRig
extends Node3D

const GROUP: StringName = &"camera_rig"

@export var target: Node3D
@export var follow_speed: float = 7.0
@export var look_ahead: float = 1.2
@export var max_shake: float = 0.4

@onready var camera: Camera3D = $Camera3D

var _trauma: float = 0.0
var _shake_time: float = 0.0
var _last_usec: int = 0
var _noise: FastNoiseLite = FastNoiseLite.new()


func _ready() -> void:
	add_to_group(GROUP)
	_noise.frequency = 1.0
	_last_usec = Time.get_ticks_usec()
	snap_to_target()


func add_shake(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


func snap_to_target() -> void:
	if target:
		global_position = target.global_position
		reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if target == null:
		return
	var ahead: Vector3 = -target.global_basis.z * look_ahead
	global_position = global_position.lerp(target.global_position + ahead, 1.0 - exp(-follow_speed * delta))


## Läuft in echter Zeit, damit das Wackeln auch während des Hitstops sichtbar ist.
func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var real_delta: float = minf(float(now - _last_usec) / 1_000_000.0, 0.1)
	_last_usec = now
	_trauma = maxf(_trauma - real_delta * 2.2, 0.0)
	_shake_time += real_delta * 22.0
	var strength: float = _trauma * _trauma * max_shake
	camera.h_offset = _noise.get_noise_2d(_shake_time, 0.0) * strength * 2.0
	camera.v_offset = _noise.get_noise_2d(0.0, _shake_time) * strength * 2.0


static func shake(tree: SceneTree, amount: float) -> void:
	tree.call_group(GROUP, &"add_shake", amount)
