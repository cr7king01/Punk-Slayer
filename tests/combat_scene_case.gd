## Gemeinsame Vorbereitung: echter Testraum mit gesteuerter Eingabe.
class_name CombatSceneCase
extends TestCase

var room: Testraum
var player: Player
var enemy: EnemyBase
var input: ScriptedInput


func before_each() -> void:
	Hitstop.enabled = false
	DebugFlags.passive_enemies = true
	room = (load("res://rooms/testraum.tscn") as PackedScene).instantiate() as Testraum
	add_child(room)
	player = room.player
	enemy = room.enemy
	enemy.rng.seed = 1
	input = ScriptedInput.new()
	room.add_child(input)
	player.set_input(input)
	await ticks(5)


func after_each() -> void:
	DebugFlags.passive_enemies = false
	Hitstop.enabled = true
	room.queue_free()
	await ticks(2)


## Stellt Runa in die Mitte und den Gegner `distance` Meter vor sie.
func face_off(distance: float) -> void:
	player.global_position = Vector3(0.0, 0.02, 0.0)
	enemy.global_position = Vector3(0.0, 0.02, -distance)
	input.aim = Vector3.FORWARD


func finish_action(limit: int = 240) -> void:
	await ticks(1)
	while player.state != Player.State.MOVE and limit > 0:
		limit -= 1
		await ticks(1)


## Lässt den Gegner einen bestimmten Schlag beginnen.
func enemy_attacks(attack: AttackData) -> void:
	enemy._target = player
	enemy._yaw = Hitbox.yaw_of(enemy._direction())
	enemy._begin_attack(attack)


## Wartet, bis der Einschlag höchstens `seconds` entfernt ist.
func wait_for_impact_in(seconds: float) -> void:
	while enemy.runner.phase == AttackRunner.Phase.WINDUP and enemy.runner.time_to_impact() > seconds:
		await ticks(1)
