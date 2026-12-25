## Anzeige: Leben, Ausdauer, Gegnerbalken, Zielmarkierung, Steuerungshilfe.
class_name Hud
extends Control

const BACK: Color = Color(0.05, 0.04, 0.08, 0.8)
const KEYS_MOUSE: String = "WASD Laufen   Linksklick Leicht   Rechtsklick halten Schwer   Leertaste Dash   Shift Block   E Parade   Tab Ziel   F1 Testmenü"
const KEYS_PAD: String = "Stick Laufen   RB Leicht   RT halten Schwer   B Dash   LB Block   LT Parade   R3 Ziel   F1 Testmenü"

@export var player: Player

var message: String = ""

var _denied: float = 0.0
var _hurt: float = 0.0


func _ready() -> void:
	player.vitals.stamina_denied.connect(func() -> void: _denied = 1.0)
	player.vitals.damaged.connect(func(_amount: float) -> void: _hurt = 1.0)


func _process(delta: float) -> void:
	_denied = maxf(_denied - delta * 3.0, 0.0)
	_hurt = maxf(_hurt - delta * 2.5, 0.0)
	queue_redraw()


func _draw() -> void:
	_draw_hurt_frame()
	_draw_player_bars()
	for node: Node in get_tree().get_nodes_in_group(EnemyBase.GROUP):
		_draw_enemy(node as EnemyBase)
	var keys: String = KEYS_PAD if player.input.using_gamepad else KEYS_MOUSE
	draw_rect(Rect2(0.0, size.y - 52.0, size.x, 52.0), BACK)
	_text(Vector2(size.x * 0.5, size.y - 19.0), keys, 21, Color(Palette.BONE, 0.85))
	if message != "":
		_text(size * 0.5, message, 54, Palette.BONE)


func _draw_player_bars() -> void:
	var vitals: Vitals = player.vitals
	var health: Rect2 = Rect2(48.0, 44.0, 460.0, 26.0)
	_bar(health, vitals.health / vitals.max_health, Palette.COPPER)
	# Blasser Balken: Leben, das sich zurückholen lässt.
	var pale: Rect2 = health
	pale.position.x += health.size.x * vitals.health / vitals.max_health
	pale.size.x = health.size.x * minf(vitals.rally_pool, vitals.max_health - vitals.health) / vitals.max_health
	draw_rect(pale, Color(Palette.BONE, 0.55))
	var stamina: Rect2 = Rect2(48.0, 80.0, 360.0, 16.0)
	_bar(stamina, vitals.stamina / vitals.max_stamina, Palette.PETROL.lightened(0.2))
	if _denied > 0.0:
		draw_rect(stamina.grow(4.0), Color(Palette.BONE, _denied), false, 3.0)


func _draw_enemy(enemy: EnemyBase) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or not enemy.is_alive():
		return
	var at: Vector2 = camera.unproject_position(enemy.global_position + Vector3.UP * 2.9)
	var vitals: Vitals = enemy.vitals
	_bar(Rect2(at.x - 70.0, at.y, 140.0, 10.0), vitals.health / vitals.max_health, Palette.LILAC)
	var broken: bool = enemy.is_open_for_critical()
	_bar(Rect2(at.x - 70.0, at.y + 14.0, 140.0, 7.0), vitals.posture / vitals.max_posture, Palette.BONE if broken else Palette.GOLD)
	if broken:
		var near: bool = player.find_critical_target() == enemy
		_text(at - Vector2(0.0, 16.0), "Glockenschlag: angreifen" if near else "Glockenschlag: näher heran", 24, Palette.BONE if near else Color(Palette.BONE, 0.6))
	if player.lock_target == enemy:
		var middle: Vector2 = camera.unproject_position(enemy.global_position + Vector3.UP * 1.1)
		draw_arc(middle, 16.0, 0.0, TAU, 32, Palette.BONE, 3.0, true)
		draw_circle(middle, 4.0, Palette.BONE)


func _draw_hurt_frame() -> void:
	if _hurt <= 0.0:
		return
	for i: int in 6:
		var inset: float = float(i) * 14.0
		draw_rect(Rect2(Vector2.ONE * inset, size - Vector2.ONE * inset * 2.0), Color(Palette.BONE, _hurt * 0.3 * (1.0 - float(i) / 6.0)), false, 14.0)


func _bar(rect: Rect2, ratio: float, color: Color) -> void:
	draw_rect(rect.grow(3.0), BACK)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(ratio, 0.0, 1.0), rect.size.y)), color)
	draw_rect(rect.grow(3.0), Color(Palette.COPPER, 0.9), false, 1.5)


func _text(center: Vector2, content: String, font_px: int, color: Color) -> void:
	var font: Font = get_theme_default_font()
	var width: float = font.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x
	var at: Vector2 = Vector2(center.x - width * 0.5, center.y)
	draw_string_outline(font, at, content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, 8, Color(BACK, color.a))
	draw_string(font, at, content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, color)
