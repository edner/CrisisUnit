extends Control
## Screen-space markers keep a constant text size at every zoom.
const LabCamera = preload("res://scripts/presentation/lab_camera.gd")
const LabMap = preload("res://scripts/world/lab_map.gd")
const Session = preload("res://scripts/world/lab_session.gd")
const CYAN := Color("#5deaf2")
const INK := Color("#091723")
const COLORS: Array[Color] = [CYAN, Color("#a4f3b9"), Color("#bab3ff"), Color("#ffe58a")]

var camera: LabCamera
var session: Session
var selection: Array[int] = []
var marquee := Rect2()
var target_id := -1
var target_cell := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _screen(point: Vector2, height: float = 0.0) -> Vector2:
	return camera.unproject_position(LabMap.world(point, height))


func _tag(point: Vector2) -> Rect2:
	return Rect2((_screen(point, 1.05) - Vector2(16, 26)).round(), Vector2(32, 20))


func pick(screen: Vector2) -> int:
	var nearest := -1
	var best := INF
	for i: int in range(session.positions.size()):
		var point := session.positions[i]
		var body := Geometry2D.get_closest_point_to_segment(screen, _screen(point), _screen(point, 1.0))
		var distance := screen.distance_to(body)
		if _tag(point).has_point(screen):
			distance = 0.0
		if distance <= maxf(14, 0.32 * size.y / camera.size) and distance < best:
			nearest = i
			best = distance
	return nearest


func enclosed() -> Array[int]:
	var result: Array[int] = []
	for i: int in range(session.positions.size()):
		var point := session.positions[i]
		if marquee.has_point(_screen(point, 0.5)) or marquee.has_point(_screen(point)):
			result.append(i)
	return result


func _draw() -> void:
	for id: int in session.routes:
		var actor: int = session.plan.orders[id].actor
		_draw_path(session.visible_path(id), actor)
	for i: int in range(session.positions.size()):
		_draw_agent(i, session.positions[i])
	if target_id >= 0:
		var center := _screen(target_cell)
		var amber := Color("#ffcb78")
		draw_circle(center, 14, INK, false, 5, true)
		draw_circle(center, 14, amber, false, 2, true)
		for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
			draw_line(center - axis * 7, center + axis * 7, INK, 5, true)
			draw_line(center - axis * 7, center + axis * 7, amber, 2, true)
	if marquee.has_area():
		draw_rect(marquee, Color(CYAN, 0.12))
		draw_rect(marquee, CYAN, false, 1.5)


func _draw_path(path: PackedVector2Array, actor: int) -> void:
	var line := PackedVector2Array()
	for point: Vector2 in path:
		line.append(_screen(point))
	var color := COLORS[actor]
	if line.size() >= 2:
		draw_polyline(line, INK, 5, true)
		draw_polyline(line, color, 2.5, true)
		for i: int in range(1, line.size()):
			var direction := line[i] - line[i - 1]
			if direction.length() < 35:
				continue
			var mid := line[i - 1] + direction * 0.5
			var wing := direction.normalized() * 6
			draw_polyline(PackedVector2Array([mid - wing.rotated(0.7), mid,
					mid - wing.rotated(-0.7)]), color, 2.5, true)
	var end := line[-1]
	draw_circle(end, 7, INK)
	draw_circle(end, 5, color, false, 2.5, true)
	draw_string_outline(ThemeDB.fallback_font, end + Vector2(8, 5), "A%d" % (actor + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, INK)
	draw_string(ThemeDB.fallback_font, end + Vector2(8, 5), "A%d" % (actor + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, color)


func _draw_agent(actor: int, point: Vector2) -> void:
	var selected := selection.has(actor)
	if selected:
		var ring := PackedVector2Array()
		for i: int in range(41):
			ring.append(_screen(point + Vector2.from_angle(TAU * i / 40.0) * 0.5))
		draw_polyline(ring, INK, 5.0, true)
		draw_polyline(ring, CYAN, 2.5, true)
	var tag := _tag(point)
	draw_rect(tag, CYAN if selected else INK)
	draw_string(ThemeDB.fallback_font, tag.position + Vector2(0, 15), "A%d" % (actor + 1),
			HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 14, INK if selected else Color.WHITE)
