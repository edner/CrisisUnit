extends PanelContainer
## Only detached observations, mission support and public order feedback reach this panel.
const Ui = preload("res://scripts/presentation/lab_ui.gd")
const Medical = preload("res://scripts/world/medical_orders.gd")
const Care = Medical.Care
const Report = Medical.Knowledge.Report

signal action_requested(action: StringName)
signal support_requested

var request: Button
var status: Label
var condition: Label
var assistance: Label
var evacuation: Label
var feedback: Label
var claim: Label
var actions: Dictionary[StringName, Button] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_top = Ui.HEADER + 50
	offset_right = -198
	custom_minimum_size.x = 248
	mouse_force_pass_scroll_events = false
	add_theme_stylebox_override("panel", Ui.style(Ui.NAVY, 12, 10))
	var column := VBoxContainer.new()
	add_child(column)
	column.add_theme_constant_override("separation", 6)
	var row := HBoxContainer.new()
	column.add_child(row)
	Ui.label(row, "MEDICAL SUPPORT", 14, Ui.CYAN)
	Ui.spacer(row)
	Ui.button(row, "Close", hide, "K   Toggle care", true)
	status = Ui.label(column, "", 15, Ui.TEXT)
	request = Ui.button(column, "Request medical support", support_requested.emit, "", true)
	claim = Ui.label(column, "", 13, Ui.AMBER)
	column.add_child(HSeparator.new())
	condition = Ui.label(column, "", 14, Ui.TEXT)
	assistance = Ui.label(column, "", 13, Ui.MUTED)
	evacuation = Ui.label(column, "", 13, Ui.MUTED)
	var grid := GridContainer.new()
	grid.columns = 2
	column.add_child(grid)
	for action: StringName in Care.ACTIONS:
		var button := Ui.button(grid, String(action), action_requested.emit.bind(action), "", true)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions[action] = button
	feedback = Ui.label(column, "", 13, Ui.AMBER)
	feedback.custom_minimum_size = Vector2(220, 40)
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hide()


func display(item: Report, support: Medical.Support.Report, statement: String,
		reasons: Dictionary[StringName, String], pending: String) -> void:
	status.text = support.status
	request.disabled = not support.can_request
	request.tooltip_text = "One request per exercise"
	if request.disabled and support.status == "Not Requested":
		request.tooltip_text = "Start or resume the mission first."
	claim.text = statement
	var contact := "C%d" % item.id if item else "No contact"
	condition.text = contact + "   /   Unknown"
	if item and item.assessed_at >= 0:
		condition.text = "%s   /   Last %s   ·   %.1f s" % [contact, item.condition, item.assessed_at]
	condition.tooltip_text = "Last confirmed condition and mission time"
	assistance.text = "Assistance   ·   " + ("Confirmed" if item and item.assisted else "Unconfirmed")
	var stage := "Pending"
	if item and item.at_exit:
		stage = "At exit"
	if item and item.evacuated:
		stage = "Confirmed"
	evacuation.text = "Evacuation   ·   " + stage
	evacuation.add_theme_color_override("font_color", Ui.GREEN if item and item.safe else Ui.MUTED)
	if item and item.condition == "Healthy":
		assistance.text = "Assistance   ·   Not required"
		evacuation.text = "Protection   ·   " + ("Confirmed" if item.protected else "Pending")
	for action: StringName in actions:
		var button := actions[action]
		button.disabled = not reasons[action].is_empty()
		button.tooltip_text = reasons[action] if button.disabled else "%s   ·   %s" % [action, contact]
	if not pending.is_empty():
		feedback.text = pending
	elif item and item.protected:
		feedback.text = "Protected at the safe area."
	elif item and item.evacuated:
		feedback.text = "Evacuation confirmed."
	elif item and not item.visible:
		feedback.text = "Last sighting only. Regain contact."
	elif not reasons[Care.ASSESS].is_empty():
		feedback.text = reasons[Care.ASSESS]
	elif item and item.at_exit:
		feedback.text = reasons[Care.EVACUATE] if actions[Care.EVACUATE].disabled else "Ready for evacuation."
	elif item and (item.assisted or item.condition == "Healthy"):
		feedback.text = reasons[Care.ESCORT] if actions[Care.ESCORT].disabled else "Escort to the nearest exit."
	elif item and item.assessed_at >= 0:
		feedback.text = reasons[Care.ASSIST] if actions[Care.ASSIST].disabled else "Assistance available."
	else:
		feedback.text = "Assess to confirm condition."
