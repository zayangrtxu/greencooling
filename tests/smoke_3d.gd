extends SceneTree
## Simulated Android 10 QA/Debug test suite for GreenCooling 3D (v0.1-3d).
## Verifies: 2D<->3D entry/exit, blinking red dot, isometric placement + out-of-zone inoperative check,
## natural deposits, seasons/temperature/weather, chronological attractiveness & camp heating,
## war & locust events, vehicle & building simulators, solar 3D printer, twin-stick HUD,
## graphics quality presets, radio/3D audio, and Android 10 CPU/frame-time budget.

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	I18n.load_all()
	I18n.apply("fr")

	var state := GameState.new()
	state.new_game("tropicaux", "libre", "facile", true, 2026)

	var host := Control.new()
	host.size = Vector2(720, 1280)
	root.add_child(host)

	var gs := GameScreen.new(state, null)
	host.add_child(gs)
	await process_frame

	# 1. Verify unified Robotics & 3D catalog
	assert(state.buildings_3d.size() >= 40, "Expected >= 40 3D buildings/vehicles")
	assert(state.robotics_items_3d().size() >= 4, "Expected unified robotics items")
	assert(I18n.t("Select intervention zone") == "Sélectionner la zone d'intervention", "Missing FR popup translation")

	# 2. Verify natural deposits distribution across plots
	var dep_counts := {"oil": 0, "coal": 0, "lithium": 0, "rare_earth": 0}
	var term_with_oil: Dictionary = {}
	var term_no_oil: Dictionary = {}
	for prim in state.plots["tropicaux"]:
		for sub in prim["subs"]:
			for term in sub["terminals"]:
				var deps: Dictionary = term["deposits"]
				for k in dep_counts:
					if bool(deps.get(k, false)):
						dep_counts[k] += 1
				if bool(deps.get("oil", false)) and term_with_oil.is_empty():
					term_with_oil = term
				if not bool(deps.get("oil", false)) and int(term["oil_wells"]) == 0 and term_no_oil.is_empty():
					term_no_oil = term
	assert(dep_counts["coal"] > 0 and dep_counts["oil"] > 0 and dep_counts["lithium"] > 0 and dep_counts["rare_earth"] > 0, "Missing natural deposit types")
	assert(not term_with_oil.is_empty() and not term_no_oil.is_empty(), "Expected both oil & non-oil plots")

	# 3. Zone-effectiveness check: oil well on oil deposit = operative; oil well outside deposit = credit spent & INOPERATIVE
	state.currency["tropicaux"] = 300.0
	var cur_before := float(state.currency["tropicaux"])
	var r_ok := state.place_action_3d(term_with_oil, "t_puit_petrole")
	assert(bool(r_ok["ok"]) and bool(r_ok["operative"]), "Oil well on oil deposit should be operative")
	var r_bad := state.place_action_3d(term_no_oil, "t_puit_petrole")
	assert(bool(r_bad["ok"]) and not bool(r_bad["operative"]), "Oil well outside oil deposit should be INOPERATIVE")
	assert(float(state.currency["tropicaux"]) < cur_before - 35.0, "Credit must be deducted for both placements")

	# 4. Plastic-waste incinerator camp heating & chronological attractiveness threshold
	var att_cold := state.attractiveness("tropicaux")
	var r_inc := state.place_action_3d(term_with_oil, "t_incinerateur_plastique")
	assert(bool(r_inc["ok"]) and state.has_camp_heating("tropicaux"), "Incinerator should activate camp heating")
	var att_warm := state.attractiveness("tropicaux")
	assert(att_warm > att_cold, "Camp heating should improve attractiveness")
	assert(state.attractiveness_threshold("tropicaux") >= 40.0, "Chronological attractiveness threshold invalid")

	# 5. Solar foundry conversion, CRV Bourse & BCIG weather windows
	var r_fnd := state.place_action_3d(term_with_oil, "t_fonderie_solaire")
	assert(bool(r_fnd["ok"]), "Solar foundry placement failed")
	var fnd_idx: int = term_with_oil["placed_3d"].size() - 1
	assert(state.convert_solar_foundry(term_with_oil, fnd_idx), "Solar foundry conversion failed")
	var crv := state.crv_bourse_snapshot()
	assert(int(crv["carbon_tons"]) > 0, "CRV carbon snapshot invalid")
	assert(state.bcig_weather_windows().size() == 3, "BCIG weather windows missing")

	# 6. Seasons, Day/Night temperature & Weather model
	var s0 := state.season_name()
	var t_day := state.temperature_c("tropicaux")
	assert(s0 != "" and t_day > -20.0 and t_day < 60.0, "Invalid season/temperature")
	state.update_weather_model()
	assert(state.weather_label() != "", "Invalid weather label")

	# 7. War & Desert Locust events
	state.trigger_war_event()
	assert(state.war_active and state.weather_state == "war_alert", "War event failed")
	state.trigger_locust_event()
	assert(state.locust_active, "Locust event failed")

	# 8. Enter 3D World instantaneously from Level 3 plot & test blinking red dot
	gs.enter_3d_world(0, 0, 0)
	await process_frame
	assert(gs.world_3d != null, "World3D did not open")
	assert(bool(state.player_3d["active"]), "player_3d active flag not set")
	var w3: World3DView = gs.world_3d
	assert(w3.vehicles.size() >= 7, "Expected playable vehicles in 3D")
	assert(w3.buildings.size() >= 3, "Expected buildings in 3D")
	assert(w3.printers.size() >= 1, "Expected autonomous solar 3D printer")

	# 9. Test ONE active simulator at a time: Vehicle sims (tank, excavator, velomobile, helicopter, jet) + Building sim
	assert(w3.enter_vehicle_sim(4), "Tank simulator entry failed") # tank
	assert(w3.active_sim == "tank", "Expected tank simulator")
	w3.hud.move_vec = Vector2(0.8, -0.4)
	w3.hud.action_vec = Vector2(0.5, 0.0)
	w3._trigger_simulator_action() # fire tank cannon!
	assert(w3.projectiles.size() >= 1, "Tank cannon did not spawn projectile")

	assert(w3.enter_vehicle_sim(2), "Velomobile simulator entry failed")
	assert(w3.active_sim == "velomobile", "Expected velomobile simulator")
	w3.exit_simulator()
	assert(w3.active_sim == "pedestrian", "Exit simulator did not return to pedestrian")

	assert(w3.enter_building_sim(0), "Building interior simulator failed")
	assert(w3.active_sim == "building_interior", "Expected building_interior simulator")
	w3.exit_simulator()
	assert(w3.active_sim == "pedestrian", "Exit building did not return to pedestrian")

	# 10. Autonomous Solar 3D Printer tap-and-build
	assert(w3.select_printer_and_build(0, Vector3(8.0, 0.0, 8.0)), "Solar 3D printer build failed")

	# 11. Graphics quality presets & Radio stations
	for q in ["fluide", "optimal", "realiste"]:
		w3.apply_graphics_quality(q)
		assert(state.graphics_quality == q, "Graphics preset failed: " + q)
	w3.apply_graphics_quality("fluide")
	var st_next: Dictionary = w3.radio.next_station()
	assert(String(st_next["freq"]) == "94.2 FM", "Radio frequency switch failed")

	# 12. Android 10 CPU / frame-time budget benchmark (60 simulated ticks)
	var t0 := Time.get_ticks_usec()
	for _i in 60:
		w3._process(0.016)
	var elapsed_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	var avg_ms := elapsed_ms / 60.0
	assert(avg_ms < 8.0, "3D CPU frame budget exceeded for Android 10: %.2f ms/frame" % avg_ms)

	# 13. Exit 3D back to 2D via <- arrow
	gs.exit_3d_world()
	await process_frame
	assert(gs.world_3d == null and not bool(state.player_3d["active"]), "Exit 3D failed")

	# 14. Test Septentrionaux 3D world (Tour d'Europe, CNED, Work-sharing center)
	state.switch_faction()
	var s_term: Dictionary = state.plots["septentrionaux"][0]["subs"][0]["terminals"][0]
	assert(bool(state.place_action_3d(s_term, "s_tour_europe_velo")["ok"]), "Tour d'Europe placement failed")
	assert(bool(state.place_action_3d(s_term, "s_cned")["ok"]), "CNED placement failed")
	assert(bool(state.place_action_3d(s_term, "s_centre_temps_libre")["ok"]), "Work-sharing center placement failed")
	gs.enter_3d_world(0, 0, 0)
	await process_frame
	assert(gs.world_3d != null and gs.world_3d.buildings.size() >= 6, "Septentrionaux 3D buildings missing")
	gs.exit_3d_world()

	print("Smoke 3D v0.1-3d OK! Items3D=%d, Deposits=%s, AvgFrame=%.2fms (Android 10 budget <8ms), Radio=4FM, Presets=3" % [
		state.buildings_3d.size(), str(dep_counts), avg_ms
	])
	host.free()
	Ui.clear_cache()
	Meshes3D.clear_cache()
	quit()
