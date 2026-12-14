class_name LanguagePanel
extends ModalPanel
## Sélecteur de langue (noms natifs).

signal chosen(code: String)


func _init() -> void:
	super(130, 130)
	add_title("Language")
	for l in I18n.LANGS:
		var selected: bool = l[0] == I18n.current
		var b := Ui.button(l[1], 30, Ui.ACCENT if selected else Ui.PANEL_LIGHT, Ui.BG if selected else Ui.TEXT)
		var code: String = l[0]
		b.pressed.connect(func(): chosen.emit(code))
		content.add_child(b)
	var close_button := Ui.button("Close", 26, Ui.PANEL)
	close_button.pressed.connect(close)
	content.add_child(close_button)
