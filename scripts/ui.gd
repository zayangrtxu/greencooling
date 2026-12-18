class_name Ui
extends RefCounted
## Flat readable palette and widget helpers for GreenCooling v0.5.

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
const OPP_RED := Color("#6e1c22")
const OPP_BORDER := Color("#e0524d")

static var _tex_cache := {}

static func clear_cache() -> void:
	_tex_cache.clear()


static func tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t: Texture2D = load(path)
	_tex_cache[path] = t
	return t


static func box(bg: Color, radius := 16, border := Color(0, 0, 0, 0), border_w := 0, margin := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(border_w)
	if margin > 0:
		s.set_content_margin_all(margin)
	return s


static func solar_box(bg: Color, radius := 18) -> StyleBoxFlat:
	var s := box(bg, radius, Color("#fff2b2"), 4, 10)
	s.shadow_color = Color(1.0, 0.78, 0.22, 0.85)
	s.shadow_size = 18
	return s


static func button(text: String, font_size := 24, bg := PANEL_LIGHT, fg := TEXT) -> Button:
	var b := Button.new()
	b.text = I18n.t(text)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_theme_font_size_override("font_size", font_size)
	for c in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.45))
	b.add_theme_stylebox_override("normal", box(bg, 16, Color(0, 0, 0, 0), 0, 8))
	b.add_theme_stylebox_override("hover", box(bg.lightened(0.08), 16, Color(0, 0, 0, 0), 0, 8))
	b.add_theme_stylebox_override("pressed", box(bg.darkened(0.2), 16, Color(0, 0, 0, 0), 0, 8))
	b.add_theme_stylebox_override("disabled", box(bg.darkened(0.3), 16, Color(0, 0, 0, 0), 0, 8))
	b.custom_minimum_size = Vector2(0, font_size * 2.0)
	return b


static func label(text: String, size := 22, color := TEXT, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = I18n.t(text)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func raw_label(text: String, size := 22, color := TEXT, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func bar(value: float, color: Color, height := 14) -> ProgressBar:
	var b := ProgressBar.new()
	b.min_value = 0.0
	b.max_value = 100.0
	b.value = value
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_stylebox_override("background", box(Color(0, 0, 0, 0.38), 6))
	b.add_theme_stylebox_override("fill", box(color, 6))
	return b


static func margin(child: Control, px: int) -> MarginContainer:
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, px)
	m.add_child(child)
	return m


static func monkey_badge(tip_text: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color("#2b4d3e"), 12, ACCENT, 2, 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var icon := TextureRect.new()
	icon.texture = tex("res://assets/icons/monkey_tip.png")
	icon.custom_minimum_size = Vector2(36, 36)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var l := raw_label(I18n.t("Monkey tip: %s") % I18n.t(tip_text), 17, ACCENT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	p.add_child(row)
	return p


## Exclusive choice row with optional solar radiance glow on the selected button.
static func choice_row(options: Array, selected: Variant, on_change: Callable, font_size := 26, solar_glow := false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var buttons: Array = []
	for o in options:
		var b := button(o[0], font_size, PANEL)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("value", o[1])
		if solar_glow:
			var halo := TextureRect.new()
			halo.name = "SolarHalo"
			halo.texture = tex("res://assets/ui/solar_radiance.png")
			halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			halo.stretch_mode = TextureRect.STRETCH_SCALE
			halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
			halo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			halo.modulate = Color(1, 1, 1, 0.42)
			halo.visible = false
			b.add_child(halo)
			b.move_child(halo, 0)
		row.add_child(b)
		buttons.append(b)
	var refresh := func(sel: Variant) -> void:
		for b in buttons:
			var on: bool = b.get_meta("value") == sel
			var bg := ACCENT if on else PANEL
			var fg := BG if on else TEXT
			var style := solar_box(bg, 18) if (on and solar_glow) else box(bg, 18, Color(0, 0, 0, 0), 0, 10)
			for st in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(st, style)
			for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
				b.add_theme_color_override(c, fg)
			var halo: Node = b.get_node_or_null("SolarHalo")
			if halo != null:
				halo.visible = on
	for b in buttons:
		b.pressed.connect(func():
			var v: Variant = b.get_meta("value")
			refresh.call(v)
			on_change.call(v))
	refresh.call(selected)
	return row
