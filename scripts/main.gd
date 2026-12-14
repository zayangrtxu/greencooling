extends Control
## Point d'entrée : enchaîne titre -> choix du camp -> partie -> fin.

var state := GameState.new()
var current: Control
var music: Music
var difficulty := "moyen"


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Ui.BG
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	music = Music.new()
	add_child(music)
	_show_title()


func _swap(screen: Control) -> void:
	if current != null:
		current.queue_free()
	current = screen
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _show_title() -> void:
	var s := TitleScreen.new()
	s.start_pressed.connect(func(level: String):
		difficulty = level
		_show_setup())
	s.options_pressed.connect(_show_title_options)
	_swap(s)
	music.stop_music()


func _show_title_options() -> void:
	var o := OptionsPanel.new(state, music, false)
	o.load_requested.connect(_load_game)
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
	_swap(s)


func _start_game(faction: String, mode: String, beginner: bool) -> void:
	state.new_game(faction, mode, difficulty, beginner)
	_open_game()


func _open_game() -> void:
	var g := GameScreen.new(state, music)
	g.finished.connect(_show_end)
	g.quit_to_menu.connect(_show_title)
	g.load_requested.connect(_load_game)
	_swap(g)
	music.play_for(state.player_faction)


func _show_end(_won: bool) -> void:
	var e := EndScreen.new(state)
	e.replay.connect(_show_setup)
	e.menu.connect(_show_title)
	_swap(e)
