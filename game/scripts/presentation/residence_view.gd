extends Node3D
## One cutaway at a time. All geometry here is part of the public floor plan.
const House = preload("res://scripts/world/residence.gd")
const Board = House.Board
const OAK := Color("#92654f")
const WALNUT := Color("#694238")
const CREAM := Color("#d7cbb7")
const INK := Color("#203243")
const BRASS := Color("#e4ad5a")
const TEAL := Color("#286c6d")
const LIME := Color("#66ead4")

var _materials: Dictionary[Color, StandardMaterial3D] = {}


func _block(at: Vector3, dimensions: Vector3, color: Color) -> void:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	part.mesh = box
	if not _materials.has(color):
		var surface := StandardMaterial3D.new()
		surface.albedo_color = color
		surface.roughness = 0.83
		_materials[color] = surface
	part.material_override = _materials[color]
	part.position = at
	add_child(part)


func _slab(rect: Rect2, bottom: float, height: float, color: Color) -> void:
	_block(Board.world(rect.get_center(), bottom + height / 2), Board.world(rect.size, height), color)


func build(house: House, level: int) -> void:
	_slab(house.layout.bounds, -0.39, 0.38, INK)
	_slab(house.layout.bounds, -0.09, 0.09, OAK)
	var area := house.layout.bounds
	for i: int in range(1, ceili(area.size.y / 0.4)):
		_block(Vector3(area.get_center().x, 0.002, area.position.y + i * 0.4), Vector3(area.size.x, 0.004, 0.014), WALNUT)
	var data := house.layout.floors[level]
	for zone: Rect2 in data.exits:
		_slab(zone, 0.01, 0.02, LIME)
		_slab(zone.grow(-0.06), 0.03, 0.01, TEAL)
	for id: int in house.layout.on_floor(level):
		_door(house, id)
	if data.partitions == House.Layout.PARTITIONS:
		_decorate(level)
	for i: int in range(data.partitions.size()):
		var wall := data.partitions[i]
		if wall == House.Layout.PARTITIONS[-1]:
			_staircase()
			continue
		var height := 0.28 if i == 1 or i == 3 else Board.HEIGHT
		_slab(wall, 0, height, Color("#b5aa98"))
		_slab(wall, height - 0.08, 0.09, INK)
		_slab(wall.grow(-0.035), height + 0.01, 0.02, CREAM)
	_furniture(data.fixtures, level)


func _decorate(level: int) -> void:
	for index: int in range(3):
		var x: float = [-4.5, 0.0, 4.5][index]
		var rug := Rect2(x - 1.65, -4.15, 3.3, 3.15)
		if level == 0 and index == 0:
			_slab(Rect2(-7, -5, 4.75, 5), 0, 0.01, Color("#72838c"))
			for line: int in range(4):
				_block(Vector3(-6 + line, 0.012, -2.5), Vector3(0.02, 0.008, 5), INK)
		else:
			_slab(rug, 0.01, 0.01, CREAM)
			var fabric := TEAL if level == 0 else Color("#465368")
			_slab(rug.grow(-0.09), 0.02, 0.01, fabric)
			_slab(rug.grow(-0.24), 0.03, 0.004, fabric.lightened(0.15))
			_slab(rug.grow(-0.29), 0.034, 0.004, fabric)


func _furniture(fixtures: Array[Rect2], level: int) -> void:
	for i: int in range(fixtures.size()):
		var rect := fixtures[i]
		if level == 0 and i == 0:
			_car(rect)
		elif level == 1 and i in [0, 2]:
			_bed(rect)
		elif (level == 0 and i in [1, 4]) or (level == 1 and i == 1):
			_cabinet(rect)
		else:
			_sofa(rect)


func _door(house: House, id: int) -> void:
	var rect := house.door(id)
	var center := rect.get_center()
	var opened := house.is_open(id)
	_slab(rect, 0.01, 0.025, LIME if opened else BRASS)
	var across := rect.size.x > rect.size.y
	var axis := Vector2.RIGHT if across else Vector2.DOWN
	var post := Vector3(0.09, 0.92, 0.38) if across else Vector3(0.38, 0.92, 0.09)
	for side: int in [-1, 1]:
		_block(Board.world(center + axis * side * rect.size.dot(axis) * 0.5, 0.46), post, WALNUT)
	if opened:
		return
	_slab(rect, 0.04, 0.8, WALNUT)
	_slab(rect, 0.84, 0.035, BRASS)
	_block(Board.world(center + axis * 0.48 - axis.orthogonal() * 0.17, 0.45), Vector3(0.22, 0.08, 0.09), BRASS)


func _staircase() -> void:
	for i: int in range(9):
		var h := 0.1 + i * 0.09
		_slab(Rect2(5.65, 3.4 - i * 0.265, 1.1, 0.26), 0, h, WALNUT)
		_slab(Rect2(5.65, 3.4 - i * 0.265, 1.1, 0.26), h, 0.035, CREAM)
	_slab(Rect2(House.LANDING - Vector2.ONE * 0.47, Vector2.ONE * 0.94), 0.01, 0.02, TEAL)


func _car(rect: Rect2) -> void:
	_slab(rect, 0.08, 0.43, INK)
	_slab(rect.grow(-0.05), 0.51, 0.07, Color("#94a9b4"))
	_slab(rect.grow_individual(-0.08, -0.52, -0.08, -0.72), 0.58, 0.24, Color("#29475e"))
	_slab(rect.grow_individual(-0.12, -0.83, -0.12, -1.1), 0.82, 0.045, Color("#b0cbd2"))
	for side: int in [-1, 1]:
		for axle: float in [0.56, 2.4]:
			var wheel := MeshInstance3D.new()
			var tire := CylinderMesh.new()
			tire.top_radius = 0.26
			tire.bottom_radius = 0.26
			tire.height = 0.15
			wheel.mesh = tire
			wheel.material_override = _materials[INK]
			wheel.position = Board.world(rect.position + Vector2(0.625 + side * 0.62, axle), 0.26)
			wheel.rotation.z = PI / 2
			add_child(wheel)
		_block(Board.world(rect.position + Vector2(0.625 + side * 0.67, 2.1), 0.6), Vector3(0.2, 0.14, 0.16), INK)
	for x: float in [0.15, 1.1]:
		_block(Board.world(rect.position + Vector2(x, 3), 0.43), Vector3(0.24, 0.1, 0.06), CREAM)


func _bed(rect: Rect2) -> void:
	_slab(rect, 0, 0.31, WALNUT)
	_slab(rect.grow(-0.04), 0.31, 0.24, CREAM)
	_slab(rect.grow_individual(-0.03, -0.75, -0.03, -0.02), 0.55, 0.06, TEAL)
	for i: int in [0, 1]:
		_block(Board.world(rect.position + Vector2(0.65 + 1.1 * i, 0.38), 0.63), Vector3(0.94, 0.16, 0.42), Color.WHITE)
	_slab(Rect2(rect.position, Vector2(rect.size.x, 0.1)), 0, 0.85, WALNUT)


func _cabinet(rect: Rect2) -> void:
	_slab(rect, 0, 0.72, WALNUT)
	_slab(rect, 0.72, 0.09, CREAM)
	var point := rect.position + Vector2(0.38, 0.38)
	_block(Board.world(point, 0.93), Vector3(0.26, 0.24, 0.26), BRASS)
	for side: int in [-1, 1]:
		_block(Board.world(point + Vector2(0.1 * side, 0), 1.1), Vector3(0.23, 0.27, 0.37), Color("#4c8969"))


func _sofa(rect: Rect2) -> void:
	_slab(rect, 0.04, 0.34, INK)
	var across := rect.size.x > rect.size.y
	var third := rect.size / (Vector2(3, 1) if across else Vector2(1, 3))
	for i: int in range(3):
		var seat := Rect2(rect.position + third * (Vector2.RIGHT if across else Vector2.DOWN) * i, third)
		_slab(seat.grow(-0.025), 0.38, 0.2, Color("#427b80"))
	var back := Vector2(rect.size.x, 0.23) if across else Vector2(0.23, rect.size.y)
	_slab(Rect2(rect.position, back), 0.38, 0.47, TEAL)
	for i: int in [0, 2]:
		var at := rect.position + third * (Vector2.RIGHT if across else Vector2.DOWN) * i + third * 0.5
		_block(Board.world(at, 0.67), Vector3(0.4, 0.19, 0.37), BRASS if i else CREAM)
