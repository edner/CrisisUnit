extends RefCounted
## All participants receive one shared mission tick. Movement alone resamples sight.
const Npc = preload("res://scripts/world/npc_state.gd")
const Board = preload("res://scripts/world/lab_map.gd")
const Clock = preload("res://scripts/crisis/mission_clock.gd")
const Negotiation = preload("res://scripts/crisis/negotiation.gd")
const Support = preload("res://scripts/crisis/medical_support.gd")
const INTRO := 15 * Clock.HZ

class Walker:
	var npc: Npc
	var points: Array[Vector2]
	var destination := 0
	var depart := INTRO

	func step(tick: int, board: Board) -> bool:
		if points.is_empty() or tick < depart or not npc.available() or npc.care.busy() \
				or npc.care.evacuation != Npc.Care.Evacuation.NONE \
				or npc.deceased():
			return false
		var goal := points[destination]
		var point := npc.position.move_toward(goal, 1.0 / Clock.HZ)
		if not board.walkable(point) or not board.has_line_of_sight(npc.position, point):
			return false
		var arrived := point == goal
		if not npc.walk(point, arrived):
			return false
		if arrived:
			depart = tick + (4 if npc.stressed else 3) * Clock.HZ
			destination = (destination + 1) % points.size()
		return true


signal deteriorated(index: int, condition: String)

var line: Negotiation
var support: Support
var _people: Array[Npc]
var _walkers: Array[Walker] = []
# The original exercise exposes the first route to the floor regression fixture.
var path: Array[Vector2]:
	get:
		return _walkers[0].points
	set(value):
		_walkers[0].points = value
		_walkers[0].destination = 0


func _init(seed_value: int, people: Array[Npc], clock: Clock) -> void:
	_people = people
	line = Negotiation.new(seed_value, clock)
	support = Support.new(clock)
	add_route(2, [Vector2(3, -1.5), Vector2(3, 2)])


func add_route(index: int, points: Array[Vector2], depart := INTRO) -> bool:
	if index < 0 or index >= _people.size() or points.is_empty() or depart < 0:
		return false
	for existing: Walker in _walkers:
		if existing.npc == _people[index]:
			return false
	var walker := Walker.new()
	walker.npc = _people[index]
	walker.points = points.duplicate()
	walker.depart = depart
	_walkers.append(walker)
	return true


func step_on_floors(tick: int, boards: Array[Board]) -> bool:
	line.step(tick)
	support.step(tick)
	for index: int in range(_people.size()):
		var npc := _people[index]
		var previous := npc.care.health.condition
		npc.care.health.step(tick)
		if previous != npc.care.health.condition:
			deteriorated.emit(index, npc.care.health.label())
		if npc.deceased() and npc.state == Npc.State.COMMUNICATING:
			# The agent still waits until the normal reply deadline.
			npc.interrupt()
	var moved := false
	for walker: Walker in _walkers:
		if walker.step(tick, boards[walker.npc.level]):
			moved = true
	return moved


func step(tick: int, board: Board) -> bool:
	return step_on_floors(tick, [board])
