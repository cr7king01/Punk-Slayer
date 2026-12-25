## Eingabequelle für Tests: Werte werden direkt gesetzt statt von Geräten gelesen.
class_name ScriptedInput
extends PlayerInput

var held: Array[StringName] = []


func is_held(action: StringName) -> bool:
	return held.has(action)


func poll(_body_position: Vector3) -> void:
	pass


func _unhandled_input(_event: InputEvent) -> void:
	pass
