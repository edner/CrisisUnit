extends CanvasLayer

signal selected(actor: int, toggle: bool)
signal select_all
signal action_requested(action: String)
signal go
signal pause
signal reset
signal home
signal zoom(factor: float)

const Plan = preload("res://scripts/command_plan.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const LabMap = preload("res://scripts/world/lab_map.gd")
const NAVY := Color("#101f2e")
const PANEL := Color("#162838")
const CYAN := Color("#5deaf2")
const TEXT := Color("#e6eef6")
const MUTED := Color("#a5bbc9")
const AMBER := Color("#ffcb78")

var _status: Label
var _notice: Label
var _timeline: RichTextLabel
var _go: Button
var _pause: Button
var _roster: Array[Button] = []
var _actions: Array[Button] = []


func _ready() -> void:
	_header()
	_team()
	_camera_controls()
	_dock()


func _header() -> void:
	var bar := _panel(Control.PRESET_TOP_WIDE, Vector2.ZERO, Vector2(0, 60))
	var row := HBoxContainer.new()
	bar.add_child(row)
	row.add_theme_constant_override("separation", 18)
	_label(row, "CRISIS UNIT", 20, CYAN)
	_label(row, "/    COMMAND LAB", 15, MUTED)
	_spacer(row)
	_status = _label(row, "", 16, TEXT)
	_button(row, "Reset", reset.emit)


func _team() -> void:
	var panel := _panel(Control.PRESET_TOP_LEFT, Vector2(18, 82), Vector2(140, 0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	panel.add_child(column)
	_label(column, "TEAM", 13, MUTED)
	for i: int in range(LabMap.SPAWNS.size()):
		var button := _button(column, "", _on_roster.bind(i))
		button.toggle_mode = true
		button.tooltip_text = "Select A%d   •   Shift + click to toggle" % (i + 1)
		_roster.append(button)
	_button(column, "Select all", select_all.emit)


func _on_roster(i: int) -> void:
	selected.emit(i, Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_CTRL)
			or Input.is_key_pressed(KEY_META))


func _camera_controls() -> void:
	var panel := _panel(Control.PRESET_TOP_RIGHT, Vector2(-18, 82), Vector2.ZERO)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var row := HBoxContainer.new()
	panel.add_child(row)
	_button(row, "−", zoom.emit.bind(1.0 / 1.15))
	_button(row, "+", zoom.emit.bind(1.15))
	_button(row, "Center", home.emit)


func _dock() -> void:
	var panel := _panel(Control.PRESET_BOTTOM_WIDE, Vector2(0, -146), Vector2(0, 146))
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var column := VBoxContainer.new()
	panel.add_child(column)
	column.add_theme_constant_override("separation", 7)
	var upper := HBoxContainer.new()
	column.add_child(upper)
	upper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upper.add_theme_constant_override("separation", 20)
	var queue := VBoxContainer.new()
	upper.add_child(queue)
	queue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(queue, "ORDER QUEUE", 13, CYAN)
	_timeline = RichTextLabel.new()
	_timeline.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_timeline.add_theme_font_size_override("normal_font_size", 14)
	_timeline.add_theme_color_override("default_color", TEXT)
	_timeline.scroll_following = true
	queue.add_child(_timeline)
	var actions := VBoxContainer.new()
	upper.add_child(actions)
	var help := _label(actions, "COMMANDS    •    Hover for shortcuts", 13, MUTED)
	help.mouse_filter = Control.MOUSE_FILTER_STOP
	help.tooltip_text = "\n".join([
		"Shift + F1–F4   Save group (empty selection clears it)",
		"F1–F4   Recall group",
		"T   Next order delay from GO (0 / 1 / 3 / 5 s)",
		"C   Next order waits for G (10 s timeout)",
		"G   Release conditional orders this round",
		"J   Next order waits for selected agents' last orders",
		"B   Start selected agents' last orders together",
		"X / Shift + X   Cancel first / last pending orders and dependents"
	])
	var row := HBoxContainer.new()
	actions.add_child(row)
	row.add_theme_constant_override("separation", 8)
	for action: String in ["Move", "Observe", "Hold"]:
		_actions.append(_button(row, "Queue " + action.to_lower(), action_requested.emit.bind(action)))
	_actions[0].tooltip_text = "Move to each agent's training pad. Click open ground for a custom destination."
	_go = _button(row, "GO", go.emit)
	_go.custom_minimum_size.x = 78
	_go.add_theme_stylebox_override("normal", _style(CYAN))
	_go.add_theme_color_override("font_color", NAVY)
	_pause = _button(row, "Pause", pause.emit)
	_pause.custom_minimum_size.x = 92
	_notice = _label(actions, "", 14, AMBER)
	_label(column, "Click agent or drag to select    •    Shift to add    •    Click ground to queue move    •    WASD / middle drag to pan    •    Scroll to zoom", 14, MUTED)


func update_clock(plan: Plan) -> void:
	var state := "PLANNING"
	if plan.running:
		state = "PAUSED" if plan.paused else "RUNNING"
	elif not plan.orders.is_empty() and not plan.can_execute():
		state = "FINISHED"
	_status.text = "%s     %05.1f s" % [state, plan.elapsed]


func refresh(plan: Plan, selection: Array[int], message: String, options: Order.Options) -> void:
	update_clock(plan)
	_notice.add_theme_color_override("font_color", AMBER if not message.is_empty() else MUTED)
	_notice.text = message
	if message.is_empty():
		if plan.running:
			_notice.text = "Plan paused." if plan.paused else "Executing synchronized orders."
		elif options.delay > 0 or not options.condition.is_empty() or not options.dependencies.is_empty():
			_notice.text = "Next order" + _requirements(options.delay, options.condition, options.dependencies)
		elif selection.is_empty():
			_notice.text = "Select an agent to queue actions."
		else:
			_notice.text = "%d selected    •    Queue move sends agents to their training pads." % selection.size()
	for i: int in range(_roster.size()):
		var chosen := selection.has(i)
		_roster[i].text = ("[x]   " if chosen else "[  ]   ") + "A%d" % (i + 1)
		_roster[i].set_pressed_no_signal(chosen)
	for button: Button in _actions:
		button.disabled = not plan.can_plan() or selection.is_empty()
	_go.disabled = not plan.can_execute()
	_pause.disabled = not plan.running
	_pause.text = "Resume" if plan.paused else "Pause"
	var lines := PackedStringArray()
	for order: Order in plan.orders:
		var line := "%02d   A%d   /   %s   •   %s   •   %.1f s" % [order.id + 1,
				order.actor + 1, order.action, Plan.State.keys()[order.state].to_lower(), order.duration]
		if order.predecessor >= 0 and order.state in [Plan.State.DRAFT, Plan.State.WAITING]:
			line += "   Queue #%d" % (order.predecessor + 1)
		if order.sync_id >= 0:
			line += "   Sync #%d" % (order.sync_id + 1)
		if order.state in [Plan.State.DRAFT, Plan.State.WAITING]:
			line += _requirements(order.delay, order.condition, order.explicit_dependencies)
		if not order.failure_reason.is_empty():
			line += "   " + order.failure_reason
		lines.append(line)
	var summary := "Queue actions, then press GO to start." if lines.is_empty() else "\n".join(lines)
	if _timeline.text != summary:
		_timeline.text = summary


func _requirements(delay: float, condition: StringName, dependencies: Array[int]) -> String:
	var result := ""
	if delay > 0:
		result += "   GO + %.1f s" % delay
	if not condition.is_empty():
		result += "   Wait for G" if condition == &"release" else "   Gate %s" % condition
	if not dependencies.is_empty():
		result += "   After"
		for id: int in dependencies:
			result += " #%d" % (id + 1)
	return result


func _style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(5)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _panel(preset: Control.LayoutPreset, inset: Vector2, dimensions: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(preset)
	panel.position += inset
	panel.offset_right += dimensions.x
	panel.offset_bottom += dimensions.y
	panel.add_theme_stylebox_override("panel", _style(NAVY))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_force_pass_scroll_events = false
	return panel


func _label(parent: Control, caption: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _spacer(parent: Control) -> void:
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(spacer)


func _button(parent: Control, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_stylebox_override("normal", _style(Color("#243c50")))
	button.add_theme_stylebox_override("hover", _style(Color("#37556a")))
	button.add_theme_stylebox_override("pressed", _style(CYAN))
	button.add_theme_stylebox_override("disabled", _style(PANEL))
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_pressed_color", NAVY)
	button.add_theme_color_override("font_disabled_color", Color("#7891a3"))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button
