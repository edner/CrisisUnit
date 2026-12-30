extends RefCounted
## The lab has an autonomous walker and a separate external voice exercise.
const Npc = preload("res://scripts/world/npc_state.gd")
const Board = preload("res://scripts/world/lab_map.gd")
const Clock = preload("res://scripts/crisis/mission_clock.gd")
const Negotiation = preload("res://scripts/crisis/negotiation.gd")
const ROUTE := [Vector2(3, -1.5), Vector2(3, 2)]
const INTRO := 15 * Clock.HZ

var path: Array[Vector2] = [ROUTE[0], ROUTE[1]]
var line: Negotiation
var _walker: Npc
var _destination := 0
var _depart := INTRO


func _init(seed_value: int, walker: Npc, clock: Clock) -> void:
	_walker = walker
	line = Negotiation.new(seed_value, clock)


func step_on_floors(tick: int, boards: Array[Board]) -> bool:
	return step(tick, boards[_walker.level])


func step(tick: int, board: Board) -> bool:
	line.step(tick)
	if tick < _depart or not _walker.available():
		return false
	var goal: Vector2 = path[_destination]
	var point := _walker.position.move_toward(goal, 1.0 / Clock.HZ)
	if not board.walkable(point) or not board.has_line_of_sight(_walker.position, point):
		return false
	var arrived := point == goal
	if not _walker.walk(point, arrived):
		return false
	if arrived:
		_depart = tick + (4 if _walker.stressed else 3) * Clock.HZ
		_destination = 1 - _destination
	return true
