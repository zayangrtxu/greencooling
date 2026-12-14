class_name Ui
extends RefCounted
## Palette plate et fabriques de widgets, pour garder les écrans lisibles.

const BG := Color("#0f2a24")
const PANEL := Color("#17433b")
const PANEL_LIGHT := Color("#215a4f")
const ACCENT := Color("#f2b84b")
const TEXT := Color("#f4efe1")
const MUTED := Color("#a9c2b8")
const PINK := Color("#e8789a")
const BLUE := Color("#4aa3df")
const SAND := Color("#d9c38f")
const GOOD := Color("#5fbf6a")
const WARN := Color("#f0a030")
const BAD := Color("#e0524d")


static func box(bg: Color, radius := 18, border := Color(0, 0, 0, 0), border_w := 0, margin := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(border_w)
	if margin > 0:
		s.set_content_margin_all(margin)
	return s


static func button(text: String, font_size := 28, bg := PANEL_LIGHT, fg := TEXT) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	for c in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.45))
	b.add_theme_stylebox_override("normal", box(bg, 18, Color(0, 0, 0, 0), 0, 10))
	b.add_theme_stylebox_override("hover", box(bg.lightened(0.08), 18, Color(0, 0, 0, 0), 0, 10))
	b.add_theme_stylebox_override("pressed", box(bg.darkened(0.2), 18, Color(0, 0, 0, 0), 0, 10))
	b.add_theme_stylebox_override("disabled", box(bg.darkened(0.3), 18, Color(0, 0, 0, 0), 0, 10))
	b.custom_minimum_size = Vector2(0, font_size * 2.0)
	return b


static func label(text: String, size := 26, color := TEXT, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func bar(value: float, color: Color, height := 16) -> ProgressBar:
	var b := ProgressBar.new()
	b.min_value = 0.0
	b.max_value = 100.0
	b.value = value
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_stylebox_override("background", box(Color(0, 0, 0, 0.35), 8))
	b.add_theme_stylebox_override("fill", box(color, 8))
	return b


static func margin(child: Control, px: int) -> MarginContainer:
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, px)
	m.add_child(child)
	return m


static func level_color(level: int) -> Color:
	return [GOOD, WARN, BAD][clampi(level, 0, 2)]


## Rangée de boutons à choix unique et exclusif (aucun double état possible).
static func choice_row(options: Array, selected: Variant, on_change: Callable, font_size := 28) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var buttons: Array = []
	for o in options:
		var b := button(o[0], font_size, PANEL)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("value", o[1])
		row.add_child(b)
		buttons.append(b)
	var refresh := func(sel: Variant) -> void:
		for b in buttons:
			var on: bool = b.get_meta("value") == sel
			var bg := ACCENT if on else PANEL
			var fg := BG if on else TEXT
			for st in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(st, box(bg, 18, Color(0, 0, 0, 0), 0, 10))
			for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
				b.add_theme_color_override(c, fg)
	for b in buttons:
		b.pressed.connect(func():
			var v: Variant = b.get_meta("value")
			refresh.call(v)
			on_change.call(v))
	refresh.call(selected)
	return row
