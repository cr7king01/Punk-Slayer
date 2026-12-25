## Führt alle Tests aus und beendet sich mit Code 0 (alles gut) oder 1.
extends Node

const SUITES: Array[String] = [
	"res://tests/test_combat_logic.gd",
	"res://tests/test_data_rules.gd",
	"res://tests/test_player.gd",
	"res://tests/test_enemy.gd",
]


func _ready() -> void:
	var total: int = 0
	var failed: int = 0
	for path: String in SUITES:
		var suite: TestCase = (load(path) as GDScript).new() as TestCase
		add_child(suite)
		for method: Dictionary in suite.get_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_"):
				continue
			total += 1
			suite.failures.clear()
			suite.checks = 0
			@warning_ignore("redundant_await")
			await suite.before_each()
			await suite.call(test_name)
			@warning_ignore("redundant_await")
			await suite.after_each()
			if suite.checks == 0:
				suite.failures.append("Test hat nichts geprüft")
			if suite.failures.is_empty():
				print("  ok      ", test_name)
			else:
				failed += 1
				print("  FEHLER  ", test_name, "\n            ", "\n            ".join(suite.failures))
		suite.queue_free()
	print("\n%d Tests, %d fehlgeschlagen" % [total, failed])
	get_tree().quit(1 if failed > 0 else 0)
