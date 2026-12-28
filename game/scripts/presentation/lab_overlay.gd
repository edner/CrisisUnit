extends Control
## Screen-space markers keep a constant text size at every zoom.
const LabCamera = preload("res://scripts/presentation/lab_camera.gd")
const LabMap = preload("res://scripts/world/lab_map.gd")
const Session = preload("res://scripts/world/lab_session.gd")
const Report = preload("res://scripts/world/team_knowledge.gd").Report
const Ui = preload("res://scripts/presentation/lab_ui.gd")
const CYAN := Color("#5deaf2")
const INK := Color("#091723")
const COLORS: Array[Color] = [CYAN, Color("#a4f3b9"), Color("#bab3ff"), Color("#ffe58a")]

var camera: LabCamera
var session: Session
var selection: Array[int] = []
var contacts: Array[Report] = []
var focused := -1
var contact_tags: Dictionary[int, Rect2] = {}
var marquee := Rect2()
var target_id := -1
var target_cell := Vector2.ZERO
var cover_preview: Session.Layout
var cover_tags: Dictionary[Vector2, Rect2] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _screen(point: Vector2, height: float = 0.0) -> Vector2:
	return camera.unproject_position(LabMap.world(point, height))


func _tag(point: Vector2) -> Rect2:
	if cover_tags.has(point):
		return cover_tags[point]
	return Rect2((_screen(point, 1.05) - Vector2(16, 26)).round(), Vector2(32, 20))


func _place_cover_tags() -> void:
	cover_tags.clear()
	if session.cover.is_empty():
		return
	var occupied: Array[Rect2] = []
	for i: int in range(session.positions.size()):
		var point := session.positions[i]
		var head := _screen(point, 1.05)
		occupied.append(Rect2(head - Vector2(11, 0), Vector2(22, 1)).expand(_screen(point)).grow(2))
		if not session.cover.has(i):
			occupied.append(_tag(point))
	for i: int in range(session.positions.size()):
		if not session.cover.has(i):
			continue
		var point := session.positions[i]
		var tag := _tag(point)
		for offset: Vector2 in [Vector2.ZERO, Vector2(27, 0), Vector2(-27, 0), Vector2(0, -24),
				Vector2(-54, 0), Vector2(54, 0), Vector2(-27, -24), Vector2(27, -24),
				Vector2(0, -48), Vector2(54, -24), Vector2(-54, -24)]:
			var candidate := Rect2(tag.position + offset, tag.size)
			var area := candidate.grow_side(SIDE_LEFT, 18).grow(1)
			if area.position.y >= Ui.HEADER and not occupied.any(area.intersects):
				cover_tags[point] = candidate
				occupied.append(area)
				if offset != Vector2.ZERO:
					draw_line(_screen(point, 1.0), candidate.get_center(), Ui.MUTED, 1.5, true)
				break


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
	_place_cover_tags()
	for i: int in range(session.positions.size()):
		_draw_agent(i, session.positions[i])
	_draw_contacts()
	if cover_preview:
		_draw_cover_preview()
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


func pick_contact(screen: Vector2) -> int:
	for item: Report in contacts:
		if item.visible and contact_tags.has(item.id) and contact_tags[item.id].has_point(screen):
			return item.id
	return -1


func _draw_contacts() -> void:
	contact_tags.clear()
	var occupied: Array[Rect2] = []
	for point: Vector2 in session.positions:
		var area := _tag(point)
		if cover_tags.has(point):
			area = area.grow_side(SIDE_LEFT, 18)
		occupied.append(area.expand(_screen(point)).grow(2))
	for item: Report in contacts:
		var head := _screen(item.position, 1.04)
		occupied.append(Rect2(head - Vector2(8, 0), Vector2(16, 1)).expand(_screen(item.position)))
	for item: Report in contacts:
		var head := _screen(item.position, 1.04)
		var tag := Rect2((head - Vector2(17, 25)).round(), Vector2(34, 19))
		for offset: Vector2 in [Vector2.ZERO, Vector2(39, 0), Vector2(-39, 0),
				Vector2(0, -23), Vector2(39, -23), Vector2(-39, -23), Vector2(0, -46)]:
			var candidate := Rect2(tag.position + offset, tag.size)
			if candidate.position.y >= Ui.HEADER and not occupied.any(candidate.intersects):
				tag = candidate
				break
		contact_tags[item.id] = tag
		occupied.append(tag.grow(2))
		var color := Ui.GREEN if item.reaction == "Resolved" else Ui.AMBER
		if not item.visible:
			color = Ui.MUTED
		var active := item.id == focused
		var label := "C%d" % item.id if item.visible else "C%d ?" % item.id
		draw_line(head, tag.get_center(), color, 1.5, true)
		draw_rect(tag, color if active and item.visible else INK)
		draw_rect(tag, color, false, 1.0)
		draw_string(ThemeDB.fallback_font, tag.position + Vector2(0, 14), label,
				HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 13, INK if active and item.visible else color)
		if active:
			var ring := PackedVector2Array()
			for i: int in range(33):
				ring.append(_screen(item.position + Vector2.from_angle(TAU * i / 32.0) * 0.37))
			for i: int in range(32):
				if item.visible or i % 2 == 0:
					draw_line(ring[i], ring[i + 1], color, 2.0, true)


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


func _draw_cover_preview() -> void:
	var preview := cover_preview
	if preview.slots.is_empty():
		return
	var valid := preview.error.is_empty()
	var color := Ui.CYAN if valid else Ui.CORAL
	var edge := preview.edge
	var tangent := preview.normal.orthogonal() * 0.42
	var start := _screen(edge - tangent, LabMap.HEIGHT)
	var end := _screen(edge + tangent, LabMap.HEIGHT)
	draw_line(start, end, INK, 7, true)
	draw_line(start, end, color, 3, true)
	for actor: int in preview.slots:
		var slot := preview.slots[actor]
		var center := _screen(slot.point)
		var tint := color if slot.role != Session.Layout.Role.SUPPORT or not valid else Ui.MUTED
		draw_circle(center, 12, INK)
		draw_circle(center, 10, tint, false, 2, true)
		draw_string(ThemeDB.fallback_font, center + Vector2(-9, 5), str(actor + 1) if valid else "×",
				HORIZONTAL_ALIGNMENT_CENTER, 18, 14, tint)


func _draw_agent(actor: int, point: Vector2) -> void:
	var selected := selection.has(actor)
	if selected:
		var ring := PackedVector2Array()
		for i: int in range(41):
			ring.append(_screen(point + Vector2.from_angle(TAU * i / 40.0) * 0.5))
		draw_polyline(ring, INK, 5.0, true)
		draw_polyline(ring, CYAN, 2.5, true)
	# Project before normalizing so the arrow follows the floor, even diagonally.
	var center := _screen(point)
	var offset := _screen(point + session.headings[actor] * 0.5) - center
	var forward := offset.normalized()
	var tip := center + forward * (maxf(offset.length(), 13.0) + 8.0)
	var back := tip - forward * 7.0
	var wing := forward.orthogonal() * 5.0
	var arrow := PackedVector2Array([back - wing, tip, back + wing])
	draw_polyline(arrow, INK, 5.5, true)
	draw_polyline(arrow, CYAN if selected else Ui.TEXT, 2.5, true)
	var tag := _tag(point)
	if session.cover.has(actor):
		var slot := session.cover[actor]
		var at := tag.position + Vector2(-10, 10)
		var color := Ui.GREEN if session.lean(actor).is_zero_approx() else Ui.AMBER
		if slot.role == Session.Layout.Role.SUPPORT:
			draw_circle(at, 6, INK)
			draw_circle(at, 4, Ui.MUTED, false, 2, true)
		else:
			var shield := PackedVector2Array([at + Vector2(-6,-6), at + Vector2(6,-6),
					at + Vector2(5,2), at + Vector2(0,7), at + Vector2(-5,2), at + Vector2(-6,-6)])
			draw_colored_polygon(shield, INK)
			draw_polyline(shield, color, 2.0, true)
			if slot.role == Session.Layout.Role.LOW:
				draw_line(at - Vector2(3,0), at + Vector2(3,0), color, 2, true)
	draw_rect(tag, CYAN if selected else INK)
	draw_string(ThemeDB.fallback_font, tag.position + Vector2(0, 15), "A%d" % (actor + 1),
			HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 14, INK if selected else Color.WHITE)
