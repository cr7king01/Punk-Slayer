## Autoload "Hitstop": hält das Spiel bei Treffern für Sekundenbruchteile an.
## Die Dauer zählt in echter Zeit, unabhängig von der Zeitlupe des Testmenüs.
extends Node

const FROZEN: float = 0.02

## Grundtempo des Spiels, 1.0 = normal.
var base_scale: float = 1.0:
	set(value):
		base_scale = value
		_apply()

## Tests schalten den Hitstop aus, weil sie schneller als in Echtzeit laufen.
var enabled: bool = true

var _until_usec: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func trigger(seconds: float) -> void:
	if seconds <= 0.0 or not enabled:
		return
	_until_usec = maxi(_until_usec, Time.get_ticks_usec() + int(seconds * 1_000_000.0))
	_apply()


func is_active() -> bool:
	return _until_usec > 0


func _process(_delta: float) -> void:
	if _until_usec > 0 and Time.get_ticks_usec() >= _until_usec:
		_until_usec = 0
		_apply()


func _apply() -> void:
	Engine.time_scale = base_scale * (FROZEN if _until_usec > 0 else 1.0)
