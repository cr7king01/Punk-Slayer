## Prüft, welche Trefferzonen die Klinge in der aktiven Phase überstreicht.
## Gerechnet wird mit Kreissektoren statt Physikkörpern: Schnelle Schläge
## können so kein Ziel überspringen, und Bild und Treffer decken sich genau.
class_name Hitbox
extends RefCounted

var _already_hit: Array[Hurtbox] = []


func begin() -> void:
	_already_hit.clear()


## Liefert die Trefferzonen, die bis `progress` (0 bis 1) neu getroffen wurden.
func collect(tree: SceneTree, origin: Vector3, yaw: float, attack: AttackData, progress: float, own_team: Hurtbox.Team) -> Array[Hurtbox]:
	var found: Array[Hurtbox] = []
	var reached: float = attack.end_angle
	if attack.style == AttackData.Style.SWEEP:
		reached = lerpf(attack.start_angle, attack.end_angle, progress)
	for node: Node in tree.get_nodes_in_group(Hurtbox.GROUP):
		var hurtbox: Hurtbox = node as Hurtbox
		if hurtbox.team == own_team or not hurtbox.enabled or _already_hit.has(hurtbox):
			continue
		if sector_hits(origin, yaw, attack.start_angle, reached, attack.reach, hurtbox.global_position, hurtbox.radius):
			_already_hit.append(hurtbox)
			found.append(hurtbox)
	return found


static func sector_hits(origin: Vector3, yaw: float, from_deg: float, to_deg: float, reach: float, target: Vector3, target_radius: float) -> bool:
	var offset: Vector3 = target - origin
	offset.y = 0.0
	var distance: float = offset.length()
	if distance > reach + target_radius:
		return false
	if distance <= target_radius:
		return true
	var angle: float = rad_to_deg(wrapf(yaw_of(offset) - yaw, -PI, PI))
	var tolerance: float = rad_to_deg(asin(target_radius / distance))
	return angle >= minf(from_deg, to_deg) - tolerance and angle <= maxf(from_deg, to_deg) + tolerance


## Drehung um die Hochachse, bei der eine Figur in Richtung `direction` schaut.
static func yaw_of(direction: Vector3) -> float:
	return atan2(-direction.x, -direction.z)


static func direction_of(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))
