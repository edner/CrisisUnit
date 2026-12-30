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
	var partner := -1
	var corner := false

	func shares(other: Slot) -> bool:
		return corner and other != null and other.corner and point == other.point \
				and wall == other.wall and normal == other.normal and role != other.role \
				and role != Role.SUPPORT and other.role != Role.SUPPORT

	func label() -> String:
		return ["Stand", "Low", "Support"][role]


var slots: Dictionary[int, Slot] = {}
var joining := -1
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
			# A click on an occupied cell must pick that wall face from either approach.
			# On the wall vertex itself, prefer the side facing the first agent.
			var cell := closest + side * Board.CELL
			var rank := distance + point.distance_to(cell) * 0.001 + origin.distance_to(cell) * 0.00001
			if distance <= PICK_DISTANCE and rank < best:
				_wall = index
				edge = closest.snappedf(Board.CELL)
				normal = side
				best = rank


func arrange(board: Board, actors: Array[int], point: Vector2, origin: Vector2, alternate: bool,
		low_first := false) -> void:
	if not point.is_finite() or not board.bounds.has_point(point):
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
	var shared := not alternate and actors.size() >= 2 and half - offset <= Board.CELL
	var width := actors.size() if alternate else mini(actors.size(), 2)
	if shared:
		width = maxi(1, actors.size() - 2)
	if half * 2.0 < width - 1:
		error = "Wall too short for this formation."
		return
	# Fit the whole row, shifting the anchor towards the closest end if needed.
	var shift := maxf(0.0, width - 1 - half - offset)
	var lead := edge + normal * Board.CELL + along * shift
	for i: int in range(actors.size()):
		var slot := Slot.new()
		var support := not alternate and i >= 2
		slot.point = lead - along * (i % width)
		if support:
			slot.point += normal
			slot.role = Role.SUPPORT
		else:
			var low := alternate if actors.size() == 1 else (i % 2 == 1) != low_first
			slot.role = Role.LOW if low else Role.STAND
			if shared:
				slot.point = edge + normal * Board.CELL
				slot.partner = actors[1 - i]
		slot.normal = normal
		slot.wall = block
		slot.heading = along
		# Either end can accept a later partner, including the far end of a Line.
		var placement := (slot.point - block.get_center()).dot(along)
		var gap := half - absf(placement)
		if not support and gap <= Board.CELL:
			var outward := along if placement >= 0 else -along
			var lean := outward * (gap + 0.35)
			var eye := slot.point + lean
			if board.bounds.has_point(eye) and board.has_line_of_sight(slot.point, eye):
				slot.corner = true
				slot.lean = lean
				slot.heading = (outward - normal * 0.5).normalized()
		if slot.partner >= 0 and not slot.corner:
			error = "Corner unavailable."
			return
		slots[actors[i]] = slot
