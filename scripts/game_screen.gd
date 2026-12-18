class_name GameScreen
extends Control
## Main real-time gameplay screen (v0.6):
## - Compact HORIZONTAL top bar with faction, CHX/CSX, horizontal date/time + Sun/Moon icon, and live ALERTS toggle
## - 10 player gauges (5 strategic on top + 5 economic/social below)
## - Scrollable left column of 10 faction-specific characters (clean names, NO 'RG' prefix) with touch drag-scroll
## - 3-layer detailed MapView + layer breadcrumb / Up button
## - Red Opponent Panel with opponent's 5 strategic gauges

signal finished(won: bool)
signal quit_to_menu
signal load_requested
signal language_changed(code: String)

const ECO_GAUGES := [
	["impots", "Taxes", Ui.WARN],
	["ordre", "Public order", Ui.BLUE],
	["rebellion", "Rebellion", Ui.BAD],
	["guerre", "War risk", Ui.BAD],
	["capitaux", "Capital", Ui.GOOD],
]

var state: GameState
var music: Music
var map: MapView
var hud_title: Label
var hud_currency: Label
var hud_clock: Label
var hud_sun_moon: TextureRect
var alerts_btn: Button
var layer_label: Label
var up_btn: Button
var journal_label: Label
var strat_bars := {}
var eco_bars := {}
var opp_bars := {}
var opp_title: Label
var strat_row: HBoxContainer
var opp_gauges_row: HBoxContainer
var rg_scroll: ScrollContainer
var rg_box: VBoxContainer
var notes_btn: Button
var hud_season_temp: Label
var world_3d: World3DView = null
var _report_queue: Array = []
var _report_open := false
var _hud_accum := 0.0
var _rg_dragging := false
var _rg_last_y := 0.0
var _built_faction := ""


func _init(game: GameState, player: Music = null) -> void:
	state = game
	music = player


func _ready() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 3)
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	root.add_child(_build_top_bar())
	root.add_child(_build_player_10_gauges())

	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 4)
	root.add_child(mid)

	mid.add_child(_build_rg_column())

	var map_col := VBoxContainer.new()
	map_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_col.add_theme_constant_override("separation", 3)
	mid.add_child(map_col)

	map_col.add_child(_build_layer_bar())

	map = MapView.new(state)
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.terminal_tapped.connect(_on_terminal_tapped)
	map.layer_changed.connect(_on_layer_changed)
	map_col.add_child(map)

	journal_label = Ui.raw_label("", 16, Ui.MUTED)
	journal_label.custom_minimum_size = Vector2(0, 34)
	root.add_child(Ui.margin(journal_label, 4))

	root.add_child(_build_bottom_panel())

	_rebuild_faction_widgets()
	_refresh()


func _input(event: InputEvent) -> void:
	# Smooth touch drag-scroll for the left character ScrollContainer
	if rg_scroll == null or not rg_scroll.is_visible_in_tree():
		return
	var r := rg_scroll.get_global_rect()
	if event is InputEventScreenTouch:
		if event.pressed and r.has_point(event.position):
			_rg_dragging = true
			_rg_last_y = event.position.y
		elif not event.pressed:
			_rg_dragging = false
	elif event is InputEventScreenDrag and _rg_dragging:
		var dy: float = event.position.y - _rg_last_y
		_rg_last_y = event.position.y
		rg_scroll.scroll_vertical = maxi(0, rg_scroll.scroll_vertical - int(round(dy)))


func _process(delta: float) -> void:
	if state.finished:
		return
	var ev := state.tick(delta)
	for a in ev["anims"]:
		if a["faction"] == state.player_faction:
			map.spawn_anim(a["kind"], a["primary_id"])
	for m in ev["migrations"]:
		map.spawn_migration(m["from"], m["to"], int(m["count"]), String(m.get("cause", "")), String(m.get("consequence", "")))
	if not ev["reports"].is_empty():
		_report_queue.append_array(ev["reports"])
		if not _report_open:
			_next_report()
	if state.finished:
		finished.emit(state.won)
		return
	_hud_accum += delta
	if _hud_accum >= 0.30 or not ev["completed"].is_empty():
		_hud_accum = 0.0
		_refresh()


# ---------------------------------------------------------------- Construction

func _build_top_bar() -> Control:
	# Compact horizontal bar (date, time, sun/moon icon horizontal!) to maximize primary map area
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 2)

	var top_strip := HBoxContainer.new()
	top_strip.add_theme_constant_override("separation", 8)
	hud_title = Ui.raw_label("", 19, Ui.ACCENT)
	hud_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_strip.add_child(hud_title)

	# Horizontal Sun/Moon + Date + Time strip
	var clock_row := HBoxContainer.new()
	clock_row.add_theme_constant_override("separation", 5)
	clock_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud_sun_moon = TextureRect.new()
	hud_sun_moon.custom_minimum_size = Vector2(22, 22)
	hud_sun_moon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hud_sun_moon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hud_clock = Ui.raw_label("", 16, Ui.SAND)
	hud_clock.autowrap_mode = TextServer.AUTOWRAP_OFF
	clock_row.add_child(hud_sun_moon)
	clock_row.add_child(hud_clock)
	top_strip.add_child(clock_row)

	alerts_btn = Ui.button("ALERTS", 18, Ui.BAD.darkened(0.22))
	alerts_btn.custom_minimum_size = Vector2(126, 54)
	alerts_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	alerts_btn.pressed.connect(_toggle_alerts)
	top_strip.add_child(alerts_btn)
	outer.add_child(top_strip)

	var sub_strip := HBoxContainer.new()
	sub_strip.add_theme_constant_override("separation", 8)
	hud_currency = Ui.raw_label("", 16, Ui.TEXT)
	hud_currency.autowrap_mode = TextServer.AUTOWRAP_OFF
	hud_currency.clip_text = true
	hud_currency.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_strip.add_child(hud_currency)
	hud_season_temp = Ui.raw_label("", 15, Ui.SAND)
	hud_season_temp.autowrap_mode = TextServer.AUTOWRAP_OFF
	hud_season_temp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sub_strip.add_child(hud_season_temp)
	outer.add_child(sub_strip)
	return Ui.margin(outer, 5)


func _build_player_10_gauges() -> Control:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 3)
	strat_row = HBoxContainer.new()
	strat_row.add_theme_constant_override("separation", 6)
	wrap.add_child(strat_row)

	var eco_row := HBoxContainer.new()
	eco_row.add_theme_constant_override("separation", 6)
	for g in ECO_GAUGES:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var gl := Ui.label(g[1], 14, Ui.MUTED)
		gl.autowrap_mode = TextServer.AUTOWRAP_OFF
		gl.clip_text = true
		v.add_child(gl)
		var bar := Ui.bar(50.0, g[2], 10)
		v.add_child(bar)
		eco_bars[g[0]] = bar
		eco_row.add_child(v)
	wrap.add_child(eco_row)
	return Ui.margin(wrap, 4)


func _build_rg_column() -> Control:
	rg_scroll = ScrollContainer.new()
	rg_scroll.custom_minimum_size = Vector2(92, 0)
	rg_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rg_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rg_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	rg_box = VBoxContainer.new()
	rg_box.mouse_filter = Control.MOUSE_FILTER_PASS
	rg_box.add_theme_constant_override("separation", 6)
	rg_scroll.add_child(rg_box)
	return rg_scroll


func _build_layer_bar() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	layer_label = Ui.label("Region Map", 16, Ui.SAND)
	layer_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up_btn = Ui.button("↑ Up a layer", 17, Ui.PANEL_LIGHT)
	up_btn.custom_minimum_size = Vector2(168, 52)
	up_btn.visible = false
	up_btn.pressed.connect(func(): map.go_up_layer())
	row.add_child(layer_label)
	row.add_child(up_btn)
	return row


func _build_bottom_panel() -> Control:
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 5)

	var opp_panel := PanelContainer.new()
	opp_panel.add_theme_stylebox_override("panel", Ui.box(Ui.OPP_RED, 14, Ui.OPP_BORDER, 2, 6))
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 3)
	opp_title = Ui.raw_label("", 16, Color("#ffd8d8"))
	ov.add_child(opp_title)
	opp_gauges_row = HBoxContainer.new()
	opp_gauges_row.add_theme_constant_override("separation", 6)
	ov.add_child(opp_gauges_row)
	opp_panel.add_child(ov)
	outer.add_child(opp_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	notes_btn = Ui.button("", 20, Ui.PANEL_LIGHT)
	notes_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes_btn.custom_minimum_size = Vector2(0, 60)
	notes_btn.pressed.connect(_show_notes)
	row.add_child(notes_btn)
	if state.mode == "libre":
		var swap := Ui.button("Switch faction", 20, Ui.PANEL_LIGHT)
		swap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		swap.custom_minimum_size = Vector2(0, 60)
		swap.pressed.connect(_on_switch)
		row.add_child(swap)
	var options := Ui.button("Options", 20, Ui.PANEL_LIGHT)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.custom_minimum_size = Vector2(0, 60)
	options.pressed.connect(_show_options)
	row.add_child(options)
	outer.add_child(row)
	return Ui.margin(outer, 5)


func _rebuild_faction_widgets() -> void:
	var f := state.player_faction
	_built_faction = f
	var opp := GameState.opposite(f)

	for c in strat_row.get_children():
		strat_row.remove_child(c)
		c.queue_free()
	strat_bars.clear()
	for k in GameState.STRATEGIC_KEYS[f]:
		var meta: Dictionary = GameState.STRATEGIC_META[k]
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sl := Ui.label(meta["label"], 14, Ui.ACCENT)
		sl.autowrap_mode = TextServer.AUTOWRAP_OFF
		sl.clip_text = true
		v.add_child(sl)
		var bar := Ui.bar(float(state.strategic[f][k]), Color(meta["color"]), 10)
		v.add_child(bar)
		strat_bars[k] = bar
		strat_row.add_child(v)

	for c in opp_gauges_row.get_children():
		opp_gauges_row.remove_child(c)
		c.queue_free()
	opp_bars.clear()
	var opp_name := I18n.t("Northern Lands (Septentrionaux)") if opp == "septentrionaux" else I18n.t("Southern Lands (Tropicaux)")
	opp_title.text = I18n.t("Opponent camp: %s") % opp_name
	for k in GameState.STRATEGIC_KEYS[opp]:
		var meta: Dictionary = GameState.STRATEGIC_META[k]
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ol := Ui.label(meta["label"], 14, Color("#ffe3e3"))
		ol.autowrap_mode = TextServer.AUTOWRAP_OFF
		ol.clip_text = true
		v.add_child(ol)
		var bar := Ui.bar(float(state.strategic[opp][k]), Color(meta["color"]), 10)
		v.add_child(bar)
		opp_bars[k] = bar
		opp_gauges_row.add_child(v)

	for c in rg_box.get_children():
		rg_box.remove_child(c)
		c.queue_free()
	for rg in state.rgs_for(f):
		var icon := BotIcon.new(rg)
		icon.pressed.connect(_on_rg_pressed.bind(rg))
		rg_box.add_child(icon)


func _refresh() -> void:
	var f := state.player_faction
	if _built_faction != f:
		_rebuild_faction_widgets()
	var opp := GameState.opposite(f)
	hud_title.text = I18n.t("Tropicaux · southern lands") if f == "tropicaux" else I18n.t("Septentrionaux · northern lands")
	var cur_val := int(state.currency[f])
	var extra := ""
	if f == "tropicaux":
		extra = " · %s" % state.water_stage_label()
	hud_currency.text = "%d %s · %s%s" % [cur_val, GameState.currency_code(f), I18n.t("Level %d · %s") % [state.level(), state.difficulty_label()], extra]
	hud_clock.text = state.clock_text()
	if hud_season_temp != null:
		hud_season_temp.text = "%s · %.0f°C · %s" % [state.season_name(), state.temperature_c(), state.weather_label()]
	hud_sun_moon.texture = Ui.tex("res://assets/icons/sun.png" if state.is_daytime() else "res://assets/icons/moon.png")

	for k in strat_bars:
		strat_bars[k].value = float(state.strategic[f][k])
	for k in eco_bars:
		eco_bars[k].value = float(state.gauges[f][k])
	for k in opp_bars:
		opp_bars[k].value = float(state.strategic[opp][k])

	notes_btn.text = I18n.t("Notes (%d)") % state.unlocked_notes
	journal_label.text = "\n".join(state.journal.slice(-2))
	map.queue_redraw()


# ---------------------------------------------------------------- Live Real-Time ALERTS Overlay (NO popup!)

func _toggle_alerts() -> void:
	map.alert_mode = not map.alert_mode
	alerts_btn.text = I18n.t("ALERTS ON") if map.alert_mode else I18n.t("ALERTS")
	var bg := Ui.BAD if map.alert_mode else Ui.BAD.darkened(0.22)
	alerts_btn.add_theme_stylebox_override("normal", Ui.box(bg, 14, Ui.ACCENT if map.alert_mode else Color(0, 0, 0, 0), 2 if map.alert_mode else 0, 6))
	if map.alert_mode:
		state._log(I18n.t("Live HP & strategic overlay active"))
	_refresh()


# ---------------------------------------------------------------- Interactions

func _on_layer_changed(new_layer: int, title: String) -> void:
	layer_label.text = title
	up_btn.visible = (new_layer > MapView.LAYER_PRIMARY)


func _on_terminal_tapped(terminal: Dictionary) -> void:
	if state.selected_action_3d != "":
		var res := state.place_action_3d(terminal, state.selected_action_3d)
		state.selected_action_3d = ""
		if not bool(res.get("ok", false)):
			state._log(I18n.t(String(res.get("reason", "Cannot place"))))
		_refresh()
		return
	if map.alert_mode:
		var popup := PlotPopup.new(state, terminal)
		popup.state_changed.connect(_refresh)
		popup.anim_triggered.connect(func(kind: String, pid: String): map.spawn_anim(kind, pid))
		popup.closed.connect(_refresh)
		add_child(popup)
		return
	# Touching a Level 3 plot with NO selected action projects the player instantly into 3D!
	var idx := map.current_indices()
	enter_3d_world(int(idx["primary_idx"]), int(idx["sub_idx"]), int(terminal.get("term_idx", 0)))


func enter_3d_world(pi: int, si: int, ti: int) -> void:
	if world_3d != null and is_instance_valid(world_3d):
		world_3d.queue_free()
	world_3d = World3DView.new(state, pi, si, ti)
	world_3d.exit_3d_requested.connect(exit_3d_world)
	world_3d.build_menu_requested.connect(_open_3d_build_picker)
	world_3d.state_updated.connect(_refresh)
	add_child(world_3d)


func exit_3d_world() -> void:
	if world_3d != null and is_instance_valid(world_3d):
		world_3d.queue_free()
		world_3d = null
	state.player_3d["active"] = false
	_refresh()


func _open_3d_build_picker() -> void:
	var rgs := state.rgs_for(state.player_faction)
	if rgs.is_empty():
		return
	var m := ModalPanel.new(70, 70)
	m.add_title("3D Infrastructures & Vehicles", Ui.ACCENT)
	for rg in rgs:
		var btn := Ui.button(I18n.t(rg["name"]), 20, Color(rg["color"]).darkened(0.25))
		btn.custom_minimum_size = Vector2(0, 56)
		btn.pressed.connect(func():
			m.close()
			_on_rg_pressed(rg))
		m.content.add_child(btn)
	var close_btn := Ui.button("Close", 20, Ui.PANEL_LIGHT)
	close_btn.custom_minimum_size = Vector2(0, 56)
	close_btn.pressed.connect(m.close)
	m.content.add_child(close_btn)
	add_child(m)


func _on_rg_pressed(rg: Dictionary) -> void:
	var m := ModalPanel.new(70, 70)
	m.add_title(rg["name"], Color(rg["color"]).lightened(0.2))
	m.content.add_child(Ui.label(rg["desc"], 18, Ui.TEXT))
	var code := GameState.currency_code(rg["faction"])

	var items_3d := state.items_3d_for_rg(rg["id"], rg["faction"])
	if not items_3d.is_empty():
		m.content.add_child(Ui.label("3D Infrastructures & Vehicles", 20, Ui.ACCENT))
		for item in items_3d:
			var btn := Ui.button("%s (%d %s)" % [I18n.t(item["name"]), int(item["cost"]), code], 17, Ui.PANEL_LIGHT)
			btn.pressed.connect(func():
				m.close()
				_select_3d_action(item["id"]))
			m.content.add_child(btn)

	m.content.add_child(Ui.label("Unified Robotics (Common)", 19, Color("#4ad6c4")))
	for rob in state.robotics_items_3d():
		var rbtn := Ui.button("%s (%d %s)" % [I18n.t(rob["name"]), int(rob["cost"]), code], 16, Ui.PANEL)
		rbtn.pressed.connect(func():
			m.close()
			_select_3d_action(rob["id"]))
		m.content.add_child(rbtn)

	m.content.add_child(Ui.label("Action levers", 19, Ui.MUTED))
	for t in state.tasks_for_rg(rg["id"]):
		m.content.add_child(Ui.raw_label("• %s (%d %s)" % [I18n.t(t["name"]), int(t["cost"]), code], 16, Ui.MUTED))
	var close_btn := Ui.button("Close", 20, Ui.PANEL_LIGHT)
	close_btn.pressed.connect(m.close)
	m.content.add_child(close_btn)
	add_child(m)


func _select_3d_action(item_id: String) -> void:
	state.selected_action_3d = item_id
	if world_3d != null and is_instance_valid(world_3d):
		var res := state.place_action_3d(world_3d.current_terminal(), item_id)
		state.selected_action_3d = ""
		if bool(res.get("ok", false)):
			var p3 := state.player_3d
			enter_3d_world(int(p3["primary_idx"]), int(p3["sub_idx"]), int(p3["term_idx"]))
		_refresh()
		return
	var p := ModalPanel.new(180, 180)
	p.add_title("Intervention", Ui.ACCENT)
	p.content.add_child(Ui.label("Select intervention zone", 22, Ui.TEXT))
	var ok := Ui.button("OK", 22, Ui.ACCENT, Ui.BG)
	ok.pressed.connect(p.close)
	p.content.add_child(ok)
	add_child(p)
	_refresh()


func _show_notes() -> void:
	var m := ModalPanel.new(90, 90)
	m.add_title("Discovery notes")
	if state.unlocked_notes == 0:
		m.content.add_child(Ui.label("No notes yet: complete tasks to unlock the great discoveries of climate and ecology (1800-2027).", 21, Ui.MUTED))
	for i in state.unlocked_notes:
		var n: Dictionary = state.notes[i]
		m.content.add_child(Ui.raw_label("%s · %s" % [n["year"], I18n.t(n["title"])], 22, Ui.BLUE))
		m.content.add_child(Ui.raw_label(I18n.t(n["text"]), 19, Ui.MUTED))
	var close_btn := Ui.button("Close", 22, Ui.PANEL_LIGHT)
	close_btn.pressed.connect(m.close)
	m.content.add_child(close_btn)
	add_child(m)


func _show_options() -> void:
	var o := OptionsPanel.new(state, music, true)
	o.load_requested.connect(func(): load_requested.emit())
	o.quit_requested.connect(func(): quit_to_menu.emit())
	o.language_changed.connect(func(code: String): language_changed.emit(code))
	o.graphics_changed.connect(func(preset: String):
		if world_3d != null and is_instance_valid(world_3d):
			world_3d.apply_graphics_quality(preset))
	add_child(o)


func _on_switch() -> void:
	state.switch_faction()
	if music != null:
		music.play_for(state.player_faction)
	map.reset_to_primary()
	_rebuild_faction_widgets()
	_refresh()


func _next_report() -> void:
	if _report_queue.is_empty():
		_report_open = false
		return
	_report_open = true
	var r: Dictionary = _report_queue.pop_front()
	var color := Ui.ACCENT
	var heading := "Information"
	match r["kind"]:
		"event":
			color = Ui.GOOD if r.get("positive", false) else Ui.WARN
			heading = "Event"
		"note":
			color = Ui.BLUE
			heading = "Discovery note"
	var m := ModalPanel.new(170, 170)
	m.dismiss_on_outside = false
	m.add_title(heading, color)
	m.content.add_child(Ui.raw_label(r["title"], 25, Ui.TEXT))
	m.content.add_child(Ui.raw_label(r["body"], 20, Ui.MUTED))
	var ok := Ui.button("Continue", 24, Ui.ACCENT, Ui.BG)
	ok.pressed.connect(m.close)
	m.content.add_child(ok)
	m.closed.connect(_next_report)
	add_child(m)
