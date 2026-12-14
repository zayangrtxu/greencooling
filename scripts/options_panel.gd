class_name OptionsPanel
extends ModalPanel
## Menu Options : Enregistrer / Charger la partie, Musique on/off.
## in_game = false sur l'écran titre (pas d'enregistrement possible).

signal load_requested
signal quit_requested

var state: GameState
var music: Music
var in_game := false
var status: Label


func _init(game: GameState, player: Music, playing: bool) -> void:
	super(200, 200)
	state = game
	music = player
	in_game = playing


func _ready() -> void:
	super()
	_render()


func _render() -> void:
	clear()
	add_title("Options")
	status = Ui.label("", 22, Ui.MUTED)
	if in_game:
		var save_button := Ui.button("Enregistrer la partie", 28, Ui.PANEL_LIGHT)
		save_button.pressed.connect(_on_save)
		content.add_child(save_button)
	var load_button := Ui.button("Charger la partie", 28, Ui.PANEL_LIGHT)
	load_button.disabled = not SaveManager.has_save()
	load_button.pressed.connect(func():
		load_requested.emit()
		close())
	content.add_child(load_button)
	content.add_child(Ui.label(SaveManager.save_summary(), 20, Ui.MUTED))
	var music_button := Ui.button(_music_text(), 28, Ui.PANEL_LIGHT)
	music_button.pressed.connect(func():
		music.set_enabled(not music.enabled)
		music_button.text = _music_text())
	content.add_child(music_button)
	content.add_child(status)
	if in_game:
		var quit_button := Ui.button("Retour au menu principal", 26, Ui.PANEL)
		quit_button.pressed.connect(func():
			quit_requested.emit()
			close())
		content.add_child(quit_button)
	var close_button := Ui.button("Fermer", 28, Ui.ACCENT, Ui.BG)
	close_button.pressed.connect(close)
	content.add_child(close_button)


func _music_text() -> String:
	return "Musique : activée" if music.enabled else "Musique : coupée"


func _on_save() -> void:
	status.text = "Partie enregistrée." if SaveManager.save_game(state) else "Échec de l'enregistrement."
