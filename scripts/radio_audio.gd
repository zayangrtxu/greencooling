class_name RadioAudio
extends Node
## Shared multi-station in-simulator radio + 3D spatialized AudioStreamPlayer3D helper.

signal station_changed(freq: String, title: String, host_line: String)

const STATIONS := [
	{"freq": "88.5 FM", "title": "Oasis Acoustic", "path": "res://assets/audio3d/radio_88_5.wav", "host": "DJ Amara: Live from the Greening Corridor — argan groves & solar oases!"},
	{"freq": "94.2 FM", "title": "Vélo-Electro", "path": "res://assets/audio3d/radio_94_2.wav", "host": "Animateur Léo: En direct du Tour d'Europe en vélomobile, cadence optimale !"},
	{"freq": "101.7 FM", "title": "Radio Terre & Climat", "path": "res://assets/audio3d/radio_101_7.wav", "host": "Flash Météo BCIG: Rivières volantes et pompes biotiques en formation."},
	{"freq": "107.3 FM", "title": "Chantier Groove", "path": "res://assets/audio3d/radio_107_3.wav", "host": "Studio Chantier: Imprimantes 3D solaires et convoi bioéthanol sur la route !"},
]

var enabled := true
var station_idx := 0
var _radio_player: AudioStreamPlayer
var _jingle_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer


func _ready() -> void:
	_radio_player = AudioStreamPlayer.new()
	_radio_player.volume_db = -14.0
	add_child(_radio_player)

	_jingle_player = AudioStreamPlayer.new()
	_jingle_player.volume_db = -10.0
	var j: AudioStream = load("res://assets/audio3d/sfx_radio_jingle.wav")
	if j != null:
		_jingle_player.stream = j
	add_child(_jingle_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.volume_db = -8.0
	add_child(_sfx_player)


func tune(idx: int) -> Dictionary:
	station_idx = posmod(idx, STATIONS.size())
	var st: Dictionary = STATIONS[station_idx]
	var stream: AudioStream = load(st["path"])
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_radio_player.stream = stream
	if enabled:
		if _jingle_player.stream != null:
			_jingle_player.play()
		_radio_player.play()
	station_changed.emit(st["freq"], st["title"], I18n.t(st["host"]))
	return st


func next_station() -> Dictionary:
	return tune(station_idx + 1)


func toggle_radio() -> bool:
	enabled = not enabled
	if enabled:
		tune(station_idx)
	else:
		_radio_player.stop()
	return enabled


func _exit_tree() -> void:
	stop_all()


func stop_all() -> void:
	if _radio_player != null:
		_radio_player.stop()
		_radio_player.stream = null
	if _jingle_player != null:
		_jingle_player.stop()
		_jingle_player.stream = null
	if _sfx_player != null:
		_sfx_player.stop()
		_sfx_player.stream = null


func play_sfx(name: String) -> void:
	if not enabled:
		return
	var path := "res://assets/audio3d/sfx_%s.wav" % name
	var s: AudioStream = load(path)
	if s != null:
		_sfx_player.stream = s
		_sfx_player.play()


static func make_spatial_loop(wav_path: String, max_dist := 36.0, vol_db := -12.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	var s: AudioStream = load(wav_path)
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	p.stream = s
	p.max_distance = max_dist
	p.volume_db = vol_db
	p.autoplay = true
	return p
