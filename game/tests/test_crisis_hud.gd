extends "res://tests/test_hud_feedback.gd"
## Exercise call controls through the viewport, including the empty-queue pause.
const Line = Lab.Session.Crisis.Negotiation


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
		await _start_clean()
		await _exercise()
		print("Crisis HUD window ", root.size)
	print("Crisis HUD: %d failures" % failures)
	quit(1 if failures else 0)


func _exercise() -> void:
	var hud := lab.hud
	var panel := hud.line_panel
	var s := lab.session
	var line := s.crisis.line
	_key(KEY_I)
	await _layout()
	check(panel.visible and panel.call_button.disabled and panel.status.text.contains("GO"), "Initial planning")
	_press(hud._go)
	_press(panel.call_button)
	lab._process(1)
	check(panel.status.text.contains("Connected") and s.plan.orders.is_empty(), "Start without a queue")
	_press(panel.send_button)
	lab._process(0.5)
	_key(KEY_TAB)
	var history := panel.history.text
	_key(KEY_TAB)
	lab._process(20)
	check(hud._pause.text == "Resume" and panel.status.text.contains("Paused") and panel.interrupt_button.disabled
			and panel.history.text == history and s.clock.elapsed == 1.5, "Tab never resumes an idle call")
	_key(KEY_H)
	check(s.plan.orders.is_empty(), "Live commands cannot escape idle pause")
	_press(hud._pause)
	lab._process(1.5)
	check(line.report().events.count(&"accepted") == 1, "Idle Resume")
	_press(panel.choices[1])
	_press(panel.send_button)
	_press(panel.interrupt_button)
	check(panel.call_button.text == "Reconnect" and line.report().phase == Line.Phase.INTERRUPTED, "Interrupt")
	await _layout()
	_press(panel.call_button)
	lab._process(1)
	_press(panel.send_button)
	lab._process(2)
	check(panel.statement.text.contains("Unverified") and panel.statement.text.contains("Someone")
			and lab.overlay.contacts[0].role.is_empty(), "A statement never identifies the marker")
	_key(KEY_TAB)
	_key(KEY_2, true)
	_key(KEY_M)
	_key(KEY_B)
	_key(KEY_ENTER)
	_press(panel.choices[2])
	_press(panel.send_button)
	lab._process(0.6)
	_key(KEY_SPACE)
	await _fit_line()
	check(s.plan.paused and panel.status.text.contains("Paused") and panel.approach.text.contains("Offer assistance") and panel.choices[2].button_pressed
			and hud.timeline._cards.size() == 2 and lab.selection == [0, 1], "Call and synchronized movement pause")
	await _capture("32-crisis-paused")
	_key(KEY_SPACE)
	_key(KEY_I)
	lab._process(1.4)
	_key(KEY_I)
	await _fit_line()
	check(panel.commitment.text.contains("Help accepted") and s.plan.orders.size() == 2,
			"Closing the panel keeps the negotiation independent")
	await _capture("33-crisis-partial")
	_press(panel.choices[3])
	_press(panel.send_button)
	lab._process(2)
	check(panel.status.text.contains("Agreed") and panel.send_button.disabled
			and line.report().events.count(&"agreed") == 1, "Agreement closes the line")
	await _capture("34-crisis-agreed")
	_key(KEY_R, true)
	check(not panel.visible and panel.choices[0].button_pressed and not panel.history.text.contains("Calling")
			and not s.clock.started and lab.selection == [0], "Reset clears line, choice and time")
	_key(KEY_ENTER)
	lab._process(18)
	check(not lab.overlay.contacts[0].visible and hud.contact_panel.details.text.contains("Mission"),
			"Idle world updates the last sighting")
	await _capture("35-crisis-memory")
	lab._process(6)
	check(lab.overlay.contacts[0].visible and lab.contact_id == 1, "Automatic return")


func _fit_line() -> void:
	await _layout()
	var hud := lab.hud
	var panel := hud.line_panel
	var area := panel.get_global_rect()
	var bounds := root.get_visible_rect()
	check(bounds.encloses(area) and area.position.y > Ui.HEADER and area.end.y < bounds.end.y - Ui.DOCK
			and panel.history.size.y > 85, "Readable line above timeline")
	for node: Node in hud.get_children():
		if node is PanelContainer and node != panel:
			check(not area.intersects(node.get_global_rect()), "Preserve roster, contacts, commands and timeline")
	for button: Button in panel.choices + [panel.call_button, panel.interrupt_button, panel.send_button]:
		check(area.encloses(button.get_global_rect()) and button.size.x >= button.get_minimum_size().x, "Call input fits")
	check(bounds.encloses(hud._pause.get_parent().get_global_rect()), "Header fits")
