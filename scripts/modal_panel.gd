class_name ModalPanel
extends Control
## Fenêtre modale générique : fond assombri + carte défilante. Base des popups du jeu.

signal closed

var content: VBoxContainer
var dismiss_on_outside := true


func _init(top := 140, bottom := 140) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Ui.box(Ui.PANEL, 26, Ui.ACCENT, 3))
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 24
	panel.offset_right = -24
	panel.offset_top = top
	panel.offset_bottom = -bottom
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(Ui.margin(scroll, 20))
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func clear() -> void:
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()


func add_title(text: String, color := Ui.ACCENT) -> void:
	content.add_child(Ui.label(text, 34, color))


func close() -> void:
	closed.emit()
	queue_free()


func _on_dim_input(event: InputEvent) -> void:
	if dismiss_on_outside and event is InputEventMouseButton and event.pressed:
		close()
