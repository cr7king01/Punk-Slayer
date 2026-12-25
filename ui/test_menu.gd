## Testmenü (F1). Hält das Spiel an, solange es offen ist.
class_name TestMenu
extends CanvasLayer

signal reset_requested
signal break_posture_requested

const SPEEDS: Array[float] = [1.0, 0.5, 0.25]

var _panel: PanelContainer
var _first: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_build()
	_panel.visible = false


func _exit_tree() -> void:
	get_tree().paused = false


func _input(event: InputEvent) -> void:
	var closes: bool = _panel.visible and event.is_action_pressed(&"ui_cancel")
	if event.is_action_pressed(&"test_menu") or closes:
		_set_open(not _panel.visible)
		get_viewport().set_input_as_handled()


func _set_open(open: bool) -> void:
	_panel.visible = open
	get_tree().paused = open
	if open:
		_first.grab_focus()


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 48)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var look: StyleBoxFlat = StyleBoxFlat.new()
	look.bg_color = Color(0.07, 0.05, 0.11, 0.95)
	look.border_color = Palette.COPPER
	look.set_border_width_all(2)
	look.set_content_margin_all(24.0)
	_panel.add_theme_stylebox_override(&"panel", look)
	add_child(_panel)

	var list: VBoxContainer = VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 10)
	_panel.add_child(list)
	var title: Label = Label.new()
	title.text = "Testmenü (Spiel angehalten)"
	title.add_theme_font_size_override(&"font_size", 26)
	list.add_child(title)

	_first = _toggle(list, "Unverwundbar", func(on: bool) -> void: DebugFlags.invulnerable = on, DebugFlags.invulnerable)
	_toggle(list, "Endlose Ausdauer", func(on: bool) -> void: DebugFlags.endless_stamina = on, DebugFlags.endless_stamina)
	_toggle(list, "Gegner greift nicht an", func(on: bool) -> void: DebugFlags.passive_enemies = on, DebugFlags.passive_enemies)

	var speed: OptionButton = OptionButton.new()
	for value: float in SPEEDS:
		speed.add_item("Tempo %d %%" % roundi(value * 100.0))
	speed.selected = maxi(SPEEDS.find(Hitstop.base_scale), 0)
	speed.item_selected.connect(func(index: int) -> void: Hitstop.base_scale = SPEEDS[index])
	list.add_child(speed)

	_button(list, "Haltung des Gegners brechen", func() -> void: break_posture_requested.emit())
	_button(list, "Raum zurücksetzen", func() -> void: reset_requested.emit())
	_button(list, "Weiter", func() -> void: pass)
	var quit: Button = Button.new()
	quit.text = "Spiel beenden"
	quit.pressed.connect(func() -> void: get_tree().quit())
	list.add_child(quit)


func _toggle(list: VBoxContainer, label: String, action: Callable, initial: bool) -> CheckButton:
	var button: CheckButton = CheckButton.new()
	button.text = label
	button.button_pressed = initial
	button.toggled.connect(action)
	list.add_child(button)
	return button


## Führt die Aktion aus und schließt das Menü.
func _button(list: VBoxContainer, label: String, action: Callable) -> void:
	var button: Button = Button.new()
	button.text = label
	button.pressed.connect(func() -> void:
		_set_open(false)
		action.call())
	list.add_child(button)
