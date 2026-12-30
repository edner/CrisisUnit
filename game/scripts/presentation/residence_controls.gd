extends RefCounted

const MedicalPanel = preload("res://scripts/presentation/medical_panel.gd")
const ResidenceBar = preload("res://scripts/presentation/residence_bar.gd")
const Session = preload("res://scripts/world/lab_session.gd")
const LabCamera = preload("res://scripts/presentation/lab_camera.gd")
const World = preload("res://scripts/presentation/lab_world.gd")
const Overlay = preload("res://scripts/presentation/lab_overlay.gd")
const Hud = preload("res://scripts/presentation/lab_hud.gd")

const Order = preload("res://scripts/commands/command_order.gd")
var bar := ResidenceBar.new()
var medical := MedicalPanel.new()
var overlay: Overlay
var session: Session


func _init(hud: Hud, markers: Overlay, model: Session) -> void:
	overlay = markers
	session = model
	hud.scenario.text = "Lab"
	hud.scenario.tooltip_text = "Return to the command lab after Reset"
	overlay.fixture = session.house.layout.next_door(0)
	hud.add_child(bar)
	hud.move_child(bar, hud.line_panel.get_index())
	hud.add_child(medical)


func view(level: int) -> void:
	overlay.level = level
	overlay.fixture = session.house.layout.next_door(level)
	_clear_tags()


func _clear_tags() -> void:
	overlay.contact_tags.clear()
	overlay.features.clear()
	overlay.cover_tags.clear()


func focus(id: int) -> void:
	if id == -2:
		id = session.house.layout.next_door(overlay.level, overlay.fixture)
	overlay.fixture = id


func submit(action: StringName, selection: Array[int], contact_id: int, live: bool, options: Order.Options) -> String:
	if action in Session.Care.ACTIONS:
		return session.care(selection, action, contact_id, live, options)
	if action == &"Approach":
		return session.approach(selection, overlay.fixture, live, options)
	return session.interact(selection, action, overlay.fixture, live, options)


func sync(camera: LabCamera, world: World, available: bool, live: bool) -> void:
	var board := session.house.boards[overlay.level]
	if camera.map != board:
		_clear_tags()
		camera.map = board
		world.set_map(board, session.house, overlay.level)
	if live:
		available = available and session.plan.can_dispatch()
	bar.display(session.house, overlay.level, overlay.fixture, available)
