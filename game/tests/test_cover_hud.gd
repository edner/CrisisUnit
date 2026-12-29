extends "res://tests/test_hud_feedback.gd"
## CU-005C. Click the projected wall and verify the same layout on arrival.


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
		await _solo_cover()
		await _group_cover()
		await _join_corner()
		await _hold_peek()
		print("Cover HUD window ", root.size)
	print("Cover HUD: %d failures" % failures)
	quit(1 if failures else 0)


func _solo_cover() -> void:
	await _start_clean()
	var p := lab.session.plan
	var hud := lab.hud
	var button := hud._actions[4]
	var panel := button.get_parent().get_parent().get_parent() as PanelContainer
	check(panel.get_global_rect().end.y < root.get_visible_rect().size.y - Ui.DOCK,
			"Cover controls leave the planning dock clear")
	var before := _snapshot()
	_key(KEY_Z)
	_motion(_screen(Vector2(-5.5, 1)))
	_key(KEY_ESCAPE)
	check(lab.overlay.cover_preview == null and lab.selection == [0] and _snapshot() == before,
			"Escape disarms without deselecting or issuing orders")
	_key(KEY_F)
	_key(KEY_Z)
	_key(KEY_TAB)
	check(lab.overlay.cover_preview == null and not lab._face_armed, "Mode switch clears both picks")
	await _layout()
	_press(button)
	_click(_screen(Vector2(0, 4)))
	check(p.orders.is_empty() and lab.overlay.cover_preview != null and hud._notice.text.contains("wall"),
			"Invalid ground keeps the pick without moving")
	lab.camera.zoom_at(_screen(Vector2(-5.5, 1)), 1.65)
	await _layout()
	var wall := _screen(Vector2(-5.5, 0.5), 0.4)
	_motion(wall)
	var preview := lab.overlay.cover_preview
	check(preview.error.is_empty() and preview.slots[0].point == Vector2(-5.5, 1),
			"Actual wall face projects to the nearby walkable position")
	_click(wall)
	lab._process(3)
	check(lab.session.cover.has(0) and lab.session.positions[0] == preview.slots[0].point
			and hud._roster[0].text.contains("Stand") and hud._live_help.text.contains("Peek"),
			"Arrival and posture visible")
	await _capture("25-cover")
	_key(KEY_O)
	lab._process(0.6)
	_key(KEY_N)
	_key(KEY_TAB)
	await _layout()
	check(lab.session.plan.paused and lab.session.lean(0).length() > 0
			and lab.overlay.contacts[1].visible, "Peek is visible during tactical pause")
	await _capture("26-peek")
	_key(KEY_SPACE)
	lab._process(2)
	check(not lab.overlay.contacts[1].visible and lab.overlay.contacts[1].role == "Suspect"
			and lab.session.lean(0) == Vector2.ZERO, "Automatic return freezes identified ghost")
	_click(_screen(Vector2(-4, 3)))
	check(lab.session.cover.is_empty() and p.orders.back().action == &"Move", "Ordinary click leaves cover")


func _group_cover() -> void:
	await _start_clean()
	for key: Key in [KEY_2, KEY_3, KEY_4]:
		_key(key, true)
	_key(KEY_T)
	await _layout()
	var original := _snapshot()
	_press(lab.hud._actions[4])
	for actor: int in lab.selection:
		check(lab.world._torsos[actor].position.y == 0 and not lab.session.low[actor],
				"Opening Cover leaves A%d standing" % (actor + 1))
	_key(KEY_ESCAPE)
	check(_snapshot() == original and lab._next.delay == 1, "Exit preview without issuing an order")
	_key(KEY_Z)
	_key(KEY_Y)
	var wall := _screen(Vector2(-5.5, 0.5), 0.4)
	var before := _snapshot()
	_click(wall)
	var hud := lab.hud
	check(_snapshot() == before and lab._next.delay == 1 and hud._notice.text.contains("short"),
			"Line does not fit, no partial orders or consumed modifier")
	_press(hud._layout_button)
	_motion(wall)
	var preview := lab.overlay.cover_preview
	check(preview.error.is_empty() and preview.slots.size() == 4 and hud._layout_button.text == "Pair"
			and _snapshot() == before, "Pair preview is read-only")
	check(preview.slots[0].point == preview.slots[1].point, "One logical cell in Pair preview")
	_key(KEY_Z, true)
	_motion(wall)
	check(hud._layout_button.text == "Pair" and lab.world._torsos[0].position.y == 0
			and lab.world._torsos[1].position.y == 0 and hud._notice.text.contains("A1 Low")
			and lab.overlay.cover_preview.slots[0].role == Lab.Session.Layout.Role.LOW and _snapshot() == before,
			"Shift + Z flips the preview without changing formation or simulation")
	_key(KEY_Z, true)
	# Start the graphical capture from an unrelated pointer position so a
	# stale draw list cannot pass simply because the mouse never moved.
	if DisplayServer.get_name() != "headless":
		_motion(Vector2.ZERO)
	await _capture("27-cover-preview", wall)
	if DisplayServer.get_name() != "headless":
		var rendered := lab.overlay.cover_preview
		check(rendered.slots.size() == 4 and rendered.error.is_empty(), "Draw the complete Pair preview")
		for actor: int in rendered.slots:
			var marker := lab.overlay._marker_center(actor)
			for member: int in lab.selection:
				check(not lab.overlay._tag(member).grow(12).has_point(marker), "Preview leaves agent IDs readable")
	_click(wall)
	_key(KEY_J)
	await _layout()
	var panel := hud._actions[3].get_parent().get_parent() as PanelContainer
	check(lab._next.dependencies.size() == 4 and panel.get_global_rect().end.y < root.get_visible_rect().size.y - Ui.DOCK,
			"Four Join IDs and Cover fit above the timeline")
	_key(KEY_J)
	_key(KEY_B)
	var p := lab.session.plan
	check(p.orders.size() == 4 and p.orders[3].sync_id >= 0 and p.orders[3].delay == 1
			and lab.session.cover.is_empty(), "Assign all members, then sync in Planning")
	_key(KEY_ENTER)
	lab._process(6)
	await _layout()
	for actor: int in range(4):
		check(lab.session.positions[actor] == preview.slots[actor].point
				and hud._roster[actor].text.contains(preview.slots[actor].label()), "Match preview and roster")
	check(lab.world._torsos[1].position.y < lab.world._torsos[0].position.y,
			"The Low pose has a lowered torso")
	await _capture("28-cover-pair")
	if DisplayServer.get_name() != "headless":
		var labels := lab.overlay.cover_tags
		check(labels.size() == 4, "Each member has a projected tag")
		for actor: int in labels:
			var tag: Rect2 = labels[actor]
			check(lab.overlay.pick(tag.get_center()) == actor, "Moved tag stays clickable")
			for other: int in labels:
				if actor != other:
					check(not tag.grow_side(SIDE_LEFT, 18).intersects(labels[other]), "Tags and shields stay separate")
	_press(hud._posture)
	check(lab.world._torsos[0].position.y < 0 and lab.world._torsos[1].position.y == 0
			and lab.session.positions[0] == lab.session.positions[1], "Group posture changes immediately")
	_key(KEY_R, true)
	check(lab.session.cover.is_empty() and lab.world._torsos[1].position == Vector3.ZERO, "Reset clears poses")


func _join_corner() -> void:
	await _start_clean()
	var hud := lab.hud
	_press(hud._posture)
	check(lab.session.low[0] and lab.world._torsos[0].position.y < 0, "Single click lowers A1 immediately")
	_key(KEY_Z, true)
	check(not lab.session.low[0] and lab.world._torsos[0].position.y == 0, "Stand without a simulation tick")
	_key(KEY_TAB)
	var corner := Vector2(-5.5, 1)
	lab.camera.zoom_at(_screen(corner), 1.7)
	await _layout()
	_key(KEY_Z)
	_click(_screen(corner))
	lab._process(4)
	_key(KEY_Z, true)
	check(lab.session.low[0] and lab.world._torsos[0].position.y < 0, "Lower settled agent in place")
	_key(KEY_2)
	_key(KEY_Z)
	_motion(_screen(corner))
	check(lab.overlay.cover_preview.joining == 0 and hud._notice.text.contains("Join A1"),
			"A2 can see the available standing place")
	await _capture("29-corner-join", _screen(corner))
	check(lab.overlay.cover_preview.joining == 0, "Join preview survives the layout pass")
	var before := _snapshot()
	_key(KEY_Z, true)
	_click(_screen(corner))
	check(_snapshot() == before and not lab.session.low[1] and hud._notice.text.contains("standing"),
			"Two low agents are rejected without consuming the pick or changing the plan")
	_key(KEY_Z, true)
	_click(_screen(corner))
	lab._process(4)
	check(lab.session.positions[0] == lab.session.positions[1] and lab.session.partner_of(0) == 1
			and lab.world.units[0].position != lab.world.units[1].position, "Same cell, separate silhouettes")
	_key(KEY_Z, true)
	check(not lab.session.low[1] and hud._notice.text.contains("both"), "Explain why one member cannot switch alone")
	_key(KEY_1, true)
	_key(KEY_Z, true)
	check(lab.world._torsos[0].position.y == 0 and lab.world._torsos[1].position.y < 0,
			"Switch at the corner without a second wall click")
	await _capture("30-corner-swap")
	_key(KEY_Z)
	_key(KEY_Z, true)
	_motion(_screen(corner))
	check(lab.world._torsos[0].position.y == 0 and lab.world._torsos[1].position.y < 0
			and not lab.session.low[0] and lab.session.low[1], "Changing preview preserves mixed poses in Live")
	_key(KEY_ESCAPE)
	await _layout()
	if DisplayServer.get_name() != "headless":
		for actor: int in [0, 1]:
			_click(lab.overlay.cover_tags[actor].get_center())
			check(lab.selection == [actor], "Each corner tag selects its own member")


func _observe_key(down: bool, echo := false) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_O
	key.pressed = down
	key.echo = echo
	root.push_input(key, true)


func _hold_peek() -> void:
	await _start_clean()
	var s := lab.session
	var p := s.plan
	var corner := Vector2(-5.5, 1)
	var button := lab.hud._actions[1]
	_key(KEY_TAB)
	lab.camera.zoom_at(_screen(corner), 1.65)
	await _layout()
	_key(KEY_Z)
	_click(_screen(corner))
	lab._process(4)
	await _layout()
	var at := button.get_global_rect().get_center()
	_motion(at)
	_mouse(at, MOUSE_BUTTON_LEFT, true)
	lab._process(2.5)
	check(p.orders.size() == 2 and p.running and not s.lean(0).is_zero_approx()
			and s.contacts()[1].visible and not s.protected_from(0, Vector2(-5.5, -3)),
			"Keep peeking beyond the automatic duration while holding the button")
	await _capture("31-held-peek")
	_key(KEY_2)
	var outside := _screen(Vector2(0, 4))
	_motion(outside)
	_mouse(outside, MOUSE_BUTTON_LEFT, false)
	check(p.orders.size() == 2 and p.orders.back().state == State.DONE and not p.running
			and s.lean(0).is_zero_approx() and s.protected_from(0, Vector2(-5.5, -3))
			and not s.contacts()[1].visible and s.contacts()[1].role == "Suspect" and lab.selection == [1],
			"Mouse up outside returns the original agent without moving the new selection")
	_key(KEY_1)
	_observe_key(true)
	_observe_key(true, true)
	lab._process(0.6)
	_observe_key(false)
	check(p.orders.size() == 3 and not p.running and s.lean(0).is_zero_approx(),
			"Release O retracts promptly without repeating on key echo")
	_press(button)
	lab._process(0.6)
	check(p.orders.size() == 4 and not s.lean(0).is_zero_approx(), "A tap still performs one timed peek")
	lab._process(2)
	check(not p.running and p.orders.back().finished_at == 1.2, "Tap ends automatically")
	await _layout()
	_motion(at)
	_mouse(at, MOUSE_BUTTON_LEFT, true)
	lab._process(3)
	check(button.text == "Peeking" and lab.hud.timeline._cards[4].text.contains("Held"),
			"One held card, without an expired countdown")
	_mouse(at, MOUSE_BUTTON_LEFT, false)
	check(p.orders.size() == 5 and not p.running and button.text == "Peek"
			and p.orders.back().finished_at == 3 and s.lean(0).is_zero_approx(), "Release on Peek never submits a second order")
	_observe_key(true)
	lab._process(2)
	_key(KEY_TAB)
	_observe_key(false)
	lab._process(1)
	check(p.paused and p.elapsed == 2 and not s.lean(0).is_zero_approx(), "Release keeps pause frozen")
	_key(KEY_SPACE)
	lab._process(0.1)
	check(not p.running and s.lean(0).is_zero_approx() and p.elapsed == 2,
			"Released peek returns on resume without advancing the clock")
	_observe_key(true)
	lab._process(0.5)
	lab.get_window().focus_exited.emit()
	check(not p.running and s.lean(0).is_zero_approx(), "Losing focus never leaves a stuck peek")
	_observe_key(false)
	_key(KEY_TAB)
	_observe_key(true)
	_key(KEY_ENTER)
	lab._process(3)
	_observe_key(false)
	check(not p.running and not p.orders.back().immediate and p.orders.back().finished_at == 1.2,
			"Planning retains a timed Observe even while holding O")
