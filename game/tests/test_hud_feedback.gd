extends "res://tests/test_planning_hud.gd"
## CU-004R2. Deliver input through the real viewport, advance only the simulation under test.
const SIZES := [Vector2i(1152, 720), Vector2i(1920, 1080), Vector2i(2560, 1080)]


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			_capture_dir = arg.trim_prefix("--capture-dir=")
	var headless := DisplayServer.get_name() == "headless"
	lab = Scene.instantiate()
	root.add_child(lab)
	lab.set_process(false)
	for dimensions: Vector2i in SIZES if headless else [root.size]:
		if headless:
			root.size = dimensions
		await _layout()
		print("HUD feedback window ", root.size, " / logical ", root.get_visible_rect().size)
		await _jitter()
		await _modifiers()
		await _history(false)
		await _history(true)
	print("HUD feedback: %d failures" % failures)
	quit(1 if failures else 0)


func _start_clean() -> void:
	_key(KEY_R, true)
	await _layout()
	check(lab.selection == [0] and lab.session.plan.orders.is_empty(), "Start with A1 and an empty plan")


func _pause_after_start() -> void:
	_key(KEY_ENTER)
	lab._process(0.1)
	_key(KEY_SPACE)
	await _layout()
	check(lab.session.plan.paused and lab.session.plan.elapsed == 0.1, "Freeze at 0.1 s")


func _jitter() -> void:
	await _start_clean()
	_click(_screen(Vector2(-4, 3)))
	_click(_screen(Vector2(-4, 4)))
	await _pause_after_start()
	var pointer := _screen(Vector2(0, 3)).round()
	_motion(pointer)
	_key(KEY_P)
	_key(KEY_RIGHT)
	await process_frame
	_motion(pointer + Vector2.RIGHT)
	await process_frame
	var cross := lab.overlay.target_cell
	var expected := Vector2(-3.5, 4)
	check(lab.overlay.target_id == 1 and cross == expected, "UX-001 one pixel cannot steal the keyboard cross")
	_key(KEY_ENTER)
	var saved := lab.session.routes[1].points[-1]
	check(saved == expected and lab.hud.timeline.target_id < 0, "UX-001 commit the displayed keyboard cell")
	_key(KEY_SPACE)
	lab._process(10)
	var arrival := lab.session.positions[0]
	print("UX-001 cross=", cross, " route=", saved, " arrival=", arrival)
	check(arrival == expected and lab.session.plan.orders[1].state == State.DONE, "UX-001 arrive at keyboard target")


func _next_text() -> String:
	var panel := lab.hud.find_child("NextOrder", true, false)
	if not panel:
		return ""
	var lines := PackedStringArray()
	for button: Button in panel.find_children("*", "Button", true, false):
		if button.is_visible_in_tree():
			lines.append(button.text)
	return " / ".join(lines)


func _modifiers() -> void:
	await _start_clean()
	_key(KEY_H)
	_key(KEY_O)
	await _pause_after_start()
	_key(KEY_T)
	_key(KEY_C)
	_key(KEY_J)
	_key(KEY_2)
	await _layout()
	var shown := _next_text()
	print("UX-002 before submission [", shown, "] notice=", lab.hud._notice.text)
	check(shown.contains("T") and shown.contains("+1 s") and shown.contains("C")
			and shown.contains("Wait for G") and shown.contains("J") and shown.contains("#2"),
			"UX-002 show all three next-order shortcuts and values on pause")
	_key(KEY_O)
	var added := lab.session.plan.orders[2]
	print("UX-002 applied delay=", added.delay, " gate=", added.condition, " parents (zero-based)=", added.explicit_dependencies)
	check(added.actor == 1 and added.delay == 1 and added.condition == &"release"
			and added.explicit_dependencies == [1], "UX-002 apply the displayed options to A2")
	check(lab._next.delay == 0 and lab._next.condition.is_empty() and lab._next.dependencies.is_empty()
			and _next_text() != shown, "UX-002 clear next order after acceptance")


func _lane_ids() -> Array[int]:
	var result: Array[int] = []
	var t := lab.hud.timeline
	for child: Node in t._lanes[0].get_children():
		if child is Button and child.visible:
			result.append(t._cards.find(child) + 1)
	return result


func _history(reordered: bool) -> void:
	await _start_clean()
	_key(KEY_H)
	_key(KEY_O)
	_key(KEY_H)
	if reordered:
		_key(KEY_O)
	await _pause_after_start()
	var t := lab.hud.timeline
	var plan := lab.session.plan
	if reordered:
		_key(KEY_Q, true)
		_key(KEY_Q, true)
		check(plan.queue_for(0) == [0, 3, 1, 2], "Move #4 between #1 and #2")
	else:
		_key(KEY_Q)
	var id := 3 if reordered else 1
	check(t.inspected == id, "Inspect the middle order")
	_key(KEY_BACKSPACE, true)
	await _layout()
	var ids := _lane_ids()
	var expected := [1, 2, 3] if reordered else [1, 3]
	print("UX-004 lane=", ids, " card=", t._cards[id].text, " inspector=", t._reason.text, " / ", t._details.text)
	check(ids.slice(0, expected.size()) == expected, "UX-004 surviving FIFO cards must be contiguous")
	check(t.inspected == id and t._heading.text.begins_with("#%d " % (id + 1))
			and t._cards[id].text.contains("Removed") and t._reason.text.contains("Removed by operator")
			and not t._reason.text.contains("Cancelled") and not t._details.text.contains("In agent queue"),
			"UX-004 keep ID and removal reason without contradictory labels")
	_key(KEY_SPACE)
	lab._process(10)
	check(plan.orders[2].state == State.DONE, "UX-004 #3 still runs")
