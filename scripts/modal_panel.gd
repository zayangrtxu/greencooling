class_name ModalPanel
extends Control
## Responsive scrollable modal dialog that NEVER overflows portrait screens.

signal closed

var content: VBoxContainer
var scroll: ScrollContainer
var dismiss_on_outside := true


func _init(top := 80, bottom := 80) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.68)
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Ui.box(Ui.PANEL, 22, Ui.ACCENT, 3))
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 18
	panel.offset_right = -18
	panel.offset_top = top
	panel.offset_bottom = -bottom
	scroll = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	panel.add_child(Ui.margin(scroll, 14))
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func clear() -> void:
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	scroll.scroll_vertical = 0


func add_title(text: String, color := Ui.ACCENT) -> void:
	content.add_child(Ui.label(text, 28, color))


func close() -> void:
	closed.emit()
	queue_free()


func _on_dim_input(event: InputEvent) -> void:
	if dismiss_on_outside and event is InputEventMouseButton and event.pressed:
		close()
