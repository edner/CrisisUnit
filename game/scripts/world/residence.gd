extends RefCounted
## Public floor plans and committed openings. No access to the camera or GUI.
const Board = preload("res://scripts/world/lab_map.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const Edit = preload("res://scripts/commands/plan_edit.gd")
const Route = preload("res://scripts/world/move_route.gd")
const Npc = preload("res://scripts/world/npc_state.gd")

const OPEN := &"Open"
const CLOSE := &"Close"
const INSPECT := &"Inspect"
const STAIRS := &"Stairs"
const ACTIONS := [OPEN, CLOSE, INSPECT, STAIRS]
const LANDING := Vector2(5, 2)
const LEVELS := ["Ground", "Upper"]
const ROOMS := [["Garage", "Dining", "Lounge"], ["West suite", "Study", "East suite"]]
const CENTERS := [-4.5, 0.0, 4.5]
const PARTITIONS: Array[Rect2] = [
	Rect2(-7, -5, 14, 0.15), Rect2(-7, 4.85, 14, 0.15),
	Rect2(-7, -5, 0.15, 10), Rect2(6.85, -5, 0.15, 10),
	Rect2(-2.4, -5, 0.3, 5), Rect2(2.1, -5, 0.3, 5),
	Rect2(-7, -0.15, 1.75, 0.3), Rect2(-3.75, -0.15, 3, 0.3),
	Rect2(0.75, -0.15, 3, 0.3), Rect2(5.25, -0.15, 1.75, 0.3),
	Rect2(5.65, 1.25, 1.1, 2.4)
]
# Fixed architectural features on the public plan. Their footprints block both sight and movement.
const GROUND: Array[Rect2] = [
	Rect2(-6.65, -4.3, 1.25, 3), Rect2(-1.9, -4.2, 1.15, 2.4),
	Rect2(2.75, -4.55, 3.55, 0.95), Rect2(-6.6, 3.2, 3, 1),
	Rect2(0.75, 3.35, 2.8, 0.8)
]
const UPPER: Array[Rect2] = [
	Rect2(-6.3, -4.65, 2.4, 1.75), Rect2(-1.65, -4.4, 3.3, 0.8),
	Rect2(3.9, -4.65, 2.4, 1.75), Rect2(-5.8, 1.65, 1.15, 2.4),
	Rect2(-1.5, 3.25, 3, 0.95)
]

var boards: Array[Board] = []
var levels: Array[int] = [0, 0, 0, 0]
var _open: Array[bool] = [false, false, false, false, false, false]
var inspecting: Dictionary[int, Order] = {}


func _init() -> void:
	for level: int in range(2):
		boards.append(_board(level))


func place(people: Array[Npc]) -> void:
	# Test silhouettes only. No story roles or objectives are inferred from these positions.
	var points := [Vector2(-4.5, -2), Vector2(4.5, -2), Vector2(0, -2), Vector2(4.5, -2)]
	for index: int in range(people.size()):
		people[index].position = points[index]
		people[index].level = 1 if index >= 2 else 0


func _board(level: int) -> Board:
	var blocks := PARTITIONS.duplicate()
	blocks.append_array(GROUND if level == 0 else UPPER)
	for id: int in range(level * 3, level * 3 + 3):
		if not _open[id]:
			blocks.append(door(id))
	return Board.new(blocks)


static func door(id: int) -> Rect2:
	return Rect2(CENTERS[id % 3] - 0.75, -0.15, 1.5, 0.3)


func is_open(id: int) -> bool:
	return id >= 0 and id < _open.size() and _open[id]


static func approach(id: int, origin: Vector2) -> Vector2:
	if id == -1:
		return LANDING
	var x: float = CENTERS[id % 3]
	var inside := origin.y < 0 and absf(origin.x - x) < 2.25
	return Vector2(x, -1 if inside else 1)


func problem(actor: int, origin: Vector2, action: StringName, id: int) -> String:
	if actor < 0 or actor >= levels.size():
		return "Select one agent."
	if action == STAIRS:
		return "" if id == -1 and origin == LANDING else "Move to the stair landing first."
	var level := levels[actor]
	if id < level * 3 or id >= level * 3 + 3:
		return "Select a door on this floor."
	if action not in [OPEN, CLOSE, INSPECT] or (action == OPEN) == is_open(id):
		return "Door already open." if is_open(id) else "Open this door first."
	var center := door(id).get_center()
	if absf(origin.x - center.x) > 0.5 or absf(origin.y) > 1.01 or absf(origin.y) < 0.5:
		return "Use Approach to reach D%d first." % (id + 1)
	return ""


func validate(draft: Edit, routes: Dictionary[int, Route], positions: Array[Vector2]) -> bool:
	# Validate all lanes together before publishing any reservation.
	var doors: Array[int] = []
	var transfer := -1
	for actor: int in draft.queues:
		var origin := positions[actor]
		for key: int in draft.queues[actor]:
			var order := draft.orders[key]
			if routes.has(key):
				origin = routes[key].points[-1]
			if order.action not in ACTIONS:
				if order.door_id != -1:
					return false
				continue
			if order.action == INSPECT and order.state in [Order.State.ACTIVE, Order.State.WAITING] \
					and not is_open(order.door_id):
				# A peer closed the door. Recheck this existing order at execution
				# without locking unrelated lanes until its scheduled start.
				continue
			if not problem(actor, origin, order.action, order.door_id).is_empty():
				return false
			if order.action == STAIRS:
				if transfer >= 0 or key != draft.queues[actor].back():
					return false
				transfer = actor
			elif order.action != INSPECT:
				if doors.has(order.door_id):
					return false
				doors.append(order.door_id)
				if order.action == CLOSE and _blocked(order, draft, routes, positions):
					return false
	if transfer >= 0:
		for actor: int in range(levels.size()):
			if levels[actor] != levels[transfer] and positions[actor].distance_to(LANDING) < Board.RADIUS * 2:
				return false
		for key: int in routes:
			if levels[draft.orders[key].actor] == levels[transfer]:
				continue
			# Even a route that ends elsewhere can be cancelled on the landing.
			var path := routes[key].points
			for index: int in range(1, path.size()):
				var near := Geometry2D.get_closest_point_to_segment(LANDING, path[index - 1], path[index])
				if near.distance_to(LANDING) < Board.RADIUS * 2:
					return false
	return true


func _blocked(order: Order, draft: Edit, routes: Dictionary[int, Route], positions: Array[Vector2]) -> bool:
	var area := door(order.door_id).grow(Board.RADIUS)
	var box := AABB(Board.world(area.position, -1), Board.world(area.size, 2))
	for actor: int in range(levels.size()):
		if levels[actor] == levels[order.actor] and area.has_point(positions[actor]):
			return true
	for key: int in routes:
		if levels[draft.orders[key].actor] != levels[order.actor]:
			continue
		var path := routes[key].points
		for i: int in range(1, path.size()):
			if box.intersects_segment(Board.world(path[i - 1]), Board.world(path[i])) != null:
				return true
	return false


func commit(order: Order) -> void:
	if order.action == INSPECT:
		if order.state == Order.State.ACTIVE:
			inspecting[order.actor] = order
		elif order.state != Order.State.DONE:
			inspecting.erase(order.actor)
	elif order.state == Order.State.DONE:
		var level := levels[order.actor]
		if order.action == STAIRS:
			levels[order.actor] = 1 - level
			order.result = LEVELS[1 - level] + " landing"
		else:
			_open[order.door_id] = order.action == OPEN
			boards[level] = _board(level)
			order.result = "Door opened" if order.action == OPEN else "Door closed"


func inspect_view(eyes: Array[Vector2], facing: Array[Vector2], at: float) -> void:
	for actor: int in inspecting:
		var order := inspecting[actor]
		if not is_open(order.door_id):
			continue
		var center := door(order.door_id).get_center()
		var direction := eyes[actor].direction_to(center)
		var weight := smoothstep(0.0, order.duration, at - order.since)
		eyes[actor] = eyes[actor].lerp(center, weight * 0.9)
		facing[actor] = facing[actor].slerp(direction, weight).normalized()
