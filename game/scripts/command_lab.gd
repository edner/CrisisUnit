extends Node3D

const Plan = preload("res://scripts/command_plan.gd")
var plan: RefCounted = Plan.new()
var units: Array[MeshInstance3D] = []
var selection: int = 0
var timeline: RichTextLabel
var status: Label
var targets: Dictionary = {}
var go_button: Button

func _ready() -> void:
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(11, 16, 14)
	camera.look_at(Vector3.ZERO)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 20.0
	camera.current = true
	var light: DirectionalLight3D = DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-55, -35, 0)
	light.light_energy = 1.4
	_box(Vector3(0, -0.22, 0), Vector3(14, 0.4, 10), Color("#34434c"))
	for i: int in range(4):
		var unit: MeshInstance3D = _box(Vector3(-4 + i * 2, 0.55, 2), Vector3(0.65, 1.1, 0.65), Color("#48b7de"))
		units.append(unit)
		var marker: Label3D = Label3D.new()
		unit.add_child(marker)
		marker.position = Vector3(0, 0.9, 0)
		marker.text = "A%d" % (i + 1)
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_box(Vector3(-4 + i * 2, 0.02, -2), Vector3(1.2, 0.05, 1.2), Color("#718777"))
	_box(Vector3(0, 0.2, -4.5), Vector3(12, 0.4, 0.3), Color("#84949c"))
	_build_hud()
	plan.started.connect(_on_started)
	plan.completed.connect(_on_completed)
	_refresh()

func _box(at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	node.material_override = material
	add_child(node)
	node.position = at
	return node

func _build_hud() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var root: MarginContainer = MarginContainer.new()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 18)
	root.add_theme_constant_override("margin_right", 18)
	root.add_theme_constant_override("margin_top", 12)
	root.add_theme_constant_override("margin_bottom", 12)
	var column: VBoxContainer = VBoxContainer.new()
	root.add_child(column)
	var heading: Label = Label.new()
	heading.text = "CRISIS UNIT   /   COMMAND LAB  •  v0.0.1"
	column.add_child(heading)
	status = Label.new()
	column.add_child(status)
	var roster: HBoxContainer = HBoxContainer.new()
	column.add_child(roster)
	for i: int in range(4):
		_button(roster, "A%d" % (i + 1), _select.bind(i))
	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)
	var panel: PanelContainer = PanelContainer.new()
	column.add_child(panel)
	var stack: VBoxContainer = VBoxContainer.new()
	panel.add_child(stack)
	timeline = RichTextLabel.new()
	timeline.custom_minimum_size = Vector2(0, 110)
	stack.add_child(timeline)
	var row: HBoxContainer = HBoxContainer.new()
	stack.add_child(row)
	_button(row, "Queue move", _queue.bind("Move"))
	_button(row, "Queue observe", _queue.bind("Observe"))
	_button(row, "Queue hold", _queue.bind("Hold"))
	go_button = _button(row, "GO", _go)
	_button(row, "Pause / resume", _pause)
	_button(row, "Reset", _reset)

func _button(parent: Control, label: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.text = label
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _select(index: int) -> void:
	selection = index
	_refresh()

func _queue(action: String) -> void:
	var previous: int = -1
	for order: Dictionary in plan.orders:
		if order.actor == selection:
			previous = int(order.id)
	plan.add_order(selection, action, 0.0, 1.2, previous)
	_refresh()

func _go() -> void:
	plan.execute()
	_refresh()

func _pause() -> void:
	if plan.running:
		plan.paused = not plan.paused
	_refresh()

func _reset() -> void:
	plan.clear()
	targets.clear()
	for i: int in range(units.size()):
		units[i].position = Vector3(-4 + i * 2, 0.55, 2)
	_refresh()

func _on_started(id: int) -> void:
	var order: Dictionary = plan.orders[id]
	if order.action == "Move":
		var actor: int = int(order.actor)
		targets[actor] = Vector3(-4 + actor * 2, 0.55, -2)
	_refresh()

func _on_completed(id: int) -> void:
	var order: Dictionary = plan.orders[id]
	var actor: int = int(order.actor)
	if order.action == "Move" and targets.has(actor):
		units[actor].position = targets[actor]
		targets.erase(actor)
	_refresh()

func _process(delta: float) -> void:
	if plan.running and not plan.paused:
		for actor: int in targets:
			units[actor].position = units[actor].position.move_toward(targets[actor], delta * 4.0)
		plan.advance(delta)
		_refresh()

func _refresh() -> void:
	if status == null:
		return
	status.text = "Selected A%d  |  %s  |  %.1fs" % [selection + 1,
		"PAUSED" if plan.paused else ("RUNNING" if plan.running else "PLANNING"), plan.elapsed]
	go_button.disabled = plan.running or plan.orders.is_empty()
	var lines: PackedStringArray = []
	for order: Dictionary in plan.orders:
		var states: Array[String] = ["draft", "waiting", "active", "done", "cancelled"]
		lines.append("A%d  •  %s  •  %s" % [int(order.actor) + 1, order.action, states[int(order.state)]])
	timeline.text = "\n".join(lines) if not lines.is_empty() else "Select an agent and queue actions. GO starts the shared schedule."
