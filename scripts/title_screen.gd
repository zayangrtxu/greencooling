class_name TitleScreen
extends Control
## Écran titre : paysage dessiné (soleil, dunes, jeunes arbres).

signal start_pressed(difficulty: String)
signal options_pressed

const LEVELS := [["Facile", "facile"], ["Moyen", "moyen"], ["Difficile", "difficile"]]

var difficulty := "moyen"


func _ready() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var top := Control.new()
	top.custom_minimum_size = Vector2(0, 170)
	box.add_child(top)
	box.add_child(Ui.label("GreenCooling", 88, Ui.ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(Ui.label("Reverdir le Sahara, boucler le phosphore, refroidir la planète.", 30, Ui.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	box.add_child(Ui.label("Difficulté", 28, Ui.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var levels := HBoxContainer.new()
	levels.add_theme_constant_override("separation", 12)
	var group := ButtonGroup.new()
	for lv in LEVELS:
		var b := Ui.button(lv[0], 30, Ui.PANEL)
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 84)
		var on := Ui.box(Ui.ACCENT, 18, Color(0, 0, 0, 0), 0, 10)
		b.add_theme_stylebox_override("pressed", on)
		b.add_theme_stylebox_override("hover_pressed", on)
		b.add_theme_color_override("font_pressed_color", Ui.BG)
		b.add_theme_color_override("font_hover_pressed_color", Ui.BG)
		b.button_pressed = lv[1] == difficulty
		var id: String = lv[1]
		b.pressed.connect(func(): difficulty = id)
		levels.add_child(b)
	box.add_child(Ui.margin(levels, 40))
	var play := Ui.button("Jouer", 44, Ui.ACCENT, Ui.BG)
	play.custom_minimum_size = Vector2(0, 100)
	play.pressed.connect(func(): start_pressed.emit(difficulty))
	box.add_child(Ui.margin(play, 70))
	var options := Ui.button("Options", 30, Ui.PANEL)
	options.pressed.connect(func(): options_pressed.emit())
	box.add_child(Ui.margin(options, 140))
	box.add_child(Ui.label("Prototype v0.2 · Godot 4", 20, Ui.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var bottom := Control.new()
	bottom.custom_minimum_size = Vector2(0, 70)
	box.add_child(bottom)


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(0, 0, w, h * 0.55), Color("#f0b861"))
	draw_rect(Rect2(0, h * 0.55, w, h * 0.45), Color("#d9a85a"))
	draw_circle(Vector2(w * 0.72, h * 0.30), 120, Color("#fbe3a1"))
	_dune(0.62, 0.05, 0.0, Color("#d29c55"))
	_dune(0.72, 0.06, 1.7, Color("#b9c46a"))
	_dune(0.83, 0.05, 3.1, Color("#6aa65a"))
	for i in 9:
		var x := w * (0.08 + i * 0.105)
		var y := h * 0.83 + sin(x * 0.02 + 3.1) * h * 0.05 * 0.5 + 18
		draw_rect(Rect2(x - 3, y - 30, 6, 30), Color("#6b4a2b"))
		draw_circle(Vector2(x, y - 38), 16, Color("#2f7d3a"))


func _dune(base: float, amp: float, phase: float, color: Color) -> void:
	var pts := PackedVector2Array([Vector2(0, size.y)])
	for i in 25:
		var x := size.x * i / 24.0
		pts.append(Vector2(x, size.y * (base + sin(x * 0.012 + phase) * amp * 0.5)))
	pts.append(Vector2(size.x, size.y))
	draw_colored_polygon(pts, color)
