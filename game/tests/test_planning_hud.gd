extends "res://tests/test_command_lab.gd"
## Exercise the actual controls and keyboard routes with a deterministic clock.
const Ui = preload("res://scripts/presentation/lab_ui.gd")
const State = preload("res://scripts/commands/command_order.gd").State


func _run() -> void:
	lab = Scene.instantiate()
	root.add_child(lab)
	lab.set_process(false)
	await _layout()
	await _edit_links()
	await _edit_on_pause()
	_timeout()
	_revision_view()
	await _long_queue()
	print("Planning HUD: %d failures" % failures)
	quit(1 if failures else 0)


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
	check(timeline._reason.text.contains("#1") and timeline._link.disabled, "Waiting for preceding movement")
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
