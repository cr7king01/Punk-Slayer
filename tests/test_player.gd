## Runas Aktionen im echten Testraum.
extends CombatSceneCase


func test_walk_speed() -> void:
	face_off(8.0)
	input.move = Vector3.RIGHT
	await ticks(20)
	var from: float = player.global_position.x
	await ticks(60)
	check_near(player.global_position.x - from, 5.5, "Meter je Sekunde", 0.15)


func test_dash_distance_cost_and_invulnerability() -> void:
	face_off(8.0)
	input.move = Vector3.RIGHT
	input.press(PlayerInput.DASH)
	var safe_ticks: int = 0
	var from: float = player.global_position.x
	await ticks(1)
	while player.state != Player.State.DASH:
		from = player.global_position.x
		await ticks(1)
	from = player.global_position.x
	input.move = Vector3.ZERO
	while player.state == Player.State.DASH:
		safe_ticks += 1 if player.is_invulnerable() else 0
		await ticks(1)
	check_near(player.global_position.x - from, 3.5, "Dashweite", 0.15)
	check_near(player.vitals.stamina, 78.0, "Ausdauer")
	check_near(safe_ticks / 60.0, 0.18, "Unverwundbare Zeit", 0.02)


func test_dash_passes_through_enemy() -> void:
	face_off(1.5)
	input.move = Vector3.FORWARD
	input.press(PlayerInput.DASH)
	await finish_action()
	check(player.global_position.z < enemy.global_position.z, "Runa steht hinter dem Gegner")
	check_near(enemy.global_position.z, -1.5, "Gegner wurde nicht verschoben", 0.05)
	check(player.get_collision_mask_value(Player.ENEMY_LAYER), "Kollision ist wieder an")


func test_light_combo_hits_once_each() -> void:
	face_off(2.0)
	var health: float = enemy.vitals.health
	for i: int in 3:
		input.press(PlayerInput.LIGHT)
		await ticks(2)
		check_near(player.vitals.stamina, 82.0 - 18.0 * i, "18 Ausdauer je Schlag", 2.0)
		check(player.runner.attack == player.weapon.light_combo[i], "Schlag %d der Kombo" % (i + 1))
		while player.runner.is_running() and not player.runner.in_late_recovery():
			await ticks(1)
	check_near(health - enemy.vitals.health, 42.0, "12 + 12 + 18 Schaden")


func test_heavy_tap_and_full_charge() -> void:
	face_off(2.2)
	var health: float = enemy.vitals.health
	input.press(PlayerInput.HEAVY)
	await finish_action()
	check_near(health - enemy.vitals.health, 30.0, "Angetippt", 2.0)
	face_off(2.2)
	player.vitals.stamina = 100.0
	health = enemy.vitals.health
	input.held = [PlayerInput.HEAVY]
	input.press(PlayerInput.HEAVY)
	await finish_action()
	input.held = []
	check_near(health - enemy.vitals.health, 48.0, "Voll aufgeladen")


func test_no_action_without_stamina() -> void:
	face_off(5.0)
	player.vitals.stamina = 10.0
	input.press(PlayerInput.LIGHT)
	await ticks(2)
	check(player.state == Player.State.MOVE, "Kein Schlag ohne Ausdauer")
	check(player.vitals.stamina >= 10.0, "Nichts abgezogen")


func test_active_phase_cannot_be_dashed() -> void:
	face_off(6.0)
	input.press(PlayerInput.LIGHT)
	while player.runner.phase != AttackRunner.Phase.ACTIVE:
		await ticks(1)
	input.press(PlayerInput.DASH)
	await ticks(2)
	check(player.state == Player.State.ATTACK, "Festlegung in der aktiven Phase")


func test_windup_can_be_dashed() -> void:
	face_off(6.0)
	input.press(PlayerInput.LIGHT)
	await ticks(6)
	input.press(PlayerInput.DASH)
	await ticks(2)
	check(player.state == Player.State.DASH, "Abbruch beim Ausholen")


func test_input_buffer_expires() -> void:
	face_off(6.0)
	input.press(PlayerInput.LIGHT)
	while player.runner.phase != AttackRunner.Phase.ACTIVE:
		await ticks(1)
	input.press(PlayerInput.LIGHT)
	await finish_action()
	await ticks(5)
	check(player.state == Player.State.MOVE, "Zu frühe Eingabe verfällt nach 0,15 s")


func test_critical_after_posture_break() -> void:
	face_off(2.0)
	enemy.force_posture_break()
	var health: float = enemy.vitals.health
	input.press(PlayerInput.LIGHT)
	await ticks(2)
	check(player.state == Player.State.CRITICAL and player.is_invulnerable(), "Glockenschlag läuft")
	await finish_action()
	check_near(health - enemy.vitals.health, 65.0, "Kritischer Schaden")
	check(not enemy.is_open_for_critical(), "Haltung ist zurückgesetzt")
	check_near(player.vitals.stamina, 100.0, "Kostet keine Ausdauer")


func test_lock_on_toggles_and_clears_on_death() -> void:
	face_off(4.0)
	input.lock_on_pressed.emit()
	check(player.lock_target == enemy, "Ziel erfasst")
	enemy.vitals.take_damage(999.0)
	enemy._die()
	await ticks(2)
	check(player.lock_target == null, "Ziel gelöst")
