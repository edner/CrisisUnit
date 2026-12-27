extends RefCounted
## Sample the same polyline for simulation and drawing, including across long frames.
const SPEED := 4.0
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
