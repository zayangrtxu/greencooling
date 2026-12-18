class_name Music
extends AudioStreamPlayer
## Musique de fond (accueil, harpe celtique, flûte celtique) et bip de sélection.
## Fichiers générés par tools/generate_music.py.

const TRACKS := {
	"title": "res://assets/music/title_gentle.wav",
	"septentrionaux": "res://assets/music/harpe_septentrionaux.wav",
	"tropicaux": "res://assets/music/flute_tropicaux.wav",
}
const BEEP := "res://assets/sfx/beep.wav"

var enabled := true
var sounds := true
var current := ""
var _sfx: AudioStreamPlayer


func _ready() -> void:
	volume_db = -14.0
	var settings := SaveManager.load_settings()
	enabled = bool(settings.get("music", true))
	sounds = bool(settings.get("sounds", true))
	_sfx = AudioStreamPlayer.new()
	_sfx.stream = load(BEEP)
	_sfx.volume_db = -8.0
	add_child(_sfx)


func play_track(key: String) -> void:
	if current == key and playing:
		return
	current = key
	var track: AudioStream = load(TRACKS[key])
	if track is AudioStreamWAV:
		track.loop_mode = AudioStreamWAV.LOOP_FORWARD
		track.loop_begin = 0
		track.loop_end = int(track.get_length() * track.mix_rate)
	stream = track
	if enabled:
		play()


func play_for(faction: String) -> void:
	play_track(faction)


func stop_music() -> void:
	current = ""
	stop()


func beep() -> void:
	if sounds and _sfx != null:
		_sfx.play()


func _save(key: String, value: bool) -> void:
	var settings := SaveManager.load_settings()
	settings[key] = value
	SaveManager.save_settings(settings)


func set_enabled(on: bool) -> void:
	enabled = on
	_save("music", on)
	if not on:
		stop()
	elif current != "" and not playing:
		play()


func set_sounds(on: bool) -> void:
	sounds = on
	_save("sounds", on)


func _exit_tree() -> void:
	stop()
	stream = null
	if _sfx != null:
		_sfx.stop()
		_sfx.stream = null
