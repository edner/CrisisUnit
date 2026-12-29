extends Node3D
## A single silhouette per public ID, including the frozen last sighting.
const Report = preload("res://scripts/world/team_knowledge.gd").Report
const Board = preload("res://scripts/world/lab_map.gd")
const Ui = preload("res://scripts/presentation/lab_ui.gd")

var _coat := StandardMaterial3D.new()
var _trim := StandardMaterial3D.new()
var _face := StandardMaterial3D.new()
var _arm := Node3D.new()
var _look := ""


func _ready() -> void:
	rotation.y = PI * 0.25
	for side: int in [-1, 1]:
		_part(BoxMesh.new(), Vector3(0.09 * side, 0.19, 0), Vector3(0.135, 0.36, 0.19), _trim)
	_part(BoxMesh.new(), Vector3(0, 0.51, 0), Vector3(0.34, 0.39, 0.27), _coat)
	_part(BoxMesh.new(), Vector3(-0.23, 0.5, 0), Vector3(0.106, 0.32, 0.18), _coat)
	add_child(_arm)
	_arm.position = Vector3(0.23, 0.64, 0)
	_part(BoxMesh.new(), Vector3(0, -0.14, 0), Vector3(0.106, 0.32, 0.18), _coat, _arm)
	_part(SphereMesh.new(), Vector3(0, 0.87, 0), Vector3(0.31, 0.35, 0.31), _face)
	_part(SphereMesh.new(), Vector3(0, 0.96, -0.02), Vector3(0.33, 0.21, 0.335), _trim)


func _part(mesh: PrimitiveMesh, at: Vector3, dimensions: Vector3, material: StandardMaterial3D,
		parent: Node3D = self) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	part.position = at
	part.scale = dimensions


func display(report: Report) -> void:
	position = Board.world(report.position)
	var look := str(report.visible) + report.reaction
	if look == _look:
		return
	_look = look
	_arm.rotation.z = 1.95 if report.reaction == "Talking" else 0.0
	var color := Ui.GREEN if report.reaction == "Resolved" else Ui.AMBER
	_paint(_coat, color, report.visible)
	_paint(_face, Color("#ffe1be"), report.visible)
	_paint(_trim, Color("#42374b"), report.visible)


func _paint(material: StandardMaterial3D, tint: Color, current: bool) -> void:
	material.albedo_color = tint if current else Color("#c5d9f66e")
	material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED if current else BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL if current else BaseMaterial3D.SHADING_MODE_UNSHADED
