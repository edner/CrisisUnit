extends RefCounted
## Public, two-level scenario data. Door IDs are stable indices, independent of floor.
const Board = preload("res://scripts/world/lab_map.gd")

class DoorSpec:
	var level: int
	var label: String
	var rect: Rect2
	var outside: Vector2
	var inside: Vector2
	var room: Rect2

	func _init(floor_id: int, title: String, opening: Rect2, a: Vector2, b: Vector2, interior: Rect2) -> void:
		level = floor_id
		label = title
		rect = opening
		outside = a
		inside = b
		room = interior

	func approach(origin: Vector2) -> Vector2:
		return inside if room.has_point(origin) else outside

	func near(origin: Vector2) -> bool:
		var normal := outside.direction_to(inside)
		var offset := origin - rect.get_center()
		var depth := absf(offset.dot(normal))
		return absf(offset.cross(normal)) <= 0.5 and depth >= 0.5 and depth <= 1.01


class FloorPlan:
	var partitions: Array[Rect2]
	var fixtures: Array[Rect2]
	var exits: Array[Rect2] = []

	func _init(walls: Array[Rect2], furniture: Array[Rect2], zones: Array[Rect2]) -> void:
		partitions = walls.duplicate()
		fixtures = furniture.duplicate()
		exits = zones.duplicate()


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


var bounds := Board.DEFAULT_BOUNDS
var spawns: Array[Vector2] = Board.SPAWNS.duplicate()
var floors: Array[FloorPlan] = [
	FloorPlan.new(PARTITIONS, GROUND, [Rect2(-3.5, 3, 1, 1), Rect2(4, 3, 1, 1)]),
	FloorPlan.new(PARTITIONS, UPPER, []),
]
var doors: Array[DoorSpec] = [
	_room(0, "Garage", -4.5), _room(0, "Dining", 0), _room(0, "Lounge", 4.5),
	_room(1, "West suite", -4.5), _room(1, "Study", 0), _room(1, "East suite", 4.5),
]


static func _room(level: int, title: String, x: float) -> DoorSpec:
	return DoorSpec.new(level, title, Rect2(x - 0.75, -0.15, 1.5, 0.3),
			Vector2(x, 1), Vector2(x, -1), Rect2(x - 2.25, -5, 4.5, 5))


func on_floor(level: int) -> Array[int]:
	var ids: Array[int] = []
	for id: int in range(doors.size()):
		if doors[id].level == level:
			ids.append(id)
	return ids


func next_door(level: int, current := -1) -> int:
	var ids := on_floor(level)
	return -1 if ids.is_empty() else ids[(ids.find(current) + 1) % ids.size()]
