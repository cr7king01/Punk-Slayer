## Alle Grundwerte von Runa. Werte stehen in data/player_stats.tres.
class_name PlayerStats
extends Resource

@export_group("Vorgabe aus dem Designdokument")
@export var max_health: float = 100.0
@export var max_stamina: float = 100.0
@export var stamina_regen: float = 35.0
@export var stamina_delay: float = 0.6
@export var move_speed: float = 5.5
@export var dash_cost: float = 22.0
@export var dash_distance: float = 3.5
@export var dash_time: float = 0.25
@export var dash_invulnerable: float = 0.18
@export var block_absorb: float = 0.7
@export var parry_cost: float = 12.0
@export var parry_window: float = 0.15
@export var rally_window: float = 3.0
@export var input_buffer: float = 0.15

@export_group("Vorschlag, noch nicht bestätigt")
@export var acceleration: float = 60.0
@export var turn_speed: float = 20.0
@export var charge_move_speed: float = 1.4
@export var block_move_speed: float = 2.4
@export var block_regen_scale: float = 0.4
## Halber Winkel in Grad, in dem Block und Parade wirken.
@export var guard_half_angle: float = 80.0
@export var parry_recovery: float = 0.3
@export var parry_posture_damage: float = 45.0
## Anteil des eigenen Schadens, der als Leben zurückkommt.
@export var rally_ratio: float = 0.4
@export var hit_stagger: float = 0.35
@export var block_break_stagger: float = 1.2
@export var hit_invulnerable: float = 0.6
@export var combo_grace: float = 0.35
@export var critical_range: float = 3.0
@export var lock_on_range: float = 14.0
