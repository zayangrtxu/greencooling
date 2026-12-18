class_name EndScreen
extends Control
## Fin de partie : retraite au paradis retrouvé (victoire) ou game over (guerre / rébellion).

signal replay
signal menu

var state: GameState


func _init(game: GameState) -> void:
	state = game


func _ready() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 16)
	box.add_child(Ui.margin(inner, 36))
	if state.won:
		inner.add_child(Ui.label("A well-earned retirement", 56, Ui.ACCENT))
		inner.add_child(Ui.label("\"You see, this used to be a desert, and look at the paradise it has become! We must protect it.\"", 32, Ui.TEXT))
	else:
		inner.add_child(Ui.label("Game over", 64, Ui.BAD))
		var why := "World war broke out: repeated droughts and floods in the north, total ecological desolation in the south."
		if state.end_reason == "rebellion":
			why = "Rebellion toppled the project: repeated droughts and floods in the north, total ecological desolation in the south."
		inner.add_child(Ui.label(why, 30, Ui.TEXT))
		inner.add_child(Ui.label("Every failure teaches: try again, and above all cooperate with the other faction.", 24, Ui.MUTED))
	var pic := TextureRect.new()
	pic.texture = load("res://assets/endings/%s.png" % ("success" if state.won else "failure"))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(0, 360)
	inner.add_child(pic)
	inner.add_child(Ui.raw_label("%s · %s · %s" % [I18n.t("Score: %d") % state.score(), I18n.t("Grade: %s") % state.grade(), state.clock_text()], 24, Ui.ACCENT))
	var again := Ui.button("Play again", 36, Ui.ACCENT, Ui.BG)
	again.pressed.connect(func(): replay.emit())
	inner.add_child(again)
	var home := Ui.button("Main menu", 28, Ui.PANEL)
	home.pressed.connect(func(): menu.emit())
	inner.add_child(home)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if state.won:
		draw_rect(Rect2(0, 0, w, h), Color("#8fd0ee"))
		draw_circle(Vector2(w * 0.8, h * 0.12), 70, Color("#fbe3a1"))
		_hills(0.52, Color("#4f9a4a"), 0.0)
		_hills(0.60, Color("#3a8a45"), 2.0)
		for i in 8:
			var x := w * (0.08 + i * 0.12)
			var y := h * 0.60 + sin(x * 0.012 + 2.0) * 14.0
			draw_rect(Rect2(x - 4, y - 6, 8, 40), Color("#6b4a2b"))
			draw_circle(Vector2(x, y - 14), 26, Color("#2f7d3a"))
		draw_circle(Vector2(w * 0.40, h * 0.66), 10, Color("#f2c9a0"))
		draw_circle(Vector2(w * 0.47, h * 0.675), 7, Color("#f2c9a0"))
		draw_circle(Vector2(w * 0.52, h * 0.675), 7, Color("#f2c9a0"))
	else:
		draw_rect(Rect2(0, 0, w, h), Color("#5a3b2e"))
		draw_rect(Rect2(0, h * 0.5, w, h * 0.5), Color("#8c6a45"))
		for i in 12:
			var y := h * 0.52 + i * 18.0
			draw_line(Vector2(10, y), Vector2(w - 10, y + sin(i) * 12.0), Color("#5a4028"), 3.0)
		var flood := PackedVector2Array([Vector2(0, h * 0.62), Vector2(w * 0.5, h * 0.60), Vector2(w * 0.5, h * 0.72), Vector2(0, h * 0.74)])
		draw_colored_polygon(flood, Color("#3a6a8a"))


func _hills(base: float, color: Color, phase: float) -> void:
	var pts := PackedVector2Array([Vector2(0, size.y)])
	for i in 25:
		var x := size.x * i / 24.0
		pts.append(Vector2(x, size.y * base + sin(x * 0.012 + phase) * 30.0))
	pts.append(Vector2(size.x, size.y))
	draw_colored_polygon(pts, color)
