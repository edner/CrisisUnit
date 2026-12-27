extends RefCounted
## Translates lab intents to scheduler orders without depending on scene nodes.
const Plan = preload("res://scripts/command_plan.gd")
const LabMap = preload("res://scripts/world/lab_map.gd")
const MoveRoute = preload("res://scripts/world/move_route.gd")
const OFFSETS: Array[Vector2] = [
	Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP,
	Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1),
]

var plan := Plan.new()
var map := LabMap.new()
var positions: Array[Vector2] = []
var routes: Dictionary[int, MoveRoute] = {}
var _destinations: Array[Vector2] = []
var _last: Dictionary[int, int] = {}


func _init() -> void:
	plan.completed.connect(_on_completed)
	reset()


func reset() -> void:
	plan.clear()
	routes.clear()
	_last.clear()
	positions = LabMap.SPAWNS.duplicate()
	_destinations = positions.duplicate()


func queue_action(actors: Array[int], action: String) -> String:
	var error := _validate(actors)
	if not error.is_empty():
		return error
	if action == "Move":
		return _plan_moves(actors, Vector2.ZERO, true)
	if action not in ["Observe", "Hold"]:
		return "Unknown action."
	for actor: int in actors:
		_last[actor] = plan.add_order(actor, action, 0.0, 1.2, _last.get(actor, -1))
	return ""


func queue_move(actors: Array[int], target: Vector2) -> String:
	var error := _validate(actors)
	if not error.is_empty():
		return error
	if not map.walkable(target):
		return "Route blocked • Choose open ground."
	return _plan_moves(actors, target.snappedf(LabMap.CELL), false)


func _validate(actors: Array[int]) -> String:
	if plan.running:
		return "Plan locked during execution."
	if actors.is_empty():
		return "Select an agent first."
	for actor: int in actors:
		if actor < 0 or actor >= positions.size() or actors.count(actor) != 1:
			return "Invalid selection."
	return ""


func _available(candidate: Vector2, reserved: Array[Vector2]) -> bool:
	for point: Vector2 in reserved:
		if point.distance_to(candidate) < LabMap.RADIUS * 2.0:
			return false
	return true


func _plan_moves(actors: Array[int], target: Vector2, use_pads: bool) -> String:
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
		var goal := LabMap.pad(actor) if use_pads else target
		var exact := use_pads or actor == actors[0]
		for offset: Vector2 in OFFSETS:
			if exact and offset != Vector2.ZERO:
				break
			var candidate := goal + offset
			if not _available(candidate, reserved):
				continue
			var path := map.route(_destinations[actor], candidate)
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
		var id := plan.add_order(actor, "Move", 0.0, route.duration, _last.get(actor, -1))
		routes[id] = route
		_last[actor] = id
		_destinations[actor] = route.points[-1]
		moved = true
	return "" if moved else "Already at this destination."


func visible_path(id: int) -> PackedVector2Array:
	var order: Dictionary = plan.orders[id]
	if order.state == Plan.State.ACTIVE:
		return routes[id].remaining(plan.elapsed - float(order.since))
	return routes[id].points


func advance(delta: float) -> void:
	plan.advance(delta)
	for id: int in routes:
		var order: Dictionary = plan.orders[id]
		if order.state == Plan.State.ACTIVE:
			positions[order.actor] = visible_path(id)[0]


func _on_completed(id: int) -> void:
	if routes.has(id):
		positions[plan.orders[id].actor] = routes[id].points[-1]
		routes.erase(id)
