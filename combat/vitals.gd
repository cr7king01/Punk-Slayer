## Leben, Ausdauer und Haltung einer Figur. Reine Logik ohne Szene.
class_name Vitals
extends RefCounted

signal damaged(amount: float)
signal died
signal stamina_denied
signal posture_broken

var max_health: float = 100.0
var health: float = 100.0

var max_stamina: float = 0.0
var stamina: float = 0.0
var stamina_regen: float = 0.0
var stamina_delay: float = 0.0
## Unter 1 regeneriert Ausdauer langsamer, z. B. beim Blocken.
var stamina_regen_scale: float = 1.0

## Haltungsschaden zählt von 0 hoch. Bei `max_posture` bricht die Haltung. 0 = keine Haltung.
var max_posture: float = 0.0
var posture: float = 0.0
var posture_regen: float = 0.0
var posture_delay: float = 0.0
var is_posture_broken: bool = false

## Verlorenes Leben, das sich durch eigene Treffer zurückholen lässt.
var rally_pool: float = 0.0
var rally_window: float = 0.0
var rally_ratio: float = 0.0

var _stamina_wait: float = 0.0
var _posture_wait: float = 0.0
var _rally_left: float = 0.0


func tick(delta: float) -> void:
	if _stamina_wait > 0.0:
		_stamina_wait -= delta
	elif stamina < max_stamina:
		stamina = minf(stamina + stamina_regen * stamina_regen_scale * delta, max_stamina)
	if not is_posture_broken:
		if _posture_wait > 0.0:
			_posture_wait -= delta
		else:
			posture = maxf(posture - posture_regen * delta, 0.0)
	if _rally_left > 0.0:
		_rally_left -= delta
		if _rally_left <= 0.0:
			rally_pool = 0.0


func is_dead() -> bool:
	return health <= 0.0


## Bezahlt eine Aktion. Reicht die Ausdauer nicht, passiert nichts.
func spend_stamina(cost: float) -> bool:
	if stamina < cost:
		stamina_denied.emit()
		return false
	drain_stamina(cost)
	return true


func drain_stamina(amount: float) -> void:
	stamina = maxf(stamina - amount, 0.0)
	_stamina_wait = stamina_delay


func take_damage(amount: float) -> void:
	if is_dead() or amount <= 0.0:
		return
	var lost: float = minf(amount, health)
	health -= lost
	if rally_window > 0.0:
		rally_pool += lost
		_rally_left = rally_window
	damaged.emit(lost)
	if is_dead():
		rally_pool = 0.0
		died.emit()


## Holt nach einem eigenen Treffer einen Teil des verlorenen Lebens zurück.
func rally(damage_dealt: float) -> float:
	if is_dead():
		return 0.0
	var healed: float = minf(damage_dealt * rally_ratio, rally_pool)
	rally_pool -= healed
	health = minf(health + healed, max_health)
	return healed


## Gibt true zurück, wenn die Haltung durch diesen Treffer bricht.
func add_posture_damage(amount: float) -> bool:
	if max_posture <= 0.0 or is_posture_broken or is_dead() or amount <= 0.0:
		return false
	posture = minf(posture + amount, max_posture)
	_posture_wait = posture_delay
	if posture < max_posture:
		return false
	is_posture_broken = true
	posture_broken.emit()
	return true


func restore_posture() -> void:
	posture = 0.0
	is_posture_broken = false
