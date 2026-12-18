class_name VectorCinematic
extends Control
## Lightweight procedural vector cinematics for Title Screen loops and <=20s Endings.
## Throttled to ~30 FPS for smooth, battery-friendly Android 10 performance.

signal finished

const ENDING_DURATION := 20.0

var mode := "tropicaux_loop" # "tropicaux_loop", "septentrionaux_loop", "victory", "defeat"
var elapsed := 0.0
var _frame_accum := 0.0
var _done := false


func _init(p_mode := "tropicaux_loop") -> void:
	mode = p_mode
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func restart() -> void:
	elapsed = 0.0
	_done = false
	queue_redraw()


func skip_to_end() -> void:
	if mode == "victory" or mode == "defeat":
		elapsed = ENDING_DURATION
		if not _done:
			_done = true
			finished.emit()
		queue_redraw()


func _process(delta: float) -> void:
	if _done and (mode == "victory" or mode == "defeat"):
		return
	elapsed += delta
	if (mode == "victory" or mode == "defeat") and elapsed >= ENDING_DURATION:
		elapsed = ENDING_DURATION
		_done = true
		finished.emit()
		queue_redraw()
		return
	_frame_accum += delta
	if _frame_accum >= 0.033:
		_frame_accum = 0.0
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 2.0 or h <= 2.0:
		return
	match mode:
		"tropicaux_loop":
			_draw_tropicaux_loop(w, h, fmod(elapsed, 12.0) / 12.0)
		"septentrionaux_loop":
			_draw_septentrionaux_loop(w, h, fmod(elapsed, 12.0) / 12.0)
		"victory":
			_draw_victory(w, h, clampf(elapsed / ENDING_DURATION, 0.0, 1.0))
		"defeat":
			_draw_defeat(w, h, clampf(elapsed / ENDING_DURATION, 0.0, 1.0))
	# Crisp rounded frame border
	draw_rect(Rect2(1, 1, w - 2, h - 2), Color(1, 1, 1, 0.22), false, 2.0)


func _draw_tropicaux_loop(w: float, h: float, t: float) -> void:
	# Sky transitioning from warm ochre to fresh azure as greening blooms
	var green_p := 0.5 + 0.5 * sin(t * TAU - PI * 0.5)
	var sky := Color("#d99a4e").lerp(Color("#6cbbe0"), green_p)
	draw_rect(Rect2(0, 0, w, h), sky)

	# Glowing sun & rotating rays
	var sun_c := Vector2(w * 0.80, h * 0.20)
	draw_circle(sun_c, 26.0, Color(1.0, 0.90, 0.52, 0.25))
	draw_circle(sun_c, 16.0, Color("#ffe27a"))
	for i in 8:
		var a := t * TAU * 0.5 + i * PI * 0.25
		draw_line(sun_c + Vector2(cos(a), sin(a)) * 19.0, sun_c + Vector2(cos(a), sin(a)) * 27.0, Color("#ffe27a", 0.75), 2.0)

	# Biotic pump / Charney clouds drifting with gentle rain
	for ci in 3:
		var cx := fmod(w * (0.15 + ci * 0.32) + t * w * 0.45, w + 60.0) - 30.0
		var cy := h * (0.18 + (ci % 2) * 0.09)
		var cc := Color(0.95, 0.98, 1.0, 0.45 + 0.45 * green_p)
		draw_circle(Vector2(cx, cy), 14.0, cc)
		draw_circle(Vector2(cx + 13.0, cy - 3.0), 12.0, cc)
		draw_circle(Vector2(cx - 12.0, cy + 2.0), 10.0, cc)
		if green_p > 0.35:
			for ri in 3:
				var rx := cx - 8.0 + ri * 8.0
				var ry := cy + 14.0 + fmod(elapsed * 48.0 + ri * 9.0, 26.0)
				draw_line(Vector2(rx, ry), Vector2(rx - 2.0, ry + 6.0), Color("#7fd6ff", 0.75), 1.6)

	# Dunes turning lush green
	var dune_col := Color("#c89347").lerp(Color("#4f9952"), green_p * 0.85)
	_wave_hill(w, h, 0.58, 14.0, 0.025, 0.0, dune_col.darkened(0.08))
	_wave_hill(w, h, 0.70, 11.0, 0.032, 1.8, dune_col)

	# Flowing blue water channel
	var ch := PackedVector2Array([
		Vector2(w * 0.05, h * 0.92), Vector2(w * 0.38, h * 0.74),
		Vector2(w * 0.65, h * 0.78), Vector2(w * 0.96, h * 0.68),
		Vector2(w * 0.96, h * 0.75), Vector2(w * 0.65, h * 0.85),
		Vector2(w * 0.38, h * 0.82), Vector2(w * 0.05, h * 1.00),
	])
	draw_colored_polygon(ch, Color("#2f93c9", 0.85))
	# Water shimmer
	var sx := w * (0.12 + fmod(t * 2.0, 0.78))
	draw_line(Vector2(sx, h * 0.79), Vector2(sx + 16.0, h * 0.77), Color("#b8eeff", 0.85), 2.0)

	# Growing argan / palm trees
	for i in 5:
		var tx := w * (0.14 + i * 0.18)
		var ty := h * (0.68 + (i % 2) * 0.05)
		var grow := clampf(green_p * 1.25 - i * 0.08, 0.25, 1.0)
		var th := 22.0 * grow
		draw_rect(Rect2(tx - 2.5, ty - th, 5.0, th), Color("#6b4628"))
		draw_circle(Vector2(tx, ty - th - 4.0), 11.0 * grow, Color("#2f823c"))
		draw_circle(Vector2(tx + 6.0 * grow, ty - th), 8.0 * grow, Color("#49a350"))

	# Solar panels glinting
	for si in 2:
		var px := w * (0.70 + si * 0.13)
		var py := h * 0.82
		var panel := PackedVector2Array([Vector2(px, py), Vector2(px + 20, py - 4), Vector2(px + 24, py + 7), Vector2(px + 4, py + 11)])
		draw_colored_polygon(panel, Color("#1f4e78"))
		draw_polyline(panel + PackedVector2Array([panel[0]]), Color("#a7dcff"), 1.3)


func _draw_septentrionaux_loop(w: float, h: float, t: float) -> void:
	# Fresh European sky
	draw_rect(Rect2(0, 0, w, h), Color("#6eb4d6"))
	draw_circle(Vector2(w * 0.18, h * 0.18), 15.0, Color("#fff0a6"))

	# Clean green hills
	_wave_hill(w, h, 0.56, 10.0, 0.022, 0.7, Color("#4f8f5c"))
	draw_rect(Rect2(0, h * 0.66, w, h * 0.34), Color("#3f7a4c"))

	# Clean town buildings with solar roofs
	var bxs := [0.10, 0.27, 0.44, 0.64, 0.80]
	var bhs := [36.0, 48.0, 40.0, 44.0, 34.0]
	for i in bxs.size():
		var bx: float = w * float(bxs[i])
		var bh: float = float(bhs[i])
		var by: float = h * 0.66 - bh
		draw_rect(Rect2(bx, by, 28.0, bh), Color("#e5dcc5"))
		# Solar roof
		var roof := PackedVector2Array([Vector2(bx - 3, by), Vector2(bx + 14, by - 12), Vector2(bx + 31, by)])
		draw_colored_polygon(roof, Color("#24557a"))
		draw_line(Vector2(bx + 4, by - 3), Vector2(bx + 24, by - 3), Color("#9fd8ff", 0.75), 1.5)
		# Windows
		draw_rect(Rect2(bx + 5, by + 8, 6, 8), Color("#4aa3df"))
		draw_rect(Rect2(bx + 17, by + 8, 6, 8), Color("#4aa3df"))

	# Urban garden rows
	for gi in 4:
		var gx := w * (0.08 + gi * 0.11)
		draw_rect(Rect2(gx, h * 0.69, 18.0, 8.0), Color("#63442a"))
		draw_circle(Vector2(gx + 5, h * 0.69), 4.0, Color("#6ed46e"))
		draw_circle(Vector2(gx + 13, h * 0.69), 4.0, Color("#f2b84b"))

	# Music & craft festival pennant banner + floating notes
	draw_line(Vector2(w * 0.56, h * 0.58), Vector2(w * 0.94, h * 0.56), Color("#f4efe1"), 1.5)
	var pcols := [Color("#e8789a"), Color("#f2b84b"), Color("#5fbf6a"), Color("#4aa3df")]
	for fi in 4:
		var fx := w * (0.60 + fi * 0.08)
		var fy := h * 0.57
		draw_colored_polygon(PackedVector2Array([Vector2(fx, fy), Vector2(fx + 9, fy), Vector2(fx + 4.5, fy + 10)]), pcols[fi])
	# Animated floating musical notes
	for ni in 3:
		var nx := w * (0.64 + ni * 0.10) + sin(t * TAU + ni) * 4.0
		var ny := h * 0.44 - fmod(t * 36.0 + ni * 12.0, 28.0)
		draw_circle(Vector2(nx, ny), 3.0, Color("#fff2b2"))
		draw_line(Vector2(nx + 3, ny), Vector2(nx + 3, ny - 9), Color("#fff2b2"), 1.5)

	# Greenway lane + moving velomobiles
	draw_rect(Rect2(0, h * 0.80, w, 16.0), Color("#2d4a44"))
	draw_line(Vector2(0, h * 0.80 + 8.0), Vector2(w, h * 0.80 + 8.0), Color("#f2b84b", 0.5), 1.5)
	for vi in 2:
		var vx := fmod(t * w * 1.15 + vi * w * 0.52, w + 46.0) - 23.0
		var vy := h * 0.80 + 7.0
		var vcol := Color("#f2b84b") if vi == 0 else Color("#e8789a")
		# Streamlined velomobile pod
		draw_colored_polygon(PackedVector2Array([
			Vector2(vx - 14, vy + 4), Vector2(vx - 10, vy - 5),
			Vector2(vx + 8, vy - 5), Vector2(vx + 16, vy + 4),
		]), vcol)
		draw_circle(Vector2(vx - 8, vy + 5), 3.5, Color("#111"))
		draw_circle(Vector2(vx + 9, vy + 5), 3.5, Color("#111"))


func _draw_victory(w: float, h: float, p: float) -> void:
	# 20s Cooperation Victory Cinematic: desert blooms + northern eco-town united by flying rivers
	var sky := Color("#3b6d8c").lerp(Color("#88d4f2"), clampf(p * 1.4, 0.0, 1.0))
	draw_rect(Rect2(0, 0, w, h), sky)

	# Rising golden sun
	var sun_y := lerpf(h * 0.55, h * 0.18, clampf(p * 1.3, 0.0, 1.0))
	var sun_c := Vector2(w * 0.50, sun_y)
	draw_circle(sun_c, 68.0, Color(1.0, 0.92, 0.55, 0.24))
	draw_circle(sun_c, 36.0, Color("#ffe382"))

	# Flying river arc connecting South and North
	if p > 0.18:
		var arc_p := clampf((p - 0.18) / 0.45, 0.0, 1.0)
		var pts := PackedVector2Array()
		for i in 19:
			var f := (float(i) / 18.0) * arc_p
			pts.append(Vector2(w * (0.10 + f * 0.80), h * (0.36 - sin(f * PI) * 0.16)))
		if pts.size() >= 2:
			draw_polyline(pts, Color("#d4f4ff", 0.78), 6.0)

	# Lush green hills
	_wave_hill(w, h, 0.56, 20.0, 0.015, 0.0, Color("#4ea152"))
	_wave_hill(w, h, 0.68, 16.0, 0.020, 2.0, Color("#358344"))

	# Blooming trees (left = Sahara oasis, right = Northern eco-town)
	var tree_p := clampf((p - 0.10) / 0.50, 0.0, 1.0)
	for i in 7:
		var tx := w * (0.08 + i * 0.14)
		var ty := h * 0.67 + sin(tx * 0.02 + 2.0) * 10.0
		var th := 32.0 * tree_p
		draw_rect(Rect2(tx - 3, ty - th, 6, th), Color("#6b4628"))
		draw_circle(Vector2(tx, ty - th - 8), 18.0 * tree_p, Color("#2f7d3a"))

	# Solar homes & celebrating citizens
	var cx := w * 0.50
	for ci in 5:
		var px := cx + (ci - 2) * 34.0
		var hop := absf(sin(elapsed * 5.0 + ci)) * 9.0
		var py := h * 0.78 - hop
		draw_circle(Vector2(px, py - 12), 6.0, Color("#f2c9a0"))
		draw_rect(Rect2(px - 5, py - 6, 10, 16), Color("#f2b84b") if ci % 2 == 0 else Color("#4aa3df"))

	# Celebration sparkles
	if p > 0.45:
		for si in 10:
			var a := elapsed * 2.2 + si * 0.63
			var sx := w * (0.15 + fmod(si * 0.17, 0.70)) + cos(a) * 14.0
			var sy := h * (0.16 + fmod(si * 0.13, 0.24)) + sin(a) * 10.0
			draw_circle(Vector2(sx, sy), 4.0, Color("#fff2a6", 0.85))

	# Banner + progress bar
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(w * 0.14, h * 0.05, w * 0.72, 38), Color(0.06, 0.22, 0.16, 0.82))
	draw_string(font, Vector2(w * 0.14, h * 0.05 + 27), I18n.t("Congratulations!"), HORIZONTAL_ALIGNMENT_CENTER, w * 0.72, 24, Ui.ACCENT)
	draw_rect(Rect2(10, h - 10, (w - 20) * p, 5), Ui.ACCENT)


func _draw_defeat(w: float, h: float, p: float) -> void:
	# 20s Failure Cinematic: storm sky, cracked desert, rising flood, lightning
	var sky := Color("#5c3a2d").lerp(Color("#2a1917"), clampf(p * 1.2, 0.0, 1.0))
	draw_rect(Rect2(0, 0, w, h), sky)

	# Storm clouds & periodic lightning flash
	for ci in 4:
		var cx := fmod(w * (0.15 + ci * 0.25) + elapsed * 18.0, w + 80.0) - 40.0
		draw_circle(Vector2(cx, h * 0.20), 28.0, Color("#3a2c2b", 0.85))
		draw_circle(Vector2(cx + 22, h * 0.18), 22.0, Color("#2c2020", 0.85))
	if fmod(elapsed, 3.2) < 0.16:
		var lx := w * 0.68
		draw_polyline(PackedVector2Array([
			Vector2(lx, h * 0.22), Vector2(lx - 14, h * 0.36), Vector2(lx + 6, h * 0.44), Vector2(lx - 10, h * 0.60)
		]), Color("#fff5b8"), 3.5)

	# Cracked dry earth + rising flood wave
	draw_rect(Rect2(0, h * 0.56, w, h * 0.44), Color("#7d5c3b"))
	for i in 10:
		var y := h * 0.60 + i * 16.0
		draw_line(Vector2(14, y), Vector2(w - 14, y + sin(i * 1.7) * 9.0), Color("#4a331e"), 2.5)
	var flood_y := lerpf(h * 0.84, h * 0.62, clampf(p * 1.1, 0.0, 1.0))
	draw_rect(Rect2(0, flood_y, w * 0.52, h - flood_y), Color("#2c5875", 0.82))

	# Wilting trees
	for ti in 4:
		var tx := w * (0.58 + ti * 0.10)
		var ty := h * 0.62
		draw_line(Vector2(tx, ty), Vector2(tx + 8.0 * p, ty - 28.0), Color("#4a3420"), 4.0)
		draw_line(Vector2(tx + 4.0 * p, ty - 18.0), Vector2(tx + 16.0, ty - 22.0 + 8.0 * p), Color("#4a3420"), 2.5)

	# Banner + progress bar
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(w * 0.18, h * 0.05, w * 0.64, 38), Color(0.28, 0.07, 0.07, 0.86))
	draw_string(font, Vector2(w * 0.18, h * 0.05 + 27), I18n.t("GAME OVER"), HORIZONTAL_ALIGNMENT_CENTER, w * 0.64, 24, Ui.BAD)
	draw_rect(Rect2(10, h - 10, (w - 20) * p, 5), Ui.BAD)


func _wave_hill(w: float, h: float, base_ratio: float, amp: float, freq: float, phase: float, col: Color) -> void:
	var pts := PackedVector2Array([Vector2(0, h)])
	for i in 19:
		var x := w * float(i) / 18.0
		pts.append(Vector2(x, h * base_ratio + sin(x * freq + phase) * amp))
	pts.append(Vector2(w, h))
	draw_colored_polygon(pts, col)
