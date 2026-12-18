class_name ModalPanel
extends Control
## Responsive scrollable modal dialog with reliable Android touch drag-scrolling (glisser/défiler).

signal closed

var content: VBoxContainer
var scroll: ScrollContainer
var dismiss_on_outside := true

var _dragging := false
var _drag_moved := 0.0
var _last_y := 0.0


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
	scroll.follow_focus = false
	panel.add_child(Ui.margin(scroll, 14))
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _input(event: InputEvent) -> void:
	if not visible or scroll == null:
		return
	var rect := scroll.get_global_rect()
	if event is InputEventScreenTouch:
		if event.pressed and rect.has_point(event.position):
			_dragging = true
			_drag_moved = 0.0
			_last_y = event.position.y
		elif not event.pressed:
			_dragging = false
	elif event is InputEventScreenDrag and _dragging:
		var dy: float = event.position.y - _last_y
		_last_y = event.position.y
		_drag_moved += absf(dy)
		scroll.scroll_vertical = maxi(0, scroll.scroll_vertical - int(round(dy)))
		if _drag_moved > 12.0:
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and rect.has_point(event.position):
			_dragging = true
			_drag_moved = 0.0
			_last_y = event.position.y
		elif not event.pressed:
			var was_drag := _drag_moved > 14.0
			_dragging = false
			_drag_moved = 0.0
			if was_drag:
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		var dy: float = event.position.y - _last_y
		_last_y = event.position.y
		_drag_moved += absf(dy)
		if _drag_moved > 6.0:
			scroll.scroll_vertical = maxi(0, scroll.scroll_vertical - int(round(dy)))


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
	if not dismiss_on_outside:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		close()
