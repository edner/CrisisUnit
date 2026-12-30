extends RefCounted
## Mission-specific adapter. Public preflight never consults private condition or position.
const Care = preload("res://scripts/crisis/care_state.gd")
const Support = preload("res://scripts/crisis/medical_support.gd")
const Knowledge = preload("res://scripts/world/team_knowledge.gd")
const Board = preload("res://scripts/world/lab_map.gd")
const Npc = preload("res://scripts/world/npc_state.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const REACH := 1.25

class Reservations:
	var contacts: Dictionary[int, int] = {}
	var transfer := -1

	func release(order: Order) -> void:
		if contacts.get(order.contact_id) == order.id:
			contacts.erase(order.contact_id)
		if transfer == order.id:
			transfer = -1


var reservations := Reservations.new()
var _knowledge: Knowledge
var _people: Array[Npc]
var _support: Support
var _clock: Support.Clock


func _init(knowledge: Knowledge, people: Array[Npc], support: Support, clock: Support.Clock) -> void:
	_knowledge = knowledge
	_people = people
	_support = support
	_clock = clock


func exit_free(id: int, level: int, goal: Vector2) -> bool:
	# Never use a last sighting or private position as an obstacle.
	for item: Knowledge.Report in _knowledge.reports():
		if item.id != id and item.visible and item.level == level and item.position.distance_to(goal) < Board.RADIUS * 2:
			return false
	return true


static func in_reach(item: Knowledge.Report, origin: Vector2, board: Board) -> bool:
	return origin.distance_to(item.position) <= REACH and board.has_line_of_sight(origin, item.position)


static func inside(zones: Array[Rect2], point: Vector2) -> bool:
	for zone: Rect2 in zones:
		if zone.has_point(point):
			return true
	return false


func conflict(action: StringName, id: int, actor: int, level: int, origin: Vector2,
		board: Board, zones: Array[Rect2]) -> String:
	var item := _knowledge.report(id)
	if not item or not item.visible:
		return "Select a visible contact."
	if item.level != level:
		return "Select an agent on the contact's floor."
	if not in_reach(item, origin, board):
		return "Move closer to C%d." % id
	if not _knowledge.faces(id, actor):
		return "Face C%d with this agent." % id
	match action:
		Care.ASSESS:
			return ""
		Care.ASSIST:
			if item.assessed_at < 0:
				return "Assess C%d first." % id
			if item.condition not in ["Injured", "Critical"]:
				return "No assistance indicated."
		Care.ESCORT:
			if item.at_exit:
				return "Already at exit."
			if not item.assisted:
				if item.condition != "Healthy" or item.assessed_at < 0:
					return "Confirm health or complete assistance."
				if item.role != "Civilian" or not item.cooperative:
					return "Identify a civilian and confirm cooperation with Talk."
			if zones.is_empty():
				return "No evacuation area on this floor."
		Care.EVACUATE:
			if not item.assisted or not item.at_exit or not inside(zones, item.position):
				return "Escort to an evacuation area first."
			if not _support.available() or reservations.transfer >= 0:
				return "Medical support unavailable."
		_:
			return "Unknown care action."
	return ""


func reserve(candidate: Reservations, order: Order, fresh: bool, level: int, origin: Vector2,
		board: Board, zones: Array[Rect2], relocated: bool) -> bool:
	var id := order.contact_id
	if order.action not in Care.ACTIONS and order.action != &"Communicate":
		return id == -1
	if candidate.contacts.has(id) or _knowledge.subject(id) < 0:
		return false
	if order.action in Care.ACTIONS:
		if order.action == Care.EVACUATE:
			if candidate.transfer >= 0:
				return false
			candidate.transfer = order.id
		if order.action != Care.ESCORT and order.duration != Care.SECONDS[order.action]:
			return false
		if fresh and not conflict(order.action, id, order.actor, level, origin, board, zones).is_empty():
			return false
		if relocated:
			# Only structural constraints change. Keep the existing support claim
			# and leave the private condition and current pose to execution.
			var item := _knowledge.report(id)
			if item.level != level or not in_reach(item, origin, board):
				return false
	candidate.contacts[id] = order.id
	return true


func check(order: Order, origin: Vector2, heading: Vector2, level: int, board: Board,
		zones: Array[Rect2]) -> String:
	var id := order.contact_id
	if not _knowledge.faces(id, order.actor):
		return "Contact unavailable"
	var npc := _people[_knowledge.subject(id)]
	if npc.level != level or origin.distance_to(npc.position) > REACH \
			or board.sight(origin, heading, npc.position) != Board.Sight.FRONT:
		return "Contact unavailable"
	var active := order.state == Order.State.ACTIVE
	if order.action == Care.EVACUATE:
		if not inside(zones, npc.position) or not (_support.assigned(order.id) if active else _support.available()):
			return "Handoff unavailable"
	if order.action == Care.ESCORT:
		if not npc.care.escort_ready(npc.cooperative_civilian()):
			return "Reassess contact"
	if active:
		return "" if npc.care.valid(order.id) else "Reassess contact"
	return "" if npc.care.can_begin(order.action, npc.cooperative_civilian()) else "Reassess contact"


func follow(order: Order, previous: Vector2, point: Vector2, level: int, board: Board) -> void:
	var npc := _people[_knowledge.subject(order.contact_id)]
	if npc.care.valid(order.id) and npc.care.escort_ready(npc.cooperative_civilian()) and npc.level == level and previous.distance_to(npc.position) <= REACH \
			and board.has_line_of_sight(previous, npc.position):
		npc.position = point


func commit(order: Order) -> void:
	var npc := _people[_knowledge.subject(order.contact_id)]
	if order.state == Order.State.ACTIVE:
		if npc.care.begin(order.id, order.action, npc.cooperative_civilian()) and order.action == Care.EVACUATE:
			_support.assign(order.id)
		return
	var success := npc.care.finish(order.id, order.state == Order.State.DONE)
	if order.action == Care.EVACUATE:
		_support.release(order.id, success)
	if not success and order.action == Care.ESCORT:
		_knowledge.interrupt_escort(order.contact_id)
	if success:
		order.result = _knowledge.confirm(order.contact_id, order.actor, order.action, npc, _clock.elapsed)
