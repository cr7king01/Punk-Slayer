## Ein ankommender Treffer, bevor die Verteidigung verrechnet ist.
class_name DamageInfo
extends RefCounted

var damage: float = 0.0
var posture_damage: float = 0.0
var block_cost: float = 0.0
var knockback: float = 0.0
var parryable: bool = true
var is_critical: bool = false
var is_heavy: bool = false
## Waagerechte Richtung vom Angreifer zum Ziel.
var direction: Vector3 = Vector3.FORWARD


static func from_attack(attack: AttackData, dir: Vector3, damage_scale: float = 1.0, posture_scale: float = 1.0) -> DamageInfo:
	var info: DamageInfo = DamageInfo.new()
	info.damage = attack.damage * damage_scale
	info.posture_damage = attack.posture_damage * posture_scale
	info.block_cost = attack.block_cost
	info.knockback = attack.knockback
	info.parryable = attack.parryable
	info.direction = dir
	return info
