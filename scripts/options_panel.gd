class_name OptionsPanel
extends ModalPanel
## Options menu: Save/Load, Music, Sounds, 3 Graphics Quality Presets (Fluide / Optimal / Réaliste), Language.

signal load_requested
signal quit_requested
signal language_changed(code: String)
signal graphics_changed(preset: String)

const QUALITY_ORDER := ["fluide", "optimal", "realiste"]

var state: GameState
var music: Music
var in_game := false
var status: Label


func _init(game: GameState, player: Music, playing: bool) -> void:
	super(140, 140)
	state = game
	music = player
	in_game = playing


func _ready() -> void:
	super()
	var settings := SaveManager.load_settings()
	if state != null:
		state.graphics_quality = String(settings.get("graphics_quality", "fluide"))
	_render()


func _render() -> void:
	clear()
	add_title("Options")
	status = Ui.label("", 20, Ui.MUTED)
	if in_game:
		var save_button := Ui.button("Save game", 26, Ui.PANEL_LIGHT)
		save_button.pressed.connect(_on_save)
		content.add_child(save_button)
	var load_button := Ui.button("Load game", 26, Ui.PANEL_LIGHT)
	load_button.disabled = not SaveManager.has_save()
	load_button.pressed.connect(func():
		load_requested.emit()
		close())
	content.add_child(load_button)
	content.add_child(Ui.label(SaveManager.save_summary(), 18, Ui.MUTED))

	var gfx_btn := Ui.button(_graphics_text(), 26, Ui.PANEL_LIGHT)
	gfx_btn.pressed.connect(func():
		var idx := QUALITY_ORDER.find(state.graphics_quality)
		var next_q: String = QUALITY_ORDER[(idx + 1) % QUALITY_ORDER.size()]
		state.graphics_quality = next_q
		var settings := SaveManager.load_settings()
		settings["graphics_quality"] = next_q
		SaveManager.save_settings(settings)
		gfx_btn.text = _graphics_text()
		graphics_changed.emit(next_q))
	content.add_child(gfx_btn)

	var music_button := Ui.button(_music_text(), 26, Ui.PANEL_LIGHT)
	music_button.pressed.connect(func():
		music.set_enabled(not music.enabled)
		music_button.text = _music_text())
	content.add_child(music_button)
	var sounds_button := Ui.button(_sounds_text(), 26, Ui.PANEL_LIGHT)
	sounds_button.pressed.connect(func():
		music.set_sounds(not music.sounds)
		sounds_button.text = _sounds_text())
	content.add_child(sounds_button)
	var lang_button := Ui.button(I18n.t("Language") + ": " + I18n.native_name(I18n.current), 26, Ui.PANEL_LIGHT)
	lang_button.pressed.connect(_open_languages)
	content.add_child(lang_button)
	content.add_child(status)
	if in_game:
		var quit_button := Ui.button("Back to main menu", 24, Ui.PANEL)
		quit_button.pressed.connect(func():
			quit_requested.emit()
			close())
		content.add_child(quit_button)
	var close_button := Ui.button("Close", 26, Ui.ACCENT, Ui.BG)
	close_button.pressed.connect(close)
	content.add_child(close_button)


func _graphics_text() -> String:
	var q := state.graphics_quality if state != null else "fluide"
	var label := "Fluid (Android 10)"
	if q == "optimal":
		label = "Optimal"
	elif q == "realiste":
		label = "Realistic"
	return I18n.t("3D Graphics: %s") % I18n.t(label)


func _music_text() -> String:
	return "Music: on" if music.enabled else "Music: off"


func _on_save() -> void:
	status.text = "Game saved." if SaveManager.save_game(state) else "Save failed."


func _sounds_text() -> String:
	return "Sounds: on" if music.sounds else "Sounds: off"


func _open_languages() -> void:
	var lp := LanguagePanel.new()
	lp.chosen.connect(func(code: String):
		language_changed.emit(code)
		close())
	add_child(lp)
