## Ergebnis eines Treffers nach Verrechnung der Verteidigung.
class_name HitResult
extends RefCounted

enum Outcome { HIT, BLOCKED, BLOCK_BROKEN, PARRIED, EVADED }

var outcome: Outcome = Outcome.HIT
var health_damage: float = 0.0
var posture_damage: float = 0.0
var stamina_damage: float = 0.0
## Haltungsschaden, den der Angreifer durch eine Parade erleidet.
var posture_to_attacker: float = 0.0
## Vom Ziel ausgefüllt.
var broke_posture: bool = false
var killed: bool = false
var point: Vector3 = Vector3.ZERO
