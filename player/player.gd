## Runa: Zustandsautomat für Bewegung, Großschwert, Dash, Block und Parade.
class_name Player
extends CharacterBody3D

signal died

enum State { MOVE, CHARGE, ATTACK, CRITICAL, DASH, BLOCK, PARRY, STAGGER, DEAD }

const GRAVITY: float = 25.0
const PLAYER_LAYER: int = 2
const ENEMY_LAYER: int = 3

@export var stats: PlayerStats
@export var weapon: WeaponData
@export var input: PlayerInput

@onready var rig: CharacterRig = $Rig
@onready var hurtbox: Hurtbox = $Hurtbox

var vitals: Vitals = Vitals.new()
var state: State = State.MOVE
var state_time: float = 0.0
var runner: AttackRunner = AttackRunner.new()
var lock_target: EnemyBase
## Aufladung des schweren Schlags von 0 bis 1.
var charge: float = 0.0

var _hitbox: Hitbox = Hitbox.new()
var _yaw: float = 0.0
var _combo_index: int = 0
var _combo_left: float = 0.0
var _dash_direction: Vector3 = Vector3.FORWARD
var _invulnerable_left: float = 0.0
var _stagger_length: float = 0.0
var _charge_full: bool = false
var _critical_target: EnemyBase
var _push: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group(&"player")
	vitals.max_health = stats.max_health
	vitals.max_stamina = stats.max_stamina
	vitals.stamina_regen = stats.stamina_regen
	vitals.stamina_delay = stats.stamina_delay
	vitals.rally_window = stats.rally_window
	vitals.rally_ratio = stats.rally_ratio
	vitals.died.connect(_on_died)
	vitals.stamina_denied.connect(func() -> void: Sfx.play(&"denied"))
	hurtbox.on_hit = _receive_hit
	set_input(input)
	respawn(global_position)


## Tauscht die Eingabequelle aus, z. B. für Tests.
func set_input(source: PlayerInput) -> void:
	if input and input.lock_on_pressed.is_connected(_toggle_lock_on):
		input.lock_on_pressed.disconnect(_toggle_lock_on)
	input = source
	input.buffer_time = stats.input_buffer
	input.lock_on_pressed.connect(_toggle_lock_on)


func respawn(at: Vector3) -> void:
	global_position = at
	velocity = Vector3.ZERO
	_push = Vector3.ZERO
	vitals.health = vitals.max_health
	vitals.stamina = vitals.max_stamina
	vitals.rally_pool = 0.0
	lock_target = null
	_invulnerable_left = 0.0
	_combo_index = 0
	runner.stop()
	input.clear_buffer()
	rig.reset()
	_yaw = rotation.y
	_enter(State.MOVE)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if DebugFlags.endless_stamina:
		vitals.stamina = vitals.max_stamina
	vitals.stamina_regen_scale = stats.block_regen_scale if state == State.BLOCK else 1.0
	vitals.tick(delta)
	_invulnerable_left = maxf(_invulnerable_left - delta, 0.0)
	_combo_left = maxf(_combo_left - delta, 0.0)
	_check_lock_target()
	input.poll(global_position)
	state_time += delta

	match state:
		State.MOVE:
			_tick_move(delta)
		State.CHARGE:
			_tick_charge(delta)
		State.ATTACK, State.CRITICAL:
			_tick_attack(delta)
		State.DASH:
			_tick_dash(delta)
		State.BLOCK:
			_tick_block(delta)
		State.PARRY:
			_tick_parry(delta)
		State.STAGGER:
			_tick_stagger(delta)
		State.DEAD:
			_tick_dead(delta)

	input.age_buffer(delta)
	rotation.y = rotate_toward(rotation.y, _yaw, stats.turn_speed * delta)
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	var walking: Vector3 = velocity
	velocity += _push
	move_and_slide()
	velocity = Vector3(walking.x, velocity.y, walking.z)
	_push = _push.lerp(Vector3.ZERO, 1.0 - exp(-10.0 * delta))
	rig.update_effects(delta)


func is_invulnerable() -> bool:
	var dashing: bool = state == State.DASH and state_time < stats.dash_invulnerable
	return dashing or _invulnerable_left > 0.0 or state == State.CRITICAL or DebugFlags.invulnerable


func is_parrying() -> bool:
	return state == State.PARRY and state_time < stats.parry_window


# --- Zustände ---------------------------------------------------------------

func _enter(next: State) -> void:
	if state == State.DASH and next != State.DASH:
		_set_solid(true)
	state = next
	state_time = 0.0


## Im Dash gleitet Runa durch Gegner, ohne sie zu schieben.
func _set_solid(solid: bool) -> void:
	set_collision_mask_value(ENEMY_LAYER, solid)
	set_collision_layer_value(PLAYER_LAYER, solid)


func _tick_move(delta: float) -> void:
	if _try_action():
		return
	if input.is_held(PlayerInput.BLOCK):
		_enter(State.BLOCK)
		_tick_block(delta)
		return
	_walk(stats.move_speed, delta)
	if lock_target:
		_face(_to_target(lock_target))
	elif input.move.length() > 0.1:
		_face(input.move)
	rig.pose_move(_local_velocity(), delta)


func _tick_block(delta: float) -> void:
	if _try_action():
		return
	if not input.is_held(PlayerInput.BLOCK):
		_enter(State.MOVE)
		return
	_walk(stats.block_move_speed, delta)
	_face(_aim_direction())
	rig.pose_guard(delta)


func _tick_charge(delta: float) -> void:
	if _try_dash():
		return
	_walk(stats.charge_move_speed, delta)
	_face(_aim_direction())
	charge = clampf(state_time / weapon.max_charge_time, 0.0, 1.0)
	rig.pose_charge(weapon.heavy, charge, delta)
	if charge >= 1.0 and not _charge_full:
		_charge_full = true
		rig.flash(0.7)
		Vfx.ring(global_position, 1.6, Palette.GOLD, 0.25)
	if charge >= 1.0 or not input.is_held(PlayerInput.HEAVY):
		var rest: float = maxf(weapon.heavy.windup - state_time, weapon.release_windup)
		_start_attack(weapon.heavy, State.ATTACK, rest)


func _tick_attack(delta: float) -> void:
	var attack: AttackData = runner.attack
	if state == State.ATTACK:
		if runner.can_dash_cancel() and _try_dash():
			return
		if runner.in_late_recovery() and _try_action():
			return
	elif is_instance_valid(_critical_target):
		_face(_to_target(_critical_target))

	var old_phase: AttackRunner.Phase = runner.phase
	var lunge: float = runner.lunge_speed()
	var changed: bool = runner.advance(delta)
	velocity = Hitbox.direction_of(_yaw) * lunge

	if changed and runner.phase == AttackRunner.Phase.ACTIVE:
		_on_swing_started(attack)
	if runner.phase == AttackRunner.Phase.ACTIVE:
		_sweep(attack, runner.progress())
	elif changed and old_phase == AttackRunner.Phase.ACTIVE:
		_sweep(attack, 1.0)
		rig.finish_swing(attack)

	if not runner.is_running():
		_combo_left = stats.combo_grace
		_enter(State.MOVE)
		return
	rig.pose_attack(runner, delta)


func _tick_dash(delta: float) -> void:
	# Mitte des Zeitschritts auswerten: So ergibt die Summe genau dash_distance.
	var from: float = minf(state_time - delta, stats.dash_time)
	var to: float = minf(state_time, stats.dash_time)
	var middle: float = (from + to) * 0.5 / stats.dash_time
	var speed: float = stats.dash_distance / stats.dash_time * (1.4 - 0.8 * middle)
	velocity = _dash_direction * speed * (to - from) / delta
	rig.pose_dash(_local_velocity(), delta)
	if state_time >= stats.dash_time - 0.0001:
		_enter(State.MOVE)
		velocity = _dash_direction * stats.move_speed * minf(input.move.length(), 1.0)


func _tick_parry(delta: float) -> void:
	velocity = velocity.move_toward(Vector3.ZERO, stats.acceleration * delta)
	rig.pose_parry(delta)
	if state_time >= stats.parry_window + stats.parry_recovery:
		_enter(State.MOVE)


func _tick_stagger(delta: float) -> void:
	velocity = velocity.move_toward(Vector3.ZERO, stats.acceleration * delta)
	rig.pose_stagger(1.0 if _stagger_length > 0.6 else 0.6, delta)
	if state_time >= _stagger_length:
		_enter(State.MOVE)


## Runa zerfließt zu Metall.
func _tick_dead(delta: float) -> void:
	velocity = Vector3.ZERO
	rig.pose_stagger(1.0, delta)
	var melt: float = clampf(state_time / 0.9, 0.0, 1.0)
	rig.scale = Vector3(1.0 + melt * 0.8, maxf(1.0 - melt, 0.04), 1.0 + melt * 0.8)


# --- Aktionen ---------------------------------------------------------------

func _try_action() -> bool:
	return _try_dash() or _try_parry() or _try_light() or _try_heavy()


func _try_dash() -> bool:
	if not input.consume(PlayerInput.DASH) or not vitals.spend_stamina(stats.dash_cost):
		return false
	_dash_direction = input.move.normalized() if input.move.length() > 0.1 else Hitbox.direction_of(_yaw)
	if lock_target == null:
		_face(_dash_direction)
	runner.stop()
	_combo_index = 0
	_set_solid(false)
	_enter(State.DASH)
	Sfx.play(&"dash")
	return true


func _try_parry() -> bool:
	if not input.consume(PlayerInput.PARRY) or not vitals.spend_stamina(stats.parry_cost):
		return false
	runner.stop()
	_face(_aim_direction())
	_enter(State.PARRY)
	Sfx.play(&"swing_light", 1.5, -6.0)
	return true


func _try_light() -> bool:
	if not input.consume(PlayerInput.LIGHT):
		return false
	if _try_critical():
		return true
	var in_combo: bool = state == State.ATTACK or _combo_left > 0.0
	var index: int = _combo_index if in_combo else 0
	var attack: AttackData = weapon.light_combo[index]
	if not vitals.spend_stamina(attack.stamina_cost):
		return false
	_combo_index = (index + 1) % weapon.light_combo.size()
	_face(_aim_direction())
	_start_attack(attack, State.ATTACK)
	return true


func _try_heavy() -> bool:
	if not input.consume(PlayerInput.HEAVY):
		return false
	if _try_critical():
		return true
	if not vitals.spend_stamina(weapon.heavy.stamina_cost):
		return false
	runner.stop()
	_combo_index = 0
	charge = 0.0
	_charge_full = false
	_face(_aim_direction())
	_enter(State.CHARGE)
	return true


## Glockenschlag, wenn ein Gegner mit gebrochener Haltung in Reichweite steht.
func _try_critical() -> bool:
	var target: EnemyBase = find_critical_target()
	if target == null:
		return false
	_critical_target = target
	var away: Vector3 = -_to_target(target)
	target.hold_for_critical(weapon.critical.windup + 0.3)
	global_position = target.global_position + away * (target.hurtbox.radius + 1.3)
	_face(-away)
	_combo_index = 0
	charge = 0.0
	_start_attack(weapon.critical, State.CRITICAL)
	return true


func find_critical_target() -> EnemyBase:
	var best: EnemyBase = null
	var best_distance: float = stats.critical_range
	for node: Node in get_tree().get_nodes_in_group(EnemyBase.GROUP):
		var enemy: EnemyBase = node as EnemyBase
		var distance: float = enemy.global_position.distance_to(global_position)
		if enemy.is_open_for_critical() and distance <= best_distance:
			best = enemy
			best_distance = distance
	return best


func _start_attack(attack: AttackData, next: State, windup_override: float = -1.0) -> void:
	runner.start(attack, windup_override)
	rig.begin_attack()
	_hitbox.begin()
	_enter(next)


func _on_swing_started(attack: AttackData) -> void:
	var heavy: bool = attack.style == AttackData.Style.OVERHEAD
	Sfx.play(&"swing_heavy" if heavy else &"swing_light")
	if not heavy:
		return
	var impact: Vector3 = global_position + Hitbox.direction_of(_yaw) * (attack.reach - 0.8)
	var power: float = 1.0 if state == State.CRITICAL else charge
	Vfx.ring(impact, lerpf(1.6, 3.6, power), Palette.COPPER, 0.4)
	Vfx.sparks(impact + Vector3.UP * 0.1, Vector3.UP, Palette.GOLD, 0.4 + 0.6 * power)
	CameraRig.shake(get_tree(), 0.25 + 0.35 * power)
	Sfx.play(&"ground_slam", 1.1 - 0.25 * power, lerpf(-6.0, 0.0, power))


func _sweep(attack: AttackData, progress: float) -> void:
	for target: Hurtbox in _hitbox.collect(get_tree(), global_position, _yaw, attack, progress, Hurtbox.Team.PLAYER):
		var direction: Vector3 = target.global_position - global_position
		direction.y = 0.0
		direction = direction.normalized() if direction.length() > 0.01 else Hitbox.direction_of(_yaw)
		var is_heavy: bool = attack == weapon.heavy
		var damage_scale: float = lerpf(1.0, weapon.charge_damage_scale, charge) if is_heavy else 1.0
		var posture_scale: float = lerpf(1.0, weapon.charge_posture_scale, charge) if is_heavy else 1.0
		var info: DamageInfo = DamageInfo.from_attack(attack, direction, damage_scale, posture_scale)
		info.is_heavy = is_heavy
		info.is_critical = state == State.CRITICAL
		_on_hit_landed(attack, info, target.receive(info))


func _on_hit_landed(attack: AttackData, info: DamageInfo, result: HitResult) -> void:
	if result.outcome == HitResult.Outcome.EVADED:
		return
	vitals.rally(result.health_damage)
	var strong: bool = info.is_heavy or info.is_critical
	Hitstop.trigger(attack.hitstop)
	CameraRig.shake(get_tree(), attack.shake)
	Vfx.sparks(result.point, info.direction, Palette.BONE if info.is_critical else Palette.GOLD, 1.0 if strong else 0.45)
	Vfx.number(result.point, result.health_damage, Palette.GOLD if strong else Palette.BONE, strong)
	_rumble(0.8 if strong else 0.35, 0.18 if strong else 0.08)
	if info.is_critical:
		Vfx.ring(result.point, 5.0, Palette.BONE, 0.6)
		Sfx.play(&"bell_critical", 1.0, 2.0, 0.0)
	elif info.is_heavy:
		Sfx.play(&"hit_heavy", lerpf(1.1, 0.9, charge))
	else:
		# Die Kombo steigt als Melodie an: Grundton, Sekunde, große Terz.
		var steps: Array[float] = [1.0, 1.125, 1.25]
		Sfx.play(&"hit_light", steps[maxi(weapon.light_combo.find(attack), 0) % 3], 0.0, 0.0)


# --- Treffer einstecken -----------------------------------------------------

func _receive_hit(info: DamageInfo) -> HitResult:
	var guard: GuardState = GuardState.new()
	guard.invulnerable = is_invulnerable() or state == State.DEAD
	guard.parrying = is_parrying()
	guard.blocking = state == State.BLOCK
	guard.facing_attacker = Hitbox.direction_of(_yaw).dot(-info.direction) >= cos(deg_to_rad(stats.guard_half_angle))
	guard.stamina = vitals.stamina
	guard.block_absorb = stats.block_absorb
	guard.parry_posture_damage = stats.parry_posture_damage
	var result: HitResult = DamageResolver.resolve(info, guard)
	match result.outcome:
		HitResult.Outcome.EVADED:
			return result
		HitResult.Outcome.PARRIED:
			_on_parry_success(info)
			return result
		HitResult.Outcome.BLOCKED:
			vitals.drain_stamina(result.stamina_damage)
			_push = info.direction * info.knockback * 0.5
			rig.squash(0.08)
			Sfx.play(&"block")
			_guard_sparks(info, Palette.COPPER, 0.4)
		HitResult.Outcome.BLOCK_BROKEN:
			vitals.drain_stamina(result.stamina_damage)
			_stagger(stats.block_break_stagger, info)
			Sfx.play(&"posture_break", 0.8)
			Vfx.word(global_position + Vector3.UP * 1.6, "Block gebrochen", Palette.BONE)
			_guard_sparks(info, Palette.COPPER, 1.0)
		HitResult.Outcome.HIT:
			_stagger(stats.hit_stagger, info)
			_invulnerable_left = stats.hit_invulnerable
			rig.squash(0.2)
			Sfx.play(&"hurt")
	rig.flash()
	_rumble(0.7, 0.2)
	vitals.take_damage(result.health_damage)
	result.killed = vitals.is_dead()
	return result


func _on_parry_success(info: DamageInfo) -> void:
	_invulnerable_left = 0.3
	_enter(State.MOVE)
	rig.flash(0.8)
	Hitstop.trigger(0.09)
	CameraRig.shake(get_tree(), 0.35)
	Sfx.play(&"parry", 1.0, 0.0, 0.0)
	Vfx.ring(global_position, 2.4, Palette.BONE, 0.3)
	_guard_sparks(info, Palette.BONE, 0.9)
	_rumble(0.6, 0.12)


func _guard_sparks(info: DamageInfo, color: Color, strength: float) -> void:
	Vfx.sparks(global_position + Vector3.UP - info.direction * 0.7, -info.direction, color, strength)


func _stagger(length: float, info: DamageInfo) -> void:
	runner.stop()
	input.clear_buffer()
	_combo_index = 0
	_stagger_length = length
	velocity = Vector3.ZERO
	_push = info.direction * info.knockback * 1.5
	_enter(State.STAGGER)


func _on_died() -> void:
	runner.stop()
	lock_target = null
	_enter(State.DEAD)
	Sfx.play(&"death")
	Hitstop.trigger(0.2)
	died.emit()


# --- Hilfen -----------------------------------------------------------------

func _walk(speed: float, delta: float) -> void:
	var wanted: Vector3 = input.move * speed
	wanted.y = velocity.y
	velocity = velocity.move_toward(wanted, stats.acceleration * delta)


func _face(direction: Vector3) -> void:
	if direction.length() > 0.01:
		_yaw = Hitbox.yaw_of(direction)


func _aim_direction() -> Vector3:
	if lock_target:
		return _to_target(lock_target)
	return input.aim if input.aim != Vector3.ZERO else Hitbox.direction_of(_yaw)


func _to_target(enemy: EnemyBase) -> Vector3:
	var offset: Vector3 = enemy.global_position - global_position
	offset.y = 0.0
	return offset.normalized() if offset.length() > 0.01 else Hitbox.direction_of(_yaw)


func _local_velocity() -> Vector3:
	return velocity * global_basis


func _toggle_lock_on() -> void:
	if lock_target:
		lock_target = null
		return
	var best: float = stats.lock_on_range
	for node: Node in get_tree().get_nodes_in_group(EnemyBase.GROUP):
		var enemy: EnemyBase = node as EnemyBase
		var distance: float = enemy.global_position.distance_to(global_position)
		if enemy.is_alive() and distance <= best:
			best = distance
			lock_target = enemy


func _check_lock_target() -> void:
	if lock_target == null:
		return
	if not is_instance_valid(lock_target) or not lock_target.is_alive() or lock_target.global_position.distance_to(global_position) > stats.lock_on_range * 1.3:
		lock_target = null


func _rumble(strength: float, seconds: float) -> void:
	if input.using_gamepad:
		Input.start_joy_vibration(0, strength * 0.5, strength, seconds)
