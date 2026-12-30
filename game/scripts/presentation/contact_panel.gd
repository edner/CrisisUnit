extends PanelContainer
## Contact inspection is independent of agent selection and order inspection.
const Report = preload("res://scripts/world/team_knowledge.gd").Report
const Ui = preload("res://scripts/presentation/lab_ui.gd")

signal cycle
signal talk

var next: Button
var title: Label
var sources: Label
var details: Label
var speak: Button


func _ready() -> void:
	position = Vector2(16, 335)
	custom_minimum_size.x = 154
	add_theme_stylebox_override("panel", Ui.style(Ui.NAVY))
	mouse_force_pass_scroll_events = false
	var column := VBoxContainer.new()
	add_child(column)
	column.add_theme_constant_override("separation", 3)
	next = Ui.button(column, "CONTACTS   N  ›", cycle.emit, "N   Next known contact", true)
	title = Ui.label(column, "", 15)
	sources = Ui.label(column, "", 13, Ui.MUTED)
	details = Ui.label(column, "", 13)
	speak = Ui.button(column, "Talk     V", talk.emit, "", true)


func display(item: Report, count: int, conflict: String, calling := false) -> void:
	next.disabled = count < 2
	next.tooltip_text = "N   Next contact   •   %d known" % count
	speak.disabled = not conflict.is_empty()
	speak.tooltip_text = conflict if speak.disabled else "V   Communicate with this contact"
	title.add_theme_color_override("font_color", Ui.MUTED)
	if not item:
		title.text = "No contacts"
		sources.text = "Out of sight"
		details.text = ""
		return
	var names := PackedStringArray()
	for actor: int in item.sources:
		names.append("A%d" % (actor + 1) + ("" if item.frontal_sources.has(actor) else "*"))
	sources.tooltip_text = "*   Peripheral view. Press F and click the contact label to face it."
	var role := "Unknown" if item.role.is_empty() else item.role
	if not item.identity.is_empty():
		role = item.identity.capitalize()
	title.text = "C%d   %s" % [item.id, role]
	if item.safe:
		title.add_theme_color_override("font_color", Ui.GREEN)
		sources.text = "Protected" if item.protected else "Evacuated"
		details.text = "Confirmed"
	elif item.confidence != Report.Confidence.LAST_SEEN:
		title.add_theme_color_override("font_color", Ui.GREEN if item.reaction == "Resolved" else Ui.AMBER)
		sources.text = " ".join(names)
		details.text = item.reaction if not item.reaction.is_empty() else "O   Observe"
		if item.cooperative and item.role == "Civilian" and not item.identity.is_empty():
			details.text = "Cooperative"
		if item.frontal_sources.is_empty():
			details.text = "Peripheral  •  F"
		elif calling:
			details.text = "Calling…"
	else:
		sources.text = "Last seen" if item.round_id == 0 else "Last seen   R%d" % item.round_id
		details.text = "Mission %.1f s" % item.mission_at
	title.tooltip_text = "C%d   %s   •   %s" % [item.id, role, ", ".join(names)]
