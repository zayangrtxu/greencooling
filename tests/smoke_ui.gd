extends SceneTree
## Comprehensive headless UI & engine smoke test for GreenCooling 2D v0.6.

func _initialize() -> void:
	I18n.load_all()
	I18n.apply("fr")

	var host := Control.new()
	host.size = Vector2(720, 1280)
	root.add_child(host)

	# 1. Title screen with looping vector cinematics
	var title := TitleScreen.new()
	host.add_child(title)
	await process_frame
	assert(title.cinematic_sept != null and title.cinematic_sept.mode == "septentrionaux_loop", "Missing Septentrionaux vector cinematic")
	assert(title.cinematic_trop != null and title.cinematic_trop.mode == "tropicaux_loop", "Missing Tropicaux vector cinematic")

	# 2. Setup + GameState v0.6
	var state := GameState.new()
	state.new_game("tropicaux", "libre", "facile", true, 42)

	# Verify NO 'RG' prefix/suffix in character names
	for r in state.rgs:
		var en_n := String(r["name"])
		var fr_n := I18n.t(en_n)
		assert(not en_n.begins_with("RG ") and not en_n.ends_with(" RG"), "RG label still in EN: " + en_n)
		assert(not fr_n.begins_with("RG ") and not fr_n.ends_with(" RG"), "RG label still in FR: " + fr_n)

	# Verify required renamed & new tasks in FR
	assert(I18n.t(state.tasks["t_edu_caravanes"]["name"]) == "Caravane de scolarisation nomade", "Wrong education rename")
	assert(I18n.t(state.tasks["t_eco_camp_chantier"]["name"]) == "Éco-campement de chantier", "Missing Site Eco-Camp")
	assert(I18n.t(state.tasks["t_camp_etoiles"]["name"]) == "Bivouac nocturne d'astronomie", "Wrong astronomy rename")
	assert(I18n.t(state.tasks["t_com_port"]["name"]) == "Construire un port", "Missing Tropicaux Port")
	assert(I18n.t(state.tasks["s_com_port"]["name"]) == "Construire un port", "Missing Septentrionaux Port")

	# 3. GameScreen, horizontal clock, live ALERTS overlay (NO popup)
	var game := GameScreen.new(state, null)
	host.add_child(game)
	await process_frame
	assert(not game.map.alert_mode, "Alerts should start off")
	game._toggle_alerts()
	assert(game.map.alert_mode, "Alerts should toggle on")
	await process_frame
	game._toggle_alerts()
	assert(not game.map.alert_mode, "Alerts should toggle off")

	# 4. Dependency tree lock + Easy-mode priority highlight + Port logo
	var prim0: Dictionary = state.plots["tropicaux"][0] # Talmessa Coast (coastal=true)
	var term0: Dictionary = prim0["subs"][0]["terminals"][0]
	assert(bool(term0["coastal"]), "Expected coastal terminal on Talmessa Coast")
	assert(not state.missing_prereqs("tropicaux", "t_pompe_biotique").is_empty(), "Expected prereq lock on biotic pump")
	assert(state.priority_tasks_for(term0, "tropicaux").has("t_eco_camp_chantier"), "Expected Site Eco-Camp as Easy priority")

	# Open PlotPopup and render categories & tasks (with red lock + Easy priority glow)
	var popup := PlotPopup.new(state, term0)
	game.add_child(popup)
	await process_frame
	popup._render_categories()
	popup._cat_id = "eau"
	popup._render_tasks()
	await process_frame
	popup.close()

	# Complete Site Eco-Camp -> unlocks Logistics -> unlocks Port!
	state.currency["tropicaux"] = 500.0
	for tid in ["t_eco_camp_chantier", "t_mil_logistique", "t_com_port"]:
		assert(state.queue_task(term0, 0, tid), "Failed to queue " + tid)
		state.confirm_launch(term0, 0)
		for _k in 300:
			state.tick(1.0)
			if term0["slots"][0]["status"] == "dissolving":
				state.finish_dissolve(term0, 0)
				break
	assert(state.plot_has_port(prim0), "Expected Port logo flag on coastal primary plot")
	assert(term0["buildings"].size() == 3, "Expected 3 finalized buildings on term0")
	assert(state.plot_logos(term0).has("port"), "Expected port in plot_logos")

	# 5. Building HP damage (civil weak vs military strong) + Repair
	var civil_hit := state.damage_buildings(prim0, term0, 10.0, 1, "civil")
	assert(civil_hit > 0 and civil_hit <= 15, "Expected weak civil damage")
	var mil_hit := state.damage_buildings(prim0, term0, 32.0, 2, "military")
	assert(mil_hit >= 25, "Expected strong military damage")
	assert(state.plot_avg_hp(term0) < 70.0, "Expected reduced building HP")
	assert(state.repair_building(term0, 0), "Repair building failed")
	assert(float(term0["buildings"][0]["hp"]) >= 99.9, "Building HP not restored to 100%")

	# 6. Global 6-language translation check (scientific terms + discovery notes)
	for code in ["fr", "it", "ja", "pt", "es"]:
		I18n.apply(code)
		var t_note := I18n.t("Fourier and the greenhouse effect")
		var t_sci := I18n.t("Sandy regosol")
		assert(t_note != "Fourier and the greenhouse effect", "Untranslated note in " + code)
		assert(t_sci != "Sandy regosol", "Untranslated sci term in " + code)
	I18n.apply("fr")

	# 7. Save & Load v4
	var sec_before := state.game_seconds
	assert(SaveManager.save_game(state), "Save failed")
	state.tick(20.0)
	assert(SaveManager.load_game(state), "Load failed")
	assert(absf(state.game_seconds - sec_before) < 0.01, "Clock mismatch after load")

	# 8. Vector Ending Cinematics (victory & defeat)
	state.won = true
	var end_win := EndScreen.new(state)
	host.add_child(end_win)
	await process_frame
	assert(end_win.cinematic != null and end_win.cinematic.mode == "victory", "Missing victory cinematic")
	end_win.cinematic.skip_to_end()
	end_win.queue_free()

	state.won = false
	var end_lose := EndScreen.new(state)
	host.add_child(end_lose)
	await process_frame
	assert(end_lose.cinematic != null and end_lose.cinematic.mode == "defeat", "Missing defeat cinematic")
	end_lose.cinematic.restart()

	print("Smoke v0.6 OK! Clock=%s, Buildings=%d, Port=%s, AvgHP=%.1f, Tasks=%d, 6-lang=OK" % [
		state.clock_text(), term0["buildings"].size(), state.plot_has_port(prim0),
		state.plot_avg_hp(term0), state.tasks.size()
	])
	host.free()
	Ui.clear_cache()
	quit()
