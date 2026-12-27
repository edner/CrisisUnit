extends RefCounted
## Translates lab intents to scheduler orders without depending on scene nodes.
const Plan = preload("res://scripts/command_plan.gd")
const LabMap = preload("res://scripts/world/lab_map.gd")
const MoveRoute = preload("res://scripts/world/move_route.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const Groups = preload("res://scripts/commands/agent_groups.gd")
const OFFSETS: Array[Vector2] = [
	Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP,
	Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1),
]

var plan := Plan.new()
var groups := Groups.new(LabMap.SPAWNS.size())
var map := LabMap.new()
var positions: Array[Vector2] = []
var routes: Dictionary[int, MoveRoute] = {}


func _init() -> void:
	plan.start_check = _start_problem
	plan.execution_check = _movement_problem
	plan.completed.connect(_on_completed)
	plan.cancelled.connect(_on_stopped)
	plan.failed.connect(_on_stopped)
	reset()


func reset() -> void:
	plan.clear()
	groups.clear()
	routes.clear()
	positions = LabMap.SPAWNS.duplicate()


func queue_action(actors: Array[int], action: String, options: Order.Options = null) -> String:
	var error := _validate(actors, options)
	if not error.is_empty():
		return error
	if action == "Move":
		return _plan_moves(actors, Vector2.ZERO, true, options)
	if action not in ["Observe", "Hold"]:
		return "Unknown action."
	for actor: int in actors:
		plan.enqueue(actor, action, 1.2, options)
	return ""


func queue_move(actors: Array[int], target: Vector2, options: Order.Options = null) -> String:
	var error := _validate(actors, options)
	if not error.is_empty():
		return error
	if not map.walkable(target):
		return "Route blocked • Choose open ground."
	return _plan_moves(actors, target.snappedf(LabMap.CELL), false, options)


func _validate(actors: Array[int], options: Order.Options) -> String:
	if plan.running:
		return "Plan locked during execution."
	if actors.is_empty():
		return "Select an agent first."
	if not groups.valid_members(actors):
		return "Invalid selection."
	if not plan.valid_options(options):
		return "Invalid delay, timeout or dependency."
	return ""


func _origin(actor: int) -> Vector2:
	var queue := plan.queue_for(actor)
	for i: int in range(queue.size() - 1, -1, -1):
		if routes.has(queue[i]):
			return routes[queue[i]].points[-1]
	return positions[actor]


func _available(candidate: Vector2, reserved: Array[Vector2]) -> bool:
	for point: Vector2 in reserved:
		if point.distance_to(candidate) < LabMap.RADIUS * 2.0:
			return false
	return true


func _plan_moves(actors: Array[int], target: Vector2, use_pads: bool, options: Order.Options) -> String:
	# Validate the whole group before touching the plan.
	var assigned: Array[Vector2] = []
	var pending: Dictionary[int, MoveRoute] = {}
	for actor: int in actors:
		var reserved := assigned.duplicate()
		# There is no dependency on other agents vacating a cell in this run.
		for other: int in range(positions.size()):
			if other != actor:
				reserved.append(positions[other])
		for id: int in routes:
			if plan.orders[id].actor != actor:
				reserved.append(routes[id].points[-1])
		var origin := _origin(actor)
		var goal := LabMap.pad(actor) if use_pads else target
		var exact := use_pads or actor == actors[0]
		for offset: Vector2 in OFFSETS:
			if exact and offset != Vector2.ZERO:
				break
			var candidate := goal + offset
			if not _available(candidate, reserved):
				continue
			var path := map.route(origin, candidate)
			if path.is_empty():
				continue
			var option := MoveRoute.new(path)
			if not pending.has(actor) or option.duration < pending[actor].duration:
				pending[actor] = option
		if not pending.has(actor):
			return "Route blocked for A%d • Choose a free area." % (actor + 1)
		assigned.append(pending[actor].points[-1])
	var moved := false
	for actor: int in pending:
		var route := pending[actor]
		if route.duration == 0.0:
			continue
		var id := plan.enqueue(actor, &"Move", route.duration, options)
		routes[id] = route
		moved = true
	return "" if moved else "Already at this destination."


func visible_path(id: int) -> PackedVector2Array:
	var order := plan.orders[id]
	if order.state == Plan.State.ACTIVE:
		return routes[id].remaining(plan.elapsed - order.since)
	return routes[id].points


func advance(delta: float) -> void:
	plan.advance(delta)
	for id: int in routes:
		var order := plan.orders[id]
		if order.state == Plan.State.ACTIVE:
			positions[order.actor] = visible_path(id)[0]


func _start_problem(order: Order) -> String:
	if order.action != &"Move":
		return ""
	if not routes.has(order.id):
		return "Missing route"
	var path := routes[order.id].points
	if path != map.route(positions[order.actor], path[-1]):
		return "Route changed before departure"
	return _movement_problem(order)


func _movement_problem(order: Order) -> String:
	if order.action != &"Move":
		return ""
	var goal := routes[order.id].points[-1]
	if not map.walkable(goal):
		return "Destination blocked"
	# An interrupted mover may have stopped on another agent's planned destination.
	for actor: int in range(positions.size()):
		if actor == order.actor:
			continue
		var id := plan.first_pending(actor)
		if routes.has(id) and plan.orders[id].state == Plan.State.ACTIVE:
			continue
		if positions[actor].distance_to(goal) < LabMap.RADIUS * 2.0:
			return "Destination occupied"
	return ""


func _on_stopped(id: int) -> void:
	routes.erase(id)


func _on_completed(id: int) -> void:
	if routes.has(id):
		positions[plan.orders[id].actor] = routes[id].points[-1]
		routes.erase(id)
