extends Control
## Point d'entrée : titre -> choix du camp -> partie -> fin. Gère langue, musique et bips.

var state := GameState.new()
var current: Control
var kind := ""
var music: Music
var difficulty := "moyen"


func _ready() -> void:
	I18n.load_all()
	I18n.apply(I18n.detect())
	theme = Theme.new()
	theme.default_font = I18n.make_font(I18n.current)
	var bg := ColorRect.new()
	bg.color = Ui.BG
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	music = Music.new()
	add_child(music)
	get_tree().node_added.connect(_on_node_added)
	_show_title()


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		node.pressed.connect(music.beep)


func _swap(screen: Control, screen_kind: String) -> void:
	if current != null:
		current.queue_free()
	current = screen
	kind = screen_kind
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _on_language(code: String) -> void:
	I18n.set_language(code)
	theme.default_font = I18n.make_font(code)
	match kind:
		"title": _show_title()
		"setup": _show_setup()
		"game": _open_game()
		"end": _show_end(state.won)


func _show_title() -> void:
	var s := TitleScreen.new()
	s.start_pressed.connect(func(level: String):
		difficulty = level
		_show_setup())
	s.options_pressed.connect(_show_title_options)
	s.language_pressed.connect(func():
		var lp := LanguagePanel.new()
		lp.chosen.connect(func(code: String):
			lp.close()
			_on_language(code))
		s.add_child(lp))
	_swap(s, "title")
	music.play_track("title")


func _show_title_options() -> void:
	var o := OptionsPanel.new(state, music, false)
	o.load_requested.connect(_load_game)
	o.language_changed.connect(_on_language)
	add_child(o)


func _load_game() -> void:
	if SaveManager.load_game(state):
		_open_game()
	else:
		_show_title()


func _show_setup() -> void:
	var s := SetupScreen.new()
	s.confirmed.connect(_start_game)
	s.back.connect(_show_title)
	_swap(s, "setup")


func _start_game(faction: String, mode: String, beginner: bool) -> void:
	state.new_game(faction, mode, difficulty, beginner)
	_open_game()


func _open_game() -> void:
	var g := GameScreen.new(state, music)
	g.finished.connect(_show_end)
	g.quit_to_menu.connect(_show_title)
	g.load_requested.connect(_load_game)
	g.language_changed.connect(_on_language)
	_swap(g, "game")
	music.play_for(state.player_faction)


func _show_end(_won: bool) -> void:
	var e := EndScreen.new(state)
	e.replay.connect(_show_setup)
	e.menu.connect(_show_title)
	_swap(e, "end")
