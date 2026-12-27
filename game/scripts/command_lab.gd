extends Node3D

const LabMap = preload("res://scripts/world/lab_map.gd")
const Session = preload("res://scripts/world/lab_session.gd")
const LabCamera = preload("res://scripts/presentation/lab_camera.gd")
const World = preload("res://scripts/presentation/lab_world.gd")
const Overlay = preload("res://scripts/presentation/lab_overlay.gd")
const Hud = preload("res://scripts/presentation/lab_hud.gd")

var session := Session.new()
var camera := LabCamera.new()
var world := World.new()
var overlay := Overlay.new()
var hud := Hud.new()
var selection: Array[int] = [0]
var _drag_button := MOUSE_BUTTON_NONE
var _origin := Vector2.ZERO
var _additive := false
var _orders_changed := false


func _ready() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	add_child(world)
	add_child(camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	overlay.camera = camera
	overlay.session = session
	layer.add_child(overlay)
	camera.framing_changed.connect(overlay.queue_redraw)
	session.plan.started.connect(_on_order_changed)
	session.plan.completed.connect(_on_order_changed)
	hud.layer = 2
	add_child(hud)
	hud.selected.connect(_select)
	hud.select_all.connect(_all)
	hud.action_requested.connect(_queue)
	hud.go.connect(_go)
	hud.pause.connect(_pause)
	hud.reset.connect(_reset)
	hud.home.connect(camera.home)
	hud.zoom.connect(_zoom)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_4:
			_select(event.keycode - KEY_1, event.shift_pressed or event.is_command_or_control_pressed())
		elif event.keycode == KEY_ESCAPE:
			selection.clear()
			_refresh()
		elif event.keycode == KEY_A and event.is_command_or_control_pressed():
			_all()
		elif event.keycode == KEY_HOME:
			camera.home()
		elif event.keycode == KEY_SPACE:
			_pause()
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				camera.zoom_at(event.position, 1.15)
			MOUSE_BUTTON_WHEEL_DOWN:
				camera.zoom_at(event.position, 1.0 / 1.15)
			MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_LEFT:
				_drag_button = event.button_index
				_origin = event.position
				_additive = event.shift_pressed or event.is_command_or_control_pressed()
			MOUSE_BUTTON_RIGHT:
				_move(event.position)


# Only capture drags started on the map, including releases over a HUD panel.
func _input(event: InputEvent) -> void:
	if _drag_button == MOUSE_BUTTON_NONE:
		return
	if event is InputEventMouseMotion:
		if _drag_button == MOUSE_BUTTON_MIDDLE:
			camera.drag(_origin, event.position)
			_origin = event.position
		elif overlay.marquee.has_area() or event.position.distance_to(_origin) > 5:
			overlay.marquee = Rect2(_origin, event.position - _origin).abs()
			overlay.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == _drag_button and not event.pressed:
		if _drag_button == MOUSE_BUTTON_LEFT:
			if overlay.marquee.has_area():
				if not _additive:
					selection.clear()
				for actor: int in overlay.enclosed():
					if not selection.has(actor):
						selection.append(actor)
				_refresh()
			elif event.position.distance_to(_origin) <= 5 and get_viewport().gui_get_hovered_control() == null:
				var actor := overlay.pick(event.position)
				if actor >= 0:
					_select(actor, _additive)
				else:
					_move(event.position)
		_drag_button = MOUSE_BUTTON_NONE
		overlay.marquee = Rect2()
		overlay.queue_redraw()
		get_viewport().set_input_as_handled()


func _select(actor: int, toggle: bool) -> void:
	if not toggle:
		selection.clear()
	if selection.has(actor):
		selection.erase(actor)
	else:
		selection.append(actor)
	_refresh()


func _all() -> void:
	selection.assign(range(session.positions.size()))
	_refresh()


func _zoom(factor: float) -> void:
	camera.zoom_at(get_viewport().get_visible_rect().size * 0.5, factor)


func _move(screen: Vector2) -> void:
	if camera.hits_block(screen):
		_refresh("Route blocked • Choose open ground.")
		return
	_refresh(session.queue_move(selection, camera.ground_at(screen)))


func _queue(action: String) -> void:
	_refresh(session.queue_action(selection, action))


func _go() -> void:
	session.plan.execute()
	_refresh()


func _pause() -> void:
	if session.plan.running:
		session.plan.paused = not session.plan.paused
		_refresh()


func _reset() -> void:
	session.reset()
	camera.home()
	_select(0, false)


func _on_order_changed(_id: int) -> void:
	_orders_changed = true


func _process(delta: float) -> void:
	if session.plan.running and not session.plan.paused:
		session.advance(delta)
		if _orders_changed:
			_refresh()
		else:
			_sync_units()
			hud.update_clock(session.plan)


func _sync_units() -> void:
	for i: int in range(session.positions.size()):
		world.units[i].position = LabMap.world(session.positions[i])
	overlay.queue_redraw()


func _refresh(message: String = "") -> void:
	_orders_changed = false
	_sync_units()
	overlay.selection = selection
	hud.refresh(session.plan, selection, message)
