class_name BotIcon
extends Button
## Pastille ronde d'un bot (colonne de gauche), dessinée sans image.

var bot: Dictionary


func _init(b: Dictionary) -> void:
	bot = b
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(96, 124)
	tooltip_text = b["name"]


func _draw() -> void:
	var font := get_theme_default_font()
	var center := Vector2(size.x / 2.0, 38)
	draw_circle(center, 31, Color(bot["color"]))
	draw_arc(center, 31, 0.0, TAU, 32, Ui.TEXT, 2.5)
	draw_string(font, Vector2(0, 50), bot["glyph"], HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, Color.WHITE)
	draw_multiline_string(font, Vector2(2, 92), I18n.t(bot["name"]), HORIZONTAL_ALIGNMENT_CENTER, size.x - 4, 15, 3, Ui.TEXT)
