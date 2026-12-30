extends Node3D

const LabMap = preload("res://scripts/world/lab_map.gd")
const Session = preload("res://scripts/world/lab_session.gd")
const LabCamera = preload("res://scripts/presentation/lab_camera.gd")
const World = preload("res://scripts/presentation/lab_world.gd")
const Overlay = preload("res://scripts/presentation/lab_overlay.gd")
const Hud = preload("res://scripts/presentation/lab_hud.gd")
const Picker = preload("res://scripts/presentation/link_picker.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const DELAYS: Array[float] = [0.0, 1.0, 3.0, 5.0]
const RELEASE := &"release"

enum Mode { TACTICAL_PLANNING, LIVE_COMMAND }
var mode := Mode.TACTICAL_PLANNING
var session := Session.new()
var camera := LabCamera.new()
var world := World.new()
var overlay := Overlay.new()
var hud := Hud.new()
var selection: Array[int] = [0]
var contact_id := -1
var _drag_button := MOUSE_BUTTON_NONE
var _origin := Vector2.ZERO
var _additive := false
var _orders_changed := false
var _next := Order.Options.new()
var _target_error := ""
var _preview_screen := Vector2.ZERO
var _pick_low := false
var _group_line := false
var _key_peeks: Array[Order] = []
var _mouse_peeks: Array[Order] = []
var _first_low: bool:
	get:
		return _pick_low if _aim == Session.COVER else not selection.is_empty() and session.low[selection[0]]
var _alternate: bool:
	get:
		return _first_low if selection.size() <= 1 else _group_line
var _face_armed: bool:
	get:
		return _aim == Session.FACE
var _aim: StringName = &"":
	set(value):
		# A release from a cancelled pick must never become a ground Move.
		if not _aim.is_empty() and value != _aim and _drag_button == MOUSE_BUTTON_LEFT:
			_drag_button = MOUSE_BUTTON_NONE
		if value != Session.COVER:
			overlay.cover_preview = null
			overlay.queue_redraw()
		_aim = value


func _ready() -> void:
	get_window().focus_exited.connect(_release_on_focus_loss)
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	add_child(world)
	add_child(camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	overlay.camera = camera
	overlay.session = session
	layer.add_child(overlay)
	camera.framing_changed.connect(overlay.queue_redraw)
	camera.framing_changed.connect(_refresh_preview)
	session.plan.started.connect(_on_order_changed)
	session.plan.completed.connect(_on_order_changed)
	session.plan.cancelled.connect(_on_order_changed)
	session.plan.failed.connect(_on_order_changed)
	hud.layer = 2
	add_child(hud)
	hud.selected.connect(_select)
	hud.select_all.connect(_all)
	hud.action_requested.connect(_queue)
	hud.layout_requested.connect(_toggle_layout)
	hud.posture_requested.connect(_toggle_posture)
	hud.modifier_requested.connect(_planning_key)
	hud.sync_requested.connect(_planning_key.bind(KEY_B))
	hud.release_requested.connect(_release)
	hud.timeline.timing_requested.connect(_edit_timing)
	hud.timeline.link_requested.connect(_toggle_link)
	hud.timeline.cancel_requested.connect(_cancel_order)
	hud.timeline.reorder_requested.connect(_reorder)
	hud.timeline.remove_requested.connect(_remove_order)
	hud.timeline.unsync_requested.connect(_unsync)
	hud.timeline.target_changed.connect(_target_changed)
	hud.timeline.pick_started.connect(_cancel_aim)
	hud.go.connect(_go)
	hud.line_panel.call_requested.connect(_line_intent.bind(&"call"))
	hud.line_panel.interrupt_requested.connect(_line_intent.bind(&"interrupt"))
	hud.line_panel.send_requested.connect(_send_approach)
	hud.contact_panel.cycle.connect(_cycle_contact)
	hud.contact_panel.talk.connect(_talk)
	hud.toggle_mode.connect(_toggle_mode)
	hud.pause.connect(_pause)
	hud.reset.connect(_reset)
	hud.home.connect(camera.home)
	hud.zoom.connect(_zoom)
	session.map_changed.connect(_set_map)
	_set_map(session.map)


func _set_map(board: LabMap) -> void:
	camera.map = board
	world.set_map(board)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if not _aim.is_empty() and event.keycode == KEY_ESCAPE:
			_cancel_aim()
			get_viewport().set_input_as_handled()
			return
		if _target_key(event) or hud.timeline.handle_key(event):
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
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER] and session.can_go():
			_go()
		elif event.is_command_or_control_pressed() or event.alt_pressed:
			return
		elif event.keycode == KEY_R and event.shift_pressed:
			_reset()
		elif event.keycode == KEY_I:
			hud.toggle_line()
		elif event.keycode == KEY_N:
			_cycle_contact()
		elif event.keycode == KEY_V:
			_talk()
		elif event.keycode == KEY_Y:
			_toggle_layout()
		elif event.keycode == KEY_Z:
			if event.shift_pressed:
				_toggle_posture()
			else:
				_queue("Cover")
		elif event.keycode == KEY_F:
			_queue("Face")
		elif event.keycode >= KEY_F1 and event.keycode <= KEY_F4:
			_group_key("F%d" % (event.keycode - KEY_F1 + 1), event.shift_pressed)
		elif event.keycode == KEY_X and (mode == Mode.TACTICAL_PLANNING or session.plan.can_dispatch()):
			_cancel_selected(event.shift_pressed)
		elif event.keycode == KEY_G and session.plan.running and (mode == Mode.TACTICAL_PLANNING or not session.plan.paused):
			_release()
		elif event.keycode in [KEY_M, KEY_O, KEY_H]:
			_queue({KEY_M: "Move", KEY_O: "Observe", KEY_H: "Hold"}[event.keycode], true)
		elif mode == Mode.TACTICAL_PLANNING and session.plan.can_plan():
			_planning_key(event.keycode)
	# Only a ground click hands the keyboard cross to the pointer. Motion can
	# also come from focus changes, camera movement or a stationary trackpad.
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
				if not _aim.is_empty():
					_aim_at(event.position)
				else:
					_move(event.position)


func _end_peek(pressed: Array[Order], allow_tap := true) -> void:
	if pressed.is_empty():
		return
	session.release_peek(pressed, allow_tap)
	pressed.clear()
	_refresh()


func _release_on_focus_loss() -> void:
	_end_peek(_key_peeks, false)
	_end_peek(_mouse_peeks, false)


func _input(event: InputEvent) -> void:
	# A pressed button can become disabled when the order takes its lane.
	# Catch the matching release even over a panel or outside the button.
	if event is InputEventKey and event.keycode == KEY_O and not event.pressed:
		_end_peek(_key_peeks)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_end_peek(_mouse_peeks)
	# Reserve Tab before GUI focus traversal, including key repeat and release.
	if event is InputEventKey and event.keycode == KEY_TAB and not event.alt_pressed \
			and not event.is_command_or_control_pressed():
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo:
			_toggle_mode()
		return
	if _aim == Session.COVER and event is InputEventMouseMotion:
		_preview_cover(event.position)
	# Only capture drags started on the map, including releases over a HUD panel.
	if _drag_button == MOUSE_BUTTON_NONE:
		return
	if event is InputEventMouseMotion:
		if _drag_button == MOUSE_BUTTON_MIDDLE:
			camera.drag(_origin, event.position)
			_origin = event.position
		elif _aim.is_empty() and hud.timeline.target_id < 0 \
				and (overlay.marquee.has_area() or event.position.distance_to(_origin) > 5):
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
				var contact := overlay.pick_contact(event.position)
				if not _aim.is_empty():
					_aim_at(event.position)
				elif hud.timeline.target_id < 0 and actor >= 0:
					_select(actor, _additive)
				elif hud.timeline.target_id < 0 and contact > 0:
					contact_id = contact
					_sync_contacts()
				else:
					_move(event.position)
		_drag_button = MOUSE_BUTTON_NONE
		overlay.marquee = Rect2()
		overlay.queue_redraw()
		get_viewport().set_input_as_handled()


func _select(actor: int, toggle: bool) -> void:
	_aim = &""
	if not toggle:
		selection.clear()
	if selection.has(actor):
		selection.erase(actor)
	else:
		selection.append(actor)
	_refresh()


func _all() -> void:
	_aim = &""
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
	_aim = &""
	selection.assign(members)
	_refresh()


func _planning_key(key: Key) -> void:
	if mode != Mode.TACTICAL_PLANNING or not session.plan.can_plan():
		return
	match key:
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
	if not plan.edit_timing(id, delay, condition):
		_refresh("Timing rejected. Check this order’s dependencies and route.")
		return
	_refresh()


func _toggle_link(id: int, prerequisite: int) -> void:
	var plan := session.plan
	if not plan.can_edit_timing(id):
		return
	var picker := Picker.new(plan, id)
	var rejection := picker.rejection(prerequisite)
	if not rejection.is_empty():
		_edit_error(rejection)
		return
	var linked := picker.choices[prerequisite] == Picker.Choice.DETACH
	var accepted := (plan.remove_dependency(id, prerequisite) if linked
			else plan.add_dependency(id, prerequisite))
	if not accepted:
		_edit_error("Link rejected during plan validation.")
		return
	_refresh()


func _reorder(id: int, direction: int) -> void:
	var plan := session.plan
	if not plan.can_edit_timing(id):
		return
	var queue := plan.queue_for(plan.orders[id].actor)
	if not plan.move_order(id, queue.find(id) + direction):
		_edit_error("Reorder rejected. Check for a cycle or blocked route.")
		return
	_refresh()


func _unsync(id: int) -> void:
	if not session.plan.unsync(id):
		_refresh("Only a pending start group can be dissolved.")
		return
	_refresh("Start group dissolved. Orders remain in their lanes.")


func _remove_order(id: int) -> void:
	var plan := session.plan
	if not plan.can_edit_timing(id):
		return
	if plan.orders[id].sync_id >= 0:
		_edit_error("Use Unsync first to dissolve the shared start.")
		return
	for child: Order in plan.orders:
		if child.editable() and child.explicit_dependencies.has(id):
			_edit_error("Unlink #%d from #%d before removing the prerequisite." % [child.id + 1, id + 1])
			return
	if not plan.remove_order(id):
		_edit_error("Removal rejected. Check the remaining route.")
		return
	_refresh("Removed #%d. Later orders keep their place in the queue." % (id + 1))


func _target_changed(id: int) -> void:
	_target_error = ""
	camera.set_process(id < 0)
	overlay.target_id = id
	if id >= 0:
		overlay.target_cell = session.routes[id].points[-1]
	overlay.queue_redraw()
	hud.show_notice(session.plan, selection, "", _next)


func _target_key(event: InputEventKey) -> bool:
	if hud.timeline.target_id < 0 or event.is_command_or_control_pressed() or event.alt_pressed:
		return false
	if event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if _target_error.is_empty():
			_apply_target(overlay.target_cell)
		else:
			_reject_target(_target_error)
		return true
	var direction := Vector2.ZERO
	match event.keycode:
		KEY_LEFT:
			direction = Vector2.LEFT
		KEY_RIGHT:
			direction = Vector2.RIGHT
		KEY_UP:
			direction = Vector2.UP
		KEY_DOWN:
			direction = Vector2.DOWN
		_:
			return false
	var limits := LabMap.FLOOR.grow(-LabMap.CELL)
	var cell := overlay.target_cell + direction * LabMap.CELL
	if cell != cell.clamp(limits.position, limits.end):
		_reject_target("Outside the map. Move the cross or click open ground.")
		return true
	_target_error = ""
	overlay.target_cell = cell
	overlay.queue_redraw()
	hud.show_notice(session.plan, selection, "", _next)
	hud.timeline.update_clock()
	return true


func _reject_target(message: String) -> void:
	# Keep the last cross visible, but never let Enter confirm a fallback.
	_target_error = message
	_edit_error(message)


func _edit_error(message: String) -> void:
	_refresh(message)
	hud.timeline.show_error(message)


func _apply_target(cell: Vector2) -> void:
	var id := hud.timeline.target_id
	if not session.retarget_move(id, cell):
		_reject_target("Destination rejected. Choose a free, reachable cell.")
		return
	hud.timeline.stop_targeting()
	_refresh("Destination updated for #%d." % (id + 1))


func _cancel_order(id: int) -> void:
	session.plan.cancel(id)
	_refresh()


func _cancel_selected(last: bool) -> void:
	for actor: int in selection:
		var queue := session.plan.queue_for(actor)
		if not queue.is_empty():
			session.plan.cancel(queue[-1] if last else queue[0])
	_refresh()


func _move(screen: Vector2) -> void:
	if hud.timeline.target_id >= 0:
		if not get_viewport().get_visible_rect().has_point(screen) or camera.hits_block(screen):
			_reject_target("Route blocked. Click open ground or use arrows.")
		else:
			_apply_target(camera.ground_at(screen).snappedf(LabMap.CELL))
	elif camera.hits_block(screen):
		_refresh("Route blocked • Choose open ground.")
	elif mode == Mode.LIVE_COMMAND:
		_submitted(session.live_move(selection, camera.ground_at(screen)))
	else:
		_submitted(session.queue_move(selection, camera.ground_at(screen), _next))


func _cycle_contact() -> void:
	var count := overlay.contacts.size()
	if count > 0:
		contact_id = (contact_id % count) + 1
		_sync_contacts()


func _talk() -> void:
	_aim = &""
	if hud.timeline.picking():
		_refresh("Exit the current edit before talking.")
		return
	var live := mode == Mode.LIVE_COMMAND
	_submitted(session.communicate(selection, contact_id, live, null if live else _next))


func _cover_point(screen: Vector2) -> Vector2:
	var actor := overlay.pick(screen)
	if actor >= 0 and (session.low[actor] or session.cover.has(actor)):
		return session.committed_position(actor)
	return camera.cover_point(screen)


func _preview_cover(screen: Vector2, show_message := true) -> void:
	_preview_screen = screen
	overlay.cover_preview = session.preview_cover(selection, _cover_point(screen),
			mode == Mode.LIVE_COMMAND, _alternate, _first_low)
	var preview := overlay.cover_preview
	var targets := PackedStringArray()
	for actor: int in preview.slots:
		targets.append("A%d %s" % [actor + 1, preview.slots[actor].label()])
	var message := "On arrival    •    " + "    ·    ".join(targets) + "    •    Click to confirm"
	if not preview.error.is_empty():
		message = preview.error + "    •    Esc to exit"
	elif preview.joining >= 0:
		var slot := preview.slots[selection[0]]
		message = "Join A%d    •    A%d %s    •    Click to share the corner" % [
				preview.joining + 1, selection[0] + 1, slot.label()]
	if show_message:
		hud.show_notice(session.plan, selection, message, _next)
	overlay.queue_redraw()


func _refresh_preview() -> void:
	if _aim == Session.COVER:
		_preview_cover(_preview_screen)


func _toggle_posture() -> void:
	if _aim == Session.COVER:
		_pick_low = not _pick_low
		_refresh()
	else:
		_refresh(session.switch_posture(selection))


func _toggle_layout() -> void:
	if selection.size() <= 1:
		return
	_group_line = not _group_line
	_refresh()


func _cancel_aim() -> void:
	if not _aim.is_empty():
		_aim = &""
		_refresh()


func _toggle_aim(action: StringName) -> void:
	if _aim == action:
		_cancel_aim()
		return
	if hud.timeline.picking() or _drag_button != MOUSE_BUTTON_NONE:
		_refresh("Finish the current edit before aiming.")
		return
	if selection.is_empty():
		_refresh("Select an agent first.")
		return
	if mode == Mode.LIVE_COMMAND:
		var conflict := session.live_conflict(selection, action)
		if not conflict.is_empty():
			_refresh(conflict)
			return
	_pick_low = session.low[selection[0]]
	_aim = action
	if action == Session.COVER:
		_preview_screen = get_viewport().get_mouse_position()
	_refresh()


func _aim_at(screen: Vector2) -> void:
	var live := mode == Mode.LIVE_COMMAND
	if _aim == Session.COVER:
		var problem := session.take_cover(selection, _cover_point(screen), live,
				_alternate, null if live else _next, _first_low)
		if problem.is_empty():
			_aim = &""
		else:
			_preview_screen = screen
		_submitted(problem)
		return
	var id := overlay.pick_contact(screen)
	# Keep the point shown in the inspector stable across viewport scaling.
	var point := overlay.contacts[id - 1].position if id > 0 else camera.ground_at(screen).snappedf(0.01)
	var error := session.face(selection, point, live, null if live else _next)
	if error.is_empty():
		_aim = &""
	_submitted(error)


func _queue(action: String, keyboard := false) -> void:
	if action in ["Face", "Cover"]:
		_toggle_aim(action)
		return
	_aim = &""
	if mode == Mode.TACTICAL_PLANNING:
		_submitted(session.queue_action(selection, action, _next))
		return
	var observe := action == "Observe"
	var error := session.live_action(selection, action, observe)
	if observe and error.is_empty():
		var pressed := _key_peeks if keyboard else _mouse_peeks
		for id: int in session.last_submission.values():
			var order := session.plan.orders[id]
			if order.held:
				pressed.append(order)
	_submitted(error)


func _submitted(error: String) -> void:
	if error.is_empty():
		if mode == Mode.TACTICAL_PLANNING:
			_next = Order.Options.new()
		var skipped := PackedStringArray()
		for actor: int in session.last_submission:
			if session.last_submission[actor] < 0:
				skipped.append("A%d" % (actor + 1))
		if not skipped.is_empty():
			error = "Already at destination • No new order for " + ", ".join(skipped)
	_refresh(error)


func _line_intent(intent: StringName) -> void:
	if intent == &"call":
		session.crisis.line.contact()
	else:
		session.crisis.line.interrupt()
	_refresh_line()


func _send_approach(approach: int) -> void:
	session.crisis.line.send(approach)
	_refresh_line()


func _refresh_line() -> void:
	hud.line_panel.display(session.crisis.line.report())


func _go() -> void:
	if not session.go():
		_refresh("Cannot start this plan.")
		return
	_next = Order.Options.new()
	_set_mode(Mode.LIVE_COMMAND)
	_refresh()


func _set_mode(next: Mode) -> void:
	_aim = &""
	mode = next
	# A button release from the previous mode is never a new command.
	_drag_button = MOUSE_BUTTON_NONE
	overlay.marquee = Rect2()
	if mode == Mode.TACTICAL_PLANNING:
		session.pause_mission()


func _toggle_mode() -> void:
	_set_mode(Mode.LIVE_COMMAND if mode == Mode.TACTICAL_PLANNING else Mode.TACTICAL_PLANNING)
	_refresh()


func _pause() -> void:
	if session.clock.paused and not session.plan.can_execute():
		session.resume_mission()
		_set_mode(Mode.LIVE_COMMAND)
	elif session.clock.active:
		_set_mode(Mode.TACTICAL_PLANNING)
	else:
		return
	_refresh()


func _reset() -> void:
	_key_peeks.clear()
	_mouse_peeks.clear()
	session.reset()
	hud.line_panel.reset()
	_pick_low = false
	_group_line = false
	contact_id = -1
	_set_mode(Mode.TACTICAL_PLANNING)
	_next = Order.Options.new()
	camera.home()
	_select(0, false)


func _on_order_changed(_id: int) -> void:
	_orders_changed = true


func _process(delta: float) -> void:
	if session.clock.active:
		var revision := session.crisis.line.revision
		session.advance(delta)
		if _orders_changed:
			_refresh()
		else:
			if revision != session.crisis.line.revision:
				_refresh_line()
			_sync_units()
			hud.update_clock(session.plan)


func _sync_units() -> void:
	for i: int in range(session.positions.size()):
		world.units[i].position = LabMap.world(overlay.display_point(i))
		var heading := session.headings[i]
		world.units[i].rotation.y = atan2(heading.x, heading.y)
		# A Cover pick previews future destinations only. Bodies show actual poses.
		world.pose(i, session.cover.get(i), session.lean(i), session.low[i])
	# A departing partner can free a height before its Move finishes.
	if _aim != Session.COVER:
		hud.update_posture(session.posture_conflict(selection))
	_sync_contacts()


func _sync_contacts() -> void:
	var reports := session.contacts()
	if contact_id <= 0 or contact_id > reports.size():
		contact_id = -1 if reports.is_empty() else 1
	overlay.contacts = reports
	overlay.focused = contact_id
	world.show_contacts(reports)
	var conflict := session.talk_conflict(selection, contact_id, mode == Mode.LIVE_COMMAND)
	hud.contact_panel.display(reports[contact_id - 1] if contact_id > 0 else null, reports.size(), conflict)
	overlay.queue_redraw()


func _refresh(message: String = "") -> void:
	_orders_changed = false
	_refresh_line()
	_sync_units()
	overlay.selection = selection
	var live := mode == Mode.LIVE_COMMAND
	# A remembered prerequisite can fail or be cancelled while Next Order is
	# hidden. Revalidate the whole join before offering it to the player again.
	if not live and not _next.dependencies.is_empty() and not session.plan.valid_options(_next):
		_next.dependencies.clear()
		if message.is_empty():
			message = "Join cleared • A prerequisite failed or was cancelled."
	var observe := Hud.ObserveMode.NORMAL
	if live and selection.any(session.can_peek):
		observe = Hud.ObserveMode.PEEK
		for actor: int in selection:
			var id := session.plan.first_pending(actor)
			if id >= 0 and session.plan.orders[id].held:
				observe = Hud.ObserveMode.HELD
				break
	if live and message.is_empty():
		if observe == Hud.ObserveMode.HELD and not session.plan.paused:
			message = "Peeking    •    Release to return    •    Identify on release after 1.2 s"
		else:
			message = session.live_conflict(selection)
	hud.refresh(session.plan, selection, message, _next, live, _aim, _group_line, _first_low,
			session.cover, session.low, observe)
	if _aim == Session.COVER:
		_preview_cover(_preview_screen, message.is_empty())
