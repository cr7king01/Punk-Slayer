## Übersetzt Tastatur, Maus und Controller in Absichten des Spielers.
## Der Player kennt nur diese Schnittstelle. Tests und später Koop können
## sie durch eine andere Quelle ersetzen.
class_name PlayerInput
extends Node

signal lock_on_pressed

const LIGHT: StringName = &"light_attack"
const HEAVY: StringName = &"heavy_attack"
const DASH: StringName = &"dash"
const PARRY: StringName = &"parry"
const BLOCK: StringName = &"block"
const LOCK_ON: StringName = &"lock_on"
const BUFFERED: Array[StringName] = [LIGHT, HEAVY, DASH, PARRY]

## Bewegungswunsch in der Welt, Länge 0 bis 1.
var move: Vector3 = Vector3.ZERO
## Zielrichtung in der Welt oder ZERO, wenn der Spieler keine vorgibt.
var aim: Vector3 = Vector3.ZERO
var using_gamepad: bool = false
var buffer_time: float = 0.15

var _buffered: StringName = &""
var _buffer_left: float = 0.0
var _down: Dictionary[StringName, bool] = {}


## Merkt sich eine Aktion für `buffer_time` Sekunden.
func press(action: StringName) -> void:
	_buffered = action
	_buffer_left = buffer_time


## Gibt true zurück und verbraucht die Eingabe, wenn die Aktion gepuffert ist.
func consume(action: StringName) -> bool:
	if _buffered != action or _buffer_left <= 0.0:
		return false
	clear_buffer()
	return true


func clear_buffer() -> void:
	_buffered = &""
	_buffer_left = 0.0


func is_held(action: StringName) -> bool:
	return Input.is_action_pressed(action)


## Wird vom Player einmal je Physikschritt aufgerufen, nachdem er die Eingabe gelesen hat.
func age_buffer(delta: float) -> void:
	_buffer_left = maxf(_buffer_left - delta, 0.0)


## Liest Richtung und Ziel neu ein.
func poll(body_position: Vector3) -> void:
	for action: StringName in _down:
		if not Input.is_action_pressed(action):
			_down[action] = false
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		move = Vector3.ZERO
		return
	var stick: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var right: Vector3 = camera.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var forward: Vector3 = Vector3.UP.cross(right)
	move = (right * stick.x - forward * stick.y).limit_length(1.0)
	if using_gamepad:
		aim = move.normalized() if move.length() > 0.2 else Vector3.ZERO
	else:
		aim = _mouse_direction(camera, body_position)


func _mouse_direction(camera: Camera3D, body_position: Vector3) -> Vector3:
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var ground: Plane = Plane(Vector3.UP, body_position.y)
	var hit: Variant = ground.intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if hit == null:
		return Vector3.ZERO
	var direction: Vector3 = (hit as Vector3) - body_position
	direction.y = 0.0
	return direction.normalized() if direction.length() > 0.2 else Vector3.ZERO


## Tasten kommen als Ereignis an, damit auch während des Hitstops nichts verloren geht.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.4):
		using_gamepad = true
	elif event is InputEventMouse or event is InputEventKey:
		using_gamepad = false
	if event.is_echo():
		return
	for action: StringName in BUFFERED:
		if _just_pressed(event, action):
			press(action)
	if _just_pressed(event, LOCK_ON):
		lock_on_pressed.emit()


## Analoge Trigger melden "gedrückt" mehrfach. Hier zählt nur der erste Moment.
func _just_pressed(event: InputEvent, action: StringName) -> bool:
	if not event.is_action(action):
		return false
	var pressed: bool = event.is_action_pressed(action)
	var was_down: bool = _down.get(action, false)
	_down[action] = pressed
	return pressed and not was_down
