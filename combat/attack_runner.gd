## Zeitablauf eines Schlags: Ausholen, aktive Phase, Erholung.
## Reine Logik ohne Szene, damit sie sich testen lässt.
class_name AttackRunner
extends RefCounted

enum Phase { NONE, WINDUP, ACTIVE, RECOVERY }

## Der Vorstoß passiert in den letzten Momenten des Ausholens.
const LUNGE_TIME: float = 0.15

var attack: AttackData
var phase: Phase = Phase.NONE
var time: float = 0.0
var windup_time: float = 0.0


## `windup_override` verkürzt das Ausholen, z. B. nach dem Aufladen.
func start(new_attack: AttackData, windup_override: float = -1.0) -> void:
	attack = new_attack
	windup_time = new_attack.windup if windup_override < 0.0 else windup_override
	phase = Phase.WINDUP
	time = 0.0


func stop() -> void:
	phase = Phase.NONE
	time = 0.0


func is_running() -> bool:
	return phase != Phase.NONE


## Rückt die Zeit vor und gibt true zurück, wenn in diesem Schritt eine neue Phase beginnt.
## Pro Aufruf wechselt höchstens eine Phase, damit die aktive Phase nie übersprungen wird.
func advance(delta: float) -> bool:
	if phase == Phase.NONE:
		return false
	time += delta
	var length: float = phase_length()
	if time < length - 0.0001:
		return false
	time = maxf(time - length, 0.0)
	match phase:
		Phase.WINDUP:
			phase = Phase.ACTIVE
		Phase.ACTIVE:
			phase = Phase.RECOVERY
		Phase.RECOVERY:
			stop()
	return true


func phase_length() -> float:
	match phase:
		Phase.WINDUP:
			return windup_time
		Phase.ACTIVE:
			return attack.active
		Phase.RECOVERY:
			return attack.recovery
	return 0.0


## Fortschritt der laufenden Phase von 0 bis 1.
func progress() -> float:
	var length: float = phase_length()
	return 1.0 if length <= 0.0 else clampf(time / length, 0.0, 1.0)


func time_to_impact() -> float:
	return windup_time - time if phase == Phase.WINDUP else 0.0


## Letzte Hälfte der Erholung: Dash und Folgeaktionen sind wieder erlaubt.
func in_late_recovery() -> bool:
	return phase == Phase.RECOVERY and progress() >= 0.5


## Festlegung: Dash nur beim Ausholen oder in der letzten Hälfte der Erholung.
func can_dash_cancel() -> bool:
	return phase == Phase.WINDUP or in_late_recovery()


## Tempo des Vorstoßes in m/s für den aktuellen Moment.
func lunge_speed() -> float:
	var length: float = minf(LUNGE_TIME, windup_time)
	if phase != Phase.WINDUP or length <= 0.0 or time_to_impact() > length + 0.0001:
		return 0.0
	return attack.lunge / length


## Meter, die der Angreifer bis zum Einschlag noch vorrutscht.
func remaining_lunge() -> float:
	if phase != Phase.WINDUP:
		return 0.0
	return attack.lunge * clampf(time_to_impact() / minf(LUNGE_TIME, windup_time), 0.0, 1.0)
