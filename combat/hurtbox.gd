## Trefferzone einer Figur: ein Kreis auf dem Boden. Der Besitzer setzt `on_hit`.
class_name Hurtbox
extends Node3D

enum Team { PLAYER, ENEMY }

const GROUP: StringName = &"hurtboxes"

@export var team: Team = Team.ENEMY
@export var radius: float = 0.4
@export var center_height: float = 1.0

## Signatur: func(info: DamageInfo) -> HitResult
var on_hit: Callable
var enabled: bool = true


func _ready() -> void:
	add_to_group(GROUP)


func receive(info: DamageInfo) -> HitResult:
	var result: HitResult = on_hit.call(info)
	result.point = global_position + Vector3.UP * center_height - info.direction * radius
	return result
