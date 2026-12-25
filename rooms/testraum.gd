## Testraum für Etappe 1: ein Gegner, der nach seinem Tod neu erscheint.
class_name Testraum
extends Node3D

const RESPAWN_ENEMY: float = 2.5
const RESPAWN_PLAYER: float = 2.4

@export var enemy_scene: PackedScene

@onready var player: Player = $Player
@onready var player_spawn: Marker3D = $PlayerSpawn
@onready var enemy_spawn: Marker3D = $EnemySpawn
@onready var camera_rig: CameraRig = $CameraRig
@onready var hud: Hud = $Ui/Hud
@onready var menu: TestMenu = $TestMenu
@onready var enemy_timer: Timer = $EnemyTimer
@onready var player_timer: Timer = $PlayerTimer

var enemy: EnemyBase


func _ready() -> void:
	player.died.connect(_on_player_died)
	menu.reset_requested.connect(reset)
	menu.break_posture_requested.connect(_break_enemy_posture)
	enemy_timer.timeout.connect(spawn_enemy)
	player_timer.timeout.connect(reset)
	reset()


func reset() -> void:
	enemy_timer.stop()
	player_timer.stop()
	hud.message = ""
	player.respawn(player_spawn.global_position)
	camera_rig.snap_to_target()
	spawn_enemy()


func spawn_enemy() -> void:
	if is_instance_valid(enemy):
		enemy.queue_free()
		enemy.remove_from_group(EnemyBase.GROUP)
	enemy = enemy_scene.instantiate() as EnemyBase
	enemy.position = enemy_spawn.position
	add_child(enemy)
	enemy.reset_physics_interpolation()
	enemy.died.connect(func() -> void: enemy_timer.start(RESPAWN_ENEMY))


func _on_player_died() -> void:
	hud.message = "Runa zerfließt"
	player_timer.start(RESPAWN_PLAYER)


func _break_enemy_posture() -> void:
	if is_instance_valid(enemy) and enemy.is_alive():
		enemy.force_posture_break()
