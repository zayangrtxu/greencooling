extends Control
## Point d'entrée : titre -> choix du camp -> partie -> fin.
## Gère langue, musique, bips, safe area Android, bouton Retour, pause et sauvegarde auto.

var state := GameState.new()
var current: Control
var kind := ""
var music: Music
var difficulty := "moyen"
var _screen_host: MarginContainer


func _ready() -> void:
	I18n.load_all()
	I18n.apply(I18n.detect())
	theme = Theme.new()
	theme.default_font = I18n.make_font(I18n.current)
	var bg := ColorRect.new()
	bg.color = Ui.BG
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_host = MarginContainer.new()
	_screen_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen_host)
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	music = Music.new()
	add_child(music)
	get_tree().node_added.connect(_on_node_added)
	_show_title()


func _apply_safe_area() -> void:
	if _screen_host == null:
		return
	var top_m := 0
	var bot_m := 0
	var left_m := 0
	var right_m := 0
	if OS.has_feature("mobile") or OS.get_name() == "Android":
		var safe := DisplayServer.get_display_safe_area()
		var win_sz := DisplayServer.window_get_size()
		var vp_sz := get_viewport_rect().size
		if win_sz.x > 0 and win_sz.y > 0 and safe.size.x > 0 and safe.size.y > 0:
			var sx := vp_sz.x / float(win_sz.x)
			var sy := vp_sz.y / float(win_sz.y)
			top_m = maxi(0, int(ceil(float(safe.position.y) * sy)))
			bot_m = maxi(0, int(ceil(float(win_sz.y - (safe.position.y + safe.size.y)) * sy)))
			left_m = maxi(0, int(ceil(float(safe.position.x) * sx)))
			right_m = maxi(0, int(ceil(float(win_sz.x - (safe.position.x + safe.size.x)) * sx)))
	_screen_host.add_theme_constant_override("margin_top", top_m)
	_screen_host.add_theme_constant_override("margin_bottom", bot_m)
	_screen_host.add_theme_constant_override("margin_left", left_m)
	_screen_host.add_theme_constant_override("margin_right", right_m)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_handle_back_request()
		NOTIFICATION_APPLICATION_PAUSED:
			_auto_save_if_playing()
			if get_tree() != null:
				get_tree().paused = true
		NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			_auto_save_if_playing()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_WM_WINDOW_FOCUS_IN:
			if get_tree() != null:
				get_tree().paused = false
		NOTIFICATION_WM_CLOSE_REQUEST:
			_auto_save_if_playing()
			if music != null:
				music.stop_music()
				music.stream = null
			if get_tree() != null:
				get_tree().quit()


func _auto_save_if_playing() -> void:
	if kind == "game" and state != null and not state.finished:
		SaveManager.save_game(state)


func _close_topmost_modal(root_node: Node) -> bool:
	if root_node == null:
		return false
	var children := root_node.get_children()
	for i in range(children.size() - 1, -1, -1):
		var c: Node = children[i]
		if c is ModalPanel and not c.is_queued_for_deletion():
			c.close()
			return true
	return false


func _handle_back_request() -> void:
	if _close_topmost_modal(self):
		return
	if current != null:
		if current is GameScreen and current.world_3d != null and is_instance_valid(current.world_3d):
			if _close_topmost_modal(current.world_3d):
				return
		if _close_topmost_modal(current):
			return
	match kind:
		"game":
			if current is GameScreen:
				if current.world_3d != null and is_instance_valid(current.world_3d):
					if current.world_3d.active_sim != "pedestrian":
						current.world_3d.exit_simulator()
					else:
						current.exit_3d_world()
					return
				if current.map != null and current.map.layer > MapView.LAYER_PRIMARY:
					current.map.go_up_layer()
					return
				current._show_options()
		"setup", "end":
			_show_title()
		"title":
			if music != null:
				music.stop_music()
				music.stream = null
			if get_tree() != null:
				get_tree().quit()


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		node.pressed.connect(music.beep)


func _swap(screen: Control, screen_kind: String) -> void:
	if current != null:
		current.queue_free()
	current = screen
	kind = screen_kind
	var host: Node = _screen_host if _screen_host != null else self
	host.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _on_language(code: String) -> void:
	I18n.set_language(code)
	if theme == null:
		theme = Theme.new()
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
