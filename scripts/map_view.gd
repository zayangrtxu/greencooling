class_name MapView
extends Control
## 3-layer nested cartographic map (Primary 8 octagons -> Secondary 5 -> Terminal 5)
## with 5-second ALERTS strategic gauge overlay and live citizen/truck/plane/tank/oil-well sprites.

signal terminal_tapped(terminal: Dictionary)
signal alert_plot_tapped(node: Dictionary)
signal layer_changed(layer: int, title: String)
signal background_tapped

const LAYER_PRIMARY := 0
const LAYER_SECONDARY := 1
const LAYER_TERMINAL := 2

var state: GameState
var alert_mode := false
var layer := LAYER_PRIMARY
var selected_primary: Dictionary = {}
var selected_secondary: Dictionary = {}

# Hitboxes rebuilt only when layout/layer changes: [{rect, center, radius, node}]
var _hitboxes: Array = []
# Live map entities: [{kind, pos, target, start, t, dur, tex}]
var _entities: Array = []
var _pulse := 0.0


func _init(game: GameState) -> void:
	state = game


func reset_to_primary() -> void:
	layer = LAYER_PRIMARY
	selected_primary = {}
	selected_secondary = {}
	layer_changed.emit(layer, I18n.t("Primary Map"))
	queue_redraw()


func go_up_layer() -> void:
	if layer == LAYER_TERMINAL:
		layer = LAYER_SECONDARY
		selected_secondary = {}
		layer_changed.emit(layer, "%s › %s" % [selected_primary.get("name", ""), I18n.t("Secondary Layer")])
	elif layer == LAYER_SECONDARY:
		reset_to_primary()
		return
	queue_redraw()


func spawn_anim(kind: String, primary_id := "") -> void:
	var tex_path := "res://assets/icons/plane.png" if kind == "plane" else "res://assets/icons/truck.png"
	var t_tex := Ui.tex(tex_path)
	var tgt := size * 0.5
	for h in _hitboxes:
		if String(h["node"].get("id", "")) == primary_id or String(h["node"].get("primary_id", "")) == primary_id:
			tgt = h["center"]
			break
	var from_left := randf() < 0.5
	var start := Vector2(-24.0 if from_left else size.x + 24.0, randf_range(size.y * 0.12, size.y * 0.88))
	var count := 2 if kind == "plane" else 3
	for i in count:
		_entities.append({
			"kind": kind,
			"start": start + Vector2(-i * 28.0 if from_left else i * 28.0, (i - 1) * 14.0),
			"target": tgt + Vector2((i - 1) * 14.0, (i - 1) * 10.0),
			"pos": start,
			"t": -i * 0.18,
			"dur": 2.4 if kind == "plane" else 3.8,
			"tex": t_tex,
		})


func spawn_migration(from_f: String, to_f: String, count: int) -> void:
	var incoming := (to_f == state.player_faction)
	var primary_tex := Ui.tex("res://assets/icons/citizen_tropicaux.png" if from_f == "tropicaux" else "res://assets/icons/citizen_septentrionaux.png")
	var alt_tex := Ui.tex("res://assets/icons/citizen_septentrionaux.png" if from_f == "tropicaux" else "res://assets/icons/citizen_tropicaux.png")
	for i in mini(count, 8):
		var edge_x := 10.0 if (i % 2 == 0) else maxf(20.0, size.x - 10.0)
		var edge_pos := Vector2(edge_x, randf_range(size.y * 0.15, size.y * 0.85))
		var inner_pos := Vector2(randf_range(size.x * 0.25, size.x * 0.75), randf_range(size.y * 0.25, size.y * 0.75))
		var start := edge_pos if incoming else inner_pos
		var target := inner_pos if incoming else edge_pos
		_entities.append({
			"kind": "citizen",
			"start": start,
			"target": target,
			"pos": start,
			"t": -i * 0.22,
			"dur": 3.4,
			"tex": alt_tex if (i % 4 == 3) else primary_tex,
		})


func _process(delta: float) -> void:
	var dirty := false
	if alert_mode:
		_pulse += delta * 4.0
		dirty = true
	if not _entities.is_empty():
		var i := _entities.size() - 1
		while i >= 0:
			var e: Dictionary = _entities[i]
			e["t"] = float(e["t"]) + delta
			var ratio := float(e["t"]) / float(e["dur"])
			if ratio >= 1.0:
				_entities.remove_at(i)
			elif ratio >= 0.0:
				var p: Vector2 = e["start"].lerp(e["target"], ratio)
				if e["kind"] == "citizen":
					p.y -= absf(sin(ratio * PI * 8.0)) * 7.0
				e["pos"] = p
			i -= 1
		dirty = true
	if dirty:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var pos: Vector2 = event.position
	for h in _hitboxes:
		if pos.distance_to(h["center"]) <= float(h["radius"]):
			var node: Dictionary = h["node"]
			if alert_mode:
				alert_plot_tapped.emit(node)
				return
			if layer == LAYER_PRIMARY:
				selected_primary = node
				layer = LAYER_SECONDARY
				layer_changed.emit(layer, "%s › %s" % [node["name"], I18n.t("Secondary Layer")])
				queue_redraw()
			elif layer == LAYER_SECONDARY:
				selected_secondary = node
				layer = LAYER_TERMINAL
				layer_changed.emit(layer, "%s › %s" % [node["name"], I18n.t("Terminal Layer")])
				queue_redraw()
			else:
				terminal_tapped.emit(node)
			return
	background_tapped.emit()


func _draw() -> void:
	_hitboxes.clear()
	var f := state.player_faction
	var sea := Color("#164b66") if f == "septentrionaux" else Color("#1c5b6e")
	draw_rect(Rect2(Vector2.ZERO, size), sea)
	# Subtle coastline waves
	for y in range(24, int(size.y), 48):
		draw_line(Vector2(10, y), Vector2(size.x - 10, y), Color(1, 1, 1, 0.05), 2.0)

	if layer == LAYER_PRIMARY:
		_draw_primary_layer(f)
	elif layer == LAYER_SECONDARY and not selected_primary.is_empty():
		_draw_sub_layer(selected_primary["subs"], f, false)
	elif layer == LAYER_TERMINAL and not selected_secondary.is_empty():
		_draw_sub_layer(selected_secondary["terminals"], f, true)

	# Draw live animated entities (citizens, trucks, planes)
	for e in _entities:
		if float(e["t"]) < 0.0 or e["tex"] == null:
			continue
		var sz := 26.0 if e["kind"] == "citizen" else 34.0
		var p: Vector2 = e["pos"]
		draw_texture_rect(e["tex"], Rect2(p - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), false)


func _draw_primary_layer(f: String) -> void:
	var list: Array = state.plots[f]
	# 2 columns x 4 rows edge-to-edge touching octagons (fits portrait cleanly, ZERO sea hole!)
	var cols := 2
	var rows := 4
	var pad := 16.0
	var cell_w := (size.x - pad * 2.0) / float(cols)
	var cell_h := (size.y - pad * 2.0) / float(rows)
	var r := minf(cell_w, cell_h) * 0.49
	var origin_x := (size.x - cell_w * cols) * 0.5
	var origin_y := (size.y - cell_h * rows) * 0.5

	for idx in list.size():
		var p: Dictionary = list[idx]
		var col := idx % cols
		var row := idx / cols
		var c := Vector2(origin_x + (col + 0.5) * cell_w, origin_y + (row + 0.5) * cell_h)
		var soil := state.primary_soil(p)
		_draw_plot_cell(c, r, p, soil, f, false)


func _draw_sub_layer(items: Array, f: String, is_terminal: bool) -> void:
	# 5 touching realistic plots arranged in a tight cross/quincunx cartography
	var cx := size.x * 0.5
	var cy := size.y * 0.5
	var r := minf(size.x, size.y) * 0.21
	var dx := r * 1.45
	var dy := r * 1.48
	var offsets := [
		Vector2(0, 0),
		Vector2(-dx, -dy * 0.72),
		Vector2(dx, -dy * 0.72),
		Vector2(-dx, dy * 0.72),
		Vector2(dx, dy * 0.72),
	]
	# Draw connecting landmass backdrop so the 5 plots feel like one unified cartographic territory
	draw_circle(Vector2(cx, cy), r * 2.35, Color("#3a6347", 0.45) if f == "septentrionaux" else Color("#9c7b43", 0.45))
	for i in mini(items.size(), 5):
		var node: Dictionary = items[i]
		var c: Vector2 = Vector2(cx, cy) + offsets[i]
		var soil := float(node["soil"]) if is_terminal else state.sub_soil(node)
		_draw_plot_cell(c, r, node, soil, f, is_terminal)


func _draw_plot_cell(center: Vector2, radius: float, node: Dictionary, soil: float, f: String, is_terminal: bool) -> void:
	var poly := _octagon(center, radius)
	var base_col := _terrain_color(f, soil)
	draw_colored_polygon(poly, base_col)
	var border_col := Ui.ACCENT if alert_mode else Color("#e8dec3", 0.75)
	draw_polyline(poly + PackedVector2Array([poly[0]]), border_col, 3.0 if alert_mode else 2.2)

	# Terrain contour detail
	draw_arc(center, radius * 0.62, 0.2, 2.6, 12, Color(1, 1, 1, 0.14), 1.5)

	# Oil well icon(s)
	var wells := state.plot_oil_wells(node)
	if wells > 0:
		var ow_tex := Ui.tex("res://assets/icons/oil_well.png")
		if ow_tex != null:
			draw_texture_rect(ow_tex, Rect2(center + Vector2(radius * 0.28, -radius * 0.62), Vector2(26, 26)), false)

	# Hostile armed faction small tank icon
	if state.plot_has_tank(node):
		var tk_tex := Ui.tex("res://assets/icons/tank.png")
		if tk_tex != null:
			draw_texture_rect(tk_tex, Rect2(center + Vector2(-radius * 0.66, -radius * 0.62), Vector2(28, 28)), false)

	# Name label
	var font := ThemeDB.fallback_font
	var title: String = String(node.get("name", ""))
	var fs := 14 if is_terminal else 15
	draw_string(font, center + Vector2(-radius * 0.72, -radius * 0.08), title, HORIZONTAL_ALIGNMENT_CENTER, radius * 1.44, fs, Ui.TEXT)

	if alert_mode:
		# 5-second ALERTS overlay: draw 5 compact strategic marker bars on each plot!
		_draw_alert_bars(center, radius, node, f)
	elif is_terminal:
		# Terminal scientific summary line + active queue badge
		var bio := I18n.t(String(node.get("hydrology", "")))
		draw_string(font, center + Vector2(-radius * 0.72, radius * 0.22), bio, HORIZONTAL_ALIGNMENT_CENTER, radius * 1.44, 11, Color("#e8f4e8"))
		var act := state.active_slots_count(node)
		if act > 0:
			draw_string(font, center + Vector2(-radius * 0.6, radius * 0.50), "⚙ %d" % act, HORIZONTAL_ALIGNMENT_CENTER, radius * 1.2, 13, Ui.ACCENT)
	else:
		# Soil bar
		var bw := radius * 1.05
		var bx := center.x - bw * 0.5
		var by := center.y + radius * 0.24
		draw_rect(Rect2(bx, by, bw, 8), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(bx, by, bw * clampf(soil, 0.0, 1.0), 8), Ui.GOOD if soil >= 0.5 else Ui.WARN)

	_hitboxes.append({"center": center, "radius": radius * 0.92, "node": node})


func _draw_alert_bars(center: Vector2, radius: float, node: Dictionary, f: String) -> void:
	var strat := state.plot_strategic_avg(node, f)
	var keys: Array = GameState.STRATEGIC_KEYS[f]
	var bw := radius * 1.25
	var bx := center.x - bw * 0.5
	var by := center.y + 4.0
	draw_rect(Rect2(bx - 4, by - 4, bw + 8, keys.size() * 9 + 6), Color(0.04, 0.09, 0.09, 0.82))
	for i in keys.size():
		var k: String = keys[i]
		var val := clampf(float(strat.get(k, 50.0)), 0.0, 100.0)
		var col := Color(GameState.STRATEGIC_META[k]["color"])
		draw_rect(Rect2(bx, by + i * 9, bw, 6), Color(1, 1, 1, 0.16))
		draw_rect(Rect2(bx, by + i * 9, bw * (val / 100.0), 6), col)


func _terrain_color(f: String, soil: float) -> Color:
	if f == "tropicaux":
		return Color("#c9974c").lerp(Color("#4f9a52"), clampf(soil, 0.0, 1.0))
	return Color("#5c6d52").lerp(Color("#3b8a57"), clampf(soil, 0.0, 1.0))


func _octagon(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 8:
		var a := PI / 8.0 + i * PI / 4.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts
