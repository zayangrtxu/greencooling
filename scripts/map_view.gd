class_name MapView
extends Control
## Detailed 3-layer geographic cartography (Primary Region -> Secondary City/Geo-Parcel -> Terminal District/Atmospheric)
## with continental & southern coastlines, lower-layer mini-previews, uniform tidy project logos (including Port),
## live real-time ALERTS building-HP & strategic overlay (NO popup), and migration cause/consequence tooltips.

signal terminal_tapped(terminal: Dictionary)
signal layer_changed(layer: int, title: String)

const LAYER_PRIMARY := 0
const LAYER_SECONDARY := 1
const LAYER_TERMINAL := 2

const LOGO_COLORS := {
	"port": Color("#38a8e8"),
	"camp": Color("#e8a838"),
	"oil": Color("#333333"),
	"eau": Color("#3a9ad9"),
	"rd": Color("#8b6fe0"),
	"agriculture": Color("#5fbf6a"),
	"education": Color("#f2b84b"),
	"loisirs": Color("#e8789a"),
	"leisure": Color("#e8789a"),
	"militaire": Color("#c95b4e"),
	"diplomatique": Color("#5cc9b8"),
	"financier": Color("#d9c24e"),
	"industriel": Color("#d97d3a"),
	"commercial": Color("#4fc28c"),
}

const LOGO_GLYPHS := {
	"port": "⚓",
	"camp": "▲",
	"oil": "⛽",
	"eau": "💧",
	"rd": "⚛",
	"agriculture": "✿",
	"education": "✎",
	"loisirs": "★",
	"leisure": "★",
	"militaire": "✚",
	"diplomatique": "⚑",
	"financier": "◈",
	"industriel": "⚙",
	"commercial": "⛟",
}

var state: GameState
var alert_mode := false
var layer := LAYER_PRIMARY
var selected_primary: Dictionary = {}
var selected_secondary: Dictionary = {}

var _hitboxes: Array = []
var _entities: Array = []
var _tooltips: Array = [] # [{pos, text, t, dur}]
var _pulse := 0.0
var _frame_accum := 0.0


func _init(game: GameState) -> void:
	state = game


func reset_to_primary() -> void:
	layer = LAYER_PRIMARY
	selected_primary = {}
	selected_secondary = {}
	layer_changed.emit(layer, I18n.t("Region Map"))
	queue_redraw()


func go_up_layer() -> void:
	if layer == LAYER_TERMINAL:
		layer = LAYER_SECONDARY
		selected_secondary = {}
		var sub_title := I18n.t("City Map") if state.player_faction == "septentrionaux" else I18n.t("Geo-Parcel Map")
		layer_changed.emit(layer, "%s › %s" % [selected_primary.get("name", ""), sub_title])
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


func spawn_migration(from_f: String, to_f: String, count: int, cause := "", consequence := "") -> void:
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
	# Brief floating tooltip showing cause (and consequence in Easy mode only)
	if cause != "":
		var lines := [I18n.t("Cause: %s") % cause]
		if state.difficulty == "facile" and consequence != "":
			lines.append(I18n.t("Effect: %s") % consequence)
		_tooltips.append({
			"pos": Vector2(size.x * 0.5, size.y * 0.18),
			"lines": lines,
			"t": 0.0,
			"dur": 3.8,
		})


func _process(delta: float) -> void:
	var dirty := false
	if alert_mode or state.selected_action_3d != "" or String(state.player_3d.get("faction", "")) == state.player_faction:
		_pulse += delta * 3.5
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
	if not _tooltips.is_empty():
		var j := _tooltips.size() - 1
		while j >= 0:
			_tooltips[j]["t"] = float(_tooltips[j]["t"]) + delta
			if float(_tooltips[j]["t"]) >= float(_tooltips[j]["dur"]):
				_tooltips.remove_at(j)
			j -= 1
		dirty = true
	if dirty:
		_frame_accum += delta
		if _frame_accum >= 0.033:
			_frame_accum = 0.0
			queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var pos: Vector2 = event.position
	for h in _hitboxes:
		if pos.distance_to(h["center"]) <= float(h["radius"]):
			var node: Dictionary = h["node"]
			if layer == LAYER_PRIMARY:
				selected_primary = node
				layer = LAYER_SECONDARY
				var sub_title := I18n.t("City Map") if state.player_faction == "septentrionaux" else I18n.t("Geo-Parcel Map")
				layer_changed.emit(layer, "%s › %s" % [node["name"], sub_title])
				queue_redraw()
			elif layer == LAYER_SECONDARY:
				selected_secondary = node
				layer = LAYER_TERMINAL
				var term_title := I18n.t("District & Fields") if state.player_faction == "septentrionaux" else I18n.t("Atmospheric Zone")
				layer_changed.emit(layer, "%s › %s" % [node["name"], term_title])
				queue_redraw()
			else:
				terminal_tapped.emit(node)
			return


func _draw() -> void:
	_hitboxes.clear()
	var f := state.player_faction
	var sea := Color("#13425c") if f == "septentrionaux" else Color("#185366")
	draw_rect(Rect2(Vector2.ZERO, size), sea)
	# Geographic latitude lines & gentle sea waves
	for y in range(28, int(size.y), 56):
		draw_line(Vector2(8, y), Vector2(size.x - 8, y), Color(1, 1, 1, 0.05), 1.5)

	if layer == LAYER_PRIMARY:
		_draw_geographic_coastline(f)
		_draw_primary_layer(f)
	elif layer == LAYER_SECONDARY and not selected_primary.is_empty():
		_draw_sub_layer(selected_primary["subs"], f, false)
	elif layer == LAYER_TERMINAL and not selected_secondary.is_empty():
		_draw_sub_layer(selected_secondary["terminals"], f, true)

	# Live animated entities (citizens, trucks, planes)
	for e in _entities:
		if float(e["t"]) < 0.0 or e["tex"] == null:
			continue
		var sz := 26.0 if e["kind"] == "citizen" else 34.0
		var p: Vector2 = e["pos"]
		draw_texture_rect(e["tex"], Rect2(p - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), false)

	# Brief floating migration tooltips
	var font := ThemeDB.fallback_font
	for tip in _tooltips:
		var alpha := clampf(1.0 - maxf(0.0, float(tip["t"]) - 2.6) / 1.2, 0.0, 1.0)
		var lines: Array = tip["lines"]
		var box_w := minf(size.x - 24.0, 420.0)
		var box_h := 20.0 + lines.size() * 20.0
		var rx := (size.x - box_w) * 0.5
		var ry := 12.0
		draw_rect(Rect2(rx, ry, box_w, box_h), Color(0.05, 0.13, 0.12, 0.90 * alpha))
		draw_rect(Rect2(rx, ry, box_w, box_h), Color(Ui.ACCENT, 0.9 * alpha), false, 2.0)
		for li in lines.size():
			draw_string(font, Vector2(rx + 10, ry + 22 + li * 20), String(lines[li]), HORIZONTAL_ALIGNMENT_CENTER, box_w - 20, 14, Color(Ui.TEXT if li == 0 else Ui.ACCENT, alpha))


func _draw_geographic_coastline(f: String) -> void:
	# Detailed continental & southern coastline silhouette beneath the 8 touching regions
	var w := size.x
	var h := size.y
	var coast := PackedVector2Array([
		Vector2(w * 0.06, h * 0.04), Vector2(w * 0.30, h * 0.02), Vector2(w * 0.68, h * 0.03), Vector2(w * 0.94, h * 0.06),
		Vector2(w * 0.97, h * 0.30), Vector2(w * 0.95, h * 0.62), Vector2(w * 0.92, h * 0.88),
		Vector2(w * 0.72, h * 0.96), Vector2(w * 0.48, h * 0.94), Vector2(w * 0.22, h * 0.97),
		Vector2(w * 0.05, h * 0.88), Vector2(w * 0.03, h * 0.54), Vector2(w * 0.04, h * 0.24),
	])
	var shelf_col := Color("#2a6a7d", 0.55)
	var land_col := Color("#3b6647", 0.75) if f == "septentrionaux" else Color("#a68046", 0.75)
	draw_colored_polygon(coast, shelf_col)
	var inner := PackedVector2Array()
	for pt in coast:
		inner.append(Vector2(w * 0.5, h * 0.5).lerp(pt, 0.93))
	draw_colored_polygon(inner, land_col)
	draw_polyline(inner + PackedVector2Array([inner[0]]), Color("#e8dec3", 0.55), 2.5)


func _draw_primary_layer(f: String) -> void:
	var list: Array = state.plots[f]
	var cols := 2
	var rows := 4
	var pad := 14.0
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
		_draw_plot_cell(c, r, p, soil, f, LAYER_PRIMARY)


func _draw_sub_layer(items: Array, f: String, is_terminal: bool) -> void:
	var cx := size.x * 0.5
	var cy := size.y * 0.5
	var r := minf(size.x, size.y) * 0.215
	var dx := r * 1.44
	var dy := r * 1.46
	var offsets := [
		Vector2(0, 0),
		Vector2(-dx, -dy * 0.72),
		Vector2(dx, -dy * 0.72),
		Vector2(-dx, dy * 0.72),
		Vector2(dx, dy * 0.72),
	]
	# Unified landmass backdrop + connecting roads (Septentrionaux) or wadi corridors (Tropicaux)
	draw_circle(Vector2(cx, cy), r * 2.40, Color("#3a6347", 0.55) if f == "septentrionaux" else Color("#9c7b43", 0.55))
	var link_col := Color("#d4ccb8", 0.55) if f == "septentrionaux" else Color("#3a9ad9", 0.48)
	for i in range(1, mini(items.size(), 5)):
		draw_line(Vector2(cx, cy), Vector2(cx, cy) + offsets[i], link_col, 4.0)
	for i in mini(items.size(), 5):
		var node: Dictionary = items[i]
		var c: Vector2 = Vector2(cx, cy) + offsets[i]
		var soil := float(node["soil"]) if is_terminal else state.sub_soil(node)
		_draw_plot_cell(c, r, node, soil, f, LAYER_TERMINAL if is_terminal else LAYER_SECONDARY)


func _draw_plot_cell(center: Vector2, radius: float, node: Dictionary, soil: float, f: String, cur_layer: int) -> void:
	var poly := _octagon(center, radius)
	var base_col := _terrain_color(f, soil)
	draw_colored_polygon(poly, base_col)
	var border_col := Ui.ACCENT if alert_mode else Color("#e8dec3", 0.80)
	draw_polyline(poly + PackedVector2Array([poly[0]]), border_col, 3.0 if alert_mode else 2.2)

	# Layer-specific detailed cartography inside the plot
	if cur_layer == LAYER_PRIMARY:
		_draw_lower_layer_preview(center, radius, node, f)
	elif cur_layer == LAYER_SECONDARY:
		_draw_secondary_cartography(center, radius, f)
	else:
		_draw_terminal_cartography(center, radius, node, f)

	# Gentle alpha-pulse highlight across Levels 1, 2 & 3 when an action is selected in left panel
	if state.selected_action_3d != "":
		var eff := state.node_has_effective_zone(node, state.selected_action_3d)
		var pulse_a := 0.14 + 0.20 * (0.5 + 0.5 * sin(_pulse * 4.5))
		var p_col := Color("#5fbf6a", pulse_a) if eff else Color("#e0524d", pulse_a * 0.55)
		draw_colored_polygon(poly, p_col)
		draw_polyline(poly + PackedVector2Array([poly[0]]), Color("#62c370" if eff else "#e0524d", 0.78), 3.0)

	# Isometric 3D preview blocks on terminal plots with placed_3d buildings
	if cur_layer == LAYER_TERMINAL and node.has("placed_3d"):
		var p3_list: Array = node["placed_3d"]
		for pi3 in mini(p3_list.size(), 4):
			var rec: Dictionary = p3_list[pi3]
			var ox := center.x - 24.0 + float(pi3) * 16.0
			var oy := center.y - radius * 0.36
			var c3 := Color(String(rec.get("color", "#62c370"))) if bool(rec.get("operative", true)) else Color("#e0524d")
			draw_colored_polygon(PackedVector2Array([Vector2(ox, oy - 6), Vector2(ox + 7, oy - 2), Vector2(ox, oy + 2), Vector2(ox - 7, oy - 2)]), c3.lightened(0.2))
			draw_colored_polygon(PackedVector2Array([Vector2(ox - 7, oy - 2), Vector2(ox, oy + 2), Vector2(ox, oy + 8), Vector2(ox - 7, oy + 4)]), c3.darkened(0.15))
			draw_colored_polygon(PackedVector2Array([Vector2(ox + 7, oy - 2), Vector2(ox, oy + 2), Vector2(ox, oy + 8), Vector2(ox + 7, oy + 4)]), c3.darkened(0.35))
			if not bool(rec.get("operative", true)):
				draw_string(ThemeDB.fallback_font, Vector2(ox - 9, oy - 8), "!", HORIZONTAL_ALIGNMENT_CENTER, 18, 12, Ui.BAD)

	# Bright blinking red dot indicating player's current 3D position across all 3 layers!
	if _is_player_3d_here(node, cur_layer):
		var blink := 0.35 + 0.65 * (0.5 + 0.5 * sin(_pulse * 7.5))
		draw_circle(center + Vector2(radius * 0.38, -radius * 0.34), 9.0, Color(1.0, 0.12, 0.12, 0.35 * blink))
		draw_circle(center + Vector2(radius * 0.38, -radius * 0.34), 5.5, Color(1.0, 0.10, 0.10, blink))

	# Tidy uniform small logos row (same 20x20 size as tank icon)
	_draw_tidy_logos(center, radius, node)

	# Title label
	var font := ThemeDB.fallback_font
	var title: String = String(node.get("name", ""))
	var fs := 13 if cur_layer == LAYER_TERMINAL else 14
	draw_string(font, center + Vector2(-radius * 0.78, -radius * 0.16), title, HORIZONTAL_ALIGNMENT_CENTER, radius * 1.56, fs, Ui.TEXT)

	if alert_mode:
		# Live real-time ALERTS overlay: Building HP gauge + 5 strategic marker bars!
		_draw_live_alert_overlay(center, radius, node, f)
	elif cur_layer == LAYER_TERMINAL:
		var bio := I18n.t(String(node.get("hydrology", "")))
		draw_string(font, center + Vector2(-radius * 0.74, radius * 0.10), bio, HORIZONTAL_ALIGNMENT_CENTER, radius * 1.48, 11, Color("#e8f4e8"))
		var act := state.active_slots_count(node)
		if act > 0:
			draw_string(font, center + Vector2(-radius * 0.60, radius * 0.32), "⚙ %d" % act, HORIZONTAL_ALIGNMENT_CENTER, radius * 1.2, 12, Ui.ACCENT)
	else:
		var bw := radius * 1.00
		var bx := center.x - bw * 0.5
		var by := center.y + radius * 0.14
		draw_rect(Rect2(bx, by, bw, 7), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(bx, by, bw * clampf(soil, 0.0, 1.0), 7), Ui.GOOD if soil >= 0.5 else Ui.WARN)

	_hitboxes.append({"center": center, "radius": radius * 0.92, "node": node})


func _draw_lower_layer_preview(center: Vector2, radius: float, prim: Dictionary, f: String) -> void:
	# Mini-preview of the 5 lower-layer sub-plots inside each primary plot!
	var subs: Array = prim.get("subs", [])
	var offsets := [Vector2(0, 0), Vector2(-14, -10), Vector2(14, -10), Vector2(-14, 10), Vector2(14, 10)]
	var py := center + Vector2(0, radius * 0.44)
	for i in mini(subs.size(), 5):
		var ss := state.sub_soil(subs[i])
		var sc := _terrain_color(f, ss).lightened(0.12)
		draw_circle(py + offsets[i] * 0.72, 5.2, sc)
		draw_arc(py + offsets[i] * 0.72, 5.2, 0.0, TAU, 8, Color(1, 1, 1, 0.35), 1.0)


func _draw_secondary_cartography(center: Vector2, radius: float, f: String) -> void:
	if f == "septentrionaux":
		# City districts & road grid
		draw_line(center + Vector2(-radius * 0.55, 0), center + Vector2(radius * 0.55, 0), Color(1, 1, 1, 0.22), 2.0)
		draw_line(center + Vector2(0, -radius * 0.55), center + Vector2(0, radius * 0.55), Color(1, 1, 1, 0.22), 2.0)
		draw_rect(Rect2(center + Vector2(-16, -24), Vector2(10, 10)), Color("#e5dcc5", 0.35))
		draw_rect(Rect2(center + Vector2(8, -22), Vector2(10, 10)), Color("#e5dcc5", 0.35))
	else:
		# Geo-parcel contour arcs & wadi channel
		draw_arc(center, radius * 0.62, 0.2, 2.8, 12, Color(1, 1, 1, 0.18), 1.5)
		draw_line(center + Vector2(-radius * 0.5, radius * 0.3), center + Vector2(radius * 0.5, -radius * 0.2), Color("#3a9ad9", 0.35), 2.5)


func _draw_terminal_cartography(center: Vector2, radius: float, node: Dictionary, f: String) -> void:
	if f == "septentrionaux":
		# Detailed neighborhood / agricultural fields: furrows, roads, buildings
		for fi in 4:
			var y := center.y - radius * 0.45 + fi * 12.0
			draw_line(Vector2(center.x - radius * 0.52, y), Vector2(center.x + radius * 0.52, y), Color("#a8d69a", 0.22), 1.5)
		draw_line(center + Vector2(-radius * 0.6, radius * 0.18), center + Vector2(radius * 0.6, radius * 0.18), Color("#d4ccb8", 0.45), 3.0)
		# Mini buildings
		draw_rect(Rect2(center + Vector2(-24, -radius * 0.55), Vector2(12, 10)), Color("#ebe2cc", 0.55))
		draw_rect(Rect2(center + Vector2(12, -radius * 0.55), Vector2(12, 10)), Color("#2b5e85", 0.55))
	else:
		# Detailed atmospheric exchange zone: Charney airflow arcs + watercourse + pedology patch
		draw_arc(center + Vector2(0, -radius * 0.15), radius * 0.46, PI * 1.1, PI * 1.9, 10, Color("#b8eeff", 0.40), 2.0)
		draw_polyline(PackedVector2Array([
			center + Vector2(-radius * 0.55, radius * 0.28),
			center + Vector2(0, radius * 0.12),
			center + Vector2(radius * 0.55, radius * 0.24),
		]), Color("#38a8e8", 0.55), 3.0)
		if bool(node.get("coastal", false)):
			draw_arc(center, radius * 0.78, 0.2, 1.3, 8, Color("#4fc2e8", 0.55), 3.0)


func _draw_tidy_logos(center: Vector2, radius: float, node: Dictionary) -> void:
	# Uniform 20x20 tidy badges for tank, port, oil well, and all finalized project elements!
	var items: Array = []
	if state.plot_has_tank(node):
		items.append({"tex": Ui.tex("res://assets/icons/tank.png"), "kind": "tank"})
	if state.plot_has_port(node):
		items.append({"tex": null, "kind": "port"})
	if state.plot_oil_wells(node) > 0:
		items.append({"tex": Ui.tex("res://assets/icons/oil_well.png"), "kind": "oil"})
	for lg in state.plot_logos(node):
		if lg != "port" and lg != "oil":
			items.append({"tex": null, "kind": lg})
	if items.is_empty():
		return
	var max_show := mini(items.size(), 5)
	var sz := 19.0
	var gap := 3.0
	var total_w := max_show * sz + (max_show - 1) * gap
	var start_x := center.x - total_w * 0.5
	var y := center.y - radius * 0.72
	var font := ThemeDB.fallback_font
	for i in max_show:
		var it: Dictionary = items[i]
		var rect := Rect2(start_x + i * (sz + gap), y, sz, sz)
		if it["tex"] != null:
			draw_texture_rect(it["tex"], rect, false)
		else:
			var col: Color = LOGO_COLORS.get(it["kind"], Ui.ACCENT)
			draw_rect(rect, col)
			draw_rect(rect, Color(1, 1, 1, 0.75), false, 1.2)
			var g: String = LOGO_GLYPHS.get(it["kind"], "•")
			draw_string(font, rect.position + Vector2(0, sz - 4), g, HORIZONTAL_ALIGNMENT_CENTER, sz, 12, Color("#0f1a18"))


func _draw_live_alert_overlay(center: Vector2, radius: float, node: Dictionary, f: String) -> void:
	# Live real-time Building HP bar + 5 strategic marker gauges (no popup!)
	var strat := state.plot_strategic_avg(node, f)
	var keys: Array = GameState.STRATEGIC_KEYS[f]
	var bw := radius * 1.28
	var bx := center.x - bw * 0.5
	var by := center.y - 2.0
	var hp := state.plot_avg_hp(node)
	var panel_h := 18.0 + keys.size() * 8.0 + 6.0
	draw_rect(Rect2(bx - 4, by - 4, bw + 8, panel_h), Color(0.04, 0.09, 0.09, 0.88))

	# Building HP bar at top of live overlay
	var font := ThemeDB.fallback_font
	var hp_val := 100.0 if hp < 0.0 else hp
	var hp_col := Ui.GOOD if hp_val >= 65.0 else (Ui.WARN if hp_val >= 35.0 else Ui.BAD)
	draw_rect(Rect2(bx, by, bw, 11), Color(1, 1, 1, 0.16))
	draw_rect(Rect2(bx, by, bw * clampf(hp_val / 100.0, 0.0, 1.0), 11), hp_col)
	var hp_txt := I18n.t("HP %d%%") % int(round(hp_val)) if hp >= 0.0 else "HP --"
	draw_string(font, Vector2(bx, by + 10), hp_txt, HORIZONTAL_ALIGNMENT_CENTER, bw, 10, Color("#0d1514") if hp >= 0.0 else Ui.MUTED)

	# 5 compact strategic marker bars below HP bar
	var sy := by + 15.0
	for i in keys.size():
		var k: String = keys[i]
		var val := clampf(float(strat.get(k, 50.0)), 0.0, 100.0)
		var col := Color(GameState.STRATEGIC_META[k]["color"])
		draw_rect(Rect2(bx, sy + i * 8.0, bw, 5.5), Color(1, 1, 1, 0.15))
		draw_rect(Rect2(bx, sy + i * 8.0, bw * (val / 100.0), 5.5), col)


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


func _is_player_3d_here(node: Dictionary, cur_layer: int) -> bool:
	var p3: Dictionary = state.player_3d
	if String(p3.get("faction", "")) != state.player_faction:
		return false
	var pi := int(p3.get("primary_idx", 0))
	var si := int(p3.get("sub_idx", 0))
	var ti := int(p3.get("term_idx", 0))
	var plist: Array = state.plots[state.player_faction]
	if pi < 0 or pi >= plist.size():
		return false
	var prim: Dictionary = plist[pi]
	if cur_layer == LAYER_PRIMARY:
		return node.get("id", "") == prim.get("id", "")
	var sub: Dictionary = prim["subs"][clampi(si, 0, prim["subs"].size() - 1)]
	if cur_layer == LAYER_SECONDARY:
		return node.get("id", "") == sub.get("id", "")
	var term: Dictionary = sub["terminals"][clampi(ti, 0, sub["terminals"].size() - 1)]
	return node.get("id", "") == term.get("id", "")


func current_indices() -> Dictionary:
	var pi := 0
	var plist: Array = state.plots[state.player_faction]
	var pid := String(selected_primary.get("id", ""))
	for i in plist.size():
		if String(plist[i].get("id", "")) == pid:
			pi = i
			break
	var si := int(selected_secondary.get("sub_idx", 0))
	return {"primary_idx": pi, "sub_idx": si}
