class_name BotIcon
extends Button
## Scroll-friendly character icon button for the left column (clean name, NO 'RG' prefix).

var rg_data: Dictionary


func _init(rg: Dictionary) -> void:
	rg_data = rg
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(78, 78)
	var col := Color(rg.get("color", "#215a4f"))
	add_theme_stylebox_override("normal", Ui.box(col.darkened(0.25), 16, col.lightened(0.25), 2, 4))
	add_theme_stylebox_override("hover", Ui.box(col, 16, Ui.ACCENT, 2, 4))
	add_theme_stylebox_override("pressed", Ui.box(col.darkened(0.4), 16, Ui.ACCENT, 3, 4))
	var icon_tex := Ui.tex(String(rg.get("icon", "")))
	if icon_tex != null:
		icon = icon_tex
		expand_icon = true
		icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		text = String(rg.get("glyph", "•"))
		add_theme_font_size_override("font_size", 28)
		add_theme_color_override("font_color", Ui.TEXT)
	tooltip_text = I18n.t(String(rg.get("name", "")))
