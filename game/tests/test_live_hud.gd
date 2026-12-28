extends "res://tests/test_hud_feedback.gd"
## Exercise the real controller, camera, inspector and input pipeline in both modes.
const Mode = Lab.Mode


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
		await _free_movement()
		await _planning_handoff()
		await _draft_confirmation()
		await _remembered_join(KEY_1, State.FAILED)
		await _remembered_join(KEY_2, State.CANCELLED)
		await _remembered_join(KEY_2, State.DONE)
		print("Live HUD window ", root.size, " / logical ", root.get_visible_rect().size)
	print("Live HUD: %d failures" % failures)
	quit(1 if failures else 0)


func _mode_layout(mode: String, phase: String) -> void:
	await _layout()
	var hud := lab.hud
	check(hud._mode.text.contains(mode) and hud._mode.text.contains("Tab") and hud._status.text.contains(phase),
			"Separate interaction mode and simulation phase")
	var bounds := root.get_visible_rect()
	var controls: Array[Control] = [hud._mode, hud._status, hud._go, hud._pause]
	for control: Control in controls:
		var rect := control.get_global_rect()
		check(bounds.encloses(rect) and rect.size.x >= control.get_minimum_size().x
				and rect.end.y <= Ui.HEADER, "Header control fits without changing framing")
		for other: Control in controls:
			if control != other:
				check(not rect.intersects(other.get_global_rect()), "Header hit regions are separate")
	check(hud.timeline.get_global_rect().position.y >= bounds.end.y - Ui.DOCK, "Timeline keeps camera reserve")
	check(hud._live_help.visible == (mode == "LIVE COMMAND") and hud._mods.visible != hud._live_help.visible,
			"Planning modifiers cannot appear to apply to live actions")


func _free_movement() -> void:
	await _start_clean()
	var p := lab.session.plan
	await _mode_layout("TACTICAL PLANNING", "PLANNING")
	_key(KEY_TAB)
	var echo := InputEventKey.new()
	echo.keycode = KEY_TAB
	echo.pressed = true
	echo.echo = true
	root.push_input(echo, true)
	check(lab.mode == Mode.LIVE_COMMAND and not p.running, "A held Tab switches exactly once")
	await _mode_layout("LIVE COMMAND", "READY")
	_key(KEY_2)
	_click(_screen(Vector2(-2, 0), LabMap.HEIGHT))
	check(p.orders.is_empty() and lab.hud._notice.text.contains("blocked"), "Obstacle click blocked in Live")
	_click(_screen(LabMap.pad(1)))
	check(p.running and p.orders[0].state == State.ACTIVE and lab.session.routes[0].points.size() > 2,
			"Left click moves immediately around the central obstacle")
	lab._process(0.1)
	var at := lab.session.positions[1]
	_click(_screen(Vector2(-2, 4)))
	check(p.orders[0].state == State.CANCELLED and p.queue_for(1) == [1] and p.elapsed == 0.1
			and lab.session.routes[1].points[0] == at, "Live redirect from the sampled position")
	_key(KEY_1, true)
	_click(_screen(Vector2(0, 4)))
	check(lab.selection == [1, 0] and p.queue_for(1) == [2] and p.queue_for(0) == [3]
			and p.orders[2].since == p.orders[3].since, "Ordered selection can redirect and start a peer together")
	lab._process(0.15)
	await _mode_layout("LIVE COMMAND", "RUNNING")
	await _capture("12-live-group")
	var positions := lab.session.positions.duplicate()
	var prefix := p.events.duplicate()
	var since := p.orders[2].since
	var route := lab.session.routes[2]
	var progress := lab.hud.timeline._progress[2].anchor_right
	_key(KEY_TAB)
	lab._process(20)
	check(lab.mode == Mode.TACTICAL_PLANNING and p.paused and p.elapsed == 0.25
			and lab.session.positions == positions and lab.hud.timeline._progress[2].anchor_right == progress,
			"Entering planning freezes positions, clock and progress")
	_key(KEY_H)
	_key(KEY_B)
	_key(KEY_T, true)
	check(p.orders[4].sync_id == p.orders[5].sync_id and p.orders[4].sync_id >= 0
			and p.orders[4].predecessor == 2 and p.orders[5].delay == 1, "Edit and sync behind live heads")
	await _mode_layout("TACTICAL PLANNING", "PAUSED")
	await _capture("13-tactical-pause")
	var frozen := _snapshot()
	_key(KEY_TAB)
	_click(_screen(Vector2(-3, 4)))
	_key(KEY_H)
	_key(KEY_G)
	lab._process(3)
	check(_snapshot() == frozen and lab.hud._notice.text.contains("Resume")
			and lab.hud.timeline._remove.disabled, "Live mode cannot resume or edit a paused plan")
	await _mode_layout("LIVE COMMAND", "PAUSED")
	await _capture("14-live-paused")
	_key(KEY_TAB)
	_key(KEY_TAB)
	check(_snapshot() == frozen and lab.selection == [1, 0] and p.orders[2].since == since
			and lab.session.routes[2] == route and p.events.slice(0, prefix.size()) == prefix,
			"Round trips preserve selection, clock, history, graph and active routes")
	_press(lab.hud._pause)
	lab._process(5)
	check(p.orders[4].since == p.orders[5].since and p.orders[4].state == State.DONE
			and p.orders[5].state == State.DONE and lab.session.positions[1] == Vector2(0, 4),
			"Explicit Resume completes both synchronized successors")


func _planning_handoff() -> void:
	await _start_clean()
	var p := lab.session.plan
	_key(KEY_2, true)
	_key(KEY_C)
	_key(KEY_M)
	_key(KEY_B)
	_key(KEY_J)
	_key(KEY_4)
	_key(KEY_H)
	_key(KEY_ENTER)
	lab._process(0.1)
	_key(KEY_3)
	_key(KEY_1, true)
	var before := _snapshot()
	_click(_screen(Vector2(0, 4)))
	check(_snapshot() == before and lab.hud._actions[0].disabled and lab.hud._notice.text.contains("synchronized")
			and lab.hud._notice.text.contains("A1"), "Name the protected actor without issuing a partial move")
	await _capture("15-sync-conflict")
	_key(KEY_3)
	_click(_screen(Vector2(0, 4)))
	check(p.orders[3].state == State.ACTIVE and p.orders[2].explicit_dependencies == [0, 1]
			and p.orders[0].condition_since == 0, "Free lane starts alongside a blocked plan")
	_key(KEY_G)
	lab._process(0.1)
	_key(KEY_1)
	before = _snapshot()
	_click(_screen(Vector2(-4, 4)))
	check(_snapshot() == before and p.orders[0].since == 0.1 and p.orders[1].since == 0.1,
			"Live click cannot steal an active planned Move")
	lab._process(10)
	check(p.orders[2].state == State.DONE and p.orders[3].state == State.DONE
			and p.orders[2].since == maxf(p.orders[0].finished_at, p.orders[1].finished_at),
			"Independent live command does not change the join")


func _remembered_join(source: Key, outcome: int) -> void:
	await _start_clean()
	var p := lab.session.plan
	_key(KEY_2, true)
	_key(KEY_C)
	_key(KEY_H)
	_key(KEY_B)
	_key(KEY_ENTER)
	lab._process(0.1)
	_key(KEY_TAB)
	_key(source)
	_key(KEY_J)
	_key(KEY_T)
	_key(KEY_C)
	var id := 0 if source == KEY_1 else 1
	check(lab._next.dependencies == [id], "Remember one member of a waiting barrier")
	_key(KEY_SPACE)
	if outcome == State.DONE:
		_key(KEY_G)
	lab._process(12)
	check(not p.running and p.orders[id].state == outcome, "Remembered source reaches expected terminal state")
	var before := _snapshot()
	_key(KEY_TAB)
	var keep := outcome == State.DONE
	check(_snapshot() == before and _next_text().contains("After") == keep
			and (keep or lab.hud._notice.text.contains("Join cleared")),
			"Return to planning with only a valid join and explain a discarded one")
	_key(KEY_3)
	_key(KEY_O)
	check(p.orders.size() == 3 and p.orders[2].delay == 1 and p.orders[2].condition == &"release"
			and p.orders[2].explicit_dependencies == ([id] if keep else []),
			"Next submission preserves delay and gate after failure, cascade or success")


func _draft_confirmation() -> void:
	await _start_clean()
	var p := lab.session.plan
	_click(_screen(Vector2(-4, 4)))
	_key(KEY_T)
	_key(KEY_C)
	_key(KEY_J)
	_key(KEY_P)
	_key(KEY_RIGHT)
	var before := _snapshot()
	_press(lab.hud._mode)
	check(lab.mode == Mode.LIVE_COMMAND and lab.overlay.target_id < 0 and lab.camera.is_processing(),
			"Mode control exits the picker without retargeting")
	_key(KEY_3)
	_click(_screen(Vector2(0, 4)))
	_key(KEY_DELETE, true)
	_key(KEY_X)
	_key(KEY_SPACE)
	lab._process(3)
	check(_snapshot() == before and lab.hud._notice.text.contains("GO"), "A draft needs explicit GO")
	await _mode_layout("LIVE COMMAND", "DRAFT")
	_key(KEY_TAB)
	check(_next_text().contains("Wait for G") and _next_text().contains("#1") and _next_text().contains("+1 s"),
			"Unsubmitted planning options survive Tab")
	_key(KEY_L)
	_key(KEY_TAB)
	check(lab.hud.timeline._link_from == -1 and _snapshot() == before, "Tab releases the link picker")
	_key(KEY_ENTER)
	check(p.running and p.orders[0].state == State.ACTIVE and p.orders[0].immediate == false,
			"Explicit Enter runs drafts from Live")
	_key(KEY_SPACE)
	var ground := _screen(Vector2(0, 4))
	_mouse(ground, MOUSE_BUTTON_LEFT, true)
	_key(KEY_TAB)
	_mouse(ground, MOUSE_BUTTON_LEFT, false)
	check(p.orders.size() == 1 and p.paused, "No click carries over from a previous mode")
	_key(KEY_SPACE)
	_press(lab.hud._actions[1])
	check(p.orders.size() == 2 and p.orders[1].immediate and p.orders[1].action == &"Observe",
			"Free agent can use live action buttons while a plan runs")
	_key(KEY_R, true)
	check(lab.mode == Mode.TACTICAL_PLANNING and p.orders.is_empty() and lab.selection == [0], "Reset restores planning")
