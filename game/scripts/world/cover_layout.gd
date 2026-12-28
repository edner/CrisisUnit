extends RefCounted
## A preview contains only public geometry and destinations, never contacts.
const Board = preload("res://scripts/world/lab_map.gd")
const SETTLE := 0.25
const PICK_DISTANCE := 0.8

enum Role { STAND, LOW, SUPPORT }

class Slot:
	var point: Vector2
	var wall: Rect2
	var normal: Vector2
	var heading: Vector2
	var lean := Vector2.ZERO
	var role: Role

	func label() -> String:
		return ["Stand", "Low", "Support"][role]


var slots: Dictionary[int, Slot] = {}
var error := ""
var edge := Vector2.ZERO
var normal := Vector2.ZERO
var _wall := -1


func _nearest(board: Board, point: Vector2, origin: Vector2) -> void:
	var best := INF
	for index: int in range(board.walls.size()):
		var block := board.walls[index]
		for side: Vector2 in [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]:
			var center := block.get_center() + side * block.size * 0.5
			var closest := center + (point.clamp(block.position, block.end) - center) * side.orthogonal().abs()
			var distance := point.distance_to(closest)
			# On the exact corner, prefer the side facing the first agent.
			var rank := distance + origin.distance_to(closest + side * Board.CELL) * 0.00001
			if distance <= PICK_DISTANCE and rank < best:
				_wall = index
				edge = closest.snappedf(Board.CELL)
				normal = side
				best = rank


func arrange(board: Board, actors: Array[int], point: Vector2, origin: Vector2, alternate: bool) -> void:
	if not point.is_finite() or not Board.FLOOR.has_point(point):
		error = "Choose a wall on the map."
		return
	_nearest(board, point, origin)
	if _wall < 0:
		error = "Cover needs a nearby wall."
		return
	var block := board.walls[_wall]
	var along := normal.orthogonal()
	var half := absf(along.dot(block.size)) * 0.5
	var offset := (edge - block.get_center()).dot(along)
	if offset < 0:
		along = -along
		offset = -offset
	var width := actors.size() if alternate else mini(actors.size(), 2)
	if half * 2.0 < width - 1:
		error = "Wall too short for this formation."
		return
	# Fit the whole row, shifting the anchor towards the closest end if needed.
	var shift := maxf(0.0, width - 1 - half - offset)
	var lead := edge + normal * Board.CELL + along * shift
	for i: int in range(actors.size()):
		var slot := Slot.new()
		slot.point = lead - along * (i % width)
		slot.role = Role.STAND
		if i >= width:
			slot.point += normal
			slot.role = Role.SUPPORT
		elif i % 2 == 1 or (actors.size() == 1 and alternate):
			slot.role = Role.LOW
		slot.normal = normal
		slot.wall = block
		slot.heading = along
		var gap := half - offset - shift
		if i == 0 and gap <= Board.CELL:
			var lean := along * (gap + 0.35)
			var eye := slot.point + lean
			if Board.FLOOR.has_point(eye) and board.has_line_of_sight(slot.point, eye):
				slot.lean = lean
				slot.heading = (along - normal * 0.5).normalized()
		slots[actors[i]] = slot
