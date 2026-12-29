extends "res://tests/test_command_lab.gd"
## Exercise the actual controls and keyboard routes with a deterministic clock.
const Ui = preload("res://scripts/presentation/lab_ui.gd")
const State = preload("res://scripts/commands/command_order.gd").State


var _capture_dir := ""


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			_capture_dir = arg.trim_prefix("--capture-dir=")
	if DisplayServer.get_name() == "headless":
		if not _capture_dir.is_empty():
			push_error("HUD capture requires a graphical display")
			quit(1)
			return
		root.size = Vector2i(1152, 720)
	lab = Scene.instantiate()
	root.add_child(lab)
	lab.set_process(false)
	await _layout()
	await _edit_links()
	await _edit_on_pause()
	await _queue_edits()
	_linked_queue()
	await _shared_start_edits()
	await _move_edits()
	await _layout_sizes()
	_timeout()
	_revision_view()
	await _long_queue()
	print("Planning HUD: %d failures" % failures)
	quit(1 if failures else 0)


func _capture(label: String, hover := Vector2.INF) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _layout()
	# Inject through the real viewport, then isolate the drawing interval
	# from unrelated window motion. Never warp the physical pointer.
	var input_enabled := lab.is_processing_input()
	if hover.is_finite():
		_motion(hover)
		lab.set_process_input(false)
		await _layout()
	# Window managers can suspend automatic drawing of an occluded window.
	# Request this frame explicitly before reading the real viewport.
	RenderingServer.force_draw(false)
	if hover.is_finite():
		lab.set_process_input(input_enabled)
	if _capture_dir.is_empty():
		return
	var frame := root.get_texture().get_image()
	check(frame != null and not frame.is_empty(), "Rendered frame available")
	if frame == null or frame.is_empty():
		return
	var path := _capture_dir.path_join(label + ".png")
	check(frame.save_png(path) == OK, "Write " + path)
	print("Captured ", path, " at ", frame.get_size())


func _layout() -> void:
	await process_frame
	await process_frame
	await process_frame


func _press(button: Button) -> void:
	_click(button.get_global_rect().get_center())


func _edit_links() -> void:
	var timeline := lab.hud.timeline
	var plan := lab.session.plan
	_key(KEY_H)
	_key(KEY_2)
	_key(KEY_O)
	await _layout()
	check(timeline._lanes.size() == 4 and timeline._cards.size() == 2, "One lane per agent")
	check(timeline.inspected == 1 and timeline._cards[1].get_parent() == timeline._lanes[1],
			"Inspect the newest draft in its actor lane")
	_press(timeline._link)
	_press(timeline._cards[0])
	check(plan.orders[1].dependencies == [0] and timeline._details.text.contains("After #1"),
			"Click another lane to link it")
	check(lab.selection == [1] and plan.orders.size() == 2, "HUD clicks leave team and map alone")
	await _capture("01-links")
	_key(KEY_Q)
	_key(KEY_L)
	_key(KEY_E)
	_key(KEY_L)
	check(lab.hud._notice.text.contains("cycle") and plan.orders[0].dependencies.is_empty(),
			"Keyboard link reports a cycle without changing the graph")
	_key(KEY_E)
	_key(KEY_L)
	_key(KEY_ESCAPE)
	check(lab.selection == [1] and timeline._link_from == -1, "Escape cancels the link picker first")
	_key(KEY_L)
	_key(KEY_Q)
	_key(KEY_L)
	check(plan.orders[1].dependencies.is_empty() and timeline.inspected == 1, "Keyboard detaches the link")
	_press(timeline._delay)
	_key(KEY_C, true)
	check(plan.orders[1].delay == 1 and plan.orders[1].condition == &"release",
			"Edit only the inspected draft")
	_key(KEY_1, true)
	_press(lab.hud._sync)
	_key(KEY_ENTER)
	check(plan.running and timeline._reason.text.contains("release time"), "Enter starts the delayed plan")
	_key(KEY_Q)
	check(timeline._reason.text.contains("sync with #2"), "Peer explains its barrier")
	lab._process(2)
	_key(KEY_E)
	check(timeline._reason.text.contains("9.0 s"), "Live timeout after the minimum delay")
	_press(lab.hud._release)
	lab._process(0.3)
	check(plan.orders[0].since == 2 and plan.orders[1].since == 2, "Release button starts both orders")
	check(is_equal_approx(timeline._progress[0].anchor_right, 0.25), "Progress follows the plan clock")
	_key(KEY_R, true)
	check(timeline.inspected == -1 and timeline._cards.is_empty(), "Reset clears inspection and lanes")


func _edit_on_pause() -> void:
	var plan := lab.session.plan
	var timeline := lab.hud.timeline
	_key(KEY_M)
	_key(KEY_C)
	_key(KEY_H)
	_key(KEY_O)
	_key(KEY_2)
	_key(KEY_H)
	await _layout()
	_key(KEY_ENTER)
	lab._process(0.1)
	_key(KEY_SPACE)
	var stopped := lab.session.positions[0]
	_press(timeline._cards[0])
	check(timeline._delay.disabled and timeline._gate.disabled and not timeline._cancel.disabled,
			"Active movement is cancellable but cannot be retimed")
	_key(KEY_T, true)
	_key(KEY_E)
	check(timeline._reason.text.contains("#1") and not timeline._link.disabled, "Waiting orders support links during pause")
	_press(timeline._gate)
	_key(KEY_T, true)
	_key(KEY_T, true)
	lab._process(10)
	check(plan.paused and lab.session.positions[0] == stopped and plan.elapsed == 0.1,
			"Editing during pause holds the clock and position")
	check(plan.orders[0].delay == 0 and plan.orders[1].condition.is_empty() and plan.orders[1].delay == 3,
			"Only the waiting order was retimed")
	_key(KEY_E)
	_key(KEY_BACKSPACE)
	check(plan.orders[2].state == State.CANCELLED and plan.queue_for(0) == [0, 1]
			and plan.orders[3].state == State.ACTIVE, "Cancel by ID independently of team selection")
	check(timeline._reason.text.contains("operator"), "Show operator cancellation reason")
	_key(KEY_SPACE)
	lab._process(5)
	check(not plan.running and plan.orders[1].since == 3 and lab.session.positions[0] == LabMap.pad(0),
			"Resume respects the new minimum time and route")
	_key(KEY_Q)
	check(timeline._reason.text.contains("Finished") and timeline._cancel.disabled, "Finished inspector is locked")
	lab._reset()


func _timeout() -> void:
	var timeline := lab.hud.timeline
	_key(KEY_H)
	_key(KEY_C, true)
	_key(KEY_O)
	_key(KEY_ENTER)
	lab._process(12)
	check(timeline._reason.text.contains("Blocked by #1"), "Dependent cancellation gives its cause")
	_key(KEY_Q)
	check(timeline._reason.text.contains("timed out"), "Expose timeout reason")
	lab._reset()


func _long_queue() -> void:
	var timeline := lab.hud.timeline
	for i: int in range(12):
		_key(KEY_O)
	await _layout()
	var bounds := root.get_visible_rect()
	var viewport := timeline._scroll.get_global_rect()
	check(timeline._scroll.scroll_horizontal > 0 and viewport.encloses(timeline._cards[11].get_global_rect()),
			"Auto-scroll to a new order beyond the first screen")
	_key(KEY_E)
	await _layout()
	check(timeline.inspected == 0 and viewport.encloses(timeline._cards[0].get_global_rect()),
			"Keyboard wrap reveals the first order")
	for lane: HBoxContainer in timeline._lanes:
		check(lane.get_global_rect().end.y <= viewport.end.y - timeline._scroll.get_h_scroll_bar().size.y,
				"Rows do not overlap the scrollbar")
	for node: Node in lab.hud.get_children():
		var panel := node as PanelContainer
		check(bounds.encloses(panel.get_global_rect()), "Panel fits inside the window")
	check(timeline.get_global_rect().position.y >= bounds.end.y - Ui.DOCK,
			"Long timelines stay inside the camera reserve")
	var zoom := lab.camera.size
	_mouse(viewport.get_center(), MOUSE_BUTTON_WHEEL_UP, true)
	_mouse(viewport.get_center(), MOUSE_BUTTON_WHEEL_UP, false)
	check(lab.camera.size == zoom, "Scroll on a lane cannot zoom the world")
	_key(KEY_R, true)
	await _layout()
	check(timeline._scroll.scroll_horizontal == 0 and timeline._cards.is_empty(), "Reset restores empty view")


func _revision_view() -> void:
	var plan := lab.session.plan
	var timeline := lab.hud.timeline
	_key(KEY_H)
	_key(KEY_O)
	_key(KEY_H)
	_key(KEY_ENTER)
	_key(KEY_SPACE)
	check(plan.move_order(2, 1), "Reorder waiting cards via plan API")
	lab._refresh()
	check(timeline._cards[2].get_index() < timeline._cards[1].get_index()
			and not timeline._cards[2].text.contains("After")
			and timeline._reason.text.contains("#1"),
			"FIFO decides placement and blocking but is not an operator link")
	check(plan.add_dependency(1, 2), "Explicit prerequisite duplicates FIFO")
	lab._refresh()
	check(timeline._cards[1].text.contains("After #3"), "Explicit link becomes visible")
	lab._reset()


func _queue_edits() -> void:
	var plan := lab.session.plan
	var t := lab.hud.timeline
	_key(KEY_H)
	_key(KEY_O)
	_key(KEY_H)
	_key(KEY_O)
	_key(KEY_ENTER)
	lab._process(0.2)
	var before := plan.revision
	_key(KEY_Q, true)
	_key(KEY_BACKSPACE, true)
	check(plan.revision == before and plan.queue_for(0) == [0, 1, 2, 3], "Running plan is locked")
	_key(KEY_SPACE)
	var active := plan.orders[0]
	var prefix := plan.events.duplicate()
	_key(KEY_3)
	_key(KEY_Q, true)
	await _layout()
	check(plan.queue_for(0) == [0, 1, 3, 2] and t.inspected == 3 and t._cards[3].get_index() < t._cards[2].get_index(),
			"Shift + Q moves the inspected order and its card even with another team selected")
	await _capture("02-reordered")
	_press(t._later)
	check(plan.queue_for(0) == [0, 1, 2, 3], "Later moves one slot")
	_press(t._earlier)
	_press(t._earlier)
	check(plan.queue_for(0) == [0, 3, 1, 2] and t._earlier.disabled, "Active head stays first")
	_key(KEY_E, true)
	_press(t._remove)
	check(plan.queue_for(0) == [0, 1, 2] and plan.orders[2].predecessor == 1 and t._cards[3].text.contains("Removed"),
			"Remove reconnects FIFO and keeps an identifiable historical card")
	_key(KEY_Q)
	_key(KEY_Q)
	_key(KEY_BACKSPACE, true)
	check(plan.queue_for(0) == [0, 2] and plan.orders[2].predecessor == 0, "Shift + Backspace removes one order")
	_key(KEY_Q)
	check(t.inspected == 2, "From history #2, Q returns to the last queued card #3")
	_key(KEY_Q)
	check(t.inspected == 0, "Q follows the surviving FIFO back to the active head")
	before = plan.revision
	_key(KEY_E, true)
	_key(KEY_DELETE, true)
	_key(KEY_L)
	check(plan.revision == before and t._link_from < 0 and not t._cancel.disabled
			and t._remove.disabled and t._retarget.disabled, "No structural edits to active head")
	check(plan.elapsed == 0.2 and plan.events.slice(0, prefix.size()) == prefix
			and plan.orders[0] == active and lab.selection == [2], "Stable clock, history, selection and head")
	_key(KEY_SPACE)
	lab._process(5)
	check(plan.orders[2].state == State.DONE and plan.orders[2].since == active.finished_at, "Surviving order executes")
	lab._reset()


func _shared_start_edits() -> void:
	var plan := lab.session.plan
	var t := lab.hud.timeline
	_key(KEY_2, true)
	_key(KEY_H)
	_key(KEY_O)
	_key(KEY_B)
	_key(KEY_ENTER)
	lab._process(0.15)
	_key(KEY_SPACE)
	await _layout()
	var rev := plan.revision
	_press(t._remove)
	check(plan.revision == rev and lab.hud._notice.text.contains("Unsync"), "Removal preserves a shared start")
	await _capture("03-shared-start")
	_press(t._unsync)
	check(plan.orders[2].sync_id == -1 and plan.orders[3].sync_id == -1, "Unsync releases all waiting peers")
	_key(KEY_B)
	_key(KEY_U)
	check(plan.orders[2].sync_id == -1 and plan.orders[3].sync_id == -1, "Keyboard Unsync")
	_key(KEY_B)
	_key(KEY_H)
	_key(KEY_Q, true)
	_key(KEY_SPACE)
	lab._process(10)
	check(plan.orders[2].since == plan.orders[3].since and plan.orders[2].since == plan.orders[5].finished_at,
			"Reordered lane still waits at the barrier on resume")
	lab._reset()


func _move_edits() -> void:
	var plan := lab.session.plan
	var t := lab.hud.timeline
	_click(_screen(Vector2(-4, 3)))
	_click(_screen(Vector2(-4, 4)))
	_key(KEY_ENTER)
	lab._process(0.1)
	_key(KEY_SPACE)
	_key(KEY_2)
	await _layout()
	var moving := lab.session.routes[0]
	var positions := lab.session.positions.duplicate()
	var rev := plan.revision
	var history := plan.events.duplicate()
	_press(t._retarget)
	check(t.target_id == 1 and lab.overlay.target_id == 1 and not lab.camera.is_processing(), "Pick a new cell")
	_click(_screen(Vector2(-2, 0), LabMap.HEIGHT))
	check(lab.hud._notice.text.contains("blocked") and t.target_id == 1, "Obstruction keeps the picker open")
	_click(_screen(LabMap.SPAWNS[1]))
	check(lab.hud._notice.text.contains("rejected") and plan.revision == rev and plan.events == history
			and lab.session.routes[1].points[-1] == Vector2(-4, 4), "Occupied destination rolls back")
	_key(KEY_ESCAPE)
	check(t.target_id < 0 and lab.camera.is_processing() and lab.selection == [1], "Escape exits before deselection")
	_key(KEY_P)
	_key(KEY_RIGHT)
	await _capture("04-retarget")
	_key(KEY_ENTER)
	check(lab.session.routes[1].points[-1] == Vector2(-3.5, 4) and t.target_id < 0, "Keyboard changes destination")
	_key(KEY_P)
	_click(_screen(Vector2(-3, 4)))
	check(lab.session.routes[1].points[-1] == Vector2(-3, 4) and plan.orders.size() == 2
			and lab.selection == [1] and t.target_id < 0, "Ground click edits only the inspected move")
	lab._process(50)
	check(plan.elapsed == 0.1 and plan.events.slice(0, history.size()) == history and lab.session.positions == positions
			and lab.session.routes[0] == moving, "Paused edits keep movement progress and event history")
	_key(KEY_P)
	_key(KEY_SPACE)
	check(t.target_id < 0 and lab.camera.is_processing(), "Resume disarms picking")
	lab._process(10)
	check(lab.session.positions[0] == Vector2(-3, 4) and plan.orders[1].state == State.DONE, "Reach revised endpoint")
	lab._reset()
	_key(KEY_M)
	_key(KEY_P)
	_key(KEY_R, true)
	check(t.target_id < 0 and lab.overlay.target_id < 0 and lab.camera.is_processing() and plan.orders.is_empty(),
			"Reset clears draft targeting and restores camera input")


func _layout_sizes() -> void:
	# Headless Godot otherwise defaults to a square 64 px window, even with --resolution.
	if DisplayServer.get_name() != "headless":
		return
	var initial := root.size
	for dimensions: Vector2i in [Vector2i(1152, 720), Vector2i(1920, 1080), Vector2i(2560, 1080)]:
		root.size = dimensions
		await _layout()
		var t := lab.hud.timeline
		_key(KEY_2, true)
		_key(KEY_T)
		_key(KEY_M)
		_key(KEY_B)
		_key(KEY_ENTER)
		lab._process(0.1)
		_key(KEY_SPACE)
		await _layout()
		var bounds := root.get_visible_rect()
		check(root.size == dimensions and t._unsync.visible, "Simulated window with pending shared start")
		var controls: Array[Button] = [t._delay, t._gate, t._link, t._retarget, t._earlier,
				t._later, t._remove, t._cancel, t._unsync, t._prev, t._next]
		for button: Button in controls:
			var rect := button.get_global_rect()
			check(rect.has_area() and bounds.encloses(rect) and t.get_global_rect().encloses(rect)
					and rect.size.x >= button.get_minimum_size().x, "Inspector action fits at %s" % dimensions)
			for other: Button in controls:
				if button != other:
					check(not rect.intersects(other.get_global_rect()), "Separate button hit regions at %s" % dimensions)
		_press(t._retarget)
		check(t.target_id == 1, "Click registered at %s" % dimensions)
		_key(KEY_ESCAPE)
		_key(KEY_R, true)
		await _layout()
		await _long_queue()
		print("HUD layout and input: ", dimensions, " / logical ", bounds.size)
	root.size = initial
	await _layout()


func _linked_queue() -> void:
	var plan := lab.session.plan
	_key(KEY_H)
	_key(KEY_O)
	_key(KEY_J)
	_key(KEY_H)
	_key(KEY_ENTER)
	_key(KEY_SPACE)
	var rev := plan.revision
	var events := plan.events.duplicate()
	_key(KEY_Q, true)
	check(plan.orders[2].explicit_dependencies == [1] and plan.orders[2].predecessor == 1
			and plan.revision == rev and plan.events == events and lab.hud._notice.text.contains("cycle"),
			"Reorder cannot cross an explicit prerequisite or alter history")
	_key(KEY_L)
	_key(KEY_Q)
	_key(KEY_L)
	check(plan.orders[2].explicit_dependencies.is_empty() and plan.orders[2].predecessor == 1,
			"Detaching a same-lane join leaves the automatic edge")
	_key(KEY_Q, true)
	check(plan.queue_for(0) == [0, 2, 1], "Reorder succeeds after unlinking")
	lab._reset()
