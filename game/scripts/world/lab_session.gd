extends RefCounted
## Translates lab intents to scheduler orders without depending on scene nodes.
const Plan = preload("res://scripts/command_plan.gd")
const House = preload("res://scripts/world/residence.gd")
const LabMap = preload("res://scripts/world/lab_map.gd")
const MoveRoute = preload("res://scripts/world/move_route.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const Edit = preload("res://scripts/commands/plan_edit.gd")
const Groups = preload("res://scripts/commands/agent_groups.gd")
const Npc = preload("res://scripts/world/npc_state.gd")
const Exercise = preload("res://scripts/crisis/residence_exercise.gd")
const Crisis = preload("res://scripts/crisis/lab_crisis.gd")
const Knowledge = preload("res://scripts/world/team_knowledge.gd")
const Medical = preload("res://scripts/world/medical_orders.gd")
const Care = Medical.Care
const NO_ZONES: Array[Rect2] = []
const TRAVEL := [&"Move", &"Cover", Care.ESCORT]
const TALK := &"Communicate"
const FACE := &"Face"
const COVER := &"Cover"
const Layout = preload("res://scripts/world/cover_layout.gd")
const TURN_SECONDS := 0.4
const OBSERVE_SECONDS := 1.2
const PEEK_TAP_SECONDS := 0.25
const OFFSETS: Array[Vector2] = [
	Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP,
	Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1),
]

signal map_changed(board: LabMap)

var plan := Plan.new()
var clock := Plan.Clock.new()
var crisis: Crisis
var _medical: Medical
var groups := Groups.new(LabMap.SPAWNS.size())
var house: House
var _exercise: Exercise
var _layout: House.Layout
var map := LabMap.new():
	get:
		return house.boards[0] if house else map
	set(value):
		if house or not value or map == value:
			return
		map = value
		# Revalidate once per replacement. Never reroute a confirmed action.
		for id: int in routes:
			if plan.orders[id].state == Plan.State.ACTIVE:
				var path := routes[id].points
				routes[id].path_valid = path == map.route(path[0], path[-1])
		for actor: int in cover.keys():
			if not map.walls.has(cover[actor].wall):
				cover.erase(actor)
		# A shared pair still occupies two heights until someone leaves.
		for actor: int in _corners.keys():
			if not map.walls.has(_corners[actor].wall) and partner_of(actor) < 0:
				_corners.erase(actor)
		_present()
		_perceive()
		map_changed.emit(map)

# Public render snapshots keep the continuous Move/Face API. Simulation, picking
# a shared cell and perception use only the committed pose below.
var positions: Array[Vector2] = []
var headings: Array[Vector2] = []
var _positions: Array[Vector2] = []
var _headings: Array[Vector2] = []
var _initial_headings: Dictionary[int, Vector2] = {}
var routes: Dictionary[int, MoveRoute] = {}
var cover: Dictionary[int, Layout.Slot] = {}
var low: Array[bool] = []
# Reaching the cell occupies a height. Only completing Cover grants protection.
var _corners: Dictionary[int, Layout.Slot] = {}
var _new_slots: Dictionary[int, Layout.Slot] = {}
var _peeks: Dictionary[int, float] = {}
# -1 means this actor was already at the requested endpoint.
var last_submission: Dictionary[int, int] = {}
var _targets: Dictionary[int, Vector2] = {}
var _skipped: Dictionary[int, bool] = {}
var _people: Array[Npc] = []
var _knowledge := Knowledge.new()
var _seed: int


func _init(seed_value := 5, residence := false, scenario: House.Layout = null,
		exercise: Exercise = null) -> void:
	_layout = scenario if scenario else (House.Layout.new() if residence else null)
	if _layout:
		_exercise = exercise if exercise else Exercise.new()
	_seed = seed_value
	plan.mission = clock
	clock.on_tick = _tick_crisis
	plan.start_check = _start_problem
	plan.execution_check = _execution_problem
	plan.sample_world = _sample_world
	plan.prepare_edit = _prepare_edit
	plan.cleared.connect(_on_clear)
	plan.commit_world = _commit_world
	reset()


func reset() -> void:
	plan.clear()


func _on_clear() -> void:
	last_submission.clear()
	_skipped.clear()
	_targets.clear()
	groups.clear()
	routes.clear()
	cover.clear()
	_corners.clear()
	_new_slots.clear()
	_peeks.clear()
	_positions = _layout.spawns.duplicate() if _layout else LabMap.SPAWNS.duplicate()
	low.resize(_positions.size())
	low.fill(false)
	_initial_headings.clear()
	var west := Vector2(-1, -2).normalized()
	_headings = [west, west, Vector2.RIGHT, Vector2.RIGHT]
	_people = Npc.scenario(_seed)
	crisis = Crisis.new(_seed, _people, clock)
	_knowledge = Knowledge.new()
	if _layout:
		house = House.new(_layout)
		_exercise.place(_people)
		_headings.fill(Vector2.UP)
		crisis.path = _exercise.route.duplicate()
		_knowledge.injury_report = _exercise.statement
	_medical = Medical.new(_knowledge, _people, crisis.support, clock)
	_present()
	_perceive()


func _tick_crisis(tick: int) -> void:
	var moved := crisis.step_on_floors(tick, house.boards) if house else crisis.step(tick, map)
	if moved:
		_perceive()


func level_of(actor: int) -> int:
	return house.levels[actor] if house else 0


func board_for(actor: int) -> LabMap:
	return house.boards[level_of(actor)] if house else map


func _same_level(a: int, b: int) -> bool:
	return level_of(a) == level_of(b)


func _split(actors: Array[int]) -> bool:
	return house != null and actors.any(func(actor: int) -> bool: return not _same_level(actors[0], actor))


func approach(actors: Array[int], id: int, live: bool, options: Order.Options = null) -> String:
	if not house or actors.size() != 1 or not groups.valid_members(actors):
		return "Select one agent."
	if id != -1 and id not in _layout.on_floor(level_of(actors[0])):
		return "Select an opening on this floor."
	var point := House.approach(id, _move_origin(actors[0]) if live else _origin(actors[0]), _layout)
	return live_move(actors, point) if live else queue_move(actors, point, options)


func interact(actors: Array[int], action: StringName, id: int, live: bool, options: Order.Options = null) -> String:
	if not house or actors.size() != 1 or action not in House.ACTIONS:
		return "Select one agent and an opening."
	var error := live_conflict(actors, action) if live else _validate(actors, options)
	if not error.is_empty():
		return error
	var actor := actors[0]
	error = house.problem(actor, _origin(actor), action, id)
	if not error.is_empty():
		return error
	var duration := 1.5 if action == House.STAIRS else (OBSERVE_SECONDS if action == House.INSPECT else 0.8)
	var change := Edit.insert(actor, action, duration, options)
	change.door_id = id
	error = _submit(actors, [change], live)
	return "" if error.is_empty() else "Check the landing, doorway and pending routes."


func committed_position(actor: int) -> Vector2:
	return _positions[actor]


func contacts() -> Array[Knowledge.Report]:
	return _knowledge.reports()


func lean(actor: int) -> Vector2:
	if not _peeks.has(actor) or not can_peek(actor):
		return Vector2.ZERO
	return cover[actor].lean * smoothstep(0.0, 0.4, plan.elapsed - _peeks[actor])


func protected_from(actor: int, source: Vector2) -> bool:
	if not cover.has(actor) or _peeks.has(actor) or not source.is_finite():
		return false
	var slot := cover[actor]
	return slot.role != Layout.Role.SUPPORT and board_for(actor).wall_between(slot.wall, _positions[actor], source)


func _perceive(observers: Array[int] = []) -> void:
	var eyes := _positions if _peeks.is_empty() else _positions.duplicate()
	for actor: int in _peeks:
		eyes[actor] += lean(actor)
	var facing := _headings
	if house and not house.inspecting.is_empty():
		eyes = eyes.duplicate()
		facing = facing.duplicate()
		house.inspect_view(eyes, facing, plan.elapsed)
	_knowledge.sample(map, eyes, facing, _people, plan.round_id, plan.elapsed, observers, clock.elapsed, house)


func _can_reach(actor: int, contact_id: int) -> bool:
	if not _knowledge.faces(contact_id, actor):
		return false
	var npc := _people[_knowledge.subject(contact_id)]
	return (npc.available() or npc.state == Npc.State.COMMUNICATING) and board_for(actor).sight(
			_positions[actor], _headings[actor], npc.position) == LabMap.Sight.FRONT


func talk_conflict(actors: Array[int], contact_id: int, live: bool) -> String:
	if actors.size() != 1 or not groups.valid_members(actors):
		return "Select one agent."
	var error := live_conflict(actors, TALK) if live else _validate(actors, null)
	if not error.is_empty():
		return error
	if _knowledge.sees(contact_id, actors[0]) and not _knowledge.faces(contact_id, actors[0]):
		return "Peripheral view • Press F and face C%d first." % contact_id
	if not _can_reach(actors[0], contact_id) or _knowledge.report(contact_id).condition == "Deceased":
		return "Select a visible, unresolved contact seen by this agent."
	if pending_contact(contact_id):
		return "Contact C%d already reserved by #%d." % [contact_id, pending_contact(contact_id).id + 1]
	return ""


func communicate(actors: Array[int], contact_id: int, live: bool, options: Order.Options = null) -> String:
	var problem := talk_conflict(actors, contact_id, live)
	if not problem.is_empty():
		return problem
	var op := Edit.insert(actors[0], TALK, 1.2, options)
	op.contact_id = contact_id
	return _submit(actors, [op], live)


func _zones(actor: int) -> Array[Rect2]:
	return _layout.floors[level_of(actor)].exits if house else NO_ZONES


func injury_report() -> String:
	return _knowledge.injury_report


func pending_contact(id: int) -> Order:
	return plan.orders[_medical.reservations.contacts[id]] if _medical.reservations.contacts.has(id) else null


func care_conflict(actors: Array[int], action: StringName, id: int, live: bool,
		options: Order.Options = null) -> String:
	return _care(actors, action, id, live, options, true)


func care(actors: Array[int], action: StringName, id: int, live: bool, options: Order.Options = null) -> String:
	return _care(actors, action, id, live, options, false)


func _care(actors: Array[int], action: StringName, id: int, live: bool, options: Order.Options, preview: bool) -> String:
	if actors.size() != 1 or not groups.valid_members(actors):
		return "Select one agent."
	var problem := live_conflict(actors, action) if live else _validate(actors, options)
	if not problem.is_empty():
		return problem
	if pending_contact(id):
		return "C%d reserved by #%d." % [id, pending_contact(id).id + 1]
	var actor := actors[0]
	problem = _medical.conflict(action, id, actor, level_of(actor), _origin(actor), board_for(actor), _zones(actor))
	if not problem.is_empty():
		return problem
	var op := Edit.insert(actor, action, Care.SECONDS.get(action, 1.0), options)
	op.contact_id = id
	# Probe the same public transaction as submission, without running live
	# execution checks or publishing routes, claims or scheduler events.
	var lanes: Dictionary[int, Array] = {}
	for member: int in range(_positions.size()):
		if plan.first_pending(member) >= 0:
			lanes[member] = plan.queue_for(member)
	var draft := Edit.new(plan.orders, lanes, plan.running or live, plan.elapsed, live)
	if not (draft.stage_live(op) if live else draft.apply([op])) or (live and options != null):
		return "Invalid plan or blocked route."
	if action == Care.ESCORT:
		var goal := _escort_destination(draft, actor)
		if not goal.is_finite():
			return "No route to a free evacuation area."
		if not preview:
			_targets[plan.orders.size()] = goal
	elif not _stage_edit(draft, {}, false):
		return "Invalid plan or blocked route."
	return "" if preview else _submit(actors, [op], live)


func _escort_destination(draft: Edit, actor: int) -> Vector2:
	var order := draft.orders[-1]
	var best := Vector2.INF
	var duration := INF
	# All candidates share the same speed and settle time. Layout order wins ties.
	for zone: Rect2 in _zones(actor):
		var goal := zone.get_center().snappedf(LabMap.CELL)
		if not zone.has_point(goal):
			continue
		var targets: Dictionary[int, Vector2] = {order.id: goal}
		if _stage_edit(draft, targets, false) and order.duration < duration:
			best = goal
			duration = order.duration
	return best


func preview_cover(actors: Array[int], point: Vector2, live: bool, alternate := false,
		low_first := false) -> Layout:
	var layout := Layout.new()
	layout.error = live_conflict(actors, COVER) if live else _validate(actors, null)
	if not layout.error.is_empty():
		return layout
	if _split(actors):
		layout.error = "Select agents on one floor."
		return layout
	var board := board_for(actors[0])
	layout.arrange(board, actors, point, _origin(actors[0]), alternate, low_first)
	if not layout.error.is_empty():
		return layout
	for actor: int in actors:
		var slot := layout.slots[actor]
		var goal := slot.point
		if house and slot.wall not in _layout.floors[level_of(actor)].partitions:
			layout.error = "Choose a permanent wall."
			return layout
		if board.route(_origin(actor), goal).is_empty():
			layout.error = "No route to cover for A%d." % (actor + 1)
			break
		for other: int in range(_positions.size()):
			if not _same_level(actor, other) or other == actor or _positions[other].distance_to(goal) >= LabMap.RADIUS * 2:
				continue
			if _fits_occupant(slot, other):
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


func take_cover(actors: Array[int], point: Vector2, live: bool, alternate := false,
		options: Order.Options = null, low_first := false) -> String:
	var layout := preview_cover(actors, point, live, alternate, low_first)
	if not layout.error.is_empty():
		return layout.error
	var changes: Array[Edit.Change] = []
	for actor: int in actors:
		var id := plan.orders.size() + changes.size()
		var slot := layout.slots[actor]
		_targets[id] = slot.point
		_new_slots[id] = slot
		changes.append(Edit.insert(actor, COVER, Layout.SETTLE, options))
	return _submit(actors, changes, live)


func _fits_occupant(slot: Layout.Slot, actor: int) -> bool:
	if not slot or not slot.corner or slot.point != _positions[actor]:
		return false
	if low[actor] == (slot.role == Layout.Role.LOW):
		return false
	if _corners.has(actor):
		return slot.shares(_corners[actor])
	# A Move can leave a crouched occupant without wall protection. A queued
	# departure does not free that height until the body actually moves.
	return not cover.has(actor)


func partner_of(actor: int) -> int:
	for peer: int in range(_positions.size()):
		if peer != actor and _same_level(actor, peer) and (_fits_occupant(_corners.get(actor), peer) or _fits_occupant(_corners.get(peer), actor)):
			return peer
	return -1


func shared_normal(actor: int) -> Vector2:
	var peer := partner_of(actor)
	if peer < 0:
		return Vector2.ZERO
	return _corners[actor].normal if _corners.has(actor) else _corners[peer].normal


func posture_conflict(actors: Array[int]) -> String:
	# Stance is an instantaneous setting for idle agents, independent of route time.
	if actors.is_empty() or not groups.valid_members(actors):
		return "Select agents first."
	if plan.paused or clock.paused:
		return "Paused • Resume or set the posture in a Cover preview."
	for actor: int in actors:
		if plan.first_pending(actor) >= 0:
			return "A%d has an order. Finish or cancel it first." % (actor + 1)
		var peer := partner_of(actor)
		if peer >= 0 and not actors.has(peer):
			return "Select both agents sharing the corner to swap postures."
		for id: int in routes:
			if _same_level(actor, plan.orders[id].actor) and _fits_occupant(routes[id].slot, actor):
				return "Wait for the other agent to arrive before swapping."
	return ""


func switch_posture(actors: Array[int]) -> String:
	var conflict := posture_conflict(actors)
	if not conflict.is_empty():
		return conflict
	for actor: int in actors:
		low[actor] = not low[actor]
		var slot: Layout.Slot = cover.get(actor, _corners.get(actor))
		if slot and slot.role != Layout.Role.SUPPORT:
			slot.role = Layout.Role.LOW if low[actor] else Layout.Role.STAND
	return ""


func _valid_face(origin: Vector2, point: Vector2) -> bool:
	return point.is_finite() and map.bounds.has_point(point) and origin.distance_to(point) >= 0.1


func face(actors: Array[int], point: Vector2, live: bool, options: Order.Options = null) -> String:
	var conflict := live_conflict(actors, FACE) if live else _validate(actors, options)
	if not conflict.is_empty():
		return conflict
	if _split(actors):
		return "Select agents on one floor."
	var changes: Array[Edit.Change] = []
	for actor: int in actors:
		var origin := _positions[actor] if live else _origin(actor)
		if not _valid_face(origin, point):
			return "Choose a point on the map away from A%d." % (actor + 1)
		var op := Edit.insert(actor, FACE, TURN_SECONDS, options)
		op.face_point = point
		changes.append(op)
	return _submit(actors, changes, live)


func queue_action(actors: Array[int], action: String, options: Order.Options = null) -> String:
	var error := _validate(actors, options)
	if not error.is_empty():
		return error
	return _action(actors, action, options, false)


func can_peek(actor: int) -> bool:
	if not cover.has(actor) or not cover[actor].corner:
		return false
	var board := board_for(actor)
	return board.walls.has(cover[actor].wall) and board.has_line_of_sight(
			_positions[actor], _positions[actor] + cover[actor].lean)


func release_peek(pressed: Array[Order], allow_tap := true) -> void:
	plan.release_held(pressed, PEEK_TAP_SECONDS if allow_tap else 0.0)


func _action(actors: Array[int], action: StringName, options: Order.Options, live: bool,
		hold_peek := false) -> String:
	if action == &"Move":
		return _plan_moves(actors, Vector2.ZERO, true, options, live)
	if action not in [&"Observe", &"Hold"]:
		return "Unknown action."
	var changes: Array[Edit.Change] = []
	for actor: int in actors:
		var op := Edit.insert(actor, action, OBSERVE_SECONDS if action == &"Observe" else 1.2, options)
		op.hold_open = live and hold_peek and action == &"Observe" and can_peek(actor)
		changes.append(op)
	return _submit(actors, changes, live)


func queue_move(actors: Array[int], target: Vector2, options: Order.Options = null) -> String:
	var error := _validate(actors, options)
	if not error.is_empty():
		return error
	if not board_for(actors[0]).walkable(target):
		return "Route blocked • Choose open ground."
	return _plan_moves(actors, target.snappedf(LabMap.CELL), false, options)


func live_conflict(actors: Array[int], action: StringName = &"Move") -> String:
	if actors.is_empty():
		return "Select an agent first."
	if not groups.valid_members(actors):
		return "Invalid selection."
	if plan.can_execute():
		return "Plan pending • Press GO to start or Tab to edit."
	if plan.paused or clock.paused:
		return "Paused • Resume explicitly before issuing live commands."
	if not plan.can_dispatch():
		return "Waiting for the current command batch."
	for actor: int in actors:
		if plan.accepts_live(actor, action):
			continue
		var id := plan.first_pending(actor)
		var state := plan.control_state(actor)
		if state == Plan.ControlState.REDIRECTABLE:
			return "A%d is moving. Redirect with Move or wait for arrival." % (actor + 1)
		var reason := "synchronized" if state == Plan.ControlState.SYNCHRONIZED else "committed"
		return "A%d • Order #%d is %s. Tab to review the plan." % [actor + 1, id + 1, reason]
	return ""


func live_move(actors: Array[int], target: Vector2) -> String:
	var conflict := live_conflict(actors)
	if not conflict.is_empty():
		return conflict
	if not target.is_finite() or not board_for(actors[0]).walkable(target):
		return "Route blocked • Choose open ground."
	return _plan_moves(actors, target.snappedf(LabMap.CELL), false, null, true)


func live_action(actors: Array[int], action: StringName, hold_peek := false) -> String:
	var conflict := live_conflict(actors, action)
	if not conflict.is_empty():
		return conflict
	return _action(actors, action, null, true, hold_peek)


func _validate(actors: Array[int], options: Order.Options) -> String:
	if not plan.can_plan():
		return "Plan locked during execution."
	if actors.is_empty():
		return "Select an agent first."
	if not groups.valid_members(actors):
		return "Invalid selection."
	if not plan.valid_options(options):
		return "Invalid delay, timeout or dependency."
	return ""


func _origin(actor: int, before := -1) -> Vector2:
	var queue := plan.queue_for(actor)
	var end := queue.size() if before < 0 else queue.find(before)
	for i: int in range(end - 1, -1, -1):
		if routes.has(queue[i]):
			return routes[queue[i]].points[-1]
	return _positions[actor]


func _available(candidate: Vector2, reserved: Array[Vector2]) -> bool:
	for point: Vector2 in reserved:
		if point.distance_to(candidate) < LabMap.RADIUS * 2.0:
			return false
	return true


func _move_origin(actor: int) -> Vector2:
	# Only a redirectable live Move can be replaced mid-segment.
	var id := plan.first_pending(actor)
	if routes.has(id) and plan.orders[id].state == Plan.State.ACTIVE and routes[id].path_valid \
			and not routes[id].slot:
		return routes[id].remaining(plan.elapsed - plan.orders[id].since)[0]
	return _positions[actor]


func _plan_moves(actors: Array[int], target: Vector2, use_pads: bool, options: Order.Options,
		live := false) -> String:
	# Validate the whole group before touching the plan.
	if _split(actors):
		return "Select agents on one floor."
	var assigned: Array[Vector2] = []
	var pending: Dictionary[int, MoveRoute] = {}
	for actor: int in actors:
		var reserved := assigned.duplicate()
		# There is no dependency on other agents vacating a cell in this run.
		for other: int in range(_positions.size()):
			if other != actor and _same_level(actor, other):
				reserved.append(_positions[other])
		for id: int in routes:
			var owner := plan.orders[id].actor
			if owner != actor and _same_level(owner, actor) and not (live and actors.has(owner)):
				reserved.append(routes[id].points[-1])
		var origin := _move_origin(actor) if live else _origin(actor)
		var goal := LabMap.pad(actor) if use_pads else target
		var exact := use_pads or actor == actors[0]
		for offset: Vector2 in OFFSETS:
			if exact and offset != Vector2.ZERO:
				break
			var candidate := goal + offset
			if not _available(candidate, reserved):
				continue
			var path := board_for(actor).route(origin, candidate)
			if path.is_empty():
				continue
			var option := MoveRoute.new(path)
			if not pending.has(actor) or option.duration < pending[actor].duration:
				pending[actor] = option
		if not pending.has(actor):
			return "Route blocked for A%d • Choose a free area." % (actor + 1)
		assigned.append(pending[actor].points[-1])
	var changes: Array[Edit.Change] = []
	for actor: int in pending:
		var route := pending[actor]
		if live and route.duration <= 0 and plan.first_pending(actor) >= 0:
			_targets.clear()
			return "A%d is at that cell. Choose a new destination." % (actor + 1)
		if route.duration > 0.0:
			_targets[plan.orders.size() + changes.size()] = route.points[-1]
			changes.append(Edit.insert(actor, &"Move", route.duration, options))
	return _submit(actors, changes, live)


func _submit(actors: Array[int], changes: Array[Edit.Change], live := false) -> String:
	var first := plan.orders.size()
	var ok := changes.is_empty() or (plan.dispatch_live(changes) if live else plan.apply_edits(changes))
	_targets.clear()
	_new_slots.clear()
	if not ok:
		return "Invalid plan or blocked route."
	if plan.orders.size() < first + changes.size():
		return "Session reset during submission."
	last_submission.clear()
	for actor: int in actors:
		last_submission[actor] = -1
		_skipped[actor] = true
	for index: int in range(changes.size()):
		var actor := changes[index].actor
		last_submission[actor] = first + index
		_skipped.erase(actor)
	return "Already at this destination." if changes.is_empty() else ""


func skipped(actor: int) -> bool:
	return _skipped.has(actor)


func retarget_move(id: int, target: Vector2) -> bool:
	if not plan.can_edit_timing(id) or not routes.has(id) or not board_for(plan.orders[id].actor).walkable(target):
		return false
	if plan.orders[id].action != &"Move":
		return false
	_targets[id] = target.snappedf(LabMap.CELL)
	var ok := plan.apply_edits([Edit.replace_action(id, &"Move", routes[id].duration)])
	_targets.clear()
	return ok


func _prepare_edit(draft: Edit) -> bool:
	return _stage_edit(draft, _targets, true)


func _stage_edit(draft: Edit, targets: Dictionary[int, Vector2], publish: bool) -> bool:
	# Stage every preview in the proposed FIFO order. Keep a moving agent's
	# polyline and start time intact. Its endpoint anchors subsequent moves.
	var staged: Dictionary[int, MoveRoute] = {}
	# Pending orders are the reservation ledger, including paused insertions.
	var reserved := Medical.Reservations.new()
	for actor: int in draft.queues:
		if actor >= _positions.size():
			return false
		var origin := _move_origin(actor) if draft.live else _positions[actor]
		for id: int in draft.queues[actor]:
			var order := draft.orders[id]
			if order.action == FACE:
				if not _valid_face(origin, order.face_point):
					return false
			elif order.face_point != Vector2.INF:
				return false
			if order.action == TALK and id >= plan.orders.size() and not _can_reach(actor, order.contact_id):
				return false
			var fresh := id >= plan.orders.size()
			var relocated := not fresh and order.editable() and order.action in Care.ACTIONS \
					and _origin(actor, id) != origin
			if not _medical.reserve(reserved, order, fresh, level_of(actor),
					origin, board_for(actor), _zones(actor), relocated):
				return false
			if order.action not in TRAVEL:
				continue
			if not targets.has(id) and not routes.has(id):
				return false
			if order.state == Plan.State.ACTIVE or (draft.live and not targets.has(id)):
				staged[id] = routes[id]
				origin = routes[id].points[-1]
				continue
			var goal := targets[id] if targets.has(id) else routes[id].points[-1]
			if order.action == Care.ESCORT:
				if not Medical.inside(_zones(actor), goal):
					return false
				if fresh and not _medical.exit_free(order.contact_id, level_of(actor), goal):
					return false
			var path := board_for(actor).route(origin, goal)
			if path.is_empty():
				return false
			var route := MoveRoute.new(path)
			if order.action == COVER:
				route.slot = _new_slots.get(id) if targets.has(id) else routes[id].slot
				if not route.slot or route.slot.point != goal or not board_for(actor).walls.has(route.slot.wall):
					return false
			elif (route.duration <= 0 and order.action != Care.ESCORT) or (routes.has(id) and routes[id].slot):
				return false
			staged[id] = route
			order.duration = route.duration + (Layout.SETTLE if route.slot or order.action == Care.ESCORT else 0.0)
			origin = goal
	for id: int in staged:
		var actor := draft.orders[id].actor
		if draft.orders[id].state == Plan.State.ACTIVE or (draft.live and not targets.has(id)):
			continue
		var goal := staged[id].points[-1]
		var slot := staged[id].slot
		for other: int in range(_positions.size()):
			if not _same_level(actor, other) or other == actor or goal.distance_to(_positions[other]) >= LabMap.RADIUS * 2:
				continue
			if _fits_occupant(slot, other):
				continue
			if slot and slot.partner == other and _positions[other] == goal and _positions[actor] != goal \
					and _paired_route(slot, staged, draft):
				continue
			return false
		for other: int in staged:
			if not _same_level(actor, draft.orders[other].actor) or draft.orders[other].actor == actor or goal.distance_to(staged[other].points[-1]) >= LabMap.RADIUS * 2:
				continue
			if not slot or not slot.shares(staged[other].slot):
				return false
	if house and not house.validate(draft, staged, _positions):
		return false
	if not publish:
		return true
	# The transaction has passed all checks. Freeze replaced Moves at the
	# exact redirect time before discarding their original polylines.
	for id: int in draft.redirected:
		_commit_pose(plan.orders[id], plan.elapsed)
	_medical.reservations = reserved
	routes = staged
	return true


func _paired_route(slot: Layout.Slot, staged: Dictionary[int, MoveRoute], draft: Edit) -> bool:
	for id: int in staged:
		if draft.orders[id].actor == slot.partner and slot.shares(staged[id].slot):
			return true
	return false


func visible_path(id: int) -> PackedVector2Array:
	var order := plan.orders[id]
	if not routes[id].path_valid:
		return PackedVector2Array()
	if order.state == Plan.State.ACTIVE:
		return routes[id].remaining(_display_time(order) - order.since)
	return routes[id].points


func _display_time(order: Order) -> float:
	var route: MoveRoute = routes.get(order.id)
	if route and route.slot and _positions[order.actor] != route.slot.point:
		# Hold the final fraction of a tick until the body and height arrive
		# together. Never draw the endpoint early or rewind the visible path.
		var arrival := order.since + route.duration
		var prior := floorf(arrival * Plan.CHECK_HZ) / Plan.CHECK_HZ
		return minf(plan.elapsed, maxf(prior, order.since))
	return plan.elapsed


func can_go() -> bool:
	return plan.can_execute() or (not plan.running and not clock.active)


func go() -> bool:
	if plan.can_execute():
		return plan.execute()
	if plan.running or clock.active:
		return false
	clock.resume()
	return true


func pause_mission() -> void:
	if plan.running:
		plan.paused = true
	elif clock.started:
		clock.paused = true


func resume_mission() -> void:
	if not clock.paused or plan.can_execute():
		return
	if plan.running:
		plan.paused = false
	else:
		clock.resume()


func advance(delta: float) -> void:
	plan.advance(delta)
	_present()


func _present() -> void:
	positions.assign(_positions)
	headings.assign(_headings)
	for id: int in _initial_headings:
		if routes.has(id) and not routes[id].path_valid:
			continue
		var order := plan.orders[id]
		_sample_pose(order, _display_time(order), positions, headings)


func _sample_world(at: float) -> void:
	for id: int in _initial_headings:
		_commit_pose(plan.orders[id], at)
	_perceive()


func _commit_pose(order: Order, at: float) -> void:
	var route: MoveRoute = routes.get(order.id)
	if route and not route.path_valid:
		return
	var age := at - order.since
	if route and route.slot:
		var slot := route.slot
		# A failed approach cannot publish an unsafe final sample, even when
		# interrupted between two ticks or during the terminal event batch.
		if not board_for(order.actor).walls.has(slot.wall) or not board_for(order.actor).walkable(slot.point) or _occupied(order, age):
			return
		if age >= route.duration and slot.role != Layout.Role.SUPPORT:
			low[order.actor] = slot.role == Layout.Role.LOW
			if slot.corner:
				_corners[order.actor] = slot
			else:
				_corners.erase(order.actor)
	var previous := _positions[order.actor]
	_sample_pose(order, at, _positions, _headings)
	if order.action == Care.ESCORT and at > order.since:
		_medical.follow(order, previous, _positions[order.actor], level_of(order.actor), board_for(order.actor))
	if _corners.has(order.actor) and _positions[order.actor] != _corners[order.actor].point:
		_corners.erase(order.actor)


func _sample_pose(order: Order, at: float, points: Array[Vector2], facing: Array[Vector2]) -> void:
	var start := _initial_headings[order.id]
	var actor := order.actor
	var seconds := at - order.since
	if order.action == FACE:
		var goal := points[actor].direction_to(order.face_point)
		facing[actor] = MoveRoute.turn(start, goal, seconds / order.duration)
	elif routes.has(order.id):
		var route := routes[order.id]
		points[actor] = route.remaining(seconds)[0]
		facing[actor] = route.heading_at(seconds, start)
		if route.slot and seconds >= route.duration:
			points[actor] = route.slot.point
			facing[actor] = MoveRoute.turn(facing[actor], route.slot.heading,
					(seconds - route.duration) / Layout.SETTLE)


func _start_problem(order: Order) -> String:
	if order.held and (order.action != &"Observe" or not can_peek(order.actor)):
		return "Only a corner peek can be held."
	if order.action == FACE:
		return "" if _valid_face(_positions[order.actor], order.face_point) else "Invalid facing point"
	if order.action == Care.ESCORT and order.immediate:
		var reason := _check_care(order)
		if not reason.is_empty():
			return reason
	if order.action == TALK or order.action in House.ACTIONS \
			or (order.action in Care.ACTIONS and order.action != Care.ESCORT):
		return _execution_problem(order)
	if order.action not in TRAVEL:
		return ""
	if order.immediate:
		# The live start and its full world validation share one transaction.
		# _prepare_edit builds and checks the proposed route before publication.
		return "" if _targets.has(order.id) else "Missing live destination"
	if not routes.has(order.id):
		return "Missing route"
	var path := routes[order.id].points
	if path != board_for(order.actor).route(_positions[order.actor], path[-1]):
		return "Route changed before departure"
	return _execution_problem(order)


func _check_care(order: Order) -> String:
	var actor := order.actor
	if actor < 0 or actor >= _positions.size():
		return "Invalid agent"
	return _medical.check(order, _positions[actor], _headings[actor], level_of(actor), board_for(actor), _zones(actor))


func _execution_problem(order: Order) -> String:
	if order.action in Care.ACTIONS:
		var reason := _check_care(order)
		if not reason.is_empty() or order.action != Care.ESCORT:
			return reason
	if order.action in House.ACTIONS:
		if not house or order.actor < 0 or order.actor >= _positions.size():
			return "Invalid location"
		return house.problem(order.actor, _positions[order.actor], order.action, order.door_id)
	if order.action == &"Observe" and _peeks.has(order.actor) and not can_peek(order.actor):
		return "Cover wall unavailable"
	if order.action == TALK:
		if not _can_reach(order.actor, order.contact_id):
			return "Contact unavailable"
		# Time alone cannot report a loss. Only a completed, visible attempt can yield no reply.
		if order.since >= 0 and plan.elapsed >= order.since + order.duration:
			var npc := _people[_knowledge.subject(order.contact_id)]
			if npc.deceased():
				return "No reply"
		return ""
	if order.action not in TRAVEL:
		return ""
	var route := routes[order.id]
	if route.slot and not board_for(order.actor).walls.has(route.slot.wall):
		return "Cover wall unavailable"
	var goal := route.points[-1]
	if not board_for(order.actor).walkable(goal):
		return "Destination blocked"
	if not route.path_valid:
		return "Route changed during execution"
	var age := plan.elapsed - order.since if order.since >= 0 else 0.0
	return "Destination occupied" if _occupied(order, age) else ""


func _occupied(order: Order, age: float) -> bool:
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
		if _fits_occupant(route.slot, actor):
			continue
		# An independent Pair may approach while the other member changes
		# stance. Never enter its clearance radius on a promised height.
		if route.slot and route.slot.partner == actor and _positions[actor] == goal \
				and route.remaining(age)[0].distance_to(goal) >= clearance:
			continue
		return true
	return false


func _commit_world(batch: Array[Plan.Event]) -> void:
	var observers: Array[int] = []
	var changed := false
	for event: Plan.Event in batch:
		var id := event.order_id
		var order := plan.orders[id]
		if order.contact_id > 0 and not order.pending():
			_medical.reservations.release(order)
		if order.since < 0:
			# An aborted waiting Move owns a preview, even before departure.
			routes.erase(id)
			continue
		changed = true
		if house and order.action in House.ACTIONS:
			house.commit(order)
			if order.state == Plan.State.DONE:
				if order.action == House.INSPECT:
					observers.append(order.actor)
				elif order.action == House.STAIRS:
					cover.erase(order.actor)
					_corners.erase(order.actor)
		if order.action == &"Observe":
			if order.state == Plan.State.ACTIVE and can_peek(order.actor):
				_peeks[order.actor] = order.since
			elif order.state == Plan.State.DONE:
				if order.immediate and order.duration + Plan.TIME_EPSILON < OBSERVE_SECONDS:
					_peeks.erase(order.actor)
					order.result = "Returned before identification"
				else:
					observers.append(order.actor)
			else:
				_peeks.erase(order.actor)
		if order.action == TALK:
			var npc := _people[_knowledge.subject(order.contact_id)]
			match order.state:
				Plan.State.ACTIVE:
					npc.begin()
				Plan.State.DONE:
					npc.complete()
					order.result = npc.reaction(false)
					if house:
						_knowledge.record_reply(order.contact_id, order.result)
				Plan.State.FAILED, Plan.State.CANCELLED:
					npc.interrupt()
					if house and order.failure_reason == "No reply":
						_knowledge.record_reply(order.contact_id, "")
		if order.action in TRAVEL or order.action == FACE:
			if order.state == Plan.State.ACTIVE:
				_initial_headings[id] = _headings[order.actor]
				if order.action != FACE:
					cover.erase(order.actor)
					if order.action == COVER and routes[id].duration == 0.0:
						_commit_pose(order, order.since)
			elif _initial_headings.has(id):
				# A redirect already replaced the old route at the current pose.
				_commit_pose(order, order.finished_at)
				if order.state == Plan.State.DONE and routes.has(id):
					_positions[order.actor] = routes[id].points[-1]
					if routes[id].slot:
						cover[order.actor] = routes[id].slot
						order.result = routes[id].slot.label()
				_initial_headings.erase(id)
				routes.erase(id)
		if order.action in Care.ACTIONS:
			_medical.commit(order)
	if not changed:
		return
	if house:
		# A closure committed with the final inspection sample takes priority.
		for actor: int in house.inspecting.keys():
			var inspection := house.inspecting[actor]
			if not house.is_open(inspection.door_id):
				house.inspecting.erase(actor)
				if observers.has(actor):
					observers.erase(actor)
					inspection.result = "Door closed"
	_present()
	_perceive(observers)
	if observers.is_empty():
		return
	var reports := contacts()
	# Identify from the exposed sample, then return to the protected viewpoint.
	var returned := false
	for actor: int in observers:
		if _peeks.erase(actor) or (house and house.inspecting.erase(actor)):
			returned = true
	if returned:
		_perceive()
	for event: Plan.Event in batch:
		var order := plan.orders[event.order_id]
		if order.action not in [&"Observe", House.INSPECT] or order.state != Plan.State.DONE or not observers.has(order.actor):
			continue
		var found := PackedStringArray()
		var peripheral := false
		for item: Knowledge.Report in reports:
			if item.visible and item.frontal_sources.has(order.actor):
				found.append("C%d" % item.id)
			elif item.visible and item.sources.has(order.actor):
				peripheral = true
		if found.is_empty():
			order.result = "Peripheral only • F to face" if peripheral else "No contacts"
		else:
			order.result = "Identified " + ", ".join(found)
