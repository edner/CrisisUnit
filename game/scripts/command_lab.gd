extends Node3D

const LabMap = preload("res://scripts/world/lab_map.gd")
const Session = preload("res://scripts/world/lab_session.gd")
const LabCamera = preload("res://scripts/presentation/lab_camera.gd")
const World = preload("res://scripts/presentation/lab_world.gd")
const Overlay = preload("res://scripts/presentation/lab_overlay.gd")
const Hud = preload("res://scripts/presentation/lab_hud.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const DELAYS: Array[float] = [0.0, 1.0, 3.0, 5.0]
const RELEASE := &"release"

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
var _next := Order.Options.new()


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
	session.plan.cancelled.connect(_on_order_changed)
	session.plan.failed.connect(_on_order_changed)
	hud.layer = 2
	add_child(hud)
	hud.selected.connect(_select)
	hud.select_all.connect(_all)
	hud.action_requested.connect(_queue)
	hud.sync_requested.connect(_planning_key.bind(KEY_B))
	hud.release_requested.connect(_release)
	hud.timeline.timing_requested.connect(_edit_timing)
	hud.timeline.link_requested.connect(_toggle_link)
	hud.timeline.cancel_requested.connect(_cancel_order)
	hud.go.connect(_go)
	hud.pause.connect(_pause)
	hud.reset.connect(_reset)
	hud.home.connect(camera.home)
	hud.zoom.connect(_zoom)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if hud.timeline.handle_key(event):
			get_viewport().set_input_as_handled()
			return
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
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER] and session.plan.can_execute():
			_go()
		elif event.is_command_or_control_pressed() or event.alt_pressed:
			return
		elif event.keycode == KEY_R and event.shift_pressed:
			_reset()
		elif event.keycode >= KEY_F1 and event.keycode <= KEY_F4:
			_group_key("F%d" % (event.keycode - KEY_F1 + 1), event.shift_pressed)
		elif event.keycode == KEY_X:
			_cancel_selected(event.shift_pressed)
		elif event.keycode == KEY_G and session.plan.running:
			_release()
		elif session.plan.can_plan():
			_planning_key(event.keycode)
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


func _group_key(slot: StringName, save: bool) -> void:
	if save:
		if selection.is_empty():
			session.groups.remove(slot)
			_refresh("Cleared %s." % slot)
		elif session.groups.define(slot, selection):
			_refresh("Saved %d agents in %s." % [selection.size(), slot])
		return
	var members := session.groups.members(slot)
	if members.is_empty():
		_refresh("Empty group. Use Shift + %s to save a selection." % slot)
		return
	selection.assign(members)
	_refresh()


func _planning_key(key: Key) -> void:
	match key:
		KEY_M, KEY_O, KEY_H:
			_queue({KEY_M: "Move", KEY_O: "Observe", KEY_H: "Hold"}[key])
			return
		KEY_T:
			_next.delay = DELAYS[(DELAYS.find(_next.delay) + 1) % DELAYS.size()]
		KEY_C:
			_next.condition = RELEASE if _next.condition.is_empty() else &""
		KEY_J, KEY_B:
			if key == KEY_J and not _next.dependencies.is_empty():
				_next.dependencies.clear()
				_refresh()
				return
			var ids: Array[int] = []
			for actor: int in selection:
				if session.skipped(actor):
					_refresh("A%d was already there. Queue a new order before linking." % (actor + 1))
					return
				var queue := session.plan.queue_for(actor)
				if not queue.is_empty() and session.plan.orders[queue[-1]].editable():
					ids.append(queue[-1])
			if ids.is_empty() or ids.size() != selection.size():
				_refresh("Queue an order for each selected agent first.")
				return
			if key == KEY_J:
				_next.dependencies = ids
			elif not session.plan.synchronize(ids):
				_refresh("Sync needs at least two independent, unsynced orders.")
				return
		_:
			return
	_refresh()


func _release() -> void:
	session.plan.set_condition(RELEASE, true)
	_refresh("Release signal sent.")


func _edit_timing(id: int, toggle_gate: bool) -> void:
	var plan := session.plan
	if not plan.can_edit_timing(id):
		return
	var order := plan.orders[id]
	var delay := order.delay
	var condition := order.condition
	if toggle_gate:
		condition = RELEASE if condition.is_empty() else &""
	else:
		delay = DELAYS[(DELAYS.find(delay) + 1) % DELAYS.size()]
	plan.edit_timing(id, delay, condition)
	_refresh()


func _toggle_link(id: int, prerequisite: int) -> void:
	var plan := session.plan
	var order := plan.orders[id]
	var parent := plan.orders[prerequisite]
	if parent.actor == order.actor or parent.state != Order.State.DRAFT:
		_refresh("Choose a draft in another lane. Each agent keeps its queue order.")
		return
	if order.explicit_dependencies.has(prerequisite):
		plan.remove_dependency(id, prerequisite)
	elif not plan.add_dependency(id, prerequisite):
		_refresh("Link rejected. It would create a cycle or block a synchronized start.")
		return
	_refresh()


func _cancel_order(id: int) -> void:
	session.plan.cancel(id)
	_after_cancel()


func _cancel_selected(last: bool) -> void:
	for actor: int in selection:
		var queue := session.plan.queue_for(actor)
		if not queue.is_empty():
			session.plan.cancel(queue[-1] if last else queue[0])
	_after_cancel()


func _after_cancel() -> void:
	if not session.plan.valid_options(_next):
		_next.dependencies.clear()
	_refresh()


func _move(screen: Vector2) -> void:
	if camera.hits_block(screen):
		_refresh("Route blocked • Choose open ground.")
		return
	_submitted(session.queue_move(selection, camera.ground_at(screen), _next))


func _queue(action: String) -> void:
	_submitted(session.queue_action(selection, action, _next))


func _submitted(error: String) -> void:
	if error.is_empty():
		_next = Order.Options.new()
		var skipped := PackedStringArray()
		for actor: int in session.last_submission:
			if session.last_submission[actor] < 0:
				skipped.append("A%d" % (actor + 1))
		if not skipped.is_empty():
			error = "Already at destination • No new order for " + ", ".join(skipped)
	_refresh(error)


func _go() -> void:
	if not session.plan.execute():
		_refresh("Cannot start this plan.")
		return
	_next = Order.Options.new()
	_refresh()


func _pause() -> void:
	if session.plan.running:
		session.plan.paused = not session.plan.paused
		_refresh()


func _reset() -> void:
	session.reset()
	_next = Order.Options.new()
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
	hud.refresh(session.plan, selection, message, _next)
