extends SceneTree
## Comprehensive v0.5 headless smoke test covering all new features & bug fixes.

func _init() -> void:
	# 1. Localization check (French & English)
	I18n.load_all()
	I18n.set_language("fr")
	assert(I18n.t("Play") == "Jouer", "FR Play failed")
	assert(I18n.t("Dune skiing resort") == "Station de ski sur dune", "FR Dune skiing failed")
	assert(I18n.t("Create oil well") == "Créer un puits de pétrole", "FR Oil well failed")
	I18n.set_language("en")

	var state := GameState.new()
	state.new_game("tropicaux", "libre", "facile", true, 42)
	assert(state.rgs_for("tropicaux").size() == 10, "Expected 10 Tropicaux RGs")
	assert(state.rgs_for("septentrionaux").size() == 10, "Expected 10 Septentrionaux RGs")
	assert(state.categories.size() == 10, "Expected 10 categories")
	assert(state.plots["tropicaux"].size() == 8, "Expected 8 Tropicaux primary plots")
	assert(state.plots["septentrionaux"].size() == 8, "Expected 8 Septentrionaux primary plots")

	# 2. Verify 3-layer nested plots (8 -> 5 -> 5)
	var prim: Dictionary = state.plots["tropicaux"][0]
	assert(prim["subs"].size() == 5, "Expected 5 secondary plots")
	var sub: Dictionary = prim["subs"][0]
	assert(sub["terminals"].size() == 5, "Expected 5 terminal plots")
	var term0: Dictionary = sub["terminals"][0]
	var term1: Dictionary = sub["terminals"][1]

	# 3. Verify task queue confirmation (pending -> cancel & pending -> launch) + REUSABILITY
	assert(state.queue_task(term0, 0, "t_forage_charney"), "Queue task 0 failed")
	assert(term0["slots"][0]["status"] == "pending", "Expected pending status")
	state.cancel_pending(term0, 0)
	assert(term0["slots"][0]["status"] == "empty", "Expected empty after cancel")
	assert(state.queue_task(term0, 0, "t_forage_charney"), "Re-queue same task failed")
	state.confirm_launch(term0, 0)
	assert(term0["slots"][0]["status"] == "running", "Expected running after launch")
	# Reuse the SAME task on another plot immediately!
	assert(state.queue_task(term1, 0, "t_forage_charney"), "Task reuse on another plot failed!")
	state.confirm_launch(term1, 0)

	# 4. Build UI screens & test 3-layer navigation + ALERTS on all 3 layers + Popup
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

	# Test ALERTS on primary, secondary, terminal
	game._toggle_alerts()
	game._on_alert_plot_tapped(prim)
	game._exit_alert_mode()
	game.map.selected_primary = prim
	game.map.layer = MapView.LAYER_SECONDARY
	game._toggle_alerts()
	game._on_alert_plot_tapped(sub)
	game._exit_alert_mode()
	game.map.selected_secondary = sub
	game.map.layer = MapView.LAYER_TERMINAL
	game._toggle_alerts()
	game._on_alert_plot_tapped(term0)
	game._exit_alert_mode()

	# Test PlotPopup categories, tasks, and Easy-mode monkey helper
	var popup := PlotPopup.new(state, term0)
	game.add_child(popup)
	popup._render_categories()
	popup._cat_id = "loisirs"
	popup._render_tasks()
	popup._render_plot()
	popup.close()

	# 5. Advance real-time clock (simulate 80 real seconds => task completes & dissolves)
	var completed := 0
	for _i in 80:
		var ev := state.tick(1.0)
		completed += ev["completed"].size()
		for c in ev["completed"]:
			state.finish_dissolve(c["terminal"], c["slot_idx"])
	assert(completed >= 2, "Expected tasks to complete in real time")
	assert(term0["slots"][0]["status"] == "empty", "Expected regenerated empty slot after dissolve")

	# 6. Test RG modal, faction switch (CHX <-> CSX), music, save & load
	game._on_rg_pressed(state.rgs_for("tropicaux")[0])
	game._on_switch()
	assert(state.player_faction == "septentrionaux", "Switch faction failed")
	game._on_rg_pressed(state.rgs_for("septentrionaux")[0])
	game._show_notes()

	var music := Music.new()
	host.add_child(music)
	music.play_for("tropicaux")
	music.play_for("septentrionaux")
	var opts := OptionsPanel.new(state, music, true)
	game.add_child(opts)

	var sec_before := state.game_seconds
	var saved := SaveManager.save_game(state)
	state.tick(30.0)
	var loaded := SaveManager.load_game(state)
	assert(saved and loaded, "Save/Load failed")
	assert(absf(state.game_seconds - sec_before) < 0.01, "Clock not restored on load")

	var end := EndScreen.new(state)
	host.add_child(end)
	await process_frame

	print("Smoke v0.5 OK! Clock=%s, Completed=%d, RGs=%d+%d, Tasks=%d, Save=%s/%s" % [
		state.clock_text(), completed, state.rgs_for("tropicaux").size(),
		state.rgs_for("septentrionaux").size(), state.tasks.size(), saved, loaded
	])
	host.free()
	Ui.clear_cache()
	quit()
