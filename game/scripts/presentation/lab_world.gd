extends Node3D
## Original primitive greybox. The footprints come from the same map as the pathfinder.
const ResidenceView = preload("res://scripts/presentation/residence_view.gd")
const Layout = preload("res://scripts/world/cover_layout.gd")
const LabMap = preload("res://scripts/world/lab_map.gd")
const Marker = preload("res://scripts/presentation/contact_marker.gd")
const Report = preload("res://scripts/world/team_knowledge.gd").Report
const CYAN := Color("#49e6f8")
const STEEL := Color("#7d939d")
const INK := Color("#132839")

var residential := false
var obstacles := Node3D.new()
var units: Array[Node3D] = []
var _torsos: Array[Node3D] = []
var _legs: Array[Node3D] = []
var markers: Array[Marker] = []


func show_contacts(reports: Array[Report], level := 0) -> void:
	while markers.size() > reports.size():
		var old: Marker = markers.pop_back()
		remove_child(old)
		old.queue_free()
	for report: Report in reports:
		if report.id > markers.size():
			var marker := Marker.new()
			add_child(marker)
			markers.append(marker)
		markers[report.id - 1].visible = report.level == level and not report.evacuated
		markers[report.id - 1].display(report)


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color("#0b1521")
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color("#bccde4")
	sky.environment.ambient_light_energy = 0.55
	add_child(sky)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48, -32, 0)
	light.light_energy = 0.54 if residential else 0.95
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 60
	add_child(light)
	if not residential:
		_floor()
	add_child(obstacles)
	for i: int in range(LabMap.SPAWNS.size()):
		if not residential:
			_pad(LabMap.pad(i))
		units.append(_agent())


func _floor() -> void:
	var floor_rect := LabMap.DEFAULT_BOUNDS
	_box(self, Vector3(0, -0.21, 0), LabMap.world(floor_rect.size, 0.42), Color("#23394a"))
	_box(self, Vector3(0, -0.045, 0), LabMap.world(floor_rect.size, 0.09), Color("#425964"))
	for x: int in range(-6, 7):
		_box(self, Vector3(x, 0, 0), Vector3(0.024, 0.01, 10), Color("#344a57"))
	for z: int in range(-4, 5):
		_box(self, Vector3(0, 0, z), Vector3(14, 0.01, 0.024), Color("#344a57"))
	for side: int in [-1, 1]:
		_box(self, Vector3(0, 0, 4.92 * side), Vector3(13.85, 0.02, 0.055), STEEL)
		_box(self, Vector3(6.92 * side, 0, 0), Vector3(0.055, 0.02, 9.85), STEEL)
		for corner: int in [-1, 1]:
			_box(self, Vector3(6.5 * corner, 0.01, 4.92 * side), Vector3(0.9, 0.02, 0.1), CYAN)
			_box(self, Vector3(6.92 * corner, 0.01, 4.5 * side), Vector3(0.1, 0.02, 0.9), CYAN)


func set_map(board: LabMap, house: ResidenceView.House = null, level := 0) -> void:
	for old: Node in obstacles.get_children():
		obstacles.remove_child(old)
		old.queue_free()
	if house:
		var view := ResidenceView.new()
		obstacles.add_child(view)
		view.build(house, level)
		return
	for block: Rect2 in board.walls:
		_obstacle(block)


func _obstacle(rect: Rect2) -> void:
	var center := rect.get_center()
	var h := LabMap.HEIGHT
	_box(obstacles, LabMap.world(center, (h - 0.19) / 2), LabMap.world(rect.size, h - 0.19), Color("#263b4b"))
	_box(obstacles, LabMap.world(center, h - 0.095), LabMap.world(rect.size, 0.19), STEEL)
	_box(obstacles, LabMap.world(center, h), LabMap.world(rect.size - Vector2.ONE * 0.13, 0.01), Color("#566c77"))
	for side: int in [-1, 1]:
		var corner := center + (rect.size / 2 - Vector2.ONE * 0.14) * side
		_box(obstacles, LabMap.world(corner, h + 0.01), Vector3(0.2, 0.02, 0.1), Color("#ffbc56"))


func _pad(point: Vector2) -> void:
	_box(self, LabMap.world(point, 0.009), Vector3(1.16, 0.018, 1.16), Color("#2e535f"))
	for side: int in [-1, 1]:
		for corner: int in [-1, 1]:
			_box(self, LabMap.world(point + Vector2(0.45 * side, 0.56 * corner), 0.02),
					Vector3(0.26, 0.02, 0.04), CYAN)
			_box(self, LabMap.world(point + Vector2(0.56 * side, 0.45 * corner), 0.02),
					Vector3(0.04, 0.02, 0.26), CYAN)


func _agent() -> Node3D:
	var unit := Node3D.new()
	add_child(unit)
	var torso := Node3D.new()
	unit.add_child(torso)
	_torsos.append(torso)
	for side: int in [-1, 1]:
		var leg := Node3D.new()
		unit.add_child(leg)
		_legs.append(leg)
		leg.position.x = 0.12 * side
		_box(leg, Vector3(0, 0.095, 0), Vector3(0.18, 0.19, 0.26), INK)
		_box(leg, Vector3(0, 0.285, 0), Vector3(0.18, 0.19, 0.26), INK)
		_box(torso, Vector3(0.245 * side, 0.56, 0), Vector3(0.13, 0.29, 0.27), STEEL)
	_box(torso, Vector3(0, 0.53, 0), Vector3(0.38, 0.42, 0.34), Color("#2d9bb9"))
	_box(torso, Vector3(0, 0.89, 0), Vector3(0.37, 0.32, 0.35), Color("#44b3ce"))
	_box(torso, Vector3(0, 0.88, 0.16), Vector3(0.38, 0.15, 0.08), INK)
	_box(torso, Vector3(0, 0.53, -0.21), Vector3(0.3, 0.36, 0.13), INK)
	_box(torso, Vector3(0, 0.59, -0.28), Vector3(0.22, 0.05, 0.02), CYAN)
	return unit


func pose(actor: int, slot: Layout.Slot, lean: Vector2, low: bool) -> void:
	var torso := _torsos[actor]
	var offset := Vector2.ZERO
	if slot and slot.role != Layout.Role.SUPPORT:
		offset = -slot.normal * 0.13 + lean * 0.08
	# Rotate the upper body around the hips, keeping the feet planted.
	var local := units[actor].basis.inverse()
	var base := local * LabMap.world(offset)
	torso.basis = Basis.IDENTITY
	if not lean.is_zero_approx():
		var axis := Vector3.UP.cross(local * LabMap.world(lean.normalized()))
		torso.basis = Basis(axis, minf(0.56, lean.length() * 0.8))
	torso.position = base + Vector3.UP * (0.17 if low else 0.38) - torso.basis.y * 0.38
	for i: int in range(2):
		var leg := _legs[2 * actor + i]
		var thigh := leg.get_child(1) as Node3D
		leg.position = base + Vector3(0.12, 0, 0.09 if low else 0.0) * (-1 if i == 0 else 1)
		thigh.rotation.x = PI * 0.5 if low else 0.0
		thigh.position.y = 0.17 if low else 0.285


func _box(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	node.material_override = material
	parent.add_child(node)
	node.position = at
