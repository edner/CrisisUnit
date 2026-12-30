extends PanelContainer
const House = preload("res://scripts/world/residence.gd")
const Ui = preload("res://scripts/presentation/lab_ui.gd")

signal objectives_requested
signal care_requested
signal view_requested(level: int)
signal focus_requested(id: int)
signal action_requested(action: StringName)

var floors: Array[Button] = []
var focus_button: Button
var approach: Button
var toggle: Button
var inspect: Button
var stairs: Button
var care: Button
var objectives: Button
var _action: StringName


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = Ui.HEADER + 4
	add_theme_stylebox_override("panel", Ui.style(Ui.NAVY, 5, 4))
	mouse_force_pass_scroll_events = false
	var row := HBoxContainer.new()
	add_child(row)
	for i: int in range(2):
		var button := Ui.button(row, House.LEVELS[i], view_requested.emit.bind(i), "Page Up / Down   View floor", true)
		button.toggle_mode = true
		floors.append(button)
	row.add_child(VSeparator.new())
	row.add_theme_constant_override("separation", 3)
	focus_button = Ui.button(row, "", focus_requested.emit.bind(-2), "Cycle doors or click a map label", true)
	focus_button.custom_minimum_size.x = 139
	stairs = Ui.button(row, "Stairs", focus_requested.emit.bind(-1), "Select the stair landing", true)
	stairs.toggle_mode = true
	approach = Ui.button(row, "Approach", action_requested.emit.bind(&"Approach"), "Move to selected feature", true)
	toggle = Ui.button(row, "", _toggle, "", true)
	toggle.custom_minimum_size.x = 78
	inspect = Ui.button(row, "Inspect", action_requested.emit.bind(House.INSPECT), "Observe an open doorway without crossing", true)
	objectives = Ui.button(row, "Objectives", objectives_requested.emit, "View objectives and end mission", true)
	Ui.semantic_text(objectives, Ui.CYAN)
	care = Ui.button(row, "Care   K", care_requested.emit, "K   Medical assistance and evacuation", true)


func _toggle() -> void:
	action_requested.emit(_action)


func display(house: House, level: int, id: int, enabled: bool) -> void:
	for i: int in range(2):
		floors[i].set_pressed_no_signal(level == i)
	var landing := id == -1
	var opened := house.is_open(id)
	focus_button.text = "Doors   ›" if landing else "D%d · %s   ›" % [id + 1, house.layout.doors[id].label]
	Ui.semantic_text(focus_button, Ui.MUTED if landing else (Ui.GREEN if opened else Ui.AMBER))
	stairs.set_pressed_no_signal(landing)
	_action = House.STAIRS if landing else (House.CLOSE if opened else House.OPEN)
	toggle.text = ("Go up" if level == 0 else "Go down") if landing else String(_action)
	toggle.disabled = not enabled
	approach.disabled = not enabled
	inspect.disabled = not enabled or not opened
