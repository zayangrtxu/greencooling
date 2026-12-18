class_name TwinStickHud
extends Control
## Mobile Android 10 Twin-Stick HUD + Gamepad/Keyboard support:
## - Bottom-right virtual joystick: variable-speed movement in all directions
## - Bottom-left virtual pad: turret aim/fire, weapon/tool, helicopter altitude, plane pitch, excavator dig
## - Top bar: Exit 3D (<-), plot/weather/season/temp, HP & Stamina bars, Radio tuner, Left-panel build toggle

signal exit_3d_pressed
signal exit_simulator_pressed
signal build_panel_toggled
signal action_button_pressed
signal radio_next_pressed
signal radio_toggle_pressed

var move_vec := Vector2.ZERO
var action_vec := Vector2.ZERO
var fire_pressed := false

var _left_touch_id := -1
var _right_touch_id := -1
var _left_center := Vector2.ZERO
var _right_center := Vector2.ZERO
var _left_knob := Vector2.ZERO
var _right_knob := Vector2.ZERO
const PAD_RADIUS := 70.0

var info_label: Label
var sim_label: Label
var radio_label: Label
var hp_bar: ProgressBar
var stamina_bar: ProgressBar
var exit_sim_btn: Button
var action_btn: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_top_hud()


func _build_top_hud() -> void:
	var top_bg := PanelContainer.new()
	top_bg.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bg.add_theme_stylebox_override("panel", Ui.box(Color(0.05, 0.11, 0.10, 0.80), 0, Color(1, 1, 1, 0.12), 0, 8))
	add_child(top_bg)

	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top_bg.add_child(top)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	var back_btn := Ui.button("← 2D", 20, Ui.ACCENT, Ui.BG)
	back_btn.custom_minimum_size = Vector2(108, 56)
	back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back_btn.pressed.connect(func(): exit_3d_pressed.emit())
	row1.add_child(back_btn)

	info_label = Ui.raw_label("", 16, Ui.TEXT)
	info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row1.add_child(info_label)

	var build_btn := Ui.button("Build", 19, Ui.PANEL_LIGHT)
	build_btn.custom_minimum_size = Vector2(118, 56)
	build_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	build_btn.pressed.connect(func(): build_panel_toggled.emit())
	row1.add_child(build_btn)
	top.add_child(row1)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	var hp_box := VBoxContainer.new()
	hp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var hp_lbl := Ui.raw_label(I18n.t("Health"), 15, Ui.GOOD)
	hp_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	hp_box.add_child(hp_lbl)
	hp_bar = Ui.bar(100.0, Ui.GOOD, 12)
	hp_box.add_child(hp_bar)
	row2.add_child(hp_box)

	var st_box := VBoxContainer.new()
	st_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var st_lbl := Ui.raw_label(I18n.t("Stamina"), 15, Ui.BLUE)
	st_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	st_box.add_child(st_lbl)
	stamina_bar = Ui.bar(100.0, Ui.BLUE, 12)
	st_box.add_child(stamina_bar)
	row2.add_child(st_box)

	sim_label = Ui.raw_label(I18n.t("Pedestrian"), 16, Ui.SAND)
	sim_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	sim_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row2.add_child(sim_label)

	exit_sim_btn = Ui.button("Exit Sim", 17, Ui.BAD.darkened(0.15))
	exit_sim_btn.custom_minimum_size = Vector2(128, 52)
	exit_sim_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	exit_sim_btn.visible = false
	exit_sim_btn.pressed.connect(func(): exit_simulator_pressed.emit())
	row2.add_child(exit_sim_btn)
	top.add_child(row2)

	# Radio bar
	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 8)
	var r_tog := Ui.button("FM", 16, Ui.PANEL_LIGHT)
	r_tog.custom_minimum_size = Vector2(68, 48)
	r_tog.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r_tog.pressed.connect(func(): radio_toggle_pressed.emit())
	row3.add_child(r_tog)
	var r_next := Ui.button(">>", 16, Ui.PANEL_LIGHT)
	r_next.custom_minimum_size = Vector2(64, 48)
	r_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r_next.pressed.connect(func(): radio_next_pressed.emit())
	row3.add_child(r_next)
	radio_label = Ui.raw_label("88.5 FM · Oasis Acoustic", 15, Ui.ACCENT)
	radio_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	radio_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row3.add_child(radio_label)
	top.add_child(row3)

	# Action trigger button above left pad
	action_btn = Ui.button("ACT / FIRE", 18, Ui.WARN, Ui.BG)
	action_btn.custom_minimum_size = Vector2(152, 58)
	action_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	action_btn.position = Vector2(24, -252)
	action_btn.pressed.connect(func(): action_button_pressed.emit())
	add_child(action_btn)


func set_status(info_txt: String, sim_txt: String, in_sim: bool, hp: float, stam: float, act_label: String) -> void:
	if info_label != null:
		info_label.text = info_txt
	if sim_label != null:
		sim_label.text = sim_txt
	if exit_sim_btn != null:
		exit_sim_btn.visible = in_sim
	if hp_bar != null:
		hp_bar.value = hp
	if stamina_bar != null:
		stamina_bar.value = stam
	if action_btn != null:
		action_btn.text = act_label


func set_radio_text(txt: String) -> void:
	if radio_label != null:
		radio_label.text = txt


func _process(_delta: float) -> void:
	_left_center = Vector2(106.0, size.y - 112.0)
	_right_center = Vector2(size.x - 106.0, size.y - 112.0)
	if action_btn != null:
		action_btn.position = Vector2(24.0, size.y - 262.0)
	# Keyboard & Gamepad polling (Android gamepad + desktop keyboard/mouse support)
	var kb_move := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		kb_move.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		kb_move.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		kb_move.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		kb_move.x += 1.0
	var joy_move := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if joy_move.length() < 0.18:
		joy_move = Vector2.ZERO
	if _right_touch_id < 0:
		move_vec = (kb_move + joy_move).limit_length(1.0)

	var kb_act := Vector2.ZERO
	if Input.is_key_pressed(KEY_Q):
		kb_act.y -= 1.0
	if Input.is_key_pressed(KEY_E):
		kb_act.y += 1.0
	var joy_act := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if joy_act.length() < 0.18:
		joy_act = Vector2.ZERO
	if _left_touch_id < 0:
		action_vec = (kb_act + joy_act).limit_length(1.0)
	fire_pressed = Input.is_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var pos: Vector2 = event.position
		if event.pressed:
			if pos.distance_to(_right_center) <= PAD_RADIUS * 1.45 and _right_touch_id < 0:
				_right_touch_id = event.index
				_update_right(pos)
				accept_event()
			elif pos.distance_to(_left_center) <= PAD_RADIUS * 1.45 and _left_touch_id < 0:
				_left_touch_id = event.index
				_update_left(pos)
				accept_event()
		else:
			if event.index == _right_touch_id:
				_right_touch_id = -1
				move_vec = Vector2.ZERO
				_right_knob = Vector2.ZERO
				accept_event()
			elif event.index == _left_touch_id:
				_left_touch_id = -1
				action_vec = Vector2.ZERO
				_left_knob = Vector2.ZERO
				accept_event()
	elif event is InputEventScreenDrag:
		if event.index == _right_touch_id:
			_update_right(event.position)
			accept_event()
		elif event.index == _left_touch_id:
			_update_left(event.position)
			accept_event()


func _update_right(pos: Vector2) -> void:
	var v := (pos - _right_center).limit_length(PAD_RADIUS)
	_right_knob = v
	move_vec = v / PAD_RADIUS


func _update_left(pos: Vector2) -> void:
	var v := (pos - _left_center).limit_length(PAD_RADIUS)
	_left_knob = v
	action_vec = v / PAD_RADIUS


func _draw() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	var font := ThemeDB.fallback_font
	# Bottom-left action pad (aim/fire/altitude/pitch/tool)
	draw_circle(_left_center, PAD_RADIUS, Color(0.10, 0.14, 0.18, 0.56))
	draw_arc(_left_center, PAD_RADIUS, 0.0, TAU, 28, Color(Ui.WARN, 0.88), 3.0)
	draw_circle(_left_center + _left_knob, 26.0, Color(Ui.WARN, 0.85))
	draw_string(font, _left_center + Vector2(-56, PAD_RADIUS + 20), "AIM / ALT", HORIZONTAL_ALIGNMENT_CENTER, 112, 15, Ui.TEXT)

	# Bottom-right movement pad (variable-speed movement in all directions)
	draw_circle(_right_center, PAD_RADIUS, Color(0.10, 0.16, 0.14, 0.56))
	draw_arc(_right_center, PAD_RADIUS, 0.0, TAU, 28, Color(Ui.ACCENT, 0.88), 3.0)
	draw_circle(_right_center + _right_knob, 26.0, Color(Ui.ACCENT, 0.88))
	draw_string(font, _right_center + Vector2(-56, PAD_RADIUS + 20), "MOVE", HORIZONTAL_ALIGNMENT_CENTER, 112, 15, Ui.TEXT)
