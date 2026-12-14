extends SceneTree
## Test de fumée de l'interface : construit chaque écran, ouvre un popup, assigne une tâche,
## joue quelques tours et passe en mode ALERTS. Aucune erreur de script ne doit apparaître.
## Lancement : godot --headless --path . --script res://tests/smoke_ui.gd

func _init() -> void:
	var state := GameState.new()
	state.new_game("tropicaux", "libre", "difficile", true, 7)
	var host := Control.new()
	host.size = Vector2(720, 1280)
	root.add_child(host)
	for screen in [TitleScreen.new(), SetupScreen.new()]:
		host.add_child(screen)
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var game := GameScreen.new(state)
	host.add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	var plot: Dictionary = state.plots["tropicaux"][0]
	var popup := PlotPopup.new(state, plot)
	game.add_child(popup)
	popup._render_choose(0)
	popup._render_plot()
	state.assign(plot, 0, "forage_captage")
	popup._render_plot()
	popup.close()
	for i in 12:
		game._queue = state.end_turn()
		game._refresh()
	game._toggle_alerts()
	game._on_plot_tapped(plot)
	game._on_switch()
	game._show_notes()
	game._on_bot_pressed(state.bots[0])
	await process_frame
	var end := EndScreen.new(state)
	host.add_child(end)
	# Options, sauvegarde et chargement
	var music := Music.new()
	host.add_child(music)
	music.play_for("tropicaux")
	music.play_for("septentrionaux")
	var opts := OptionsPanel.new(state, music, true)
	game.add_child(opts)
	var saved := SaveManager.save_game(state)
	var turn_before := state.turn
	state.end_turn()
	var loaded := SaveManager.load_game(state)
	var opts2 := OptionsPanel.new(state, music, false)
	host.add_child(opts2)
	await process_frame
	print("Sauvegarde : écrit=%s lu=%s tour restauré=%s (%d)" % [saved, loaded, state.turn == turn_before, state.turn])
	print("Musique : %s, flux=%s" % [music.current, music.stream != null])
	print("Smoke UI OK : tour %d, notes %d" % [state.turn, state.unlocked_notes])
	quit()
