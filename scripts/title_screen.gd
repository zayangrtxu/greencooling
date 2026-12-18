class_name TitleScreen
extends Control
## Title screen with side-by-side procedural illustrations of both factions' territories
## and solar radiance glow on the selected difficulty button.

signal start_pressed(difficulty: String)
signal options_pressed
signal language_pressed

const LEVELS := [["Easy", "facile"], ["Medium", "moyen"], ["Hard", "difficile"]]
var difficulty := "moyen"


func _ready() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top := Control.new()
	top.custom_minimum_size = Vector2(0, 48)
	box.add_child(top)

	box.add_child(Ui.raw_label("GreenCooling", 58, Ui.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(Ui.label("Southern Lands (Tropicaux)", 20, Ui.ACCENT, HORIZONTAL_ALIGNMENT_CENTER))

	# Side-by-side faction territory illustrations
	var art_row := HBoxContainer.new()
	art_row.add_theme_constant_override("separation", 14)
	for pair in [
		["res://assets/ui/territory_septentrionaux.png", "Septentrionaux"],
		["res://assets/ui/territory_tropicaux.png", "Tropicaux"],
	]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tr := TextureRect.new()
		tr.texture = Ui.tex(pair[0])
		tr.custom_minimum_size = Vector2(0, 175)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		col.add_child(tr)
		col.add_child(Ui.label(pair[1], 19, Ui.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		art_row.add_child(col)
	box.add_child(Ui.margin(art_row, 20))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)

	box.add_child(Ui.label("Difficulty", 24, Ui.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	# Solar radiance glow on selected difficulty button!
	var levels := Ui.choice_row(LEVELS, difficulty, func(v): difficulty = v, 26, true)
	for lb in levels.get_children():
		lb.custom_minimum_size = Vector2(0, 78)
	box.add_child(Ui.margin(levels, 28))

	var play := Ui.button("Play", 38, Ui.ACCENT, Ui.BG)
	play.custom_minimum_size = Vector2(0, 88)
	play.pressed.connect(func(): start_pressed.emit(difficulty))
	box.add_child(Ui.margin(play, 48))

	var row_btns := HBoxContainer.new()
	row_btns.add_theme_constant_override("separation", 14)
	var options := Ui.button("Options", 24, Ui.PANEL)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.pressed.connect(func(): options_pressed.emit())
	var lang := Ui.button(I18n.t("Language") + ": " + I18n.native_name(I18n.current), 22, Ui.PANEL)
	lang.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lang.pressed.connect(func(): language_pressed.emit())
	row_btns.add_child(options)
	row_btns.add_child(lang)
	box.add_child(Ui.margin(row_btns, 36))

	box.add_child(Ui.raw_label("GreenCooling v0.5 · Godot 4", 18, Ui.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var bottom := Control.new()
	bottom.custom_minimum_size = Vector2(0, 36)
	box.add_child(bottom)


func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, size.y), Ui.BG)
	draw_rect(Rect2(0, 0, size.x, size.y * 0.42), Color("#1b4d42"))
	draw_circle(Vector2(size.x * 0.5, size.y * 0.14), 140, Color(0.95, 0.72, 0.29, 0.12))
