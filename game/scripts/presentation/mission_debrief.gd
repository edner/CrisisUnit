extends ColorRect
## Full-window input shield with a fixed summary and scrollable evidence.
const Ui = preload("res://scripts/presentation/lab_ui.gd")
const Tracker = preload("res://scripts/presentation/objective_tracker.gd")
signal reset_requested
signal lab_requested
var reset_button: Button
var lab_button: Button
var sheet: PanelContainer
var events: RichTextLabel
var title: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("#08121b")
	mouse_force_pass_scroll_events = false
	hide()


func _card(parent: Control, width: int) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Ui.style(Ui.PANEL, 14, 12))
	panel.custom_minimum_size.x = width
	parent.add_child(panel)
	var content := VBoxContainer.new()
	panel.add_child(content)
	content.add_theme_constant_override("separation", 7)
	return content


func display(data: Dictionary) -> void:
	if sheet:
		remove_child(sheet)
		sheet.queue_free()
	sheet = PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", Ui.style(Ui.NAVY, 22, 18))
	add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	sheet.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var evaluation: Dictionary = data.evaluation
	Ui.label(header, "HOUSE    /    MISSION REPORT", 14, Ui.CYAN)
	Ui.spacer(header)
	Ui.label(header, "%.1f s    •    %d of %d resolved" % [data.duration, evaluation.resolved, evaluation.total], 15)
	title = Ui.label(column, evaluation.outcome, 26, Ui.TEXT)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	column.add_child(body)
	var left := _card(body, 580)
	var grid := GridContainer.new()
	left.add_child(grid)
	Tracker.fill(grid, data.objectives)
	left.add_child(HSeparator.new())
	Ui.label(left, "TEAM RECORD    /    LAST CONFIRMED", 13, Ui.CYAN)
	Ui.label(left, "%d protected     •     %d assisted     •     %d evacuated" % [
			data.protected, data.assisted, data.evacuated], 16)
	if data.people.is_empty():
		Ui.label(left, "No contacts observed.", 14, Ui.MUTED)
	for person: Dictionary in data.people:
		Ui.label(left, _person(person), 14)
	Ui.label(left, "Unobserved people and changes remain unknown.", 13, Ui.MUTED)
	if not data.later.is_empty():
		Ui.label(left, data.later, 14, Ui.CORAL)
	left.add_child(HSeparator.new())
	var crisis := "Resolved" if data.crisis_resolved else "Unresolved"
	Ui.label(left, "Crisis   %s     •     External line   %s" % [crisis, data.negotiation], 14)
	Ui.label(left, "Commitment   " + ("None" if data.commitment.is_empty() else data.commitment), 14)
	Ui.label(left, "Medical support   %s     •     Dispatches   %d" % [data.support, data.dispatches], 14)
	var right := _card(body, 402)
	Ui.label(right, "EVALUATION    /    %d of 100" % evaluation.score, 16, Ui.CYAN)
	for factor: Dictionary in evaluation.factors:
		var row := HBoxContainer.new()
		right.add_child(row)
		Ui.label(row, factor.name, 14).custom_minimum_size.x = 90
		Ui.label(row, factor.reason, 13, Ui.MUTED)
		Ui.spacer(row)
		Ui.label(row, "%.1f / %d" % [factor.points, factor.weight], 13)
	if evaluation.ceiling < 100:
		Ui.label(right, "Outcome limits the score to %d." % evaluation.ceiling, 14, Ui.AMBER)
	right.add_child(HSeparator.new())
	Ui.label(right, "EVENTS    /    MISSION TIME", 13, Ui.CYAN)
	events = RichTextLabel.new()
	events.add_theme_font_size_override("normal_font_size", 14)
	events.add_theme_color_override("default_color", Ui.TEXT)
	events.custom_minimum_size = Vector2(350, 148)
	events.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(events)
	for event: Dictionary in data.events:
		var person := "  C%d" % event.contact if event.contact > 0 else ""
		var detail: String = "  ·  " + event.detail if not event.detail.is_empty() else ""
		if event.id == "injury_report":
			detail = "  ·  " + String(event.detail).trim_prefix("Dispatch   ·   ")
		events.add_text("%05.1f   %s%s   %s%s\n" % [event.time, event.source, person, event.kind, detail])
	var footer := HBoxContainer.new()
	column.add_child(footer)
	Ui.label(footer, "Final record    •    Time is shown for context only.", 14, Ui.MUTED)
	Ui.spacer(footer)
	lab_button = Ui.button(footer, "Return to Lab", lab_requested.emit)
	reset_button = Ui.button(footer, "Reset exercise", reset_requested.emit)
	show()


func _person(person: Dictionary) -> String:
	var role: String = person.identity.capitalize() if not person.identity.is_empty() else person.role
	var state := "Safety unknown"
	if person.protected:
		state = "Protected"
	elif person.evacuated:
		state = "Evacuated"
	elif person.condition == "Deceased":
		state = "Loss confirmed"
	elif person.at_exit:
		state = "At exit"
	elif person.cooperative:
		state = "Cooperative"
	var health: String = person.condition
	if person.assessed >= 0:
		health += " at %.1f s" % person.assessed
	if person.assisted:
		state += "  ·  Assisted"
	return "C%d   %s    /    %s    /    %s" % [person.id, role if role else "Unknown", health, state]
