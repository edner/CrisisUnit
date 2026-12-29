extends SceneTree
## Exercise actual viewport input dispatch, including the boundary between HUD and map.
const Lab = preload("res://scripts/command_lab.gd")
const LabMap = preload("res://scripts/world/lab_map.gd")
const Scene = preload("res://scenes/command_lab.tscn")

var lab: Lab
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _mouse(position: Vector2, button: MouseButton, pressed: bool, shift := false) -> void:
	var event := InputEventMouseButton.new()
	event.position = position
	event.button_index = button
	event.pressed = pressed
	event.shift_pressed = shift
	root.push_input(event, true)


func _motion(position: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	root.push_input(event, true)


func _click(position: Vector2, shift := false) -> void:
	_motion(position)
	_mouse(position, MOUSE_BUTTON_LEFT, true, shift)
	_mouse(position, MOUSE_BUTTON_LEFT, false, shift)


func _key(code: Key, shift := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.shift_pressed = shift
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)


func _screen(point: Vector2, height := 0.0) -> Vector2:
	return lab.camera.unproject_position(LabMap.world(point, height))


func _run() -> void:
	lab = Scene.instantiate()
	root.add_child(lab)
	await process_frame
	await process_frame
	_camera()
	_selection()
	_orders()
	_graph_controls()
	_skipped_move()
	print("Command lab: %d failures" % failures)
	quit(1 if failures else 0)


func _camera() -> void:
	var camera := lab.camera
	var initial_size := camera.size
	var anchor := Vector2(2, -2)
	var cursor := _screen(anchor)
	# A 2560×1080 window rounds the logical width to 1706. Test the projection
	# in pixels and measure zoom drift from the actual point under the cursor.
	var before_zoom := camera.ground_at(cursor)
	check(camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "Orthographic projection")
	check(_screen(before_zoom).distance_to(cursor) < 0.5, "Cursor projection within half a pixel")
	_mouse(cursor, MOUSE_BUTTON_WHEEL_UP, true)
	_mouse(cursor, MOUSE_BUTTON_WHEEL_UP, false)
	check(camera.size < initial_size, "Wheel zoom")
	check(camera.ground_at(cursor).distance_to(before_zoom) < 0.001, "Zoom stays under cursor")
	_mouse(cursor, MOUSE_BUTTON_MIDDLE, true)
	_motion(cursor + Vector2(40, 30))
	_mouse(cursor + Vector2(40, 30), MOUSE_BUTTON_MIDDLE, false)
	check(_screen(anchor).distance_to(cursor + Vector2(40, 30)) < 0.01, "Pan follows drag")
	_click(_screen(LabMap.SPAWNS[2], 0.5))
	check(lab.selection == [2], "Pick after zoom and pan")
	camera.zoom_at(cursor, 100)
	var closest := camera.size
	camera.zoom_at(cursor, 2)
	check(closest > 0 and is_equal_approx(camera.size, closest), "Near zoom limit")
	camera.zoom_at(cursor, 0.001)
	var farthest := camera.size
	camera.zoom_at(cursor, 0.5)
	check(farthest > closest and is_equal_approx(camera.size, farthest), "Far zoom limit")
	_key(KEY_HOME)
	check(camera.focus == Vector2.ZERO and is_equal_approx(camera.size, initial_size), "Center")


func _selection() -> void:
	for i: int in range(4):
		_click(_screen(LabMap.SPAWNS[i], 0.5))
		check(lab.selection == [i] and lab.hud._roster[i].button_pressed, "Pick A%d" % (i + 1))
	_click(_screen(LabMap.SPAWNS[1], 0.5), true)
	check(lab.selection == [3, 1] and lab.overlay.selection == lab.selection, "Shift adds")
	_click(_screen(LabMap.SPAWNS[3], 0.5), true)
	check(lab.selection == [1], "Shift removes")
	_key(KEY_ESCAPE)
	check(lab.selection.is_empty(), "Deselect")
	var start := _screen(LabMap.SPAWNS[0], 1.1) - Vector2(10, 10)
	var end := _screen(LabMap.SPAWNS[3]) + Vector2(10, 10)
	_mouse(end, MOUSE_BUTTON_LEFT, true)
	_motion(start)
	_mouse(start, MOUSE_BUTTON_LEFT, false)
	check(lab.selection == [0, 1, 2, 3] and not lab.overlay.marquee.has_area(), "Box select")
	_click(_screen(Vector2(0, 4)))
	check(lab.session.routes.size() == 4, "One ground click queues a group")
	lab._reset()
	_click(lab.hud._roster[2].get_global_rect().get_center())
	check(lab.selection == [2] and lab.session.plan.orders.is_empty(), "Roster consumes click")
	_key(KEY_2)
	check(lab.selection == [1], "Keyboard pick")


func _orders() -> void:
	var plan := lab.session.plan
	_click(_screen(Vector2(-2, 0), LabMap.HEIGHT))
	check(lab.hud._notice.text.contains("blocked") and plan.orders.is_empty(), "Blocked HUD feedback")
	_click(_screen(LabMap.pad(1)))
	check(plan.orders.size() == 1 and lab.session.routes.has(0), "Ground click previews route")
	_click(lab.hud._actions[1].get_global_rect().get_center())
	check(plan.orders.size() == 2 and plan.orders[1].action == "Observe", "Queue button")
	_click(lab.hud._go.get_global_rect().get_center())
	check(plan.running, "GO button")
	lab._process(0.1)
	lab._process(0.3)
	var position := lab.world.units[1].position
	check(position != LabMap.world(LabMap.SPAWNS[1]), "Unit mesh moves")
	_key(KEY_SPACE)
	lab._process(5.0)
	check(plan.paused and position == lab.world.units[1].position, "Paused mesh")
	_click(lab.hud._pause.get_global_rect().get_center())
	lab._process(5.0)
	check(not plan.paused and lab.world.units[1].position == LabMap.world(LabMap.pad(1)), "Resume")
	lab._reset()
	check(plan.orders.is_empty() and lab.selection == [0], "Reset lab")


func _graph_controls() -> void:
	var plan := lab.session.plan
	_key(KEY_2, true)
	_key(KEY_F1, true)
	_key(KEY_3)
	_key(KEY_F1)
	check(lab.selection == [0, 1], "Recall a saved subgroup")
	_click(lab.hud._actions[2].get_global_rect().get_center())
	_click(lab.hud._actions[0].get_global_rect().get_center())
	_key(KEY_X, true)
	check(plan.queue_for(0) == [0] and plan.queue_for(1) == [1] and lab.session.routes.is_empty(),
			"Cancel the final draft while preserving earlier orders")
	lab._reset()
	_key(KEY_2, true)
	_key(KEY_T)
	_key(KEY_C)
	_click(lab.hud._actions[0].get_global_rect().get_center())
	_key(KEY_B)
	_key(KEY_J)
	_key(KEY_3)
	_click(lab.hud._actions[2].get_global_rect().get_center())
	check(plan.orders[2].dependencies == [0, 1] and plan.orders[2].delay == 0, "Join applies to next order")
	check(lab.hud.timeline._cards[0].text.contains("Sync") and lab.hud.timeline._details.text.contains("After #1 #2"),
			"Queue displays barrier and prerequisites")
	_click(lab.hud._go.get_global_rect().get_center())
	lab._process(1.5)
	check(lab.session.positions == LabMap.SPAWNS, "Conditional move waits for signal")
	_key(KEY_G)
	lab._process(0.1)
	check(plan.orders[0].since == 1.5 and plan.orders[1].since == 1.5, "Release via keyboard")
	_key(KEY_1)
	_key(KEY_X)
	check(lab.hud.timeline._cards[0].text.contains("Cancelled") and lab.session.routes.keys() == [1],
			"Selective cancellation updates the queue and previews")
	lab._process(5)
	check(lab.session.positions[1] == LabMap.pad(1) and not plan.running, "Peer finishes independently")
	lab._reset()


func _skipped_move() -> void:
	var plan := lab.session.plan
	_click(lab.hud._actions[0].get_global_rect().get_center())
	_click(lab.hud._go.get_global_rect().get_center())
	lab._process(10)
	_key(KEY_TAB) # Start planning the next round after live execution.
	check(lab.mode == Lab.Mode.TACTICAL_PLANNING, "Return to planning after completion")
	_key(KEY_2, true)
	_click(lab.hud._actions[1].get_global_rect().get_center())
	_click(lab.hud._actions[0].get_global_rect().get_center())
	check(lab.hud._notice.text.contains("A1") and lab.session.skipped(0),
			"Partial group Move warns the skipped actor")
	_key(KEY_B)
	_key(KEY_J)
	check(plan.orders[1].sync_id == -1 and plan.orders[3].sync_id == -1
			and lab._next.dependencies.is_empty() and lab.hud._notice.text.contains("A1"),
			"F-09 sync and join must not pick an old Observe")
	_click(lab.hud._actions[2].get_global_rect().get_center())
	_key(KEY_B)
	check(plan.orders[4].sync_id == 4 and plan.orders[5].sync_id == 4,
			"A fresh submission restores both link targets")
	_click(lab.hud._go.get_global_rect().get_center())
	_key(KEY_SPACE)
	_click(lab.hud._actions[1].get_global_rect().get_center())
	check(plan.paused and plan.orders.size() == 8 and plan.orders[6].state == Lab.Order.State.WAITING,
			"An existing action can be submitted during pause")
	_key(KEY_SPACE)
	lab._process(20)
	check(plan.orders[7].state == Lab.Order.State.DONE and not plan.running, "Paused additions drain")
	lab._reset()
