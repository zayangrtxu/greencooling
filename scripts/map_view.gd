class_name MapView
extends Control
## Main map, aerial top-down view: edge-to-edge octagonal territories on a 3x3 grid,
## each with a terrain profile (erg, reg, wadi, oasis, sahel, coast, wetland, mountain,
## plain, city, valley, bocage, forest) drawn as a discreet procedural texture.
##  - pink = being managed, blue = Charney stage / biotic pump reached;
##  - light/dark tint = economy, green/grey = soil quality;
##  - ALERTS layer: green / orange / red by critical thresholds.

signal plot_tapped(plot: Dictionary)
signal background_tapped

const COLS := 3
const ROWS := 3
const SEA := Color("#1d5585")

var state: GameState
var alert_mode := false


func _init(game: GameState) -> void:
	state = game
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func _plots() -> Array:
	return state.plots[state.player_faction]


func _spacing() -> float:
	return minf((size.x - 24.0) / COLS, (size.y - 60.0) / ROWS)


## Octagon radius such that neighbours share a full edge (apothem = spacing / 2).
func _radius() -> float:
	return _spacing() / (2.0 * cos(PI / 8.0))


func _center(p: Dictionary) -> Vector2:
	var s := _spacing()
	var origin := Vector2((size.x - s * COLS) / 2.0, (size.y - 34.0 - s * ROWS) / 2.0)
	return origin + Vector2((float(p["x"]) + 0.5) * s, (float(p["y"]) + 0.5) * s)


static func octagon(center: Vector2, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(center + Vector2.from_angle(PI / 8.0 + i * TAU / 8.0) * radius)
	return pts


func plot_color(p: Dictionary) -> Color:
	if alert_mode:
		return Ui.level_color(state.plot_alert_level(p)).darkened(0.1)
	var base := Color("#cdbb8a") if p["faction"] == "tropicaux" else Color("#a9bf86")
	if p["reached"]:
		base = Ui.BLUE
	elif state.is_managed(p):
		base = Ui.PINK
	var e: float = p["econ"]
	var c := base.lerp(Color.WHITE, (e - 0.5) * 1.2) if e > 0.5 else base.lerp(Color.BLACK, (0.5 - e) * 1.2)
	var soil_color := Color("#777777").lerp(Color("#34b04a"), p["soil"])
	return c.lerp(soil_color, 0.35)


func _draw() -> void:
	var r := _radius()
	var land := Color("#dcc690") if state.player_faction == "tropicaux" else Color("#86ab72")
	draw_rect(Rect2(Vector2.ZERO, size), SEA)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 60:
		var q := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		draw_line(q, q + Vector2(14, 0), Color(1, 1, 1, 0.12), 2.0)
	for p in _plots():
		draw_colored_polygon(octagon(_center(p), r * 1.2), Color("#f3e7c4"))
	for p in _plots():
		draw_colored_polygon(octagon(_center(p), r * 1.12), land)
	var font := get_theme_default_font()
	for p in _plots():
		var c := _center(p)
		var pts := octagon(c, r * 0.97)
		var col := plot_color(p)
		draw_colored_polygon(pts, col)
		if not alert_mode:
			_texture(p, c, r)
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, Color(0, 0, 0, 0.45), 2.0)
		var ink := Color("#1b1b1b") if col.get_luminance() > 0.5 else Color.WHITE
		draw_multiline_string(font, c + Vector2(-r * 0.8, -r * 0.18), p["name"], HORIZONTAL_ALIGNMENT_CENTER, r * 1.6, 18, 2, ink)
		for i in GameState.SLOTS:
			var status: String = p["slots"][i]["status"]
			var pip: Color = {"empty": Color(0, 0, 0, 0.3), "running": Ui.ACCENT, "done": Ui.GOOD, "failed": Ui.BAD}[status]
			draw_circle(c + Vector2((i - 1) * 24, r * 0.52), 8, pip)
		if alert_mode:
			var words := ["OK", "FRAGILE", "CRITICAL"]
			draw_string(font, c + Vector2(-r, r * 0.3), I18n.t(words[state.plot_alert_level(p)]), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 16, ink)
	var legend := "Pink: managed · Blue: Charney reached · Light/dark: economy · Green/grey: soil"
	if alert_mode:
		legend = "ALERTS layer · green: fine · orange: fragile · red: critical"
	draw_string(font, Vector2(8, size.y - 10), I18n.t(legend), HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 14, Color(1, 1, 1, 0.85))


## Discreet top-down terrain texture per profile.
func _texture(p: Dictionary, c: Vector2, r: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash(p["id"]))
	var ink := Color(0, 0, 0, 0.16)
	var water := Color(0.15, 0.4, 0.8, 0.5)
	var leaf := Color(0.1, 0.35, 0.12, 0.35)
	var k := r * 0.62
	match String(p.get("profile", "plain")):
		"erg":
			for i in 6:
				draw_arc(c + _jitter(rng, k), r * 0.3, PI * 1.15, PI * 1.85, 10, ink, 2.0)
		"reg":
			for i in 45:
				draw_circle(c + _jitter(rng, k), 1.8, ink)
		"wadi", "valley":
			var line := PackedVector2Array()
			for i in 9:
				line.append(c + Vector2(-k + i * k / 4.0, sin(i * 1.3) * r * 0.12 + r * 0.25))
			draw_polyline(line, water, 4.0)
			for i in 8:
				draw_circle(c + _jitter(rng, k) * Vector2(1, 0.3) + Vector2(0, r * 0.38), 3.0, leaf)
		"oasis":
			draw_circle(c + Vector2(0, r * 0.28), r * 0.13, water)
			for i in 10:
				draw_circle(c + Vector2.from_angle(i * TAU / 10.0) * r * 0.26 + Vector2(0, r * 0.28), 4.5, leaf)
		"sahel":
			for i in 16:
				draw_circle(c + _jitter(rng, k), 4.0, leaf)
		"coast":
			for i in 5:
				var o := c + Vector2(-k * 0.9, -k + i * k * 0.5)
				draw_arc(o, 8.0, 0.0, PI, 6, water, 2.0)
		"wetland":
			for i in 22:
				var q := c + _jitter(rng, k)
				draw_line(q, q + Vector2(9, 0), water, 2.0)
		"mountain":
			for i in 7:
				var q := c + _jitter(rng, k)
				draw_polyline(PackedVector2Array([q + Vector2(-9, 6), q + Vector2(0, -7), q + Vector2(9, 6)]), ink, 2.0)
		"plain":
			for i in 7:
				var y := -k + i * k / 3.0
				draw_line(c + Vector2(-k, y), c + Vector2(k, y + k * 0.25), ink, 1.0)
		"city":
			for i in 4:
				for j in 4:
					draw_rect(Rect2(c + Vector2(-k * 0.8 + i * k * 0.45, -k * 0.6 + j * k * 0.45), Vector2(10, 10)), ink)
		"bocage", "forest":
			var step := 3.0 if p["profile"] == "bocage" else 5.0
			for i in int(step) + 1:
				for j in int(step) + 1:
					draw_circle(c + Vector2(-k + i * 2.0 * k / step, -k + j * 2.0 * k / step) * 0.9, 3.5, leaf)


static func _jitter(rng: RandomNumberGenerator, k: float) -> Vector2:
	return Vector2(rng.randf_range(-k, k), rng.randf_range(-k, k))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for p in _plots():
			if event.position.distance_to(_center(p)) <= _radius():
				plot_tapped.emit(p)
				return
		background_tapped.emit()
