class_name SetupScreen
extends Control
## Choix du camp, du mode (Libre / Fixe), de la difficulté et des indices débutant.

signal confirmed(faction: String, mode: String, hard: bool, beginner: bool)
signal back

const FACTION_TEXT := {
	"tropicaux": "Croissance verte : reverdir le Sahara, boucler le phosphore, rendre les territoires autonomes en eau et en nourriture.",
	"septentrionaux": "Sobriété : libérer du temps de travail, réparer plutôt que jeter, nourrir l'art et le vélo-tourisme.",
}
const MODE_TEXT := {
	"libre": "Libre : vous pouvez changer de camp en cours de partie, l'IA prend le relais de l'autre camp.",
	"fixe": "Fixe : vous gardez votre camp jusqu'au bout.",
}

var choice := {"faction": "tropicaux", "mode": "libre", "hard": false, "beginner": true}
var description: Label


func _ready() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 14)
	box.add_child(Ui.margin(inner, 36))
	inner.add_child(Ui.label("Nouvelle partie", 52, Ui.ACCENT))
	inner.add_child(Ui.label("Votre camp", 28, Ui.MUTED))
	inner.add_child(_toggle_row("faction", [["Tropicaux", "tropicaux"], ["Septentrionaux", "septentrionaux"]]))
	inner.add_child(Ui.label("Mode de jeu", 28, Ui.MUTED))
	inner.add_child(_toggle_row("mode", [["Libre", "libre"], ["Fixe", "fixe"]]))
	inner.add_child(Ui.label("Difficulté", 28, Ui.MUTED))
	inner.add_child(_toggle_row("hard", [["Normale", false], ["Difficile", true]]))
	inner.add_child(Ui.label("Indices débutant", 28, Ui.MUTED))
	inner.add_child(_toggle_row("beginner", [["Oui", true], ["Non", false]]))
	description = Ui.label("", 24, Ui.TEXT)
	description.custom_minimum_size = Vector2(0, 170)
	inner.add_child(description)
	var go := Ui.button("Commencer", 38, Ui.ACCENT, Ui.BG)
	go.pressed.connect(func(): confirmed.emit(choice["faction"], choice["mode"], choice["hard"], choice["beginner"]))
	inner.add_child(go)
	var back_button := Ui.button("Retour", 28, Ui.PANEL)
	back_button.pressed.connect(func(): back.emit())
	inner.add_child(back_button)
	_update_description()


func _toggle_row(key: String, options: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var group := ButtonGroup.new()
	for o in options:
		var b := Ui.button(o[0], 28, Ui.PANEL)
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var on := Ui.box(Ui.ACCENT, 18, Color(0, 0, 0, 0), 0, 10)
		b.add_theme_stylebox_override("pressed", on)
		b.add_theme_stylebox_override("hover_pressed", on)
		b.add_theme_color_override("font_pressed_color", Ui.BG)
		b.add_theme_color_override("font_hover_pressed_color", Ui.BG)
		b.button_pressed = (o[1] == choice[key])
		var value: Variant = o[1]
		b.pressed.connect(func():
			choice[key] = value
			_update_description())
		row.add_child(b)
	return row


func _update_description() -> void:
	if description:
		description.text = "%s\n\n%s" % [FACTION_TEXT[choice["faction"]], MODE_TEXT[choice["mode"]]]
