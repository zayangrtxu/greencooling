class_name GameScreen
extends Control
## Main real-time gameplay screen:
## - Top bar with faction, CHX/CSX currency, discreet clock + Sun/Moon icon, ALERTS button
## - 10 player gauges (5 strategic on top + 5 economic/social below)
## - Scrollable left column of 10 faction-specific RG icons
## - 3-layer MapView + layer breadcrumb / Up button
## - Red Opponent Panel (replacing removed Next Turn button) with opponent's 5 strategic gauges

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
var layer_label: Label
var up_btn: Button
var journal_label: Label
var strat_bars := {}
var eco_bars := {}
var opp_bars := {}
var opp_title: Label
var strat_row: HBoxContainer
var opp_gauges_row: HBoxContainer
var rg_box: VBoxContainer
var notes_btn: Button
var alert_timer: Timer
var tip_box: PanelContainer = null
var _report_queue: Array = []
var _report_open := false
var _hud_accum := 0.0


func _init(game: GameState, player: Music = null) -> void:
	state = game
	music = player


func _ready() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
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
	map_col.add_theme_constant_override("separation", 4)
	mid.add_child(map_col)

	map_col.add_child(_build_layer_bar())

	map = MapView.new(state)
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.terminal_tapped.connect(_on_terminal_tapped)
	map.alert_plot_tapped.connect(_on_alert_plot_tapped)
	map.layer_changed.connect(_on_layer_changed)
	map.background_tapped.connect(_exit_alert_mode)
	map_col.add_child(map)

	journal_label = Ui.raw_label("", 17, Ui.MUTED)
	journal_label.custom_minimum_size = Vector2(0, 38)
	root.add_child(Ui.margin(journal_label, 6))

	root.add_child(_build_bottom_panel())

	alert_timer = Timer.new()
	alert_timer.one_shot = true
	alert_timer.wait_time = 5.0
	alert_timer.timeout.connect(_exit_alert_mode)
	add_child(alert_timer)

	_rebuild_faction_widgets()
	_refresh()


func _process(delta: float) -> void:
	if state.finished:
		return
	var ev := state.tick(delta)
	for a in ev["anims"]:
		if a["faction"] == state.player_faction:
			map.spawn_anim(a["kind"], a["primary_id"])
	for m in ev["migrations"]:
		map.spawn_migration(m["from"], m["to"], int(m["count"]))
	if not ev["reports"].is_empty():
		_report_queue.append_array(ev["reports"])
		if not _report_open:
			_next_report()
	if state.finished:
		finished.emit(state.won)
		return
	_hud_accum += delta
	if _hud_accum >= 0.25 or not ev["completed"].is_empty():
		_hud_accum = 0.0
		_refresh()


# ---------------------------------------------------------------- Construction

func _build_top_bar() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_title = Ui.raw_label("", 22, Ui.ACCENT)
	hud_currency = Ui.raw_label("", 19, Ui.TEXT)
	info.add_child(hud_title)
	info.add_child(hud_currency)
	row.add_child(info)

	# Discreet real-time clock with Sun / Moon icon in top-right
	var clock_box := HBoxContainer.new()
	clock_box.add_theme_constant_override("separation", 4)
	clock_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud_sun_moon = TextureRect.new()
	hud_sun_moon.custom_minimum_size = Vector2(28, 28)
	hud_sun_moon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hud_sun_moon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hud_clock = Ui.raw_label("", 17, Ui.SAND)
	clock_box.add_child(hud_sun_moon)
	clock_box.add_child(hud_clock)
	row.add_child(clock_box)

	var alerts := Ui.button("ALERTS", 18, Ui.BAD.darkened(0.22))
	alerts.custom_minimum_size = Vector2(110, 52)
	alerts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	alerts.pressed.connect(_toggle_alerts)
	row.add_child(alerts)
	return Ui.margin(row, 8)


func _build_player_10_gauges() -> Control:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 4)
	strat_row = HBoxContainer.new()
	strat_row.add_theme_constant_override("separation", 6)
	wrap.add_child(strat_row)

	var eco_row := HBoxContainer.new()
	eco_row.add_theme_constant_override("separation", 6)
	for g in ECO_GAUGES:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Ui.label(g[1], 13, Ui.MUTED))
		var bar := Ui.bar(50.0, g[2], 10)
		v.add_child(bar)
		eco_bars[g[0]] = bar
		eco_row.add_child(v)
	wrap.add_child(eco_row)
	return Ui.margin(wrap, 6)


func _build_rg_column() -> Control:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(96, 0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	rg_box = VBoxContainer.new()
	rg_box.add_theme_constant_override("separation", 6)
	scroll.add_child(rg_box)
	return scroll


func _build_layer_bar() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	layer_label = Ui.label("Primary Map", 17, Ui.SAND)
	layer_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up_btn = Ui.button("↑ Up a layer", 16, Ui.PANEL_LIGHT)
	up_btn.custom_minimum_size = Vector2(150, 38)
	up_btn.visible = false
	up_btn.pressed.connect(func(): map.go_up_layer())
	row.add_child(layer_label)
	row.add_child(up_btn)
	return row


func _build_bottom_panel() -> Control:
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)

	# Red Opponent Panel (replaces removed Next Turn button)
	var opp_panel := PanelContainer.new()
	opp_panel.add_theme_stylebox_override("panel", Ui.box(Ui.OPP_RED, 16, Ui.OPP_BORDER, 2, 8))
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 4)
	opp_title = Ui.raw_label("", 17, Color("#ffd8d8"))
	ov.add_child(opp_title)
	opp_gauges_row = HBoxContainer.new()
	opp_gauges_row.add_theme_constant_override("separation", 6)
	ov.add_child(opp_gauges_row)
	opp_panel.add_child(ov)
	outer.add_child(opp_panel)

	# Compact utility buttons row
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	notes_btn = Ui.button("", 20, Ui.PANEL_LIGHT)
	notes_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes_btn.custom_minimum_size = Vector2(0, 48)
	notes_btn.pressed.connect(_show_notes)
	row.add_child(notes_btn)
	if state.mode == "libre":
		var swap := Ui.button("Switch faction", 20, Ui.PANEL_LIGHT)
		swap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		swap.custom_minimum_size = Vector2(0, 48)
		swap.pressed.connect(_on_switch)
		row.add_child(swap)
	var options := Ui.button("Options", 20, Ui.PANEL_LIGHT)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.custom_minimum_size = Vector2(0, 48)
	options.pressed.connect(_show_options)
	row.add_child(options)
	outer.add_child(row)
	return Ui.margin(outer, 6)


func _rebuild_faction_widgets() -> void:
	var f := state.player_faction
	var opp := GameState.opposite(f)

	# Player 5 strategic gauges
	for c in strat_row.get_children():
		strat_row.remove_child(c)
		c.queue_free()
	strat_bars.clear()
	for k in GameState.STRATEGIC_KEYS[f]:
		var meta: Dictionary = GameState.STRATEGIC_META[k]
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Ui.label(meta["label"], 13, Ui.ACCENT))
		var bar := Ui.bar(float(state.strategic[f][k]), Color(meta["color"]), 10)
		v.add_child(bar)
		strat_bars[k] = bar
		strat_row.add_child(v)

	# Opponent 5 strategic gauges in Red Panel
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
		v.add_child(Ui.label(meta["label"], 12, Color("#ffe3e3")))
		var bar := Ui.bar(float(state.strategic[opp][k]), Color(meta["color"]), 10)
		v.add_child(bar)
		opp_bars[k] = bar
		opp_gauges_row.add_child(v)

	# 10 faction-specific RG buttons in scrollable column
	for c in rg_box.get_children():
		rg_box.remove_child(c)
		c.queue_free()
	for rg in state.rgs_for(f):
		var icon := BotIcon.new(rg)
		icon.pressed.connect(_on_rg_pressed.bind(rg))
		rg_box.add_child(icon)


func _refresh() -> void:
	var f := state.player_faction
	var opp := GameState.opposite(f)
	hud_title.text = I18n.t("Tropicaux · southern lands") if f == "tropicaux" else I18n.t("Septentrionaux · northern lands")
	var cur_val := int(state.currency[f])
	var extra := ""
	if f == "tropicaux":
		extra = " · %s" % state.water_stage_label()
	hud_currency.text = "%d %s · %s%s" % [cur_val, GameState.currency_code(f), I18n.t("Level %d · %s") % [state.level(), state.difficulty_label()], extra]
	hud_clock.text = state.clock_text()
	hud_sun_moon.texture = Ui.tex("res://assets/icons/sun.png" if state.is_daytime() else "res://assets/icons/moon.png")

	for k in strat_bars:
		strat_bars[k].value = float(state.strategic[f][k])
	for k in eco_bars:
		eco_bars[k].value = float(state.gauges[f][k])
	for k in opp_bars:
		opp_bars[k].value = float(state.strategic[opp][k])

	notes_btn.text = I18n.t("Notes (%d)") % state.unlocked_notes
	journal_label.text = "
".join(state.journal.slice(-2))
	map.queue_redraw()


# ---------------------------------------------------------------- ALERTS (5s overlay on all 3 layers)

func _toggle_alerts() -> void:
	if map.alert_mode:
		_exit_alert_mode()
	else:
		map.alert_mode = true
		map.queue_redraw()
		alert_timer.start(5.0)
		_show_banner(I18n.t("Alert mode (5s) · Tap a plot for problems & linked events"))


func _exit_alert_mode() -> void:
	if not map.alert_mode:
		return
	map.alert_mode = false
	_clear_tip()
	map.queue_redraw()


func _on_alert_plot_tapped(node: Dictionary) -> void:
	alert_timer.start(5.0)
	var probs := state.plot_problems(node, state.player_faction)
	var txt := "%s
%s
" % [node.get("name", ""), I18n.t("Problems to solve & linked events:")]
	if probs.is_empty():
		txt += "• " + I18n.t("No urgent local problem on this plot.")
	else:
		for p in probs:
			txt += "• " + p + "
"
	_show_banner(txt.strip_edges())


func _show_banner(text: String) -> void:
	_clear_tip()
	tip_box = PanelContainer.new()
	tip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_box.add_theme_stylebox_override("panel", Ui.box(Color(0.05, 0.11, 0.11, 0.94), 14, Ui.ACCENT, 2, 10))
	tip_box.add_child(Ui.raw_label(text, 17, Ui.TEXT))
	map.add_child(tip_box)
	tip_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	tip_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tip_box.offset_bottom = -12


func _clear_tip() -> void:
	if tip_box != null and is_instance_valid(tip_box):
		tip_box.queue_free()
	tip_box = null


# ---------------------------------------------------------------- Interactions

func _on_layer_changed(new_layer: int, title: String) -> void:
	layer_label.text = title
	up_btn.visible = (new_layer > MapView.LAYER_PRIMARY)


func _on_terminal_tapped(terminal: Dictionary) -> void:
	var popup := PlotPopup.new(state, terminal)
	popup.state_changed.connect(_refresh)
	popup.anim_triggered.connect(func(kind: String, pid: String): map.spawn_anim(kind, pid))
	popup.closed.connect(_refresh)
	add_child(popup)


func _on_rg_pressed(rg: Dictionary) -> void:
	var m := ModalPanel.new(110, 110)
	m.add_title(rg["name"], Color(rg["color"]).lightened(0.2))
	m.content.add_child(Ui.label(rg["desc"], 21, Ui.TEXT))
	m.content.add_child(Ui.label("Action levers", 22, Ui.ACCENT))
	var list := state.tasks_for_rg(rg["id"])
	var code := GameState.currency_code(rg["faction"])
	for t in list:
		m.content.add_child(Ui.raw_label("• %s (%d %s, %.1fh)" % [I18n.t(t["name"]), int(t["cost"]), code, float(t["duration_hours"])], 19, Ui.MUTED))
	if list.is_empty():
		m.content.add_child(Ui.label("No lever yet.", 19, Ui.MUTED))
	var close_btn := Ui.button("Close", 22, Ui.PANEL_LIGHT)
	close_btn.pressed.connect(m.close)
	m.content.add_child(close_btn)
	add_child(m)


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
	add_child(o)


func _on_switch() -> void:
	state.switch_faction()
	if music != null:
		music.play_for(state.player_faction)
	_exit_alert_mode()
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
	var m := ModalPanel.new(180, 180)
	m.dismiss_on_outside = false
	m.add_title(heading, color)
	m.content.add_child(Ui.raw_label(r["title"], 25, Ui.TEXT))
	m.content.add_child(Ui.raw_label(r["body"], 20, Ui.MUTED))
	var ok := Ui.button("Continue", 24, Ui.ACCENT, Ui.BG)
	ok.pressed.connect(m.close)
	m.content.add_child(ok)
	m.closed.connect(_next_report)
	add_child(m)
