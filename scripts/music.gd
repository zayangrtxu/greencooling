class_name Music
extends AudioStreamPlayer
## Musique de fond légère : harpe celtique (Septentrionaux), flûte celtique (Tropicaux).
## Fichiers générés par tools/generate_music.py, joués en boucle.

const TRACKS := {
	"septentrionaux": "res://assets/music/harpe_septentrionaux.wav",
	"tropicaux": "res://assets/music/flute_tropicaux.wav",
}

var enabled := true
var current := ""


func _ready() -> void:
	volume_db = -14.0
	enabled = bool(SaveManager.load_settings().get("music", true))


func play_for(faction: String) -> void:
	if current == faction and playing:
		return
	current = faction
	var stream: AudioStream = load(TRACKS[faction])
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	self.stream = stream
	if enabled:
		play()


func stop_music() -> void:
	current = ""
	stop()


func set_enabled(on: bool) -> void:
	enabled = on
	var settings := SaveManager.load_settings()
	settings["music"] = on
	SaveManager.save_settings(settings)
	if not on:
		stop()
	elif current != "" and not playing:
		play()
