## Gegnerische Schläge gegen Block, Parade, Dash und ungeschützte Runa.
extends CombatSceneCase


func _sweep_attack() -> AttackData:
	return enemy.data.attacks[0]


func test_unguarded_hit() -> void:
	face_off(2.2)
	enemy_attacks(_sweep_attack())
	await wait_for_impact_in(0.0)
	await ticks(12)
	check_near(player.vitals.health, 82.0, "18 Schaden")
	check_near(player.vitals.rally_pool, 18.0, "Zurückholbar")


func test_block() -> void:
	face_off(2.2)
	input.held = [PlayerInput.BLOCK]
	enemy_attacks(_sweep_attack())
	await wait_for_impact_in(0.0)
	await ticks(6)
	check_near(player.vitals.health, 94.6, "30 % kommen durch")
	check(player.state == Player.State.BLOCK, "Block hält")


func test_block_break_staggers() -> void:
	face_off(2.2)
	player.vitals.stamina = 5.0
	player.vitals.drain_stamina(0.0)
	player.vitals.stamina_regen = 0.0
	input.held = [PlayerInput.BLOCK]
	enemy_attacks(_sweep_attack())
	await wait_for_impact_in(0.0)
	await ticks(8)
	check(player.state == Player.State.STAGGER, "Block gebrochen")


func test_parry_in_time() -> void:
	face_off(2.2)
	enemy_attacks(_sweep_attack())
	await wait_for_impact_in(0.05)
	input.press(PlayerInput.PARRY)
	await ticks(12)
	check_near(player.vitals.health, 100.0, "Kein Schaden")
	check(enemy.state == EnemyBase.State.STAGGER, "Gegner taumelt")
	check(enemy.vitals.posture > 40.0, "Hoher Haltungsschaden")


func test_parry_too_early() -> void:
	face_off(2.2)
	enemy_attacks(_sweep_attack())
	await wait_for_impact_in(0.3)
	input.press(PlayerInput.PARRY)
	await ticks(35)
	check(player.vitals.health < 100.0, "Zu früh pariert, Treffer kommt durch")


func test_dash_through_attack() -> void:
	face_off(2.2)
	enemy_attacks(_sweep_attack())
	await wait_for_impact_in(0.02)
	input.move = Vector3.FORWARD
	input.press(PlayerInput.DASH)
	await ticks(20)
	check_near(player.vitals.health, 100.0, "Ausgewichen")


func test_two_parries_and_hits_break_posture() -> void:
	face_off(2.2)
	enemy._on_parried(45.0)
	enemy._on_parried(45.0)
	check(enemy.state == EnemyBase.State.STAGGER, "Zwei Paraden allein reichen nicht")
	input.press(PlayerInput.LIGHT)
	await finish_action()
	check(enemy.is_open_for_critical(), "Ein Schlag dazu bricht die Haltung")


func test_posture_break_lasts_four_seconds() -> void:
	face_off(5.0)
	enemy.force_posture_break()
	await ticks(235)
	check(enemy.is_open_for_critical(), "Nach 3,9 s noch betäubt")
	await ticks(10)
	check(not enemy.is_open_for_critical(), "Nach 4 s vorbei")


func test_enemy_attacks_on_its_own() -> void:
	face_off(5.0)
	DebugFlags.passive_enemies = false
	var limit: int = 900
	while player.vitals.health >= 100.0 and limit > 0:
		limit -= 1
		await ticks(1)
	check(player.vitals.health < 100.0, "Gegner findet und trifft Runa")


func test_player_death_resets_room() -> void:
	face_off(2.2)
	player.vitals.take_damage(95.0)
	enemy_attacks(_sweep_attack())
	await wait_for_impact_in(0.0)
	await ticks(12)
	check(player.state == Player.State.DEAD, "Runa ist gefallen")
	await ticks(150)
	check(player.state == Player.State.MOVE, "Runa steht wieder")
	check_near(player.vitals.health, 100.0, "Volles Leben")


func test_dead_enemy_respawns() -> void:
	face_off(2.0)
	enemy.vitals.health = 5.0
	input.press(PlayerInput.LIGHT)
	await finish_action()
	check(not is_instance_valid(enemy) or not enemy.is_alive(), "Gegner besiegt")
	await ticks(170)
	check(is_instance_valid(room.enemy) and room.enemy.is_alive(), "Neuer Gegner steht im Raum")
