extends RefCounted
## Immutable session geometry in X/Z. All walkable positions are cell centers.
const DEFAULT_BOUNDS := Rect2(-7, -5, 14, 10)
const CELL := 0.5
const RADIUS := 0.34
const HEIGHT := 0.85
enum Sight { HIDDEN, PERIPHERAL, FRONT }
const FRONT_DOT := 0.5 # cos(60 degrees)
const EDGE_EPSILON := 0.000001
const BLOCKS: Array[Rect2] = [
	Rect2(-5.5, -4.5, 9, 0.5),
	Rect2(-6, -2.5, 1, 3),
	Rect2(-3.5, -1, 3, 1.5),
	Rect2(1, -1, 1.5, 2),
	Rect2(4, -3, 1.5, 1.5),
	Rect2(4, 1.5, 1.5, 1.5),
]
const SPAWNS: Array[Vector2] = [Vector2(-4, 2), Vector2(-2, 2), Vector2(0, 2), Vector2(2, 2)]

var bounds: Rect2
var walls: Array[Rect2] = []
var _grid := AStarGrid2D.new()
var _occluders: Array[AABB] = []


func _init(blocks: Array[Rect2] = BLOCKS, area := DEFAULT_BOUNDS) -> void:
	bounds = area
	walls = blocks.duplicate()
	walls.make_read_only()
	for block: Rect2 in blocks:
		_occluders.append(AABB(world(block.position), world(block.size, HEIGHT)))
	var region := Rect2i(Vector2i(bounds.position / CELL) + Vector2i.ONE,
			Vector2i(bounds.size / CELL) - Vector2i.ONE)
	_grid.region = region
	_grid.cell_size = Vector2.ONE * CELL
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	for x: int in range(region.position.x, region.end.x):
		for y: int in range(region.position.y, region.end.y):
			var cell := Vector2i(x, y)
			for block: Rect2 in blocks:
				if block.grow(RADIUS).has_point(Vector2(cell) * CELL):
					_grid.set_point_solid(cell)
					break


static func pad(actor: int) -> Vector2:
	return SPAWNS[actor] * Vector2(1, -1)


static func world(point: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(point.x, height, point.y)


func sight(origin: Vector2, heading: Vector2, point: Vector2) -> Sight:
	# The indoor lab has no distance cutoff. Edges at 60 and 90 degrees are inclusive.
	var alignment := heading.normalized().dot(origin.direction_to(point))
	if alignment < -EDGE_EPSILON or not has_line_of_sight(origin, point):
		return Sight.HIDDEN
	if origin == point or alignment >= FRONT_DOT - EDGE_EPSILON:
		return Sight.FRONT
	return Sight.PERIPHERAL


func wall_hit(origin: Vector3, direction: Vector3) -> Vector3:
	# Picking and sight intersect the same volumes, without navigation clearance.
	var nearest := Vector3.INF
	var distance := INF
	for wall: AABB in _occluders:
		var hit: Variant = wall.intersects_ray(origin, direction)
		if hit != null and origin.distance_squared_to(hit) < distance:
			nearest = hit
			distance = origin.distance_squared_to(hit)
	return nearest


func wall_between(wall: Rect2, origin: Vector2, point: Vector2) -> bool:
	var index := walls.find(wall)
	return index >= 0 and _occluders[index].intersects_segment(world(origin, HEIGHT * 0.5),
			world(point, HEIGHT * 0.5)) != null


func has_line_of_sight(origin: Vector2, point: Vector2) -> bool:
	# Sight uses the actual footprints. Navigation alone needs radius clearance.
	var start := world(origin, HEIGHT * 0.5)
	var end := world(point, HEIGHT * 0.5)
	for wall: AABB in _occluders:
		if wall.intersects_segment(start, end) != null:
			return false
	return true


func walkable(point: Vector2) -> bool:
	var cell := Vector2i((point / CELL).round())
	return _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell)


func route(start: Vector2, goal: Vector2) -> PackedVector2Array:
	if not walkable(start) or not walkable(goal):
		return PackedVector2Array()
	var path := _grid.get_point_path(Vector2i((start / CELL).round()), Vector2i((goal / CELL).round()))
	# Keep turns, removing only collinear cells. Never smooth across a corner.
	var turns := PackedVector2Array()
	# Cancellation can leave the agent between two adjacent walkable cell centers.
	if not path.is_empty() and start != path[0]:
		turns.append(start)
	for i: int in range(path.size()):
		if i > 0 and i + 1 < path.size() and path[i] - path[i - 1] == path[i + 1] - path[i]:
			continue
		turns.append(path[i])
	return turns
