## Autoload "Sfx": spielt kurze Geräusche über einen festen Vorrat an Abspielern.
extends Node

const VOICES: int = 16
const FOLDER: String = "res://audio/sfx/%s.wav"
const NAMES: Array[StringName] = [
	&"swing_light",
	&"swing_heavy",
	&"dash",
	&"hit_light",
	&"hit_heavy",
	&"ground_slam",
	&"block",
	&"parry",
	&"posture_break",
	&"bell_critical",
	&"hurt",
	&"enemy_cue",
	&"denied",
	&"death",
]

var _sounds: Dictionary[StringName, AudioStream] = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


func _ready() -> void:
	for sound: StringName in NAMES:
		_sounds[sound] = load(FOLDER % sound) as AudioStream
	for i: int in VOICES:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


## `spread` verstimmt zufällig, damit Wiederholungen nicht gleich klingen.
func play(sound: StringName, pitch: float = 1.0, volume_db: float = 0.0, spread: float = 0.04) -> void:
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % VOICES
	player.stream = _sounds[sound]
	player.pitch_scale = pitch * randf_range(1.0 - spread, 1.0 + spread)
	player.volume_db = volume_db
	player.play()
