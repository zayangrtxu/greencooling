class_name GameScreen
extends Control
## Écran de jeu : HUD, jauges, colonne de bots, carte, bandeau d'actions / panneau ALERTS.

signal finished(won: bool)
signal quit_to_menu
signal load_requested
signal language_changed(code: String)

const GAUGES := [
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
var hud_turn: Label
var hud_ch: Label
var journal_label: Label
var gauge_bars := {}
var bot_box: VBoxContainer
var bottom: PanelContainer
var alert_timer: Timer
var tip_box: PanelContainer = null
var _queue: Array = []


func _init(game: GameState, player: Music = null) -> void:
	state = game
	music = player


func _ready() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_build_top_bar())
	root.add_child(_build_gauges())
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(mid)
	mid.add_child(_build_bot_column())
	map = MapView.new(state)
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.plot_tapped.connect(_on_plot_tapped)
	map.background_tapped.connect(_on_background_tapped)
	mid.add_child(map)
	journal_label = Ui.label("", 20, Ui.MUTED)
	journal_label.custom_minimum_size = Vector2(0, 56)
	root.add_child(Ui.margin(journal_label, 8))
	bottom = PanelContainer.new()
	bottom.custom_minimum_size = Vector2(0, 200)
	bottom.add_theme_stylebox_override("panel", Ui.box(Ui.PANEL, 22, Color(0, 0, 0, 0), 0, 10))
	root.add_child(bottom)
	alert_timer = Timer.new()
	alert_timer.one_shot = true
	alert_timer.wait_time = 5.0
	alert_timer.timeout.connect(_exit_alert_mode)
	add_child(alert_timer)
	_show_actions()
	_fill_bots()
	_refresh()


# ---------------------------------------------------------------- Construction

func _build_top_bar() -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 92)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_title = Ui.label("", 30, Ui.ACCENT)
	hud_turn = Ui.label("", 20, Ui.MUTED)
	hud_ch = Ui.label("", 24)
	for l in [hud_title, hud_turn, hud_ch]:
		info.add_child(l)
	row.add_child(info)
	var alerts := Ui.button("ALERTS", 20, Ui.BAD.darkened(0.25))
	alerts.custom_minimum_size = Vector2(140, 64)
	alerts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	alerts.pressed.connect(_toggle_alerts)
	row.add_child(alerts)
	return Ui.margin(row, 12)


func _build_gauges() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for g in GAUGES:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Ui.label(g[1], 16, Ui.MUTED))
		var bar := Ui.bar(0.0, g[2], 14)
		v.add_child(bar)
		gauge_bars[g[0]] = bar
		row.add_child(v)
	return Ui.margin(row, 10)


func _build_bot_column() -> Control:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(104, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	bot_box = VBoxContainer.new()
	scroll.add_child(bot_box)
	return scroll


func _fill_bots() -> void:
	for c in bot_box.get_children():
		bot_box.remove_child(c)
		c.queue_free()
	for b in state.bots:
		var icon := BotIcon.new(b)
		icon.pressed.connect(_on_bot_pressed.bind(b))
		bot_box.add_child(icon)


func _refresh() -> void:
	var f := state.player_faction
	hud_title.text = I18n.t("Tropicaux · southern lands") if f == "tropicaux" else I18n.t("Septentrionaux · northern lands")
	hud_turn.text = I18n.t("Turn %d · Level %d%s") % [state.turn, state.level(), I18n.t(" · %s") % state.difficulty_label()]
	hud_ch.text = I18n.t("%d Carbon-Hydrix") % int(state.ch[f])
	for k in gauge_bars:
		gauge_bars[k].value = state.gauges[k]
	journal_label.text = "\n".join(state.journal.slice(-2))
	map.queue_redraw()


# ---------------------------------------------------------------- Bandeau du bas

func _set_bottom(node: Control) -> void:
	for c in bottom.get_children():
		bottom.remove_child(c)
		c.queue_free()
	bottom.add_child(node)


func _show_actions() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	var next := Ui.button("Next turn", 36, Ui.ACCENT, Ui.BG)
	next.pressed.connect(_on_end_turn)
	v.add_child(next)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var notes := Ui.button(I18n.t("Notes (%d)") % state.unlocked_notes, 24, Ui.PANEL_LIGHT)
	notes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes.pressed.connect(_show_notes)
	row.add_child(notes)
	if state.mode == "libre":
		var swap := Ui.button("Switch faction", 24, Ui.PANEL_LIGHT)
		swap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		swap.pressed.connect(_on_switch)
		row.add_child(swap)
	var options := Ui.button("Options", 24, Ui.PANEL_LIGHT)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.pressed.connect(_show_options)
	row.add_child(options)
	v.add_child(row)
	_set_bottom(v)


func _show_alerts_panel() -> void:
	var v := VBoxContainer.new()
	v.add_child(Ui.label(I18n.t("IPCC scenario followed: %s") % state.ssp(), 26, Ui.ACCENT))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var found := state.alerts(state.player_faction)
	if found.is_empty():
		list.add_child(Ui.label("No critical threshold: keep it up.", 22, Ui.GOOD))
	for a in found:
		var row := HBoxContainer.new()
		var dot := ColorRect.new()
		dot.color = Ui.level_color(a["level"])
		dot.custom_minimum_size = Vector2(18, 18)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(dot)
		var l := Ui.label(" " + a["text"], 20)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		list.add_child(row)
	v.add_child(scroll)
	_set_bottom(v)


# ---------------------------------------------------------------- Mode ALERTS

func _toggle_alerts() -> void:
	if map.alert_mode:
		_exit_alert_mode()
	else:
		map.alert_mode = true
		_show_alerts_panel()
		map.queue_redraw()
		alert_timer.start()


func _exit_alert_mode() -> void:
	if not map.alert_mode:
		return
	map.alert_mode = false
	_clear_tip()
	_show_actions()
	map.queue_redraw()


func _show_tip(plot: Dictionary) -> void:
	_clear_tip()
	var text: String = "\n".join(plot["tips"])
	if plot["faction"] == "septentrionaux":
		text += "\n" + I18n.t("How residents feel: ") + state.feel(plot)
	tip_box = PanelContainer.new()
	tip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_box.add_theme_stylebox_override("panel", Ui.box(Color(0.05, 0.1, 0.1, 0.92), 16, Ui.ACCENT, 2, 12))
	tip_box.add_child(Ui.label(text, 20))
	map.add_child(tip_box)
	tip_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	tip_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tip_box.offset_bottom = -30
	var shown := tip_box
	get_tree().create_timer(3.0).timeout.connect(func():
		if is_instance_valid(shown) and shown == tip_box:
			_clear_tip())


func _clear_tip() -> void:
	if tip_box != null and is_instance_valid(tip_box):
		tip_box.queue_free()
	tip_box = null


# ---------------------------------------------------------------- Interactions

func _on_plot_tapped(plot: Dictionary) -> void:
	if map.alert_mode:
		_show_tip(plot)
		alert_timer.start()
		return
	var popup := PlotPopup.new(state, plot)
	popup.state_changed.connect(_refresh)
	popup.closed.connect(_refresh)
	add_child(popup)


func _on_background_tapped() -> void:
	_exit_alert_mode()


func _on_bot_pressed(bot: Dictionary) -> void:
	var m := ModalPanel.new(160, 160)
	m.add_title(bot["name"], Color(bot["color"]).lightened(0.2))
	m.content.add_child(Ui.label(I18n.t("Bot: ") + bot["id"], 20, Ui.MUTED))
	m.content.add_child(Ui.label(bot["desc"], 26))
	m.content.add_child(Ui.label("Action levers", 26, Ui.ACCENT))
	var any := false
	for t in state.tasks.values():
		if t["bot"] == bot["id"]:
			any = true
			var camp := "" if t["faction"] == "both" else (" (Tropicaux)" if t["faction"] == "tropicaux" else " (Septentrionaux)")
			m.content.add_child(Ui.label(I18n.t("• %s%s (%d CH, %d turns)") % [t["name"], camp, int(t["cost"]), int(t["duration"])], 22))
	if not any:
		m.content.add_child(Ui.label("No lever yet.", 22, Ui.MUTED))
	var close_button := Ui.button("Close", 28, Ui.PANEL)
	close_button.pressed.connect(m.close)
	m.content.add_child(close_button)
	add_child(m)


func _show_notes() -> void:
	var m := ModalPanel.new(130, 130)
	m.add_title("Discovery notes")
	if state.unlocked_notes == 0:
		m.content.add_child(Ui.label("No notes yet: complete tasks to unlock the great discoveries of climate and ecology (1800-2027).", 24, Ui.MUTED))
	for i in state.unlocked_notes:
		var n: Dictionary = state.notes[i]
		m.content.add_child(Ui.label(I18n.t("%s · %s") % [n["year"], n["title"]], 26, Ui.BLUE))
		m.content.add_child(Ui.label(n["text"], 22, Ui.MUTED))
	var close_button := Ui.button("Close", 28, Ui.PANEL)
	close_button.pressed.connect(m.close)
	m.content.add_child(close_button)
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
	_fill_bots()
	_show_actions()
	_refresh()


func _on_end_turn() -> void:
	_queue = state.end_turn()
	_show_actions()
	_refresh()
	_next_report()


func _next_report() -> void:
	if _queue.is_empty():
		if state.finished:
			finished.emit(state.won)
		return
	var r: Dictionary = _queue.pop_front()
	var color := Ui.ACCENT
	var heading := "Information"
	match r["kind"]:
		"lesson":
			color = Ui.BAD
			heading = "Lesson learned"
		"event":
			color = Ui.GOOD if r.get("positive", false) else Ui.WARN
			heading = "Event"
		"note":
			color = Ui.BLUE
			heading = "Discovery note"
	var m := ModalPanel.new(240, 240)
	m.dismiss_on_outside = false
	m.add_title(heading, color)
	m.content.add_child(Ui.label(r["title"], 32))
	m.content.add_child(Ui.label(r["body"], 26, Ui.MUTED))
	var ok := Ui.button("Continue", 30, Ui.ACCENT, Ui.BG)
	ok.pressed.connect(m.close)
	m.content.add_child(ok)
	m.closed.connect(_next_report)
	add_child(m)
