extends RefCounted
## Sample the same polyline for simulation and drawing, including across long frames.
const SPEED := 4.0
const Layout = preload("res://scripts/world/cover_layout.gd")
# A replacement board can invalidate a confirmed polyline mid-command.
var path_valid := true
var slot: Layout.Slot
var points: PackedVector2Array
var duration: float = 0.0


func _init(path: PackedVector2Array) -> void:
	points = path
	for i: int in range(1, points.size()):
		duration += points[i - 1].distance_to(points[i]) / SPEED


func remaining(seconds: float) -> PackedVector2Array:
	var distance := maxf(seconds, 0.0) * SPEED
	for i: int in range(1, points.size()):
		var length := points[i - 1].distance_to(points[i])
		if distance < length:
			var tail := points.slice(i - 1)
			tail[0] = points[i - 1].move_toward(points[i], distance)
			return tail
		distance -= length
	return PackedVector2Array([points[-1]])


static func turn(start: Vector2, goal: Vector2, fraction: float) -> Vector2:
	if fraction >= 1.0:
		return goal
	return start.rotated(start.angle_to(goal) * smoothstep(0.0, 1.0, fraction))


func heading_at(seconds: float, initial: Vector2) -> Vector2:
	# Sample from absolute time, even when a single frame crosses several bends.
	var distance := maxf(seconds, 0.0) * SPEED
	var heading := initial
	for i: int in range(1, points.size()):
		var segment := points[i] - points[i - 1]
		var length := segment.length()
		if length <= 0.0:
			continue
		var direction := segment / length
		if distance < length:
			return turn(heading, direction, distance / minf(length, SPEED * 0.25))
		heading = direction
		distance -= length
	return heading
