## Einzige Stelle, an der Schaden berechnet wird. Kennt weder Eingabe noch Szene.
class_name DamageResolver
extends RefCounted


static func resolve(info: DamageInfo, guard: GuardState) -> HitResult:
	var result: HitResult = HitResult.new()
	if guard.invulnerable:
		result.outcome = HitResult.Outcome.EVADED
		return result
	if guard.parrying and guard.facing_attacker and info.parryable:
		result.outcome = HitResult.Outcome.PARRIED
		result.posture_to_attacker = guard.parry_posture_damage
		return result
	result.health_damage = info.damage
	result.posture_damage = info.posture_damage
	if guard.blocking and guard.facing_attacker:
		result.health_damage = info.damage * (1.0 - guard.block_absorb)
		result.stamina_damage = minf(info.block_cost, guard.stamina)
		var emptied: bool = info.block_cost >= guard.stamina
		result.outcome = HitResult.Outcome.BLOCK_BROKEN if emptied else HitResult.Outcome.BLOCKED
	return result
