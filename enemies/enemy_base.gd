## Grundgerüst aller Gegner: annähern, umkreisen, angreifen, Haltung, Tod.
class_name EnemyBase
extends CharacterBody3D

signal died

enum State { IDLE, APPROACH, CIRCLE, ATTACK, STAGGER, BROKEN, DEAD }

const GROUP: StringName = &"enemies"
const GRAVITY: float = 25.0
## So lange vor dem Einschlag blitzt die Waffe als Paradesignal auf.
const CUE_TIME: float = 0.2

@export var data: EnemyData

@onready var rig: CharacterRig = $Rig
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var telegraph: DangerTelegraph = $Telegraph

var vitals: Vitals = Vitals.new()
var state: State = State.IDLE
var state_time: float = 0.0
var runner: AttackRunner = AttackRunner.new()
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _hitbox: Hitbox = Hitbox.new()
var _target: Player
var _yaw: float = 0.0
var _cooldown: float = 0.8
var _circle_side: float = 1.0
var _stagger_length: float = 0.0
var _broken_left: float = 0.0
var _cue_given: bool = false
var _last_attack: AttackData
var _push: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group(GROUP)
	vitals.max_health = data.max_health
	vitals.health = data.max_health
	vitals.max_posture = data.max_posture
	vitals.posture_regen = data.posture_regen
	vitals.posture_delay = data.posture_delay
	hurtbox.on_hit = _receive_hit
	_yaw = rotation.y


func is_alive() -> bool:
	return state != State.DEAD


func is_open_for_critical() -> bool:
	return state == State.BROKEN


## Hält die Betäubung mindestens so lange, bis der Glockenschlag trifft.
func hold_for_critical(seconds: float) -> void:
	_broken_left = maxf(_broken_left, seconds)


## Nur für das Testmenü.
func force_posture_break() -> void:
	if vitals.add_posture_damage(vitals.max_posture):
		_break_posture()


func _physics_process(delta: float) -> void:
	vitals.tick(delta)
	state_time += delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _target == null or not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group(&"player") as Player
	var wish: Vector3 = Vector3.ZERO

	match state:
		State.IDLE:
			if _can_fight() and _distance() < data.aggro_range:
				_enter(State.APPROACH)
		State.APPROACH:
			wish = _tick_approach(delta)
		State.CIRCLE:
			wish = _tick_circle(delta)
		State.ATTACK:
			wish = _tick_attack(delta)
		State.STAGGER:
			if state_time >= _stagger_length:
				_enter(State.APPROACH)
		State.BROKEN:
			_broken_left -= delta
			if _broken_left <= 0.0:
				vitals.restore_posture()
				_cooldown = 0.4
				_enter(State.APPROACH)
		State.DEAD:
			_tick_dead()
			return

	_update_pose(delta)
	rotation.y = _yaw
	velocity = Vector3(wish.x + _push.x, 0.0 if is_on_floor() else velocity.y - GRAVITY * delta, wish.z + _push.z)
	move_and_slide()
	_push = _push.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * delta))
	rig.update_effects(delta)


# --- Verhalten --------------------------------------------------------------

func _enter(next: State) -> void:
	state = next
	state_time = 0.0
	if next != State.ATTACK:
		runner.stop()
		telegraph.visible = false
		rig.set_danger(0.0)


func _can_fight() -> bool:
	return _target != null and _target.state != Player.State.DEAD and not DebugFlags.passive_enemies


func _tick_approach(delta: float) -> Vector3:
	if not _can_fight():
		_enter(State.IDLE)
		return Vector3.ZERO
	_turn(data.turn_speed, delta)
	var distance: float = _distance()
	if _cooldown > 0.0 and distance < data.circle_distance:
		_circle_side = 1.0 if rng.randf() < 0.5 else -1.0
		_enter(State.CIRCLE)
		return Vector3.ZERO
	if _cooldown <= 0.0:
		var attack: AttackData = _pick_attack(distance)
		if attack:
			_begin_attack(attack)
			return Vector3.ZERO
	return _direction() * data.move_speed


func _tick_circle(delta: float) -> Vector3:
	if not _can_fight():
		_enter(State.IDLE)
		return Vector3.ZERO
	_turn(data.turn_speed, delta)
	if _cooldown <= 0.0:
		_enter(State.APPROACH)
		return Vector3.ZERO
	var forward: Vector3 = _direction()
	var sideways: Vector3 = forward.cross(Vector3.UP) * _circle_side
	var distance_error: float = clampf(_distance() - data.circle_distance, -1.0, 1.0)
	return (sideways + forward * distance_error).limit_length(1.0) * data.circle_speed


## Wählt unter den Schlägen, die den Spieler erreichen. Wiederholungen sind seltener.
func _pick_attack(distance: float) -> AttackData:
	var options: Array[AttackData] = []
	for attack: AttackData in data.attacks:
		if distance <= attack.reach + attack.lunge - 0.4:
			options.append(attack)
	if options.size() > 1 and rng.randf() < 0.7:
		options.erase(_last_attack)
	return null if options.is_empty() else options[rng.randi_range(0, options.size() - 1)]


func _begin_attack(attack: AttackData) -> void:
	_last_attack = attack
	_cue_given = false
	runner.start(attack)
	rig.begin_attack()
	_hitbox.begin()
	_enter(State.ATTACK)
	telegraph.show_attack(attack)


func _tick_attack(delta: float) -> Vector3:
	var attack: AttackData = runner.attack
	var old_phase: AttackRunner.Phase = runner.phase
	var lunge: float = runner.lunge_speed()
	if runner.phase == AttackRunner.Phase.WINDUP and runner.time_to_impact() > attack.aim_lock:
		_turn(data.turn_speed, delta)

	var changed: bool = runner.advance(delta)
	match runner.phase:
		AttackRunner.Phase.WINDUP:
			telegraph.set_progress(runner.progress(), attack.reach + runner.remaining_lunge())
			rig.set_danger(runner.progress() * 0.8)
			if not _cue_given and runner.time_to_impact() <= CUE_TIME:
				_cue_given = true
				rig.flash(0.8)
				Sfx.play(&"enemy_cue", 1.0, 0.0, 0.0)
		AttackRunner.Phase.ACTIVE:
			if changed:
				_on_swing_started(attack)
			_sweep(attack, runner.progress())
		_:
			if changed and old_phase == AttackRunner.Phase.ACTIVE:
				_sweep(attack, 1.0)
				if state != State.ATTACK:
					return Vector3.ZERO
				rig.finish_swing(attack)
				telegraph.visible = false
				rig.set_danger(0.0)

	if state != State.ATTACK:
		return Vector3.ZERO
	if not runner.is_running():
		if attack.follow_up and _can_fight():
			_begin_attack(attack.follow_up)
		else:
			_cooldown = rng.randf_range(data.cooldown_min, data.cooldown_max)
			_enter(State.APPROACH)
	return Hitbox.direction_of(_yaw) * lunge


func _on_swing_started(attack: AttackData) -> void:
	Sfx.play(&"swing_heavy", 0.85)
	if attack.style == AttackData.Style.OVERHEAD:
		var impact: Vector3 = global_position + Hitbox.direction_of(_yaw) * (attack.reach - 0.9)
		Vfx.ring(impact, 2.0, Palette.COPPER, 0.4)
		Vfx.sparks(impact + Vector3.UP * 0.1, Vector3.UP, Palette.COPPER, 0.7)
		CameraRig.shake(get_tree(), 0.35)
		Sfx.play(&"ground_slam")


func _sweep(attack: AttackData, progress: float) -> void:
	for target: Hurtbox in _hitbox.collect(get_tree(), global_position, _yaw, attack, progress, Hurtbox.Team.ENEMY):
		var result: HitResult = target.receive(DamageInfo.from_attack(attack, _direction()))
		match result.outcome:
			HitResult.Outcome.EVADED:
				continue
			HitResult.Outcome.PARRIED:
				_on_parried(result.posture_to_attacker)
				return
		Hitstop.trigger(attack.hitstop)
		CameraRig.shake(get_tree(), attack.shake)


func _on_parried(posture_damage: float) -> void:
	_push = -Hitbox.direction_of(_yaw) * 4.0
	if vitals.add_posture_damage(posture_damage):
		_break_posture()
	else:
		_stagger_length = data.parried_stagger
		_enter(State.STAGGER)


# --- Treffer einstecken -----------------------------------------------------

func _receive_hit(info: DamageInfo) -> HitResult:
	var guard: GuardState = GuardState.new()
	guard.invulnerable = state == State.DEAD
	var result: HitResult = DamageResolver.resolve(info, guard)
	if result.outcome == HitResult.Outcome.EVADED:
		return result
	rig.flash()
	rig.squash(0.22 if info.is_heavy or info.is_critical else 0.1)
	if state != State.ATTACK:
		_push = info.direction * info.knockback
	vitals.take_damage(result.health_damage)
	if vitals.is_dead():
		result.killed = true
		_die()
	elif info.is_critical:
		vitals.restore_posture()
		_stagger_length = 1.0
		_enter(State.STAGGER)
	elif vitals.add_posture_damage(result.posture_damage):
		result.broke_posture = true
		_break_posture()
	elif state == State.IDLE and _can_fight():
		_enter(State.APPROACH)
	return result


func _break_posture() -> void:
	_broken_left = data.broken_time
	_enter(State.BROKEN)
	Sfx.play(&"posture_break")
	Vfx.ring(global_position, 3.0, Palette.LILAC, 0.5)
	Vfx.word(global_position + Vector3.UP * 2.2, "Haltung gebrochen", Palette.BONE)
	CameraRig.shake(get_tree(), 0.4)


func _die() -> void:
	_enter(State.DEAD)
	hurtbox.enabled = false
	collision_layer = 0
	Sfx.play(&"death", 1.3, -4.0)
	Vfx.sparks(global_position + Vector3.UP, Vector3.UP, Palette.LILAC, 1.0)
	Vfx.ring(global_position, 3.0, Palette.BONE, 0.6)
	died.emit()


func _tick_dead() -> void:
	var fade: float = clampf(state_time / 0.6, 0.0, 1.0)
	rig.scale = Vector3(1.0 + fade * 0.4, maxf(1.0 - fade, 0.02), 1.0 + fade * 0.4)
	if fade >= 1.0:
		queue_free()


# --- Hilfen -----------------------------------------------------------------

func _update_pose(delta: float) -> void:
	match state:
		State.ATTACK:
			if runner.is_running():
				rig.pose_attack(runner, delta)
		State.STAGGER:
			rig.pose_stagger(0.7, delta)
		State.BROKEN:
			rig.pose_stagger(1.0, delta)
		_:
			rig.pose_move(velocity * global_basis, delta)


func _direction() -> Vector3:
	var offset: Vector3 = _target.global_position - global_position
	offset.y = 0.0
	return offset.normalized() if offset.length() > 0.01 else Hitbox.direction_of(_yaw)


func _distance() -> float:
	return global_position.distance_to(_target.global_position)


func _turn(speed: float, delta: float) -> void:
	_yaw = rotate_toward(_yaw, Hitbox.yaw_of(_direction()), speed * delta)
