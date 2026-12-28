extends "res://tests/test_planning_hud.gd"
## CU-004R2. Deliver input through the real viewport, advance only the simulation under test.
const SIZES := [Vector2i(1152, 720), Vector2i(1920, 1080), Vector2i(2560, 1080)]


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			_capture_dir = arg.trim_prefix("--capture-dir=")
	var headless := DisplayServer.get_name() == "headless"
	if headless and not _capture_dir.is_empty():
		push_error("HUD capture requires a graphical display")
		quit(1)
		return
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
		await _target_ownership()
		await _modifier_controls()
		await _link_feedback()
		await _phase_feedback()
	if not headless:
		await _native_pointer()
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
	var hud := lab.hud
	var lines := PackedStringArray()
	for button: Button in [hud._next_delay, hud._next_gate, hud._next_join]:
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
	_check_focus(1)
	await _capture("05-modifiers")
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
		_key(KEY_E)
		check(t.inspected == 1, "E follows the visible order to #2")
		_key(KEY_Q)
	else:
		_key(KEY_Q)
	var id := 3 if reordered else 1
	check(t.inspected == id, "Inspect the middle order")
	_key(KEY_BACKSPACE, true)
	await _layout()
	var ids := _lane_ids()
	_check_focus(id)
	if not reordered:
		await _capture("06-history")
		for card: Button in t._cards:
			check(t._scroll.get_global_rect().encloses(card.get_global_rect()), "Three cards fit around the separator")
	var expected := [1, 2, 3] if reordered else [1, 3]
	print("UX-004 lane=", ids, " card=", t._cards[id].text, " inspector=", t._reason.text, " / ", t._details.text)
	check(ids.slice(0, expected.size()) == expected, "UX-004 surviving FIFO cards must be contiguous")
	check(t._history[0].is_visible_in_tree() and t._history[0].get_index() > t._cards[2].get_index()
			and t._history[0].get_index() < t._cards[id].get_index(), "History separator follows all queued cards")
	check(t.inspected == id and t._heading.text.begins_with("#%d " % (id + 1))
			and t._cards[id].text.contains("Removed") and t._reason.text.contains("Removed by operator")
			and not t._reason.text.contains("Cancelled") and not t._details.text.contains("In agent queue"),
			"UX-004 keep ID and removal reason without contradictory labels")
	_key(KEY_Q)
	check(t.inspected == 2, "Q goes to #3 from the history boundary")
	_key(KEY_E)
	check(t.inspected == id, "E returns to history")
	_key(KEY_SPACE)
	lab._process(10)
	check(plan.orders[2].state == State.DONE, "UX-004 #3 still runs")


func _snapshot() -> Array:
	var plan := lab.session.plan
	var snapshot := [plan.revision, plan.elapsed, plan.round_id, plan.running, plan.paused,
			plan.orders.duplicate(), plan.events.duplicate(), lab.session.positions.duplicate()]
	for actor: int in range(LabMap.SPAWNS.size()):
		snapshot.append(plan.queue_for(actor))
	for order: Lab.Order in plan.orders:
		snapshot.append([order.id, order.predecessor, order.explicit_dependencies.duplicate(), order.sync_id,
				order.state, order.delay, order.condition, order.condition_since, order.since, order.finished_at])
	for event: Lab.Session.Plan.Event in plan.events:
		snapshot.append([event.sequence, event.kind, event.order_id, event.time, event.reason])
	for id: int in lab.session.routes:
		snapshot.append([id, lab.session.routes[id].points.duplicate()])
	return snapshot


func _target_ownership() -> void:
	await _start_clean()
	_click(_screen(Vector2(-4, 3)))
	_click(_screen(Vector2(-4, 4)))
	await _pause_after_start()
	var before := _snapshot()
	var t := lab.hud.timeline
	_key(KEY_P)
	_key(KEY_RIGHT)
	var cross := Vector2(-3.5, 4)
	var pointer := _screen(Vector2(0, 3)).round()
	for point: Vector2 in [pointer, pointer, pointer + Vector2(7, 0), Vector2(-2, -2),
			Vector2(205, 105), lab.hud._roster[0].get_global_rect().get_center(),
			t._retarget.get_global_rect().get_center(), _screen(Vector2(-2, 0), LabMap.HEIGHT)]:
		_motion(point)
		await process_frame
		check(lab.overlay.target_cell == cross, "Motion alone never moves the keyboard target")
	for point: Vector2 in [Vector2(205, 105), _screen(Vector2(-2, 0), LabMap.HEIGHT), _screen(LabMap.SPAWNS[1])]:
		_click(point)
		check(t._reason.text.contains("blocked") or t._reason.text.contains("rejected"), "Explain invalid click")
		_key(KEY_ENTER)
		check(lab.overlay.target_cell == cross and t.target_id == 1 and _snapshot() == before,
				"Invalid click cannot turn into stale keyboard confirmation")
	_key(KEY_DOWN)
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	check(_snapshot() == before and t.target_id == 1 and t._reason.text.contains("Outside"),
			"An out-of-bounds step cannot commit the nearest in-bounds target")
	_key(KEY_ESCAPE)
	check(_snapshot() == before and lab.selection == [0] and t.target_id == -1, "Escape leaves the plan untouched")
	_key(KEY_P)
	_key(KEY_RIGHT)
	_click(_screen(Vector2(0, 3)))
	check(lab.session.routes[1].points[-1] == Vector2(0, 3) and t.target_id < 0,
			"An intentional left click chooses the exact ground cell")
	_key(KEY_P)
	_key(KEY_R, true)
	check(t.target_id < 0 and t._progress.is_empty() and lab.session.plan.orders.is_empty(),
			"Reset during a paused pick clears the active progress and target")


func _modifier_controls() -> void:
	await _start_clean()
	var hud := lab.hud
	var controls: Array[Button] = [hud._next_delay, hud._next_gate, hud._next_join]
	var initial := _next_text()
	_key(KEY_2, true)
	_key(KEY_H)
	_key(KEY_O)
	await _pause_after_start()
	var before := _snapshot()
	for button: Button in controls:
		_press(button)
	await _layout()
	var armed := _next_text()
	check(armed.contains("#3 #4") and armed.contains("Wait for G") and armed.contains("+1 s"),
			"Mouse and keyboard share next-order controls with all selected IDs")
	for button: Button in controls:
		var rect := button.get_global_rect()
		check(root.get_visible_rect().encloses(rect) and rect.end.y < hud.timeline.get_parent().get_global_rect().position.y
				and rect.size.x >= button.get_minimum_size().x, "Modifier fits above the dock")
	_key(KEY_3)
	_click(_screen(Vector2(-2, 0), LabMap.HEIGHT))
	check(hud._notice.text.contains("blocked") and _next_text() == armed and _snapshot() == before,
			"A rejected submission keeps the displayed options without changing the plan")
	_key(KEY_ESCAPE)
	_key(KEY_O)
	check(hud._notice.text.contains("Select") and _next_text() == armed and _snapshot() == before,
			"No selection cannot consume a next-order modifier")
	_key(KEY_T)
	_key(KEY_T)
	_key(KEY_T)
	_key(KEY_C)
	_key(KEY_J)
	check(_next_text() == initial and _snapshot() == before, "Disarm each modifier individually")
	_key(KEY_1)
	_key(KEY_T)
	_key(KEY_C)
	_key(KEY_J)
	_key(KEY_R, true)
	check(_next_text() == initial and lab._next.dependencies.is_empty(), "Reset clears modifiers and IDs")
	_key(KEY_2, true)
	_key(KEY_3, true)
	_key(KEY_4, true)
	for i: int in range(3):
		_key(KEY_H)
	_key(KEY_J)
	await _layout()
	check(_next_text().contains("#9 #10 #11 #12")
			and hud._next_join.get_global_rect().end.y < hud.timeline.get_parent().get_global_rect().position.y,
			"Four IDs remain readable above the dock")


func _link_feedback() -> void:
	await _start_clean()
	_key(KEY_H)
	_key(KEY_O)
	_key(KEY_J)
	_key(KEY_2)
	_key(KEY_H) # #3 after #2
	_key(KEY_3)
	_key(KEY_H)
	_key(KEY_1, true)
	_key(KEY_B) # #4 and #2 start together
	_key(KEY_4)
	_key(KEY_T)
	_key(KEY_H) # #5 can be linked
	_key(KEY_1)
	_key(KEY_H) # #6 follows #2 within A1
	await _pause_after_start()
	var t := lab.hud.timeline
	var plan := lab.session.plan
	var before := _snapshot()
	_key(KEY_Q)
	check(t.inspected == 1, "Navigate from #6 to #2")
	_key(KEY_L)
	await _layout()
	for id: int in range(6):
		var badge: String = ["Locked", "Source", "Cycle", "Shared start", "Link", "Same lane"][id]
		check(t._cards[id].text.begins_with("[%s]" % badge), "Picker badge for #%d" % (id + 1))
	check(_snapshot() == before, "Highlighting leaves orders, graph, lanes, events and clock alone")
	await _capture("07-picker")
	_key(KEY_E)
	_key(KEY_E)
	check(t.inspected == 2 and t._reason.text.contains("cycle") and _snapshot() == before,
			"Keyboard navigation explains the cycle without editing")
	_key(KEY_L)
	check(t._reason.text.contains("cycle") and not t._reason.text.contains("synchronized")
			and _snapshot() == before, "Cycle rejected near inspector, no side effects")
	await _capture("08-cycle")
	_key(KEY_L)
	await _layout()
	check(t._scroll.get_global_rect().encloses(t._cards[3].get_global_rect()), "Shared target is visible")
	_press(t._cards[3])
	check(t._reason.text.contains("synchronized start") and not t._reason.text.contains("cycle")
			and _snapshot() == before, "Shared start rejection is distinct and atomic")
	await _capture("09-sync")
	_key(KEY_L)
	_key(KEY_ESCAPE)
	check(_snapshot() == before and t._link_from < 0 and not t._cards[4].text.contains("[Link]"),
			"Escape clears only link hints")
	_key(KEY_BACKSPACE, true)
	check(t._reason.text.contains("Unsync") and _snapshot() == before, "Remove protects a shared start")
	_key(KEY_L)
	await _layout()
	_press(t._cards[4])
	check(plan.orders[1].explicit_dependencies == [4] and plan.revision == before[0] + 1,
			"Positive highlight matches the committed link")
	_key(KEY_L)
	check(t._cards[4].text.begins_with("[Unlink]"), "An existing link can be detached")
	await _layout()
	_press(t._cards[4])
	_key(KEY_U)
	before = _snapshot()
	_key(KEY_BACKSPACE, true)
	check(t._reason.text.contains("Unlink") and _snapshot() == before, "Remove protects explicit dependents")
	_key(KEY_BACKSPACE)
	_check_focus(1)
	check(plan.orders[1].state == State.CANCELLED and plan.orders[2].state == State.CANCELLED
			and plan.orders[5].state == State.CANCELLED and plan.orders[3].state == State.WAITING
			and t._cards[1].text.contains("Cancelled") and not t._cards[1].text.contains("Removed"),
			"Cancel still cascades through FIFO and explicit links, leaving the unsynced peer")


func _check_focus(id: int) -> void:
	var t := lab.hud.timeline
	var card := t._cards[id]
	var expected: Color = t.COLORS[lab.session.plan.orders[id].state]
	var focus := card.get_theme_stylebox("pressed") as StyleBoxFlat
	check(card.button_pressed and focus.border_width_left >= 2 and focus.bg_color != Ui.CYAN,
			"Inspection uses an outline, distinct from team selection")
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var key := "font_color" if state == "normal" else "font_%s_color" % state
		var color := card.get_theme_color(key)
		var bg := (card.get_theme_stylebox(state) as StyleBoxFlat).bg_color
		check(color == expected and _contrast(color, bg) >= 4.5, "Readable state during " + state)


func _contrast(light: Color, dark: Color) -> float:
	return (light.srgb_to_linear().get_luminance() + 0.05) / (dark.srgb_to_linear().get_luminance() + 0.05)


func _phase_feedback() -> void:
	await _start_clean()
	var t := lab.hud.timeline
	var status := lab.hud._status
	var icons: Array[String] = []
	var colors: Array[Color] = []
	_key(KEY_H)
	_key(KEY_3)
	await _layout()
	for button: Button in [t._remove, t._cancel]:
		_motion(button.get_global_rect().get_center())
		var hover := button.get_theme_color("font_hover_color")
		var background := button.get_theme_stylebox("hover") as StyleBoxFlat
		check(hover == (Ui.AMBER if button == t._remove else Ui.CORAL) and _contrast(hover, background.bg_color) >= 4.5,
				"Remove and Cancel retain separate readable colors on hover")
	for phase: String in ["PLANNING", "RUNNING", "PAUSED", "FINISHED"]:
		match phase:
			"RUNNING":
				_key(KEY_ENTER)
				lab._process(0.1)
				await _capture("10-running")
			"PAUSED":
				_key(KEY_SPACE)
			"FINISHED":
				_key(KEY_SPACE)
				lab._process(2)
				await _capture("11-finished")
		_check_focus(0)
		var icon := status.text.left(1)
		var color := (status.get_theme_stylebox("normal") as StyleBoxFlat).bg_color
		check(status.text.contains(phase) and not icons.has(icon) and not colors.has(color),
				"Unique icon, label and color for " + phase)
		icons.append(icon)
		colors.append(color)
	_key(KEY_TAB)
	check(lab.mode == Lab.Mode.TACTICAL_PLANNING, "Plan the next gated order after completion")
	_key(KEY_C)
	_key(KEY_H)
	_key(KEY_ENTER)
	lab._process(12)
	check(lab.session.plan.orders[1].state == State.FAILED, "Inspect a failed order")
	_check_focus(1)


func _native_pointer() -> void:
	# Move only the test window. Never warp the user's cursor. Window managers
	# can constrain placement, so record actual positions even on a skipped pass.
	var original := root.position
	for inside: bool in [true, false]:
		var mouse := DisplayServer.mouse_get_position()
		root.position = mouse - root.size / 2 if inside else mouse + Vector2i(64, 0)
		await _layout()
		var rect := Rect2i(root.position, root.size)
		mouse = DisplayServer.mouse_get_position()
		print("Native pointer ", mouse, " window ", rect, " inside=", rect.has_point(mouse))
		if rect.has_point(mouse) == inside:
			await _jitter()
			var stable := rect.has_point(DisplayServer.mouse_get_position()) == inside
			print("Native pointer inside=", inside, " stable=", stable)
		else:
			print("Native pointer inside=", inside, " pending (window placement)")
	root.position = original
