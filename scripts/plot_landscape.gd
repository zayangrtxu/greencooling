class_name PlotLandscape
extends Control
## Vue détaillée d'un territoire (V1 : relief stylisé ; photogrammétrie prévue en V2).
## Tropicaux : relief, cours d'eau, point de captage (absent en mode difficile).
## Septentrionaux : espaces publics à réaménager (route, parcelles, piste cyclable).

var plot: Dictionary
var hard := false


func _init(p: Dictionary, is_hard: bool) -> void:
	plot = p
	hard = is_hard
	custom_minimum_size = Vector2(0, 180)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var soil: float = plot["soil"]
	var phase := float(hash(plot["name"]) % 7)
	draw_rect(Rect2(0, 0, w, h), Color("#9ad0e8"))
	var ground := Ui.SAND.lerp(Color("#4f9a4a"), soil)
	var pts := PackedVector2Array([Vector2(0, h)])
	for i in 21:
		var x := w * i / 20.0
		pts.append(Vector2(x, h * 0.50 + sin(i * 0.7 + phase) * h * 0.10))
	pts.append(Vector2(w, h))
	draw_colored_polygon(pts, ground)
	if plot["faction"] == "tropicaux":
		var river := PackedVector2Array()
		for i in 13:
			river.append(Vector2(w * i / 12.0, h * 0.78 + sin(i * 0.9 + phase) * 10.0))
		draw_polyline(river, Color("#3a86c8"), 7.0)
		if not hard:
			draw_circle(river[5], 9, Ui.ACCENT)
			draw_string(get_theme_default_font(), river[5] + Vector2(-30, -14), "water point", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		for k in int(soil * 9.0):
			var x := w * (0.06 + 0.105 * k)
			var y := h * 0.55 + sin(x * 0.03 + phase) * 8.0
			draw_rect(Rect2(x - 2, y, 4, 14), Color("#6b4a2b"))
			draw_circle(Vector2(x, y), 9, Color("#2f7d3a"))
	else:
		draw_rect(Rect2(0, h * 0.72, w, 26), Color("#555a60"))
		draw_rect(Rect2(w * 0.1, h * 0.58, w * 0.22, h * 0.12), Color("#b89a5a"))
		draw_rect(Rect2(w * 0.4, h * 0.58, w * 0.22, h * 0.12), Color("#4f9a4a"))
		draw_rect(Rect2(w * 0.7, h * 0.58, w * 0.2, h * 0.12), Color("#8a8f94"))
		if soil > 0.5:
			draw_line(Vector2(0, h * 0.72 + 13), Vector2(w, h * 0.72 + 13), Ui.ACCENT, 4.0)
