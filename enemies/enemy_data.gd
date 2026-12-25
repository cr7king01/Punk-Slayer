## Werte eines Gegnertyps.
class_name EnemyData
extends Resource

@export var display_name: String = ""
@export var max_health: float = 160.0
@export var attacks: Array[AttackData] = []

@export_group("Haltung")
@export var max_posture: float = 100.0
@export var posture_regen: float = 12.0
@export var posture_delay: float = 2.5
@export var broken_time: float = 4.0
@export var parried_stagger: float = 0.9

@export_group("Verhalten")
@export var move_speed: float = 3.2
@export var circle_speed: float = 1.6
@export var turn_speed: float = 6.0
@export var aggro_range: float = 11.0
@export var circle_distance: float = 3.8
@export var cooldown_min: float = 0.6
@export var cooldown_max: float = 1.5
