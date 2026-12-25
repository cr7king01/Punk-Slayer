## Animiert eine Figur aus einfachen Formen per Code: Klinge, Neigung, Aufblitzen.
## Erwartet die Kinder "Body" und "WeaponPivot". Wird später durch echte Animationen ersetzt.
class_name CharacterRig
extends Node3D

@export var rest_pose: Vector2 = Vector2(-140.0, -12.0)
@export var rest_offset: Vector3 = Vector3(0.3, 0.0, 0.0)
@export var guard_pose: Vector2 = Vector2(82.0, 14.0)
@export var guard_offset: Vector3 = Vector3(0.6, 0.15, -0.6)
@export var blade_near: float = 0.7
@export var blade_far: float = 2.5
@export var trail: SwordTrail

@onready var body: Node3D = $Body
@onready var weapon_pivot: Node3D = $WeaponPivot

## Klingenstellung: x = Gier, y = Neigung in Grad.
var _pose: Vector2
var _windup_from: Vector2
var _pivot_home: Vector3
var _offset: Vector3
var _lean: Vector2 = Vector2.ZERO
var _flash: float = 0.0
var _danger: float = 0.0
var _squash: float = 0.0
var _bob: float = 0.0
var _meshes: Array[MeshInstance3D] = []
var _weapon_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	_pose = rest_pose
	_pivot_home = weapon_pivot.position
	_offset = rest_offset
	_collect(self, _meshes)
	_collect(weapon_pivot, _weapon_meshes)


static func blade_basis(pose: Vector2) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(pose.y), deg_to_rad(pose.x), 0.0))


## Ruhehaltung und Laufbewegung. `local_velocity` relativ zur Blickrichtung.
func pose_move(local_velocity: Vector3, delta: float) -> void:
	_approach(rest_pose, rest_offset, 12.0, delta)
	_lean_to(Vector2(local_velocity.z, -local_velocity.x) * 0.035, delta)
	_bob += local_velocity.length() * delta * 2.2


func pose_guard(delta: float) -> void:
	_approach(guard_pose, guard_offset, 28.0, delta)
	_lean_to(Vector2(0.08, 0.0), delta)


func pose_parry(delta: float) -> void:
	_approach(Vector2(25.0, 55.0), guard_offset * 0.6, 45.0, delta)
	_lean_to(Vector2(-0.15, 0.0), delta)


func pose_dash(local_velocity: Vector3, delta: float) -> void:
	_approach(Vector2(-165.0, 5.0), rest_offset, 30.0, delta)
	_lean_to(Vector2(local_velocity.z, -local_velocity.x).normalized() * 0.5, delta)


## `amount` 0 bis 1: Wie stark die Figur zusammensackt.
func pose_stagger(amount: float, delta: float) -> void:
	_approach(Vector2(-70.0, -32.0), rest_offset, 14.0, delta)
	_lean_to(Vector2(0.45 * amount, 0.12 * amount), delta)


func begin_attack() -> void:
	_windup_from = _pose


## Muss vor `begin_attack` oder statt `pose_attack` beim Aufladen laufen.
func pose_charge(attack: AttackData, amount: float, delta: float) -> void:
	_approach(_start_pose(attack) + Vector2(0.0, 12.0 * amount), Vector3.ZERO, 11.0, delta)
	_lean_to(Vector2(0.12 + 0.12 * amount, 0.0), delta)
	var shiver: float = 0.02 * amount
	weapon_pivot.position += Vector3(randf_range(-shiver, shiver), randf_range(-shiver, shiver), 0.0)


func pose_attack(runner: AttackRunner, delta: float) -> void:
	var attack: AttackData = runner.attack
	var before: Vector2 = _pose
	var progress: float = runner.progress()
	match runner.phase:
		AttackRunner.Phase.WINDUP:
			_pose = _windup_from.lerp(_start_pose(attack), 1.0 - pow(1.0 - progress, 3.0))
			_lean_to(Vector2(0.18, 0.0), delta)
		AttackRunner.Phase.ACTIVE:
			_pose = _start_pose(attack).lerp(_end_pose(attack), progress)
			_lean_to(Vector2(-0.35, 0.0), delta * 2.0)
			_add_trail(before)
		AttackRunner.Phase.RECOVERY:
			if progress < 0.4:
				_pose = _end_pose(attack)
			else:
				_approach(rest_pose, rest_offset, 7.0, delta)
			_lean_to(Vector2(-0.12, 0.0), delta)
	_offset = _offset.lerp(Vector3.ZERO, 1.0 - exp(-20.0 * delta))
	_apply_pose()


## Zeichnet das letzte Bogenstück, wenn die aktive Phase gerade endet.
func finish_swing(attack: AttackData) -> void:
	var before: Vector2 = _pose
	_pose = _end_pose(attack)
	_add_trail(before)
	_apply_pose()


func flash(amount: float = 1.0) -> void:
	_flash = maxf(_flash, amount)


func squash(amount: float) -> void:
	_squash = amount


## Korallenrote Klinge als Ankündigung, nur für Gegner.
func set_danger(amount: float) -> void:
	_danger = amount


func reset() -> void:
	_pose = rest_pose
	_offset = rest_offset
	_lean = Vector2.ZERO
	_flash = 0.0
	_danger = 0.0
	_squash = 0.0
	scale = Vector3.ONE
	if trail:
		trail.clear()
	_apply_pose()
	update_effects(0.0)


## Einmal je Physikschritt nach der Pose aufrufen.
func update_effects(delta: float) -> void:
	_flash = maxf(_flash - delta * 9.0, 0.0)
	_squash = lerpf(_squash, 0.0, 1.0 - exp(-14.0 * delta))
	body.scale = Vector3(1.0 + _squash * 0.5, 1.0 - _squash, 1.0 + _squash * 0.5)
	body.position.y = absf(sin(_bob)) * 0.06
	for item: MeshInstance3D in _meshes:
		item.set_instance_shader_parameter(&"flash", _flash)
	for item: MeshInstance3D in _weapon_meshes:
		item.set_instance_shader_parameter(&"danger", _danger)


func _start_pose(attack: AttackData) -> Vector2:
	if attack.style == AttackData.Style.OVERHEAD:
		return Vector2(0.0, 140.0)
	return Vector2(attack.start_angle, 6.0)


func _end_pose(attack: AttackData) -> Vector2:
	if attack.style == AttackData.Style.OVERHEAD:
		return Vector2(0.0, -20.0)
	return Vector2(attack.end_angle, -8.0)


func _add_trail(before: Vector2) -> void:
	if trail:
		trail.add_arc(weapon_pivot.global_position, global_basis.orthonormalized(), before, _pose, blade_near, blade_far)


func _approach(pose: Vector2, offset: Vector3, speed: float, delta: float) -> void:
	var weight: float = 1.0 - exp(-speed * delta)
	_pose = _pose.lerp(pose, weight)
	_offset = _offset.lerp(offset, weight)
	_apply_pose()


func _apply_pose() -> void:
	weapon_pivot.position = _pivot_home + _offset
	weapon_pivot.basis = blade_basis(_pose)
	body.rotation = Vector3(_lean.x, deg_to_rad(clampf(_pose.x, -110.0, 110.0)) * 0.22, _lean.y)


func _lean_to(target: Vector2, delta: float) -> void:
	_lean = _lean.lerp(target, 1.0 - exp(-14.0 * delta))


func _collect(node: Node, into: Array[MeshInstance3D]) -> void:
	for child: Node in node.get_children():
		if child is MeshInstance3D and not child is SwordTrail:
			into.append(child as MeshInstance3D)
		_collect(child, into)
