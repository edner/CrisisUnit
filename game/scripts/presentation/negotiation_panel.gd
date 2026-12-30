extends PanelContainer
## The panel owns only a draft choice. All call data comes from a detached report.
const Ui = preload("res://scripts/presentation/lab_ui.gd")
const Line = preload("res://scripts/crisis/negotiation.gd")
const Phase = Line.Phase
const CAPTIONS := ["Offline", "Calling…", "Connected", "Awaiting reply", "Interrupted", "Contact lost", "Agreed"]

signal call_requested
signal interrupt_requested
signal send_requested(approach: int)

var toolbar_height := 0.0
var status: Label
var approach: Label
var estimate: Label
var history: RichTextLabel
var statement: Label
var commitment: Label
var call_button: Button
var interrupt_button: Button
var send_button: Button
var choices: Array[Button] = []
var _selected := 0
var _lines := 0


func _ready() -> void:
	# Keep the bottom edge above the timeline. Only the scrolling history shrinks.
	var top := maxf(73, Ui.HEADER + toolbar_height)
	position = Vector2(182, top)
	custom_minimum_size = Vector2(358, 485 - top)
	mouse_force_pass_scroll_events = false
	add_theme_stylebox_override("panel", Ui.style(Ui.NAVY, 12, 10))
	var column := VBoxContainer.new()
	add_child(column)
	column.add_theme_constant_override("separation", 6)
	var heading := HBoxContainer.new()
	column.add_child(heading)
	Ui.label(heading, "EXTERNAL LINE    /    MIRA", 14, Ui.CYAN)
	Ui.spacer(heading)
	Ui.button(heading, "Close", hide, "I   Toggle negotiation", true)
	status = Ui.label(column, "", 15, Ui.AMBER)
	estimate = Ui.label(column, "", 13, Ui.MUTED)
	history = RichTextLabel.new()
	history.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history.add_theme_stylebox_override("normal", Ui.style(Ui.PANEL, 8, 6))
	history.add_theme_font_size_override("normal_font_size", 14)
	history.add_theme_color_override("default_color", Ui.TEXT)
	history.scroll_following = true
	history.mouse_force_pass_scroll_events = false
	column.add_child(history)
	statement = Ui.label(column, "", 13, Ui.AMBER)
	commitment = Ui.label(column, "", 13, Ui.GREEN)
	approach = Ui.label(column, "", 12, Ui.CYAN)
	var grid := GridContainer.new()
	grid.columns = 2
	column.add_child(grid)
	for index: int in range(Line.LABELS.size()):
		var choice := Ui.button(grid, Line.LABELS[index], _select.bind(index), "", true)
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.toggle_mode = true
		choices.append(choice)
	_select(0)
	var controls := HBoxContainer.new()
	column.add_child(controls)
	call_button = Ui.button(controls, "Call", call_requested.emit, "Connect the external negotiator", true)
	interrupt_button = Ui.button(controls, "Interrupt", interrupt_requested.emit, "Discard any pending reply", true)
	send_button = Ui.button(controls, "Send", _send, "Send the selected approach", true)
	for button: Button in [call_button, interrupt_button, send_button]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _select(index: int) -> void:
	_selected = index
	approach.text = "APPROACH    /    " + Line.LABELS[index]
	for i: int in range(choices.size()):
		choices[i].set_pressed_no_signal(i == index)


func _send() -> void:
	send_requested.emit(_selected)


func reset() -> void:
	hide()
	_select(0)
	_lines = -1


func display(report: Line.Report) -> void:
	var phase := report.phase
	if phase in [Phase.WAITING, Phase.AGREED]:
		_select(report.approach)
	var hint := "Live" if report.active else ("Paused · Resume" if report.paused else "Press GO")
	status.text = "%s    /    %s" % [CAPTIONS[phase], hint]
	status.add_theme_color_override("font_color", Ui.TEXT if report.active else Ui.AMBER)
	estimate.text = "Last impression   ·   " + report.estimate
	statement.text = "Unverified   ·   " + (report.statement if report.statement else "No statement")
	commitment.text = "Commitment   ·   " + (report.commitment if report.commitment else "None")
	if report.history.size() != _lines or report.history.is_empty():
		_lines = report.history.size()
		history.text = "\n".join(report.history) if _lines else "Call Ari through Mira. The line runs independently of team orders."
	var reconnect := phase in [Phase.INTERRUPTED, Phase.LOST]
	call_button.text = "Reconnect" if reconnect else "Call"
	call_button.disabled = not report.active or (not reconnect and phase != Phase.OFFLINE)
	interrupt_button.disabled = not report.active or phase not in [Phase.OPEN, Phase.CALLING, Phase.WAITING]
	send_button.disabled = not report.active or phase != Phase.OPEN
	for choice: Button in choices:
		choice.disabled = phase == Phase.WAITING or phase == Phase.AGREED
