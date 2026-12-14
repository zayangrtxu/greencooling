extends Control
## Point d'entrée : enchaîne titre -> choix du camp -> partie -> fin.

var state := GameState.new()
var current: Control


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Ui.BG
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_show_title()


func _swap(screen: Control) -> void:
	if current != null:
		current.queue_free()
	current = screen
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _show_title() -> void:
	var s := TitleScreen.new()
	s.start_pressed.connect(_show_setup)
	_swap(s)


func _show_setup() -> void:
	var s := SetupScreen.new()
	s.confirmed.connect(_start_game)
	s.back.connect(_show_title)
	_swap(s)


func _start_game(faction: String, mode: String, hard: bool, beginner: bool) -> void:
	state.new_game(faction, mode, hard, beginner)
	var g := GameScreen.new(state)
	g.finished.connect(_show_end)
	g.quit_to_menu.connect(_show_title)
	_swap(g)


func _show_end(_won: bool) -> void:
	var e := EndScreen.new(state)
	e.replay.connect(_show_setup)
	e.menu.connect(_show_title)
	_swap(e)
