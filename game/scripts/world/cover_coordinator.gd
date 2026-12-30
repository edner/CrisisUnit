extends RefCounted
## One height per corner occupant. Reservations never grant protection.
const Layout = preload("res://scripts/world/cover_layout.gd")
const LabMap = preload("res://scripts/world/lab_map.gd")
const Plan = preload("res://scripts/command_plan.gd")
const MoveRoute = preload("res://scripts/world/move_route.gd")
const Order = preload("res://scripts/commands/command_order.gd")

var cover: Dictionary[int, Layout.Slot] = {}
var low: Array[bool] = []
var corners: Dictionary[int, Layout.Slot] = {}
var _positions: Array[Vector2]
var _levels: Array[int]


func reset(points: Array[Vector2], floors: Array[int]) -> void:
	_positions = points
	_levels = floors
	cover.clear()
	corners.clear()
	low.resize(points.size())
	low.fill(false)


func _same_level(a: int, b: int) -> bool:
	return _levels.is_empty() or _levels[a] == _levels[b]


func validate(layout: Layout, actors: Array[int], board: LabMap, partitions: Array[Rect2],
		origins: Dictionary[int, Vector2], plan: Plan, routes: Dictionary[int, MoveRoute]) -> Layout:
	for actor: int in actors:
		var slot := layout.slots[actor]
		var goal := slot.point
		if not _levels.is_empty() and slot.wall not in partitions:
			layout.error = "Choose a permanent wall."
			return layout
		if board.route(origins[actor], goal).is_empty():
			layout.error = "No route to cover for A%d." % (actor + 1)
			break
		for other: int in range(_positions.size()):
			if not _same_level(actor, other) or other == actor or _positions[other].distance_to(goal) >= LabMap.RADIUS * 2:
				continue
			if fits_occupant(slot, other):
				if actors.size() == 1:
					layout.joining = other
				continue
			# Pair may propose a new height for the occupant. This is only a
			# reservation. Two occupants already here must use the atomic swap.
			if slot.partner == other and _positions[other] == goal and _positions[actor] != goal:
				continue
			layout.error = "Corner needs one standing and one low agent." if slot.corner else "Cover position occupied."
			return layout
		for id: int in routes:
			if not _same_level(actor, plan.orders[id].actor) or plan.orders[id].actor == actor or slot.shares(routes[id].slot):
				continue
			if routes[id].points[-1].distance_to(goal) < LabMap.RADIUS * 2:
				layout.error = "Cover position reserved."
				return layout
	return layout


func fits_occupant(slot: Layout.Slot, actor: int) -> bool:
	if not slot or not slot.corner or slot.point != _positions[actor]:
		return false
	if low[actor] == (slot.role == Layout.Role.LOW):
		return false
	if corners.has(actor):
		return slot.shares(corners[actor])
	# A Move can leave a crouched occupant without wall protection. A queued
	# departure does not free that height until the body actually moves.
	return not cover.has(actor)


func partner_of(actor: int) -> int:
	for peer: int in range(_positions.size()):
		if peer != actor and _same_level(actor, peer) and (fits_occupant(corners.get(actor), peer) or fits_occupant(corners.get(peer), actor)):
			return peer
	return -1


func shared_normal(actor: int) -> Vector2:
	var peer := partner_of(actor)
	if peer < 0:
		return Vector2.ZERO
	return corners[actor].normal if corners.has(actor) else corners[peer].normal


func posture_conflict(actors: Array[int], plan: Plan, routes: Dictionary[int, MoveRoute]) -> String:
	for actor: int in actors:
		if plan.first_pending(actor) >= 0:
			return "A%d has an order. Finish or cancel it first." % (actor + 1)
		var peer := partner_of(actor)
		if peer >= 0 and not actors.has(peer):
			return "Select both agents sharing the corner to swap postures."
		for id: int in routes:
			if _same_level(actor, plan.orders[id].actor) and fits_occupant(routes[id].slot, actor):
				return "Wait for the other agent to arrive before swapping."
	return ""


func swap(actors: Array[int]) -> void:
	for actor: int in actors:
		low[actor] = not low[actor]
		var slot: Layout.Slot = cover.get(actor, corners.get(actor))
		if slot and slot.role != Layout.Role.SUPPORT:
			slot.role = Layout.Role.LOW if low[actor] else Layout.Role.STAND


func occupied(order: Order, age: float, plan: Plan, routes: Dictionary[int, MoveRoute]) -> bool:
	var route := routes[order.id]
	var goal := route.points[-1]
	var clearance := LabMap.RADIUS * 2.0
	for actor: int in range(_positions.size()):
		if actor == order.actor or not _same_level(actor, order.actor) or _positions[actor].distance_to(goal) >= clearance:
			continue
		var id := plan.first_pending(actor)
		# Crossing paths is allowed. Settling at the destination is occupancy.
		if routes.has(id) and plan.orders[id].state == Plan.State.ACTIVE \
				and _positions[actor] != goal and _positions[actor] != routes[id].points[-1]:
			continue
		if fits_occupant(route.slot, actor):
			continue
		# An independent Pair may approach while the other member changes
		# stance. Never enter its clearance radius on a promised height.
		if route.slot and route.slot.partner == actor and _positions[actor] == goal \
				and route.remaining(age)[0].distance_to(goal) >= clearance:
			continue
		return true
	return false


func settle(actor: int, slot: Layout.Slot) -> void:
	low[actor] = slot.role == Layout.Role.LOW
	if slot.corner:
		corners[actor] = slot
	else:
		corners.erase(actor)
