extends Camera3D

signal framing_changed

const LabMap = preload("res://scripts/world/lab_map.gd")
const Ui = preload("res://scripts/presentation/lab_ui.gd")
const GROUND := Plane(Vector3.UP, 0)
const OFFSET := Vector3(20, 20, 20)

var focus := Vector2.ZERO
var _zoom := 1.0


func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	current = true
	position = OFFSET
	look_at(Vector3.ZERO)
	get_viewport().size_changed.connect(_frame)
	_frame()


func _frame() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	# Leave room for the roster, header and command dock at the home zoom.
	var height := maxf(viewport_size.y - Ui.HEADER - Ui.DOCK - 16.0, 300.0)
	var width := maxf(viewport_size.x - 368.0, 500.0)
	size = maxf(10.5 / height, 17.5 / width) * viewport_size.y / _zoom
	_place()


func _place() -> void:
	focus = focus.clamp(LabMap.FLOOR.position, LabMap.FLOOR.end)
	# Center the board slightly above viewport center, between the two HUD bars.
	var shift := (Ui.DOCK - Ui.HEADER) * 0.5 * size / get_viewport().get_visible_rect().size.y
	position = OFFSET + LabMap.world(focus) - basis.y * shift
	framing_changed.emit()


func home() -> void:
	_zoom = 1.0
	focus = Vector2.ZERO
	_frame()


func ground_at(screen: Vector2) -> Vector2:
	var point: Vector3 = GROUND.intersects_ray(project_ray_origin(screen), project_ray_normal(screen))
	return Vector2(point.x, point.z)


func wall_point(screen: Vector2) -> Vector2:
	var origin := project_ray_origin(screen)
	var direction := project_ray_normal(screen)
	var best := INF
	var point := Vector2.INF
	for block: Rect2 in LabMap.BLOCKS:
		var box := AABB(LabMap.world(block.position), LabMap.world(block.size, LabMap.HEIGHT))
		var hit: Variant = box.intersects_ray(origin, direction)
		if hit != null and origin.distance_to(hit) < best:
			best = origin.distance_to(hit)
			point = Vector2(hit.x, hit.z)
	return point


func hits_block(screen: Vector2) -> bool:
	return wall_point(screen).is_finite()


func cover_point(screen: Vector2) -> Vector2:
	var hit := wall_point(screen)
	return (hit if hit.is_finite() else ground_at(screen)).snappedf(0.01)


func zoom_at(screen: Vector2, factor: float) -> void:
	var anchor := ground_at(screen)
	_zoom = clampf(_zoom * factor, 0.72, 2.6)
	_frame()
	focus += anchor - ground_at(screen)
	_place()


func drag(from: Vector2, to: Vector2) -> void:
	focus += ground_at(from) - ground_at(to)
	_place()


func _process(delta: float) -> void:
	if Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META):
		return
	var right := Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var left := Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var down := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var up := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var axis := Vector2(int(right) - int(left), int(down) - int(up))
	if not axis.is_zero_approx():
		focus += axis.normalized().rotated(-PI / 4.0) * size * delta * 0.65
		_place()
