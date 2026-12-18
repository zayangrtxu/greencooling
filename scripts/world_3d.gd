class_name World3DView
extends Control
## Traversable Low-Poly 3D World & Interactive Simulators for GreenCooling 3D (Android 10 gl_compatibility).

signal exit_3d_requested
signal build_menu_requested
signal state_updated

const PLOT_SIZE := 48.0

var state: GameState
var prim_idx := 0
var sub_idx := 0
var term_idx := 0

var viewport_container: SubViewportContainer
var viewport: SubViewport
var world_root: Node3D
var env_node: WorldEnvironment
var sun_light: DirectionalLight3D
var stars_node: MultiMeshInstance3D
var weather_node: Node3D
var camera: Camera3D
var player_node: Node3D
var hud: TwinStickHud
var radio: RadioAudio

# Interactive entities in the 3D scene
var vehicles: Array = [] # [{node, sim_type, name, pos, color, id}]
var buildings: Array = [] # [{node, rec, term, rec_idx, pos}]
var npcs: Array = [] # [{node, origin, phase, speed, hp, stamina}]
var moving_trucks: Array = [] # [{node, speed, z_lane}]
var flying_planes: Array = [] # [{node, radius, height, angle, speed}]
var locust_nodes: Array = []
var projectiles: Array = [] # [{node, vel, life}]
var hostile_tanks: Array = [] # [{node, term, hp}]
var printers: Array = [] # [{node, selected, target_pos}]
var selected_printer_idx := -1

# Active simulator state (strictly ONE active simulator at a time)
var active_sim := "pedestrian" # pedestrian | excavator | supercar | velomobile | truck | tank | helicopter | fighter_jet | airliner | bicycle | skis | building_interior
var active_vehicle_idx := -1
var active_building_idx := -1
var equipped_gear := "none" # none | tools | weapon | bicycle | skis

var player_hp := 100.0
var player_stamina := 100.0
var player_pos := Vector3(0.0, 0.5, 6.0)
var player_yaw := 0.0
var player_alt := 0.5
var player_pitch := 0.0
var turret_yaw := 0.0
var _fire_cd := 0.0
var _pro_rata_accum := 0.0
var _tour_stage := 1
var _tour_progress := 0.0
var _interior_modal: ModalPanel = null
var _spatial_players: Array[AudioStreamPlayer3D] = []
var _hud_accum := 0.25


func _init(game: GameState, p_idx: int, s_idx: int, t_idx: int) -> void:
	state = game
	prim_idx = clampi(p_idx, 0, maxi(0, state.plots[state.player_faction].size() - 1))
	sub_idx = clampi(s_idx, 0, 4)
	term_idx = clampi(t_idx, 0, 4)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	state.player_3d = {
		"active": true, "faction": state.player_faction,
		"primary_idx": prim_idx, "sub_idx": sub_idx, "term_idx": term_idx,
		"x": 0.0, "z": 6.0,
	}

	viewport_container = SubViewportContainer.new()
	viewport_container.stretch = true
	viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(viewport_container)

	viewport = SubViewport.new()
	viewport.handle_input_locally = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_DISABLED # Android 10 fluid default
	viewport_container.add_child(viewport)

	world_root = Node3D.new()
	viewport.add_child(world_root)

	_setup_sky_and_lights()
	_build_territory_3d()
	_setup_player_and_camera()
	_setup_ambient_audio_and_radio()
	_setup_hud()
	apply_graphics_quality(state.graphics_quality)


func _exit_tree() -> void:
	state.player_3d["active"] = false
	if radio != null:
		radio.stop_all()
	for p in _spatial_players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_spatial_players.clear()


func current_terminal() -> Dictionary:
	var f := state.player_faction
	var p: Dictionary = state.plots[f][prim_idx]
	return p["subs"][sub_idx]["terminals"][term_idx]


# ---------------------------------------------------------------- Sky, Lighting, Stars, Weather & Quality Presets

func _setup_sky_and_lights() -> void:
	env_node = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#5896c8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d6e4f0")
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_light_color = Color("#c8d8e6")
	env.fog_density = 0.0025
	env_node.environment = env
	world_root.add_child(env_node)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	sun_light.light_energy = 1.15
	sun_light.shadow_enabled = false
	world_root.add_child(sun_light)

	# Starry night sky (lightweight MultiMeshInstance3D)
	stars_node = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 140
	var sm := SphereMesh.new()
	sm.radius = 0.45
	sm.height = 0.9
	sm.radial_segments = 4
	sm.rings = 2
	mm.mesh = sm
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in mm.instance_count:
		var az := rng.randf_range(0.0, TAU)
		var el := rng.randf_range(0.25, 1.35)
		var dist := 135.0
		var pos := Vector3(cos(az) * cos(el) * dist, sin(el) * dist, sin(az) * cos(el) * dist)
		mm.set_instance_transform(i, Transform3D(Basis(), pos))
	stars_node.multimesh = mm
	stars_node.material_override = Meshes3D.mat(Color("#fff8dc"), true)
	world_root.add_child(stars_node)

	weather_node = Node3D.new()
	world_root.add_child(weather_node)


func apply_graphics_quality(preset: String) -> void:
	state.graphics_quality = preset
	if sun_light == null or camera == null:
		return
	match preset:
		"fluide":
			sun_light.shadow_enabled = false
			camera.far = 140.0
			viewport.msaa_3d = Viewport.MSAA_DISABLED
		"optimal":
			sun_light.shadow_enabled = true
			camera.far = 200.0
			viewport.msaa_3d = Viewport.MSAA_2X
		"realiste":
			sun_light.shadow_enabled = true
			camera.far = 280.0
			viewport.msaa_3d = Viewport.MSAA_4X


func _update_sky_and_weather() -> void:
	var hr := float(state.game_hour()) + float(state.game_minute()) / 60.0
	var day_factor := clampf(sin((hr - 6.0) * PI / 14.0), 0.0, 1.0)
	var is_night := hr < 6.0 or hr >= 20.0
	var w := state.update_weather_model()

	if sun_light != null:
		sun_light.rotation_degrees.x = lerpf(-18.0, -72.0, day_factor)
		sun_light.light_energy = 0.28 if is_night else lerpf(0.55, 1.25, day_factor)
		sun_light.light_color = Color("#9db4e0") if is_night else Color("#fff4dc")

	if env_node != null and env_node.environment != null:
		var env := env_node.environment
		var sky_day := Color("#c89b62") if w == "charney_dust" else (Color("#647b8c") if w == "flying_river_rain" else Color("#5fa2d6"))
		var sky_night := Color("#0b1326")
		env.background_color = sky_night.lerp(sky_day, 0.0 if is_night else maxf(0.25, day_factor))
		env.ambient_light_energy = 0.35 if is_night else 0.7
		env.fog_density = 0.008 if w == "charney_dust" else (0.005 if w == "flying_river_rain" else 0.0022)
		env.fog_light_color = Color("#d1a970") if w == "charney_dust" else env.background_color

	if stars_node != null:
		stars_node.visible = is_night or day_factor < 0.25


# ---------------------------------------------------------------- 3D Territory Generation (Matches 2D Plots)

func _build_territory_3d() -> void:
	var f := state.player_faction
	var p: Dictionary = state.plots[f][prim_idx]
	var sub: Dictionary = p["subs"][sub_idx]
	var terms: Array = sub["terminals"]

	# Build all 5 contiguous terminal plots of this sub-sector so the player can traverse seamlessly across plots
	for ti in terms.size():
		var t: Dictionary = terms[ti]
		var cx := float(ti - term_idx) * PLOT_SIZE
		var tile := Node3D.new()
		tile.position = Vector3(cx, 0.0, 0.0)
		world_root.add_child(tile)

		# Ground plane colored by faction & soil greening
		var soil := float(t.get("soil", 0.35))
		var g_col := Color("#c9a468").lerp(Color("#4f9148"), clampf(soil, 0.0, 1.0)) if f == "tropicaux" else Color("#467549").lerp(Color("#69a853"), clampf(soil, 0.0, 1.0))
		var ground := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(PLOT_SIZE, PLOT_SIZE)
		ground.mesh = plane
		ground.material_override = Meshes3D.mat(g_col)
		tile.add_child(ground)

		# Relief hills / dunes matching topography
		for hi in 3:
			var hill := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 6.5 + float(hi) * 1.4
			sm.height = 4.2
			sm.radial_segments = 8
			sm.rings = 4
			hill.mesh = sm
			hill.material_override = Meshes3D.mat(g_col.darkened(0.08))
			hill.position = Vector3(-15.0 + hi * 14.0, -1.2, -16.0 + (hi % 2) * 30.0)
			tile.add_child(hill)

		# Shallow stream / pond (traversable without bridge by ANY vehicle!)
		if bool(t.get("wadi", false)) or ti % 2 == 0:
			var water := MeshInstance3D.new()
			var wp := PlaneMesh.new()
			wp.size = Vector2(PLOT_SIZE, 6.2)
			water.mesh = wp
			water.position = Vector3(0.0, 0.08, -8.0)
			water.material_override = Meshes3D.mat(Color("#2f8ec9"), false, 0.72)
			tile.add_child(water)

		# Natural resource deposit outcrops (oil, coal, lithium, rare_earth)
		var deps: Dictionary = t.get("deposits", {})
		if bool(deps.get("oil", false)):
			_spawn_deposit(tile, Vector3(-12.0, 0.09, 10.0), Color("#1e1b18"))
		if bool(deps.get("coal", false)):
			_spawn_deposit(tile, Vector3(12.0, 0.12, 11.0), Color("#36393d"))
		if bool(deps.get("lithium", false)):
			_spawn_deposit(tile, Vector3(-14.0, 0.09, -14.0), Color("#6fd6f5"))
		if bool(deps.get("rare_earth", false)):
			_spawn_deposit(tile, Vector3(14.0, 0.12, -14.0), Color("#a864cc"))

		# Starter iconic showcase structures on the active plot so the 3D world feels alive immediately
		if ti == term_idx:
			if f == "tropicaux":
				_spawn_building_node(tile, cx, Vector3(-10.0, 0.0, -2.0), {"id": "t_paturage_arganiers", "name": "Argan arboricultural pasture (goats)", "mesh_type": "argan_pasture", "simulator": "building_interior", "interactive_panel": "none", "color": "#7bb652", "operative": true}, t, -1)
				_spawn_building_node(tile, cx, Vector3(9.0, 0.0, -3.0), {"id": "t_village_circulaire", "name": "Circular agro-ecological village", "mesh_type": "circular_village", "simulator": "building_interior", "interactive_panel": "village_hub", "color": "#d9a05b", "operative": true}, t, -1)
				_spawn_building_node(tile, cx, Vector3(0.0, 0.0, -16.0), {"id": "t_fonderie_solaire", "name": "Solar foundry (convertible to power plant)", "mesh_type": "solar_foundry", "simulator": "building_interior", "interactive_panel": "foundry_convert", "color": "#e88b3a", "operative": true}, t, -1)
				_spawn_printer_node(tile, cx, Vector3(-4.0, 0.0, 12.0))
			else:
				_spawn_building_node(tile, cx, Vector3(-10.0, 0.0, -2.0), {"id": "s_tour_europe_velo", "name": "Tour d'Europe en vélomobile", "mesh_type": "tour_europe", "simulator": "velomobile", "interactive_panel": "tour_europe", "color": "#f2c94c", "operative": true}, t, -1)
				_spawn_building_node(tile, cx, Vector3(9.0, 0.0, -3.0), {"id": "s_jardins_urbains", "name": "Urban gardens", "mesh_type": "urban_garden", "simulator": "building_interior", "interactive_panel": "none", "color": "#63b34f", "operative": true}, t, -1)
				_spawn_building_node(tile, cx, Vector3(0.0, 0.0, -16.0), {"id": "s_musiciens_rue", "name": "Street musician groups", "mesh_type": "street_musicians", "simulator": "building_interior", "interactive_panel": "none", "color": "#e36d9b", "operative": true}, t, -1)
				_spawn_printer_node(tile, cx, Vector3(-4.0, 0.0, 12.0))

		# Placed 3D buildings from 2D/3D construction
		var placed: Array = t.get("placed_3d", [])
		for bi in placed.size():
			var rec: Dictionary = placed[bi]
			var bx := -14.0 + float(bi % 4) * 9.0
			var bz := 4.0 + float(bi / 4) * 8.0
			if rec.get("kind", "") == "printer":
				_spawn_printer_node(tile, cx, Vector3(bx, 0.0, bz))
			else:
				_spawn_building_node(tile, cx, Vector3(bx, 0.0, bz), rec, t, bi)

		# Hostile armed faction tank if present
		if bool(t.get("hostile_tank", false)):
			var ht := Meshes3D.build_vehicle("tank", Color("#9e3535"))
			ht.position = Vector3(14.0, 0.0, -12.0)
			tile.add_child(ht)
			hostile_tanks.append({"node": ht, "term": t, "hp": 100.0})

	# Spawn playable vehicles near player spawn so all simulators are immediately testable!
	_spawn_playable_vehicles()
	# Spawn animated NPCs, migrating citizens, logistics trucks & flying planes
	_spawn_living_world_actors()


func _spawn_deposit(tile: Node3D, pos: Vector3, col: Color) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 2.6
	c.bottom_radius = 3.2
	c.height = 0.22
	c.radial_segments = 8
	m.mesh = c
	m.material_override = Meshes3D.mat(col)
	m.position = pos
	tile.add_child(m)


func _spawn_building_node(tile: Node3D, cx: float, local_pos: Vector3, rec: Dictionary, term: Dictionary, rec_idx: int) -> void:
	var col := Color(String(rec.get("color", "#77aa66")))
	var op := bool(rec.get("operative", true))
	var node := Meshes3D.build_building(String(rec.get("mesh_type", "generic")), col, op)
	node.position = local_pos
	tile.add_child(node)
	# Attach 3D spatialized sound to street musicians & active hubs
	if String(rec.get("mesh_type", "")) == "street_musicians":
		var sp_r := RadioAudio.make_spatial_loop("res://assets/audio3d/radio_88_5.wav", 28.0, -14.0)
		node.add_child(sp_r)
		_spatial_players.append(sp_r)
	buildings.append({
		"node": node, "rec": rec, "term": term, "rec_idx": rec_idx,
		"pos": Vector3(cx + local_pos.x, 0.0, local_pos.z),
	})


func _spawn_printer_node(tile: Node3D, cx: float, local_pos: Vector3) -> void:
	var node := Meshes3D.build_building("solar_printer", Color("#4ad6c4"), true)
	node.position = local_pos
	tile.add_child(node)
	printers.append({
		"node": node, "selected": false,
		"target_pos": Vector3(cx + local_pos.x, 0.0, local_pos.z),
	})


func _spawn_playable_vehicles() -> void:
	var list := [
		["excavator", "Excavator", Vector3(-6.0, 0.0, 3.0), Color("#e8b923")],
		["supercar", "Supercar", Vector3(-2.0, 0.0, 3.0), Color("#e33b3b")],
		["velomobile", "Velomobile", Vector3(2.0, 0.0, 3.0), Color("#f2c94c")],
		["truck", "Logistics Truck", Vector3(6.0, 0.0, 3.0), Color("#4588c7")],
		["tank", "Defense Tank", Vector3(10.0, 0.0, 4.0), Color("#556b45")],
		["helicopter", "Medevac Helicopter", Vector3(-10.0, 0.0, 6.0), Color("#e0e6ed")],
		["fighter_jet", "Fighter Jet", Vector3(14.0, 0.0, 8.0), Color("#7b8fa3")],
	]
	for v in list:
		var node := Meshes3D.build_vehicle(v[0], v[3])
		node.position = v[2]
		world_root.add_child(node)
		var sp_e := RadioAudio.make_spatial_loop("res://assets/audio3d/ambient_engine.wav", 20.0, -24.0)
		node.add_child(sp_e)
		_spatial_players.append(sp_e)
		vehicles.append({"node": node, "sim_type": v[0], "name": v[1], "pos": v[2], "color": v[3]})


func _spawn_living_world_actors() -> void:
	# Animated construction workers & migrating citizens (lightweight count for Android 10)
	var npc_count := 8 if state.graphics_quality == "fluide" else 14
	for i in npc_count:
		var col := Color("#e8a848") if i % 2 == 0 else Color("#4ea8de")
		var n := Meshes3D.build_npc(col)
		var ox := -14.0 + float(i % 4) * 9.0
		var oz := -6.0 + float(i / 4) * 7.0
		n.position = Vector3(ox, 0.0, oz)
		world_root.add_child(n)
		npcs.append({"node": n, "origin": n.position, "phase": float(i) * 1.1, "speed": 1.6 + (i % 3) * 0.4, "hp": 100.0, "stamina": 100.0})

	# Real-time 3D logistics trucks driving along the corridor
	for ti in 2:
		var tr := Meshes3D.build_vehicle("truck", Color("#3a7ca5") if ti == 0 else Color("#d9822b"))
		tr.position = Vector3(-40.0 + ti * 35.0, 0.0, 15.0 + ti * 4.0)
		tr.rotation_degrees.y = -90.0
		world_root.add_child(tr)
		moving_trucks.append({"node": tr, "speed": 7.5 + ti * 2.0, "z_lane": tr.position.z})

	# Real-time 3D flying planes overhead
	for pi in 2:
		var pl := Meshes3D.build_vehicle("airliner" if pi == 0 else "fighter_jet", Color("#e6edf5") if pi == 0 else Color("#6e8094"))
		world_root.add_child(pl)
		flying_planes.append({"node": pl, "radius": 38.0 + pi * 14.0, "height": 22.0 + pi * 6.0, "angle": pi * PI, "speed": 0.35 + pi * 0.2})

	# Locust swarm meshes (visible when state.locust_active)
	for li in 12:
		var l := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.4, 0.2, 0.5)
		l.mesh = bm
		l.material_override = Meshes3D.mat(Color("#7a5c28"))
		l.visible = state.locust_active
		world_root.add_child(l)
		locust_nodes.append(l)


func _setup_player_and_camera() -> void:
	player_node = Meshes3D.build_npc(Color("#2ec4b6"))
	player_node.position = player_pos
	world_root.add_child(player_node)

	camera = Camera3D.new()
	camera.fov = 62.0
	camera.near = 0.2
	camera.far = 150.0
	world_root.add_child(camera)
	_update_camera(0.0)


func _setup_ambient_audio_and_radio() -> void:
	radio = RadioAudio.new()
	add_child(radio)
	radio.station_changed.connect(func(freq: String, title: String, host_line: String):
		if hud != null:
			hud.set_radio_text("%s · %s — %s" % [freq, title, host_line]))
	var amb := RadioAudio.make_spatial_loop("res://assets/audio3d/ambient_desert.wav", 80.0, -18.0)
	world_root.add_child(amb)
	_spatial_players.append(amb)


func _setup_hud() -> void:
	hud = TwinStickHud.new()
	hud.exit_3d_pressed.connect(func(): exit_3d_requested.emit())
	hud.exit_simulator_pressed.connect(exit_simulator)
	hud.build_panel_toggled.connect(func(): build_menu_requested.emit())
	hud.action_button_pressed.connect(_trigger_simulator_action)
	hud.radio_next_pressed.connect(func(): radio.next_station())
	hud.radio_toggle_pressed.connect(func(): radio.toggle_radio())
	add_child(hud)
	radio.tune(0)


# ---------------------------------------------------------------- Simulator Entry / Exit (One at a Time)

func enter_vehicle_sim(v_idx: int) -> bool:
	if v_idx < 0 or v_idx >= vehicles.size():
		return false
	exit_simulator()
	active_vehicle_idx = v_idx
	active_sim = String(vehicles[v_idx]["sim_type"])
	player_pos = vehicles[v_idx]["node"].position
	player_node.visible = false
	state._log(I18n.t("Entered simulator: %s") % I18n.t(vehicles[v_idx]["name"]))
	_refresh_hud()
	return true


func enter_building_sim(b_idx: int) -> bool:
	if b_idx < 0 or b_idx >= buildings.size():
		return false
	exit_simulator()
	active_building_idx = b_idx
	active_sim = "building_interior"
	var b: Dictionary = buildings[b_idx]
	var rec: Dictionary = b["rec"]
	_open_building_interior_modal(rec, b["term"], int(b["rec_idx"]))
	return true


func exit_simulator() -> void:
	active_sim = "pedestrian"
	active_vehicle_idx = -1
	active_building_idx = -1
	player_alt = 0.5
	player_pitch = 0.0
	if player_node != null:
		player_node.visible = true
	if _interior_modal != null and is_instance_valid(_interior_modal):
		_interior_modal.close()
		_interior_modal = null
	_refresh_hud()


func select_printer_and_build(p_idx: int, target_pos: Vector3) -> bool:
	if p_idx < 0 or p_idx >= printers.size():
		return false
	printers[p_idx]["target_pos"] = target_pos
	printers[p_idx]["node"].position = Vector3(target_pos.x, 0.0, target_pos.z)
	if radio != null:
		radio.play_sfx("printer")
	state.apply_3d_intervention(0.3, 0.2, "3D Solar Printer")
	state_updated.emit()
	return true


func _open_building_interior_modal(rec: Dictionary, term: Dictionary, rec_idx: int) -> void:
	var m := ModalPanel.new(110, 110)
	_interior_modal = m
	var panel_type := String(rec.get("interactive_panel", "none"))
	m.add_title(I18n.t(rec["name"]), Color(String(rec.get("color", "#62c370"))))
	if not bool(rec.get("operative", true)):
		m.content.add_child(Ui.label("INOPERATIVE: built outside its effective resource/geographic zone.", 19, Ui.BAD))

	match panel_type:
		"crv_bourse":
			var snap := state.crv_bourse_snapshot()
			m.content.add_child(Ui.raw_label("%s: %d tCO2" % [I18n.t("Geo-parcel carbon stocks"), snap["carbon_tons"]], 20, Ui.GOOD))
			m.content.add_child(Ui.raw_label("%s: %d%% · %s: +%d CHX (%.1f%%)" % [I18n.t("Capital liquidity"), snap["capital_liquidity"], I18n.t("Live dividends"), snap["dividend_chx"], snap["yield_pct"]], 19, Ui.SAND))
		"port_manifest":
			m.content.add_child(Ui.label("Import / Export Manifest", 20, Ui.ACCENT))
			for k in state.port_manifest:
				m.content.add_child(Ui.raw_label("• %s: %d t" % [I18n.t(k), int(state.port_manifest[k])], 18, Ui.TEXT))
		"bcig_weather":
			m.content.add_child(Ui.label("BCIG Seasonal Aerial Weather Windows", 20, Ui.BLUE))
			for row in state.bcig_weather_windows():
				m.content.add_child(Ui.raw_label("• %s %s — %s (%s)" % [row["season"], row["window"], row["phenomenon"], row["feasibility"]], 18, Ui.TEXT))
		"foundry_convert":
			var conv_btn := Ui.button("Convert into Solar Power Plant", 22, Ui.GOOD, Ui.BG)
			conv_btn.disabled = bool(rec.get("converted", false))
			conv_btn.pressed.connect(func():
				if rec_idx >= 0:
					state.convert_solar_foundry(term, rec_idx)
				else:
					rec["converted"] = true
					state._apply_strategic(state.player_faction, term, {"climat": 6})
				conv_btn.disabled = true
				state_updated.emit())
			m.content.add_child(conv_btn)
		"tour_europe":
			m.content.add_child(Ui.raw_label("%s — Stage %d / 5 (riders, spectators, sponsor & TV trucks)" % [I18n.t("Tour d'Europe en vélomobile"), _tour_stage], 19, Ui.SAND))
			var ride_btn := Ui.button("Start Velomobile Cockpit Stage", 22, Ui.ACCENT, Ui.BG)
			ride_btn.pressed.connect(func():
				m.close()
				for i in vehicles.size():
					if vehicles[i]["sim_type"] == "velomobile":
						enter_vehicle_sim(i)
						break)
			m.content.add_child(ride_btn)
		"gear_tools", "gear_armory", "gear_bike", "gear_skis":
			var g_name := "tools" if panel_type == "gear_tools" else ("weapon" if panel_type == "gear_armory" else ("bicycle" if panel_type == "gear_bike" else "skis"))
			var eq_btn := Ui.button("Equip: " + g_name, 22, Ui.ACCENT, Ui.BG)
			eq_btn.pressed.connect(func():
				equipped_gear = g_name
				state._log(I18n.t("Equipped: %s") % I18n.t(g_name))
				m.close())
			m.content.add_child(eq_btn)
		_:
			m.content.add_child(Ui.label("Interior visit active: machinery, staff and ecological telemetry operating.", 19, Ui.MUTED))

	var exit_btn := Ui.button("Exit building", 22, Ui.PANEL_LIGHT)
	exit_btn.pressed.connect(func():
		m.close()
		exit_simulator())
	m.content.add_child(exit_btn)
	m.closed.connect(func():
		if active_sim == "building_interior":
			active_sim = "pedestrian"
			active_building_idx = -1)
	add_child(m)


# ---------------------------------------------------------------- Real-Time Loop & Physics

func _process(delta: float) -> void:
	_step_player_and_simulator(delta)
	_step_world_animations(delta)
	_update_camera(delta)
	_hud_accum += delta
	if _hud_accum >= 0.20:
		_hud_accum = 0.0
		_update_sky_and_weather()
		_refresh_hud()


func _step_player_and_simulator(delta: float) -> void:
	if _fire_cd > 0.0:
		_fire_cd -= delta
	var mv := hud.move_vec if hud != null else Vector2.ZERO
	var av := hud.action_vec if hud != null else Vector2.ZERO

	var speed := 8.0
	match active_sim:
		"supercar": speed = 24.0
		"velomobile": speed = 18.0
		"truck", "tank": speed = 11.5
		"excavator": speed = 6.5
		"helicopter": speed = 16.0
		"fighter_jet", "airliner": speed = 28.0
		"bicycle", "skis": speed = 13.5
		_: speed = 9.0

	if mv.length() > 0.05 and active_sim != "building_interior":
		player_yaw = atan2(-mv.x, -mv.y)
		var step := Vector3(mv.x, 0.0, mv.y) * speed * delta
		player_pos += step
		player_stamina = clampf(player_stamina - delta * (2.5 if active_sim == "pedestrian" else 0.4), 10.0, 100.0)
		_pro_rata_accum += delta
		if active_sim == "velomobile":
			_tour_progress += step.length()
			if _tour_progress > 40.0:
				_tour_progress = 0.0
				_tour_stage = 1 + (_tour_stage % 5)
	else:
		player_stamina = clampf(player_stamina + delta * 6.0, 0.0, 100.0)

	# Left pad controls altitude / pitch / turret aim
	if active_sim == "helicopter":
		player_alt = clampf(player_alt - av.y * 10.0 * delta, 0.5, 36.0)
	elif active_sim == "fighter_jet" or active_sim == "airliner":
		player_pitch = clampf(player_pitch - av.y * 1.4 * delta, -0.5, 0.5)
		player_alt = clampf(player_alt + sin(player_pitch) * speed * delta, 1.5, 48.0)
	elif active_sim == "tank":
		turret_yaw -= av.x * 2.2 * delta
		if active_vehicle_idx >= 0:
			var t_node: Node3D = vehicles[active_vehicle_idx]["node"].get_node_or_null("Turret")
			if t_node != null:
				t_node.rotation.y = turret_yaw
	else:
		player_alt = 0.5

	player_pos.y = player_alt
	# Clamp to traversable 5-plot corridor matching actual tile positions
	var min_x := float(-term_idx) * PLOT_SIZE - PLOT_SIZE * 0.48
	var max_x := float(4 - term_idx) * PLOT_SIZE + PLOT_SIZE * 0.48
	player_pos.x = clampf(player_pos.x, min_x, max_x)
	player_pos.z = clampf(player_pos.z, -PLOT_SIZE * 0.48, PLOT_SIZE * 0.48)

	# Update 2D blinking red dot position live!
	var new_ti := clampi(term_idx + int(round(player_pos.x / PLOT_SIZE)), 0, 4)
	state.player_3d["term_idx"] = new_ti
	state.player_3d["x"] = player_pos.x
	state.player_3d["z"] = player_pos.z

	if active_vehicle_idx >= 0 and active_vehicle_idx < vehicles.size():
		var vn: Node3D = vehicles[active_vehicle_idx]["node"]
		vn.position = player_pos
		vn.rotation.y = player_yaw
		if active_sim == "helicopter":
			var r: Node3D = vn.get_node_or_null("Rotor")
			if r != null:
				r.rotation.y += delta * 18.0
		elif active_sim == "fighter_jet" or active_sim == "airliner":
			vn.rotation.x = player_pitch
	else:
		player_node.position = player_pos
		player_node.rotation.y = player_yaw

	if hud != null and hud.fire_pressed and _fire_cd <= 0.0:
		_trigger_simulator_action()

	# Pro-rata 2D cost/time accounting every 12 seconds of active 3D work
	if _pro_rata_accum >= 12.0:
		_pro_rata_accum = 0.0
		state.apply_3d_intervention(0.15, 0.15, active_sim)
		state_updated.emit()


func _trigger_simulator_action() -> void:
	if _fire_cd > 0.0:
		return
	_fire_cd = 0.45
	if active_sim == "tank" or equipped_gear == "weapon":
		# Fire tank cannon / weapon projectile
		if radio != null:
			radio.play_sfx("cannon")
		var proj := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.35
		sm.height = 0.7
		proj.mesh = sm
		proj.material_override = Meshes3D.mat(Color("#ff9f1c"), true)
		proj.position = player_pos + Vector3(0.0, 1.3, 0.0)
		world_root.add_child(proj)
		var dir_ang := player_yaw + (turret_yaw if active_sim == "tank" else 0.0)
		var vel := Vector3(-sin(dir_ang), 0.0, -cos(dir_ang)) * 38.0
		projectiles.append({"node": proj, "vel": vel, "life": 2.2})
	elif active_sim == "excavator":
		if active_vehicle_idx >= 0:
			var arm: Node3D = vehicles[active_vehicle_idx]["node"].get_node_or_null("Arm")
			if arm != null:
				arm.rotation_degrees.x = -25.0 if arm.rotation_degrees.x >= 0.0 else 10.0
		state.apply_3d_intervention(0.2, 0.15, "Excavator")
		state_updated.emit()
	else:
		# Interact with nearest vehicle, building or solar 3D printer
		_interact_nearest()


func _interact_nearest() -> void:
	var best_d := 7.5
	var best_kind := ""
	var best_i := -1
	for i in vehicles.size():
		var d := player_pos.distance_to(vehicles[i]["node"].position)
		if d < best_d:
			best_d = d; best_kind = "vehicle"; best_i = i
	for i in buildings.size():
		var d := player_pos.distance_to(buildings[i]["pos"])
		if d < best_d:
			best_d = d; best_kind = "building"; best_i = i
	for i in printers.size():
		var d := player_pos.distance_to(printers[i]["node"].position)
		if d < best_d:
			best_d = d; best_kind = "printer"; best_i = i
	if best_kind == "vehicle":
		enter_vehicle_sim(best_i)
	elif best_kind == "building":
		enter_building_sim(best_i)
	elif best_kind == "printer":
		selected_printer_idx = best_i
		select_printer_and_build(best_i, player_pos + Vector3(3.0, 0.0, 0.0))


func _step_world_animations(delta: float) -> void:
	var t_now := Time.get_ticks_msec() * 0.001
	# Animated NPCs
	for n in npcs:
		var ang: float = t_now * float(n["speed"]) + float(n["phase"])
		var o: Vector3 = n["origin"]
		n["node"].position = o + Vector3(cos(ang) * 2.2, absf(sin(ang * 3.0)) * 0.12, sin(ang) * 2.2)

	# Logistics trucks driving
	for tr in moving_trucks:
		tr["node"].position.x += float(tr["speed"]) * delta
		if tr["node"].position.x > PLOT_SIZE * 1.5:
			tr["node"].position.x = -PLOT_SIZE * 1.5

	# Flying planes
	for pl in flying_planes:
		pl["angle"] = float(pl["angle"]) + float(pl["speed"]) * delta
		var a: float = pl["angle"]
		var r: float = pl["radius"]
		pl["node"].position = Vector3(cos(a) * r, float(pl["height"]), sin(a) * r)
		pl["node"].rotation.y = -a

	# Locust swarm animation
	for i in locust_nodes.size():
		var ln: MeshInstance3D = locust_nodes[i]
		ln.visible = state.locust_active
		if state.locust_active:
			var a := t_now * 3.2 + float(i) * 0.7
			ln.position = Vector3(cos(a) * 10.0, 2.2 + sin(a * 2.5) * 1.1, sin(a * 1.3) * 8.0)

	# Projectiles & hostile tank hits
	var keep_proj: Array = []
	for p in projectiles:
		p["life"] = float(p["life"]) - delta
		p["node"].position += Vector3(p["vel"]) * delta
		var hit := false
		for ht in hostile_tanks:
			if ht["hp"] > 0.0 and p["node"].position.distance_to(ht["node"].global_position) < 3.5:
				ht["hp"] = float(ht["hp"]) - 50.0
				hit = true
				if ht["hp"] <= 0.0:
					ht["node"].visible = false
					state.clear_hostile_at(ht["term"])
					state_updated.emit()
				break
		if hit or float(p["life"]) <= 0.0:
			p["node"].queue_free()
		else:
			keep_proj.append(p)
	projectiles = keep_proj


func _update_camera(_delta: float) -> void:
	if camera == null:
		return
	if active_sim == "velomobile":
		# Low cockpit view with speed sensation FOV
		camera.fov = 76.0
		camera.position = player_pos + Vector3(0.0, 1.35, 0.2)
		camera.look_at(player_pos + Vector3(-sin(player_yaw) * 10.0, 1.1, -cos(player_yaw) * 10.0), Vector3.UP)
	else:
		camera.fov = 62.0
		var offset := Vector3(0.0, 8.5, 12.5) if active_sim != "fighter_jet" else Vector3(0.0, 10.0, 18.0)
		camera.position = player_pos + offset
		camera.look_at(player_pos + Vector3(0.0, 1.2, 0.0), Vector3.UP)


func _refresh_hud() -> void:
	if hud == null:
		return
	var term := current_terminal()
	var info := "%s · %s · %.0f°C · %s" % [term["name"], state.season_name(), state.temperature_c(), state.weather_label()]
	var sim_name := I18n.t(active_sim.capitalize())
	if active_sim == "velomobile":
		sim_name = "%s (Stage %d/5)" % [I18n.t("Velomobile"), _tour_stage]
	var act_lbl := I18n.t("FIRE") if (active_sim == "tank" or equipped_gear == "weapon") else (I18n.t("DIG") if active_sim == "excavator" else I18n.t("USE / ENTER"))
	hud.set_status(info, sim_name, active_sim != "pedestrian", player_hp, player_stamina, act_lbl)
