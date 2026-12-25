## Schaden, Ausdauer, Haltung, Zurückschlagen und Schlagablauf ohne Szene.
extends TestCase


func _info(damage: float = 20.0) -> DamageInfo:
	var info: DamageInfo = DamageInfo.new()
	info.damage = damage
	info.posture_damage = 10.0
	info.block_cost = 25.0
	return info


func _guard() -> GuardState:
	var guard: GuardState = GuardState.new()
	guard.stamina = 100.0
	guard.parry_posture_damage = 45.0
	return guard


func _attack() -> AttackData:
	var attack: AttackData = AttackData.new()
	attack.windup = 0.3
	attack.active = 0.1
	attack.recovery = 0.4
	attack.reach = 2.5
	return attack


func test_plain_hit_deals_full_damage() -> void:
	var result: HitResult = DamageResolver.resolve(_info(), _guard())
	check(result.outcome == HitResult.Outcome.HIT, "Treffer erwartet")
	check_near(result.health_damage, 20.0, "Schaden")
	check_near(result.posture_damage, 10.0, "Haltungsschaden")


func test_block_absorbs_70_percent() -> void:
	var guard: GuardState = _guard()
	guard.blocking = true
	var result: HitResult = DamageResolver.resolve(_info(), guard)
	check(result.outcome == HitResult.Outcome.BLOCKED, "Block erwartet")
	check_near(result.health_damage, 6.0, "Restschaden")
	check_near(result.stamina_damage, 25.0, "Ausdauerkosten")


func test_block_breaks_when_stamina_runs_out() -> void:
	var guard: GuardState = _guard()
	guard.blocking = true
	guard.stamina = 20.0
	var result: HitResult = DamageResolver.resolve(_info(), guard)
	check(result.outcome == HitResult.Outcome.BLOCK_BROKEN, "Blockbruch erwartet")
	check_near(result.stamina_damage, 20.0, "Es geht nur verloren, was da ist")


func test_block_from_behind_does_nothing() -> void:
	var guard: GuardState = _guard()
	guard.blocking = true
	guard.facing_attacker = false
	check(DamageResolver.resolve(_info(), guard).outcome == HitResult.Outcome.HIT, "Treffer von hinten erwartet")


func test_parry_negates_and_hurts_posture() -> void:
	var guard: GuardState = _guard()
	guard.parrying = true
	var result: HitResult = DamageResolver.resolve(_info(), guard)
	check(result.outcome == HitResult.Outcome.PARRIED, "Parade erwartet")
	check_near(result.health_damage, 0.0, "Kein Schaden")
	check_near(result.posture_to_attacker, 45.0, "Haltungsschaden am Angreifer")


func test_unparryable_attack_goes_through() -> void:
	var guard: GuardState = _guard()
	guard.parrying = true
	var info: DamageInfo = _info()
	info.parryable = false
	check(DamageResolver.resolve(info, guard).outcome == HitResult.Outcome.HIT, "Treffer erwartet")


func test_invulnerable_evades() -> void:
	var guard: GuardState = _guard()
	guard.invulnerable = true
	var result: HitResult = DamageResolver.resolve(_info(), guard)
	check(result.outcome == HitResult.Outcome.EVADED and result.health_damage == 0.0, "Ausgewichen erwartet")


func test_stamina_waits_then_regenerates() -> void:
	var vitals: Vitals = Vitals.new()
	vitals.max_stamina = 100.0
	vitals.stamina = 100.0
	vitals.stamina_regen = 35.0
	vitals.stamina_delay = 0.6
	check(vitals.spend_stamina(50.0), "Ausgabe möglich")
	for i: int in 30:
		vitals.tick(0.02)
	check_near(vitals.stamina, 50.0, "0,6 s Pause")
	for i: int in 50:
		vitals.tick(0.02)
	check_near(vitals.stamina, 85.0, "35 je Sekunde", 1.0)
	check(not vitals.spend_stamina(99.0), "Zu teure Aktion wird abgelehnt")


func test_rally_returns_part_and_expires() -> void:
	var vitals: Vitals = Vitals.new()
	vitals.rally_window = 3.0
	vitals.rally_ratio = 0.4
	vitals.take_damage(30.0)
	check_near(vitals.rally(20.0), 8.0, "Zurückgeholtes Leben")
	check_near(vitals.health, 78.0, "Leben danach")
	for i: int in 31:
		vitals.tick(0.1)
	check_near(vitals.rally(20.0), 0.0, "Nach 3 s verfallen")


func test_rally_never_exceeds_lost_health() -> void:
	var vitals: Vitals = Vitals.new()
	vitals.rally_window = 3.0
	vitals.rally_ratio = 0.4
	vitals.take_damage(5.0)
	vitals.rally(500.0)
	check_near(vitals.health, 100.0, "Nicht mehr als verloren")


func test_posture_breaks_once_and_regenerates() -> void:
	var vitals: Vitals = Vitals.new()
	vitals.max_posture = 100.0
	vitals.posture_regen = 10.0
	vitals.posture_delay = 1.0
	check(not vitals.add_posture_damage(60.0), "Hält noch")
	for i: int in 21:
		vitals.tick(0.1)
	check_near(vitals.posture, 50.0, "Erholt sich nach der Pause", 1.5)
	check(vitals.add_posture_damage(60.0), "Bricht")
	check(not vitals.add_posture_damage(60.0), "Bricht nicht doppelt")
	vitals.restore_posture()
	check_near(vitals.posture, 0.0, "Zurückgesetzt")


func test_runner_phases_and_cancel_windows() -> void:
	var runner: AttackRunner = AttackRunner.new()
	runner.start(_attack())
	runner.advance(0.2)
	check(runner.can_dash_cancel(), "Ausholen ist abbrechbar")
	runner.advance(0.11)
	check(runner.phase == AttackRunner.Phase.ACTIVE, "Aktive Phase")
	check(not runner.can_dash_cancel(), "Aktive Phase ist nicht abbrechbar")
	runner.advance(0.1)
	check(runner.phase == AttackRunner.Phase.RECOVERY and not runner.can_dash_cancel(), "Erste Hälfte der Erholung gesperrt")
	runner.advance(0.2)
	check(runner.can_dash_cancel(), "Zweite Hälfte der Erholung frei")
	runner.advance(0.3)
	check(not runner.is_running(), "Schlag beendet")


func test_runner_never_skips_active_phase() -> void:
	var runner: AttackRunner = AttackRunner.new()
	runner.start(_attack())
	runner.advance(5.0)
	check(runner.phase == AttackRunner.Phase.ACTIVE, "Auch bei Rucklern gibt es eine aktive Phase")


func test_sector_geometry() -> void:
	var ahead: Vector3 = Vector3(0.0, 0.0, -2.0)
	var left: Vector3 = Vector3(-2.0, 0.0, 0.0)
	check(Hitbox.sector_hits(Vector3.ZERO, 0.0, -45.0, 45.0, 2.5, ahead, 0.4), "Vorn trifft")
	check(not Hitbox.sector_hits(Vector3.ZERO, 0.0, -45.0, 45.0, 2.5, left, 0.4), "Seitlich trifft nicht")
	check(Hitbox.sector_hits(Vector3.ZERO, 0.0, 45.0, 100.0, 2.5, left, 0.4), "Positive Winkel sind links")
	check(not Hitbox.sector_hits(Vector3.ZERO, 0.0, -45.0, 45.0, 1.0, ahead, 0.4), "Zu weit weg")
	check(Hitbox.sector_hits(Vector3.ZERO, PI * 0.5, -45.0, 45.0, 2.5, left, 0.4), "Blickrichtung dreht den Sektor mit")
