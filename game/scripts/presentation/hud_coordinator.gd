extends RefCounted

const MedicalPanel = preload("res://scripts/presentation/medical_panel.gd")
const LabMap = preload("res://scripts/world/lab_map.gd")
const Session = preload("res://scripts/world/lab_session.gd")
const World = preload("res://scripts/presentation/lab_world.gd")
const Overlay = preload("res://scripts/presentation/lab_overlay.gd")
const Hud = preload("res://scripts/presentation/lab_hud.gd")

const Order = preload("res://scripts/commands/command_order.gd")
var hud: Hud
var session: Session
var overlay: Overlay
var world: World
var medical: MedicalPanel


func _init(view: Hud, model: Session, markers: Overlay, scene: World, panel: MedicalPanel) -> void:
	hud = view
	session = model
	overlay = markers
	world = scene
	medical = panel


func units(selection: Array[int], aim: StringName) -> void:
	for i: int in range(session.positions.size()):
		world.units[i].visible = session.level_of(i) == overlay.level
		world.units[i].position = LabMap.world(overlay.display_point(i))
		var heading := session.headings[i]
		world.units[i].rotation.y = atan2(heading.x, heading.y)
		# A Cover pick previews future destinations only. Bodies show actual poses.
		world.pose(i, session.cover.get(i), session.lean(i), session.low[i])
	# A departing partner can free a height before its Move finishes.
	if aim != Session.COVER:
		hud.update_posture(session.posture_conflict(selection))


func contacts(selection: Array[int], contact_id: int, live: bool, on_view: bool, options: Order.Options) -> int:
	var reports := session.contacts()
	if contact_id <= 0 or contact_id > reports.size():
		contact_id = -1 if reports.is_empty() else 1
	overlay.contacts = reports
	overlay.focused = contact_id
	world.show_contacts(reports, overlay.level)
	for item: Session.Knowledge.Report in reports:
		if item.assisted:
			world.markers[item.id - 1].position = LabMap.world(overlay.contact_point(item))
	var conflict := session.talk_conflict(selection, contact_id, live)
	var order := session.pending_contact(contact_id)
	var calling := session.house != null and order != null and order.action == Session.TALK and order.state == Order.State.ACTIVE
	hud.contact_panel.display(reports[contact_id - 1] if contact_id > 0 else null, reports.size(), conflict, calling)
	if medical and medical.visible:
		var reasons: Dictionary[StringName, String] = {}
		for action: StringName in Session.Care.ACTIONS:
			reasons[action] = session.care_conflict(selection, action, contact_id, live, null if live else options)
			if not on_view or hud.timeline.picking():
				reasons[action] = "Finish editing and select one agent on this floor."
		var pending := ""
		if order:
			pending = "%s   ·   %s   #%d" % [order.action, Order.State.keys()[order.state].capitalize(), order.id + 1]
		medical.display(reports[contact_id - 1] if contact_id > 0 else null, session.crisis.support.report(),
				session.injury_report(), reasons, pending)
	if session.house != null and contact_id > 0:
		hud.contact_panel.title.text += " · " + ("G" if reports[contact_id - 1].level == 0 else "U")
	overlay.queue_redraw()
	return contact_id


func refresh(selection: Array[int], message: String, options: Order.Options, live: bool,
		aim: StringName, line: bool, low: bool) -> bool:
	overlay.selection = selection
	# A remembered prerequisite can fail or be cancelled while Next Order is
	# hidden. Revalidate the whole join before offering it to the player again.
	if not live and not options.dependencies.is_empty() and not session.plan.valid_options(options):
		options.dependencies.clear()
		if message.is_empty():
			message = "Join cleared • A prerequisite failed or was cancelled."
	var observe := Hud.ObserveMode.NORMAL
	if live and selection.any(session.can_peek):
		observe = Hud.ObserveMode.PEEK
		for actor: int in selection:
			var id := session.plan.first_pending(actor)
			if id >= 0 and session.plan.orders[id].held:
				observe = Hud.ObserveMode.HELD
				break
	if live and message.is_empty():
		if observe == Hud.ObserveMode.HELD and not session.plan.paused:
			message = "Peeking    •    Release to return    •    Identify on release after 1.2 s"
		else:
			message = session.live_conflict(selection)
	hud.refresh(session.plan, selection, message, options, live, aim, line, low,
			session.cover, session.low, observe)
	if session.house:
		hud.show_levels(session.house.levels)
	return message.is_empty()
