class_name MapView
extends Control
## Carte principale : territoires géo-financiers en plots octogonaux.
##  - rose = en gestion, bleu = stade de Charney / pompe biotique atteint ;
##  - teinte claire/sombre = niveau économique, vert/gris = qualité agro-écologique des sols ;
##  - calque ALERTS : vert / orange / rouge selon les seuils critiques.

signal plot_tapped(plot: Dictionary)
signal background_tapped

const RADIUS := 56.0

var state: GameState
var alert_mode := false


func _init(game: GameState) -> void:
	state = game
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func _plots() -> Array:
	return state.plots[state.player_faction]


func _center(p: Dictionary) -> Vector2:
	return Vector2(36 + p["x"] * (size.x - 72), 70 + p["y"] * (size.y - 150))


static func octagon(center: Vector2, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(center + Vector2.from_angle(PI / 8.0 + i * TAU / 8.0) * radius)
	return pts


func plot_color(p: Dictionary) -> Color:
	if alert_mode:
		return Ui.level_color(state.plot_alert_level(p)).darkened(0.1)
	var base := Color("#cdbb8a")
	if p["reached"]:
		base = Ui.BLUE
	elif state.is_managed(p):
		base = Ui.PINK
	var e: float = p["econ"]
	var c := base.lerp(Color.WHITE, (e - 0.5) * 1.2) if e > 0.5 else base.lerp(Color.BLACK, (0.5 - e) * 1.2)
	var soil_color := Color("#777777").lerp(Color("#34b04a"), p["soil"])
	return c.lerp(soil_color, 0.35)


func _draw() -> void:
	_draw_backdrop()
	var font := ThemeDB.fallback_font
	for p in _plots():
		var c := _center(p)
		var pts := octagon(c, RADIUS)
		var col := plot_color(p)
		draw_colored_polygon(pts, col)
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, Color(0, 0, 0, 0.6), 3.0)
		var ink := Color("#1b1b1b") if col.get_luminance() > 0.5 else Color.WHITE
		draw_multiline_string(font, c + Vector2(-RADIUS * 0.85, -8), p["name"], HORIZONTAL_ALIGNMENT_CENTER, RADIUS * 1.7, 17, 2, ink)
		for i in GameState.SLOTS:
			var status: String = p["slots"][i]["status"]
			var pip: Color = {"empty": Color(0, 0, 0, 0.3), "running": Ui.ACCENT, "done": Ui.GOOD, "failed": Ui.BAD}[status]
			draw_circle(c + Vector2((i - 1) * 22, 36), 7, pip)
		if alert_mode:
			var words := ["OK", "FRAGILE", "CRITIQUE"]
			draw_string(font, c + Vector2(-RADIUS, 24), words[state.plot_alert_level(p)], HORIZONTAL_ALIGNMENT_CENTER, RADIUS * 2.0, 15, ink)
	var legend := "Rose : en gestion · Bleu : Charney atteint · Clair/sombre : économie · Vert/gris : sols"
	if alert_mode:
		legend = "Calque ALERTS · vert : correct · orange : fragile · rouge : critique"
	draw_string(font, Vector2(8, size.y - 10), legend, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 14, Color(0, 0, 0, 0.7))


func _draw_backdrop() -> void:
	var w := size.x
	var h := size.y
	if state.player_faction == "tropicaux":
		draw_rect(Rect2(0, 0, w, h), Color("#e8d6a2"))
		var sea := PackedVector2Array([Vector2(0, 0), Vector2(w * 0.08, 0), Vector2(w * 0.03, h * 0.3), Vector2(w * 0.09, h * 0.6), Vector2(w * 0.04, h), Vector2(0, h)])
		draw_colored_polygon(sea, Color("#3f7fae"))
		for i in 7:
			var y := h * (0.08 + i * 0.14)
			draw_arc(Vector2(w * 0.55, y + 300), 330, PI * 1.12, PI * 1.38, 24, Color("#d6c08a"), 4.0)
	else:
		draw_rect(Rect2(0, 0, w, h), Color("#2f5f86"))
		var land := PackedVector2Array([Vector2(w * 0.10, h * 0.03), Vector2(w * 0.92, 0), Vector2(w * 0.96, h * 0.40), Vector2(w * 0.82, h * 0.56), Vector2(w * 0.93, h * 0.96), Vector2(w * 0.14, h), Vector2(w * 0.04, h * 0.60)])
		draw_colored_polygon(land, Color("#77a468"))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for p in _plots():
			if event.position.distance_to(_center(p)) <= RADIUS:
				plot_tapped.emit(p)
				return
		background_tapped.emit()
