## Beschreibt einen einzelnen Schlag. Wird von Runa und von Gegnern benutzt.
## Winkel in Grad, 0 = geradeaus, positiv = links, negativ = rechts.
class_name AttackData
extends Resource

enum Style { SWEEP, OVERHEAD }

@export var display_name: String = ""
@export var style: Style = Style.SWEEP

@export_group("Ablauf in Sekunden")
@export var windup: float = 0.3
@export var active: float = 0.12
@export var recovery: float = 0.4

@export_group("Wirkung")
@export var damage: float = 10.0
@export var posture_damage: float = 10.0
@export var stamina_cost: float = 0.0
## Ausdauer, die das Blocken dieses Schlags kostet.
@export var block_cost: float = 20.0
@export var parryable: bool = true
@export var knockback: float = 2.0

@export_group("Fläche")
@export var reach: float = 2.6
@export var start_angle: float = -90.0
@export var end_angle: float = 90.0
## Meter, die der Angreifer beim Schlag nach vorn rutscht.
@export var lunge: float = 0.5

@export_group("Gefühl")
@export var hitstop: float = 0.05
@export var shake: float = 0.25

@export_group("Nur Gegner")
## So lange vor dem Einschlag dreht sich der Gegner nicht mehr mit.
@export var aim_lock: float = 0.2
@export var follow_up: AttackData


func total_time() -> float:
	return windup + active + recovery
