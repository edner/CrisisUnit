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

var level := 0
var fixture := 0
var features: Dictionary[int, Rect2] = {}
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
var cover_tags: Dictionary[int, Rect2] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _screen(point: Vector2, height: float = 0.0) -> Vector2:
	return camera.unproject_position(LabMap.world(point, height))


func display_point(actor: int) -> Vector2:
	var point := session.positions[actor]
	# Separate silhouettes along the wall only. Both agents occupy one cell.
	var tangent := session.shared_normal(actor).orthogonal().abs()
	return point + tangent * (0.3 if session.low[actor] else -0.3)


func _tag(actor: int) -> Rect2:
	if cover_tags.has(actor):
		return cover_tags[actor]
	return Rect2((_screen(display_point(actor), 1.05) - Vector2(16, 26)).round(), Vector2(32, 20))


func _place_cover_tags() -> void:
	cover_tags.clear()
	var previewing := cover_preview != null and not cover_preview.slots.is_empty()
	if session.cover.is_empty() and not previewing:
		return
	var occupied: Array[Rect2] = []
	if previewing:
		for actor: int in cover_preview.slots:
			occupied.append(Rect2(_marker_center(actor) - Vector2(12, 12), Vector2(24, 24)))
	for i: int in range(session.positions.size()):
		if session.level_of(i) != level:
			continue
		var point := display_point(i)
		var head := _screen(point, 1.05)
		occupied.append(Rect2(head - Vector2(11, 0), Vector2(22, 1)).expand(_screen(point)).grow(2))
		if not previewing and not session.cover.has(i):
			occupied.append(_tag(i))
	for i: int in range(session.positions.size()):
		if session.level_of(i) != level:
			continue
		if not previewing and not session.cover.has(i):
			continue
		var point := display_point(i)
		var tag := _tag(i)
		for offset: Vector2 in [Vector2.ZERO, Vector2(27, 0), Vector2(-27, 0), Vector2(0, -24),
				Vector2(-54, 0), Vector2(54, 0), Vector2(-27, -24), Vector2(27, -24),
				Vector2(0, -48), Vector2(54, -24), Vector2(-54, -24)]:
			var candidate := Rect2(tag.position + offset, tag.size)
			var area := candidate.grow_side(SIDE_LEFT, 18 if session.cover.has(i) else 0).grow(1)
			if area.position.y >= Ui.HEADER and not occupied.any(area.intersects):
				cover_tags[i] = candidate
				occupied.append(area)
				if offset != Vector2.ZERO:
					draw_line(_screen(point, 1.0), candidate.get_center(), Ui.MUTED, 1.5, true)
				break


func pick(screen: Vector2) -> int:
	var nearest := -1
	var best := INF
	for i: int in range(session.positions.size()):
		if session.level_of(i) != level:
			continue
		var point := display_point(i)
		var body := Geometry2D.get_closest_point_to_segment(screen, _screen(point), _screen(point, 1.0))
		var distance := screen.distance_to(body)
		if _tag(i).has_point(screen):
			distance = 0.0
		if distance <= maxf(14, 0.32 * size.y / camera.size) and distance < best:
			nearest = i
			best = distance
	return nearest


func enclosed() -> Array[int]:
	var result: Array[int] = []
	for i: int in range(session.positions.size()):
		if session.level_of(i) != level:
			continue
		var point := display_point(i)
		if marquee.has_point(_screen(point, 0.5)) or marquee.has_point(_screen(point)):
			result.append(i)
	return result


func _draw() -> void:
	for id: int in session.routes:
		var actor: int = session.plan.orders[id].actor
		if session.level_of(actor) != level:
			continue
		var slot := session.routes[id].slot
		_draw_path(session.visible_path(id), actor, slot)
	_place_cover_tags()
	for i: int in range(session.positions.size()):
		if session.level_of(i) != level:
			continue
		_draw_agent(i, display_point(i))
	if session.house:
		_draw_features()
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


func pick_feature(screen: Vector2) -> int:
	for id: int in features:
		if features[id].has_point(screen):
			return id
	return -2


func contact_point(item: Report) -> Vector2:
	# The escort shares one logical cell. Separate silhouettes only in the cutaway.
	if item.visible and item.assisted:
		for actor: int in item.sources:
			if session.committed_position(actor) == item.position:
				return item.position + Vector2(0.45, -0.45)
	return item.position


func _draw_features() -> void:
	features.clear()
	var occupied: Array[Rect2] = []
	for actor: int in range(session.positions.size()):
		if session.level_of(actor) == level:
			occupied.append(_tag(actor).expand(_screen(display_point(actor))).grow(5))
	for item: Report in contacts:
		if item.level == level and not item.evacuated:
			occupied.append(Rect2(_screen(contact_point(item), 1.04), Vector2.ZERO).expand(_screen(contact_point(item))).grow(12))
	var ids := session.house.layout.on_floor(level)
	ids.append(-1)
	for id: int in ids:
		var point := session.house.door(id).get_center() if id >= 0 else Vector2(6.2, 2.3)
		var at := _screen(point, 0.55)
		var opened := session.house.is_open(id)
		var color := Ui.CYAN if id == -1 else (Ui.GREEN if opened else Ui.AMBER)
		var label := "STAIRS" if id == -1 else "D%d %s" % [id + 1, "Open" if opened else "Shut"]
		var tag := Rect2((at - Vector2(32, 38)).round(), Vector2(64, 20))
		for offset: Vector2 in [Vector2.ZERO, Vector2(42, -16), Vector2(-42, -16), Vector2(-72, -22), Vector2(76, -18), Vector2(0, -40), Vector2(0, 54), Vector2(-66, 20), Vector2(66, 20)]:
			var candidate := Rect2(tag.position + offset, tag.size)
			if candidate.position.y > Ui.HEADER + 46 and not occupied.any(candidate.intersects):
				tag = candidate
				break
		features[id] = tag
		occupied.append(tag)
		draw_line(at, tag.get_center(), color, 1.5, true)
		draw_rect(tag, color if fixture == id else INK)
		draw_rect(tag, color, false, 1)
		draw_string(ThemeDB.fallback_font, tag.position + Vector2(0, 15), label,
				HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 12, INK if fixture == id else color)


func pick_contact(screen: Vector2) -> int:
	for item: Report in contacts:
		if item.level != level or item.evacuated:
			continue
		if item.visible and contact_tags.has(item.id) and contact_tags[item.id].has_point(screen):
			return item.id
	return -1


func _draw_contacts() -> void:
	contact_tags.clear()
	var occupied: Array[Rect2] = []
	occupied.assign(features.values())
	for i: int in range(session.positions.size()):
		if session.level_of(i) != level:
			continue
		var point := display_point(i)
		var area := _tag(i)
		if session.cover.has(i):
			area = area.grow_side(SIDE_LEFT, 18)
		occupied.append(area.expand(_screen(point)).grow(2))
	for item: Report in contacts:
		if item.level != level or item.evacuated:
			continue
		var head := _screen(contact_point(item), 1.04)
		occupied.append(Rect2(head - Vector2(8, 0), Vector2(16, 1)).expand(_screen(contact_point(item))))
	for item: Report in contacts:
		if item.level != level or item.evacuated:
			continue
		var head := _screen(contact_point(item), 1.04)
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
			var center := contact_point(item)
			for i: int in range(33):
				ring.append(_screen(center + Vector2.from_angle(TAU * i / 32.0) * 0.37))
			for i: int in range(32):
				if item.visible or i % 2 == 0:
					draw_line(ring[i], ring[i + 1], color, 2.0, true)


func _draw_path(path: PackedVector2Array, actor: int, slot: Session.Layout.Slot) -> void:
	if path.is_empty():
		return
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
	var text_at := end + Vector2(-28 if slot and slot.corner and slot.role == Session.Layout.Role.STAND else 8, 5)
	draw_circle(end, 7, INK)
	draw_circle(end, 5, color, false, 2.5, true)
	draw_string_outline(ThemeDB.fallback_font, text_at, "A%d" % (actor + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, INK)
	draw_string(ThemeDB.fallback_font, text_at, "A%d" % (actor + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, color)


func _marker_center(actor: int) -> Vector2:
	var slot := cover_preview.slots[actor]
	var center := _screen(slot.point)
	if slot.partner >= 0 or cover_preview.joining >= 0:
		center.x += 11 if slot.role == Session.Layout.Role.LOW else -11
	return center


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
		var center := _marker_center(actor)
		var tint := color if slot.role != Session.Layout.Role.SUPPORT or not valid else Ui.MUTED
		draw_circle(center, 12, INK)
		draw_circle(center, 10, tint, false, 2, true)
		draw_string(ThemeDB.fallback_font, center + Vector2(-9, 5), str(actor + 1) if valid else "×",
				HORIZONTAL_ALIGNMENT_CENTER, 18, 14, tint)
		if valid and slot.role == Session.Layout.Role.LOW:
			draw_line(center + Vector2(-4, 7), center + Vector2(4, 7), tint, 1.5, true)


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
	var tag := _tag(actor)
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
