## Kleine Basis für Tests. Jede Methode, die mit "test_" beginnt, ist ein Test.
class_name TestCase
extends Node

var failures: PackedStringArray = PackedStringArray()
var checks: int = 0


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func check(condition: bool, text: String) -> void:
	checks += 1
	if not condition:
		failures.append(text)


func check_near(actual: float, expected: float, text: String, tolerance: float = 0.01) -> void:
	check(absf(actual - expected) <= tolerance, "%s: erwartet %.3f, war %.3f" % [text, expected, actual])


func ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame
