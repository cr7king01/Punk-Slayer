## Ein Großschwert mit eigenem Angriffsmuster.
class_name WeaponData
extends Resource

@export var display_name: String = ""
@export var light_combo: Array[AttackData] = []
@export var heavy: AttackData
## Glockenschlag gegen Gegner mit gebrochener Haltung.
@export var critical: AttackData

@export_group("Aufladen des schweren Schlags")
@export var max_charge_time: float = 1.2
@export var charge_damage_scale: float = 1.6
@export var charge_posture_scale: float = 1.8
## Ausholzeit, die nach dem Loslassen mindestens bleibt.
@export var release_windup: float = 0.12
