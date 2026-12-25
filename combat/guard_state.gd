## Momentaufnahme der Verteidigung des Getroffenen.
class_name GuardState
extends RefCounted

var invulnerable: bool = false
var parrying: bool = false
var blocking: bool = false
## Schaut der Verteidiger in Richtung des Angreifers?
var facing_attacker: bool = true
var stamina: float = 0.0
var block_absorb: float = 0.7
var parry_posture_damage: float = 0.0
