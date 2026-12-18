class_name Meshes3D
extends RefCounted
## Lightweight procedural low-poly MeshInstance3D builders for Android 10 (gl_compatibility).

static var _mat_cache := {}


static func mat(col: Color, unshaded := false, alpha := 1.0) -> StandardMaterial3D:
	var key := "%s_%s_%.2f" % [col.to_html(false), str(unshaded), alpha]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = 0.85
	m.metallic = 0.05
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_cache[key] = m
	return m


static func _box(sz: Vector3, pos: Vector3, col: Color, parent: Node3D, name_str := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if name_str != "":
		mi.name = name_str
	var b := BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.material_override = mat(col)
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _cyl(r_top: float, r_bot: float, h: float, pos: Vector3, col: Color, parent: Node3D, segs := 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = segs
	mi.mesh = c
	mi.material_override = mat(col)
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _sphere(r: float, pos: Vector3, col: Color, parent: Node3D, segs := 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = segs
	s.rings = 4
	mi.mesh = s
	mi.material_override = mat(col)
	mi.position = pos
	parent.add_child(mi)
	return mi


static func build_building(mesh_type: String, base_col: Color, operative := true) -> Node3D:
	var root := Node3D.new()
	var col := base_col if operative else Color("#6e6e6e")
	match mesh_type:
		"argan_pasture":
			# Argan trees with perched goats in the branches!
			for i in 3:
				var ox := (i - 1) * 3.4
				var oz := (i % 2) * 2.2 - 1.0
				_cyl(0.25, 0.42, 2.8, Vector3(ox, 1.4, oz), Color("#6b4a2b"), root, 6)
				_sphere(1.65, Vector3(ox, 3.1, oz), Color("#4e8a3b"), root, 7)
				# Perched goat on branch
				var g_pos := Vector3(ox + 0.7, 3.9, oz + 0.3)
				_box(Vector3(0.65, 0.38, 0.32), g_pos, Color("#f2efe6"), root)
				_box(Vector3(0.25, 0.25, 0.22), g_pos + Vector3(0.42, 0.22, 0.0), Color("#dfd8c8"), root)
		"circular_village":
			_cyl(3.8, 4.0, 0.25, Vector3(0, 0.12, 0), Color("#5c9c4a"), root, 12)
			for i in 6:
				var a := i * TAU / 6.0
				var hp := Vector3(cos(a) * 2.6, 0.85, sin(a) * 2.6)
				_cyl(0.85, 0.95, 1.5, hp, Color("#d8b07a"), root, 7)
				_cyl(0.05, 1.05, 0.6, hp + Vector3(0, 1.05, 0), Color("#a8643c"), root, 7)
			_cyl(0.7, 0.7, 0.5, Vector3(0, 0.35, 0), Color("#3a9ad9"), root, 8)
		"solar_foundry":
			_cyl(1.4, 2.1, 4.5, Vector3(0, 2.25, 0), col, root, 8)
			_sphere(1.1, Vector3(0, 4.8, 0), Color("#ffe066"), root, 8)
			for i in 6:
				var a := i * TAU / 6.0
				_box(Vector3(1.1, 0.12, 0.8), Vector3(cos(a) * 3.4, 0.6, sin(a) * 3.4), Color("#b5d8f0"), root)
		"solar_farm":
			for rx in range(-1, 2):
				for rz in range(-1, 2):
					var p := _box(Vector3(1.6, 0.1, 1.1), Vector3(rx * 2.2, 0.75, rz * 1.8), Color("#255a9e"), root)
					p.rotation_degrees.x = -22.0
					_cyl(0.08, 0.08, 0.7, Vector3(rx * 2.2, 0.35, rz * 1.8), Color("#88949e"), root, 5)
		"dune_ski_lift":
			_box(Vector3(0.9, 0.25, 7.5), Vector3(0, 0.8, 0), col, root).rotation_degrees.x = -16.0
			_cyl(0.2, 0.25, 2.6, Vector3(0, 1.3, -3.2), Color("#666f78"), root, 6)
			_cyl(0.2, 0.25, 1.2, Vector3(0, 0.6, 3.2), Color("#666f78"), root, 6)
		"crv_exchange":
			_box(Vector3(4.2, 4.6, 3.2), Vector3(0, 2.3, 0), col, root)
			_box(Vector3(4.5, 0.5, 3.5), Vector3(0, 4.85, 0), Color("#2c3e50"), root)
			_box(Vector3(3.6, 0.9, 0.2), Vector3(0, 3.6, 1.65), Color("#5fbf6a"), root)
		"port":
			_box(Vector3(6.0, 0.6, 3.2), Vector3(0, 0.3, 0), Color("#7d868c"), root)
			_box(Vector3(0.6, 4.2, 0.6), Vector3(-1.8, 2.1, 0), Color("#d9534f"), root)
			_box(Vector3(4.0, 0.45, 0.45), Vector3(0.0, 4.1, 0), Color("#d9534f"), root)
			_box(Vector3(1.4, 1.0, 0.9), Vector3(1.6, 1.1, 0.4), Color("#3a9ad9"), root)
		"bcig_dome":
			_cyl(2.6, 2.8, 1.2, Vector3(0, 0.6, 0), Color("#d9e4ec"), root, 10)
			_sphere(2.5, Vector3(0, 1.6, 0), col, root, 10)
			_cyl(0.1, 0.14, 2.4, Vector3(0, 4.4, 0), Color("#f2c94c"), root, 6)
		"incinerator":
			_box(Vector3(2.8, 2.0, 2.2), Vector3(0, 1.0, 0), col, root)
			_cyl(0.35, 0.5, 3.8, Vector3(0.7, 2.9, 0), Color("#555a60"), root, 6)
			# Heated camp tents beside incinerator
			for i in 2:
				_cyl(0.05, 1.1, 1.3, Vector3(-2.6 - i * 1.8, 0.65, 0.6), Color("#e8c382"), root, 5)
		"airport":
			_box(Vector3(9.0, 0.12, 2.4), Vector3(0, 0.06, 0), Color("#464b52"), root)
			_box(Vector3(3.2, 2.1, 2.4), Vector3(-2.5, 1.05, -2.5), col, root)
			_cyl(0.55, 0.75, 4.2, Vector3(2.8, 2.1, -2.4), Color("#c2ccd4"), root, 8)
		"tour_europe":
			# Race start arch + spectator stand + sponsor truck
			_box(Vector3(0.45, 3.8, 0.45), Vector3(-2.6, 1.9, 0), col, root)
			_box(Vector3(0.45, 3.8, 0.45), Vector3(2.6, 1.9, 0), col, root)
			_box(Vector3(5.6, 0.9, 0.5), Vector3(0, 3.6, 0), Color("#f2c94c"), root)
			_box(Vector3(4.2, 1.2, 1.4), Vector3(0, 0.6, -2.8), Color("#3d6ea8"), root)
		"oil_well":
			_cyl(0.2, 1.1, 4.2, Vector3(0, 2.1, 0), col, root, 4)
			_box(Vector3(2.2, 0.3, 0.4), Vector3(0.6, 1.6, 0), Color("#d9534f"), root)
		"mine_shaft":
			_box(Vector3(2.8, 2.2, 2.6), Vector3(0, 1.1, 0), col, root)
			_box(Vector3(1.2, 1.4, 0.4), Vector3(0, 0.7, 1.25), Color("#1b1c1f"), root)
		"solar_printer":
			_box(Vector3(3.2, 0.35, 3.2), Vector3(0, 0.18, 0), Color("#46505a"), root)
			_box(Vector3(0.25, 2.8, 0.25), Vector3(-1.4, 1.4, -1.4), col, root)
			_box(Vector3(0.25, 2.8, 0.25), Vector3(1.4, 1.4, -1.4), col, root)
			_box(Vector3(3.0, 0.28, 0.35), Vector3(0, 2.5, 0), Color("#f2c94c"), root, "Gantry")
			_cyl(0.18, 0.06, 0.8, Vector3(0, 2.0, 0), Color("#ff8c42"), root)
		"street_musicians":
			for i in 3:
				var p := Vector3((i - 1) * 1.1, 0, 0)
				_cyl(0.22, 0.26, 1.1, p + Vector3(0, 0.6, 0), col.lightened(i * 0.1), root, 6)
				_sphere(0.25, p + Vector3(0, 1.35, 0), Color("#f0caa8"), root, 6)
		"urban_garden", "rural_farm", "market_garden", "cereal_farm", "tree_nursery":
			_box(Vector3(5.2, 0.18, 4.2), Vector3(0, 0.09, 0), Color("#5c4428"), root)
			for rx in range(-1, 2):
				_box(Vector3(1.2, 0.45, 3.4), Vector3(rx * 1.6, 0.35, 0), col, root)
		_:
			# Generic factory / center / commercial block
			_box(Vector3(4.0, 2.6, 3.2), Vector3(0, 1.3, 0), col, root)
			_box(Vector3(4.3, 0.35, 3.5), Vector3(0, 2.75, 0), col.darkened(0.25), root)
			_box(Vector3(0.9, 1.4, 0.15), Vector3(0, 0.7, 1.62), Color("#263238"), root)

	if not operative:
		# Visual red X / warning beacon for inoperative out-of-zone buildings
		_sphere(0.55, Vector3(0, 5.2, 0), Color("#e04040"), root, 6)
	return root


static func build_vehicle(vtype: String, col: Color) -> Node3D:
	var root := Node3D.new()
	match vtype:
		"tank":
			_box(Vector3(2.2, 0.85, 3.4), Vector3(0, 0.55, 0), col, root)
			_box(Vector3(0.45, 0.55, 3.6), Vector3(-1.1, 0.35, 0), Color("#2b2d2f"), root)
			_box(Vector3(0.45, 0.55, 3.6), Vector3(1.1, 0.35, 0), Color("#2b2d2f"), root)
			var turret := Node3D.new()
			turret.name = "Turret"
			turret.position = Vector3(0, 1.15, 0)
			root.add_child(turret)
			_box(Vector3(1.4, 0.65, 1.5), Vector3(0, 0.25, 0), col.lightened(0.12), turret)
			_cyl(0.12, 0.14, 2.6, Vector3(0, 0.32, -1.6), Color("#374036"), turret, 6).rotation_degrees.x = 90.0
		"helicopter":
			_box(Vector3(1.4, 1.1, 3.0), Vector3(0, 1.0, 0), col, root)
			_box(Vector3(0.35, 0.4, 2.4), Vector3(0, 1.15, 2.3), col.darkened(0.15), root)
			var rotor := Node3D.new()
			rotor.name = "Rotor"
			rotor.position = Vector3(0, 1.75, 0)
			root.add_child(rotor)
			_box(Vector3(4.8, 0.08, 0.22), Vector3.ZERO, Color("#24282b"), rotor)
			_box(Vector3(0.22, 0.08, 4.8), Vector3.ZERO, Color("#24282b"), rotor)
		"fighter_jet", "airliner":
			var scale_z := 5.6 if vtype == "airliner" else 4.2
			var wing_w := 6.4 if vtype == "airliner" else 4.6
			_cyl(0.35, 0.55, scale_z, Vector3(0, 1.1, 0), col, root, 7).rotation_degrees.x = 90.0
			_box(Vector3(wing_w, 0.12, 1.3), Vector3(0, 1.0, 0.2), col.lightened(0.1), root)
			_box(Vector3(0.14, 1.1, 0.9), Vector3(0, 1.65, scale_z * 0.42), col.darkened(0.15), root)
		"velomobile":
			_sphere(0.65, Vector3(0, 0.6, 0), col, root, 8).scale = Vector3(0.95, 0.72, 2.2)
			_cyl(0.32, 0.32, 0.14, Vector3(-0.55, 0.32, -0.55), Color("#22252a"), root, 8).rotation_degrees.z = 90.0
			_cyl(0.32, 0.32, 0.14, Vector3(0.55, 0.32, -0.55), Color("#22252a"), root, 8).rotation_degrees.z = 90.0
			_cyl(0.32, 0.32, 0.14, Vector3(0.0, 0.32, 0.85), Color("#22252a"), root, 8).rotation_degrees.z = 90.0
		"excavator":
			_box(Vector3(1.8, 0.55, 2.4), Vector3(0, 0.35, 0), Color("#30343a"), root)
			_box(Vector3(1.5, 1.05, 1.6), Vector3(0, 1.1, 0.2), col, root)
			var arm := Node3D.new()
			arm.name = "Arm"
			arm.position = Vector3(0, 1.25, -0.6)
			root.add_child(arm)
			_box(Vector3(0.32, 0.32, 2.3), Vector3(0, 0.5, -1.0), col.darkened(0.15), arm).rotation_degrees.x = 24.0
			_box(Vector3(0.85, 0.55, 0.65), Vector3(0, -0.1, -2.1), Color("#3f454d"), arm)
		"truck":
			_box(Vector3(1.9, 1.4, 3.6), Vector3(0, 1.1, 0.4), col, root)
			_box(Vector3(1.8, 1.2, 1.3), Vector3(0, 0.95, -1.8), col.lightened(0.18), root)
			for wx in [-0.95, 0.95]:
				for wz in [-1.6, 1.3]:
					_cyl(0.42, 0.42, 0.28, Vector3(wx, 0.42, wz), Color("#1e2024"), root, 8).rotation_degrees.z = 90.0
		"supercar":
			_box(Vector3(1.75, 0.52, 3.4), Vector3(0, 0.46, 0), col, root)
			_box(Vector3(1.4, 0.42, 1.4), Vector3(0, 0.85, 0.1), Color("#25303d"), root)
			for wx in [-0.88, 0.88]:
				for wz in [-1.05, 1.05]:
					_cyl(0.34, 0.34, 0.22, Vector3(wx, 0.34, wz), Color("#1b1d20"), root, 8).rotation_degrees.z = 90.0
		_:
			# Bicycle, skis, rover, drone
			_box(Vector3(1.0, 0.45, 1.6), Vector3(0, 0.45, 0), col, root)
	return root


static func build_npc(col: Color) -> Node3D:
	var n := Node3D.new()
	_cyl(0.2, 0.24, 0.95, Vector3(0, 0.65, 0), col, n, 6)
	_sphere(0.22, Vector3(0, 1.32, 0), Color("#f0caa8"), n, 6)
	return n

static func clear_cache() -> void:
	_mat_cache.clear()
