extends PanelContainer
## The tracker receives detached rows only. It never owns a clock or a session.
const Ui = preload("res://scripts/presentation/lab_ui.gd")
const Goals = preload("res://scripts/mission/mission_objectives.gd")
const KNOWLEDGE := ["Unknown", "Reported · Unverified", "Observed", "Confirmed"]
const PROGRESS := ["Pending", "In progress", "Resolved", "Failed", "Unresolved at end"]
const COLORS := [Ui.MUTED, Ui.CYAN, Ui.GREEN, Ui.CORAL, Ui.AMBER]
signal end_requested(early: bool)
var finish: Button
var stop: Button
var grid: GridContainer
var hint: Label
var _armed := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = Ui.HEADER + 51
	mouse_force_pass_scroll_events = false
	add_theme_stylebox_override("panel", Ui.style(Ui.NAVY, 18, 14))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 11)
	add_child(column)
	var row := HBoxContainer.new()
	column.add_child(row)
	Ui.label(row, "HOUSE    /    OBJECTIVES", 16, Ui.CYAN)
	Ui.spacer(row)
	Ui.button(row, "Close", hide, "Close objectives", true)
	grid = GridContainer.new()
	column.add_child(grid)
	column.add_child(HSeparator.new())
	hint = Ui.label(column, "", 14, Ui.MUTED)
	row = HBoxContainer.new()
	column.add_child(row)
	stop = Ui.button(row, "End early", _stop, "End the exercise with unfinished objectives", true)
	Ui.semantic_text(stop, Ui.CORAL)
	Ui.spacer(row)
	finish = Ui.button(row, "Complete mission", end_requested.emit.bind(false), "Resolve all essential objectives", true)
	visibility_changed.connect(_disarm)
	hide()


func _stop() -> void:
	if _armed:
		end_requested.emit(true)
		return
	_armed = true
	stop.text = "Confirm end"
	hint.text = "Pending orders will stop. Confirm to open the final report."
	hint.add_theme_color_override("font_color", Ui.AMBER)


func _disarm() -> void:
	_armed = false
	stop.text = "End early"
	hint.text = "Use Observe for identity, Assess for condition and Talk for cooperation."
	hint.add_theme_color_override("font_color", Ui.MUTED)


func display(rows: Array[Dictionary], started: bool) -> String:
	fill(grid, rows)
	var count := 0
	var ready := true
	for row: Dictionary in rows:
		if row.progress == Goals.Progress.RESOLVED:
			count += 1
		elif row.priority == 1:
			ready = false
	finish.disabled = not started or not ready
	stop.disabled = not started or ready
	return "Objectives  %d/%d" % [count, rows.size()]


static func fill(table: GridContainer, rows: Array[Dictionary]) -> void:
	for child: Node in table.get_children():
		table.remove_child(child)
		child.queue_free()
	table.columns = 3
	table.add_theme_constant_override("h_separation", 18)
	table.add_theme_constant_override("v_separation", 10)
	for title: String in ["OBJECTIVE", "EVIDENCE", "PROGRESS"]:
		Ui.label(table, title, 12, Ui.MUTED)
	for row: Dictionary in rows:
		Ui.label(table, row.description, 14).custom_minimum_size.x = 206
		var color := Ui.AMBER if row.knowledge == Goals.Knowledge.REPORTED else Ui.TEXT
		Ui.label(table, KNOWLEDGE[row.knowledge], 14, color).custom_minimum_size.x = 156
		Ui.label(table, PROGRESS[row.progress], 14, COLORS[row.progress]).custom_minimum_size.x = 134
