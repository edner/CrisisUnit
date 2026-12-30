extends CanvasLayer

signal switch_scenario
signal selected(actor: int, toggle: bool)
signal select_all
signal action_requested(action: String)
signal layout_requested
signal posture_requested
signal modifier_requested(key: Key)
signal sync_requested
signal release_requested
signal go
signal toggle_mode
signal pause
signal reset
signal home
signal zoom(factor: float)

const Plan = preload("res://scripts/command_plan.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const LabMap = preload("res://scripts/world/lab_map.gd")
const Layout = preload("res://scripts/world/cover_layout.gd")
const Ui = preload("res://scripts/presentation/lab_ui.gd")
const OrderText = preload("res://scripts/presentation/order_text.gd")
const Timeline = preload("res://scripts/presentation/order_timeline.gd")
const LinePanel = preload("res://scripts/presentation/negotiation_panel.gd")
const ContactPanel = preload("res://scripts/presentation/contact_panel.gd")

enum ObserveMode { NORMAL, PEEK, HELD }

var scenario: Button
var timeline := Timeline.new()
var contact_panel := ContactPanel.new()
var line_panel := LinePanel.new()
var _mission: Label
var _live := false
var _mode: Button
var _action_label: Label
var _mods: VBoxContainer
var _live_help: Label
var _status: Label
var _notice: Label
var _go: Button
var _pause: Button
var _sync: Button
var _release: Button
var _roster: Array[Button] = []
var _actions: Array[Button] = []
var _layout_button: Button
var _posture: Button
var _next_delay: Button
var _next_gate: Button
var _next_join: Button
var _phase := ""


func _ready() -> void:
	_header()
	_team()
	add_child(contact_panel)
	_commands()
	_dock()
	add_child(line_panel)
	line_panel.hide()


func toggle_line() -> void:
	line_panel.visible = not line_panel.visible


func _header() -> void:
	var bar := _panel(Control.PRESET_TOP_WIDE, Vector2.ZERO, Vector2(0, Ui.HEADER))
	var row := HBoxContainer.new()
	bar.add_child(row)
	row.add_theme_constant_override("separation", 8)
	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation", 0)
	row.add_child(title)
	Ui.label(title, "CRISIS UNIT", 16, Ui.CYAN)
	_mission = Ui.label(title, "", 13, Ui.MUTED)
	_mission.custom_minimum_size.x = 172
	Ui.button(row, "Negotiate   I", toggle_line, "I   External line", true)
	scenario = Ui.button(row, "House", switch_scenario.emit, "Open the two-floor residence after Reset", true)
	Ui.spacer(row)
	_mode = Ui.button(row, "", toggle_mode.emit, "Tab   Switch modes without starting or resuming orders")
	_mode.custom_minimum_size.x = 226
	Ui.spacer(row)
	_status = Ui.label(row, "", 16)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.custom_minimum_size.x = 215
	_go = Ui.button(row, "GO", go.emit, "Enter   Start mission and any drafts")
	_go.custom_minimum_size.x = 78
	_go.add_theme_stylebox_override("normal", Ui.style(Ui.CYAN))
	_go.add_theme_color_override("font_color", Ui.NAVY)
	_pause = Ui.button(row, "Pause", pause.emit, "Space   Pause or resume the simulation")
	_pause.custom_minimum_size.x = 92
	Ui.button(row, "Reset", reset.emit, "Shift + R   Clear the session and return to the initial view")


func _team() -> void:
	var panel := _panel(Control.PRESET_TOP_LEFT, Vector2(16, 78), Vector2(154, 0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	panel.add_child(column)
	var help := Ui.label(column, "TEAM    /    1 – 4", 13, Ui.MUTED)
	help.mouse_filter = Control.MOUSE_FILTER_STOP
	help.tooltip_text = "Shift + F1–F4   Save group (empty selection clears it)\nF1–F4   Recall group"
	for i: int in range(LabMap.SPAWNS.size()):
		var button := Ui.button(column, "", _on_roster.bind(i), "Select A%d   •   Shift + click to toggle" % (i + 1))
		button.toggle_mode = true
		_roster.append(button)
	Ui.button(column, "Select all", select_all.emit, "Cmd / Ctrl + A   Select all agents")


func _on_roster(i: int) -> void:
	selected.emit(i, Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_CTRL)
			or Input.is_key_pressed(KEY_META))


func _commands() -> void:
	var panel := _panel(Control.PRESET_TOP_RIGHT, Vector2(-16, 72), Vector2.ZERO)
	panel.custom_minimum_size.x = 168
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var column := VBoxContainer.new()
	panel.add_child(column)
	column.add_theme_constant_override("separation", 1)
	var row := HBoxContainer.new()
	column.add_child(row)
	Ui.button(row, "−", zoom.emit.bind(1.0 / 1.15), "Zoom out", true)
	Ui.button(row, "+", zoom.emit.bind(1.15), "Zoom in", true)
	Ui.button(row, "Center", home.emit, "Home   Restore camera", true)
	column.add_child(HSeparator.new())
	_action_label = Ui.label(column, "QUEUE ACTION", 13, Ui.MUTED)
	_action_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_action_label.tooltip_text = "\n".join([
		"T   Next order delay from GO (0 / 1 / 3 / 5 s)",
		"C   Next order waits for G (10 s timeout)",
		"J   Next order waits for selected agents' last orders",
		"X / Shift + X   Cancel first / last pending orders and dependents"
	])
	for action: String in ["Move", "Observe", "Hold", "Face"]:
		_actions.append(_shortcut(column, action, action[0], action_requested.emit.bind(action)))
	_actions[0].tooltip_text = "Move to training pads. Click open ground for a custom destination."
	_actions[3].tooltip_text = "F   Click the map or a visible contact label to turn in place"
	var cover_row := HBoxContainer.new()
	column.add_child(cover_row)
	var cover := _shortcut(cover_row, "Cover", "Z", action_requested.emit.bind("Cover"))
	cover.custom_minimum_size.x = 82
	cover.tooltip_text = "Z   Pick a wall. Observe at a corner to peek."
	_actions.append(cover)
	_layout_button = Ui.button(cover_row, "Pair", layout_requested.emit, "Y   Switch Pair / Line", true)
	_layout_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_posture = Ui.button(column, "", posture_requested.emit, "", true)
	column.add_child(HSeparator.new())
	var batch := HBoxContainer.new()
	column.add_child(batch)
	_sync = Ui.button(batch, "Sync  B", sync_requested.emit, "Start selected orders together", true)
	_release = Ui.button(batch, "Release  G", release_requested.emit, "Release all manual gates this round", true)
	for button: Button in [_sync, _release]:
		button.add_theme_font_size_override("font_size", 13)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(HSeparator.new())
	_mods = VBoxContainer.new()
	column.add_child(_mods)
	_mods.add_theme_constant_override("separation", 1)
	Ui.label(_mods, "NEXT ORDER", 13, Ui.MUTED)
	_next_delay = Ui.button(_mods, "", modifier_requested.emit.bind(KEY_T), "T   Delay from GO", true)
	_next_gate = Ui.button(_mods, "", modifier_requested.emit.bind(KEY_C), "C   Wait for G (10 s timeout)", true)
	_next_join = Ui.button(_mods, "", modifier_requested.emit.bind(KEY_J), "J   Remember or clear prerequisites", true)
	_live_help = Ui.label(column, "", 13, Ui.MUTED)
	_live_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_live_help.custom_minimum_size.x = 140
	for button: Button in [_next_delay, _next_gate, _next_join]:
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 13)
		button.add_theme_stylebox_override("hover", Ui.style(Ui.PANEL, 8, 5))


func _modifiers(plan: Plan, options: Order.Options) -> void:
	_next_delay.text = "[T]   GO +%d s" % options.delay
	_next_gate.text = "[C]   Gate off" if options.condition.is_empty() else "[C]   Wait for G"
	var ids := PackedStringArray()
	for id: int in options.dependencies:
		ids.append("#%d" % (id + 1))
	var parents := " ".join(ids)
	var separator := "\n" if ids.size() > 2 else " "
	_next_join.text = "[J]   Join" if ids.is_empty() else "[J]   After" + separator + parents
	for button: Button in [_next_delay, _next_gate, _next_join]:
		button.disabled = not plan.can_plan()
	_set_armed(_next_delay, options.delay > 0)
	_set_armed(_next_gate, not options.condition.is_empty())
	_set_armed(_next_join, not options.dependencies.is_empty())


func _set_armed(button: Button, armed: bool) -> void:
	var color := Ui.AMBER if armed else Ui.MUTED
	button.add_theme_color_override("font_color", color)
	button.add_theme_color_override("font_hover_color", color)
	button.add_theme_color_override("font_disabled_color", color)


func _shortcut(column: BoxContainer, title: String, key: String, callback: Callable) -> Button:
	var button := Ui.button(column, title, callback, "", true)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var hint := Ui.label(button, key, 13, Ui.MUTED)
	hint.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	hint.offset_left = -32
	hint.offset_right = -12
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return button


func _dock() -> void:
	var panel := _panel(Control.PRESET_BOTTOM_WIDE, Vector2(0, -Ui.DOCK), Vector2(0, Ui.DOCK))
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var column := VBoxContainer.new()
	panel.add_child(column)
	var title := HBoxContainer.new()
	column.add_child(title)
	title.add_theme_constant_override("separation", 20)
	Ui.label(title, "TIMELINE", 14, Ui.CYAN)
	_notice = Ui.label(title, "", 14, Ui.MUTED)
	_notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_notice.mouse_filter = Control.MOUSE_FILTER_STOP
	Ui.label(title, "Q / E   Inspect orders", 13, Ui.MUTED)
	column.add_child(timeline)


func update_clock(plan: Plan) -> void:
	_update_status(plan)
	timeline.update_clock()


func _update_status(plan: Plan) -> void:
	var phase := "LIVE" if plan.mission.active else ("PAUSED" if plan.mission.paused else "READY")
	_mission.text = "Mission   %s   %05.1f s" % [phase, plan.mission.elapsed]
	_mission.tooltip_text = "Mission time · The other clock tracks the command round."
	_mission.add_theme_color_override("font_color", Ui.GREEN if plan.mission.active else Ui.AMBER)
	var state := "PLANNING" if not _live else ("DRAFT" if plan.can_execute() else "READY")
	var icon := "◇"
	var color := Ui.MUTED
	if plan.running:
		state = "R%d %s" % [plan.round_id, "PAUSED" if plan.paused else "RUNNING"]
		icon = "Ⅱ" if plan.paused else "▶"
		color = Ui.AMBER if plan.paused else Ui.CYAN
	elif plan.round_id > 0 and not plan.can_execute():
		state = "R%d FINISHED" % plan.round_id
		icon = "✓"
		color = Ui.GREEN
	if _phase != state:
		_phase = state
		_status.add_theme_stylebox_override("normal", Ui.style(color, 12, 6))
		_status.add_theme_color_override("font_color", Ui.NAVY)
	_status.text = "%s   %s     %05.1f s" % [icon, state, plan.elapsed]


func show_levels(levels: Array[int]) -> void:
	for i: int in range(levels.size()):
		var button := _roster[i]
		button.text = button.text.replace("A%d   " % (i + 1), "A%d·%s " % [i + 1, "G" if levels[i] == 0 else "U"])
	_actions[0].tooltip_text = "M   Approach the selected door or stairs. Click ground for a free destination."


func update_posture(conflict: String) -> void:
	_posture.disabled = not conflict.is_empty()
	_posture.tooltip_text = conflict if _posture.disabled else "Shift + Z   Switch now"


func refresh(plan: Plan, selection: Array[int], message: String, options: Order.Options,
		live: bool, aim: StringName, line: bool, first_low: bool,
		slots: Dictionary[int, Layout.Slot], low: Array[bool], observe_mode: ObserveMode) -> void:
	_live = live
	_mode.text = "LIVE COMMAND    [Tab]" if live else "TACTICAL PLANNING    [Tab]"
	_mode.add_theme_color_override("font_color", Ui.GREEN if live else Ui.CYAN)
	_action_label.text = "LIVE ACTION" if live else "QUEUE ACTION"
	_layout_button.text = "Line" if line else "Pair"
	_layout_button.disabled = selection.size() < 2
	_layout_button.visible = selection.size() > 1
	_actions[4].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var peeking := observe_mode == ObserveMode.HELD
	var peek := observe_mode != ObserveMode.NORMAL
	var observe := _actions[1]
	observe.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS if peek else BaseButton.ACTION_MODE_BUTTON_RELEASE
	observe.text = "Peeking" if peeking else ("Peek" if peek else "Observe")
	observe.tooltip_text = ("O   Tap for 1.2 s or hold to peek until release" if peek
			else "O   Identify contacts in front of the observing agents")
	var mixed := selection.any(func(actor: int) -> bool: return low[actor] != first_low)
	var stance := "Swap stances" if mixed else ("Stand up" if first_low else "Crouch")
	_actions[4].add_theme_color_override("font_color", Ui.AMBER if aim == &"Cover" else Ui.TEXT)
	_actions[4].add_theme_color_override("font_hover_color", Ui.AMBER if aim == &"Cover" else Ui.TEXT)
	if aim == &"Cover":
		stance = "Swap preview" if selection.size() > 1 else ("Plan Stand" if first_low else "Plan Low")
		_posture.disabled = selection.is_empty()
		_posture.tooltip_text = "Shift + Z   Change arrival posture in the preview only"
	_posture.text = "%s   ⇧ Z" % stance
	if aim == &"Cover":
		_action_label.text = "COVER  •  PICK WALL"
		if message.is_empty():
			message = "Cover preview    •    Pick a wall    •    Esc to exit"
	elif aim == &"Face":
		_action_label.text = "FACE  •  CLICK MAP"
		if message.is_empty():
			message = "Face    •    Click the map or a contact label    •    Esc to exit"
	_action_label.add_theme_color_override("font_color", Ui.MUTED if aim.is_empty() else Ui.AMBER)
	_action_label.mouse_filter = Control.MOUSE_FILTER_IGNORE if live else Control.MOUSE_FILTER_STOP
	_mods.visible = not live
	_live_help.visible = live
	timeline.refresh(plan, selection, not live)
	_update_status(plan)
	_modifiers(plan, options)
	show_notice(plan, selection, message, options)
	for i: int in range(_roster.size()):
		var chosen := selection.has(i)
		var id := plan.first_pending(i)
		var status: String = "Idle" if id < 0 else Plan.State.keys()[plan.orders[id].state].capitalize()
		if id < 0 and slots.has(i):
			status = slots[i].label()
		elif id < 0 and low[i]:
			status = "Low"
		_roster[i].text = ("[x]  " if chosen else "[  ]  ") + "A%d   %s" % [i + 1, status]
		_roster[i].set_pressed_no_signal(chosen)
	for button: Button in _actions:
		button.disabled = selection.is_empty() or (not live and not plan.can_plan())
		if live:
			var action := "Observe" if button == observe else button.text
			for actor: int in selection:
				if not plan.accepts_live(actor, action):
					button.disabled = true
					break
	if live:
		_live_help.text = _live_hint(plan, selection)
		if aim == &"Face":
			_live_help.text = "Click to turn in place.\n\nEsc   Exit Face"
		elif aim == &"Cover":
			_live_help.text = "Preview only.\nClick wall to confirm.\nEsc   Exit Cover"
		elif peeking and not plan.paused:
			_live_help.text = "Peeking at corner.\nRelease to return."
		elif peek and not observe.disabled:
			_live_help.text = "O   Peek at corner\nTap for 1.2 s or hold\nuntil release."
	_go.disabled = plan.running or (plan.mission.active and not plan.can_execute())
	_pause.disabled = not plan.mission.started or plan.can_execute()
	_pause.text = "Resume" if plan.mission.paused else "Pause"
	_sync.disabled = live or not plan.can_plan() or selection.size() < 2
	_release.disabled = not plan.running or (live and plan.paused)


func _live_hint(plan: Plan, selection: Array[int]) -> String:
	if plan.mission.paused and not plan.can_execute():
		return "Clock paused.\nResume to continue.\n\nTab   Edit orders"
	if plan.can_execute():
		return "Drafts pending.\nGO   Start plan\n\nTab   Edit orders"
	if selection.is_empty():
		return "Select an agent to issue commands."
	if _actions[0].disabled:
		return "Orders protected.\nSelect a free agent.\n\nTab   Review plan"
	return "Click ground to move or redirect.\n\nTab   Plan orders"


func show_notice(plan: Plan, selection: Array[int], message: String, options: Order.Options) -> void:
	if message.is_empty() and timeline.target_id >= 0:
		message = "New destination for #%d    •    Click ground or use arrows + Enter    •    Esc to exit" % (timeline.target_id + 1)
	_notice.add_theme_color_override("font_color", Ui.AMBER if not message.is_empty() else Ui.MUTED)
	_notice.text = message if not message.is_empty() else _hint(plan, selection, options)
	_notice.tooltip_text = _notice.text


func _hint(plan: Plan, selection: Array[int], options: Order.Options) -> String:
	if _live:
		return "Click ground to move or redirect    •    Tab to pause and plan    •    G to release gates"
	if plan.paused:
		return "Paused    •    Shift + Q / E to reorder    •    L to link    •    Space to resume"
	if plan.running:
		return "Space to pause    •    G to release gates    •    Select an order for details"
	var requirements := OrderText.requirements(options.delay, options.condition, options.dependencies)
	if not requirements.is_empty():
		return "Next order    •    " + requirements
	if selection.is_empty():
		return "Select an agent to queue actions."
	if plan.can_execute():
		return "%d selected    •    Click an order to edit    •    B to sync    •    J to join    •    Enter to start" % selection.size()
	return "Drag to select    •    Shift to add    •    Click ground to move    •    WASD to pan    •    Scroll to zoom"


func _panel(preset: Control.LayoutPreset, inset: Vector2, dimensions: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(preset)
	panel.position += inset
	panel.offset_right += dimensions.x
	panel.offset_bottom += dimensions.y
	panel.add_theme_stylebox_override("panel", Ui.style(Ui.NAVY))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_force_pass_scroll_events = false
	return panel
