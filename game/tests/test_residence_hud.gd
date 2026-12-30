extends "res://tests/test_hud_feedback.gd"
## Exercise both scenario buttons and the shared UI with real viewport input.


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
	current_scene = lab
	await _layout()
	_press(lab.hud.scenario)
	await scene_changed
	lab = current_scene
	lab.set_process(false)
	check(lab.residential, "House opens the residence")
	for dimensions: Vector2i in SIZES if headless else [root.size]:
		if headless:
			root.size = dimensions
		await _start_clean()
		await _play(headless)
		print("Residence HUD window ", root.size)
	_press(lab.hud.scenario)
	await scene_changed
	lab = current_scene
	check(not lab.residential and lab.overlay.contacts.size() == 1, "Return to the original lab")
	print("Residence HUD: %d failures" % failures)
	quit(1 if failures else 0)


func _fit() -> void:
	await _layout()
	var bounds := root.get_visible_rect()
	var bar := lab.bar.get_global_rect()
	check(bounds.encloses(bar) and bar.position.y >= Ui.HEADER and bar.end.y < Ui.HEADER + 46, "Toolbar fits")
	check(bounds.encloses(lab.hud._pause.get_parent().get_global_rect()), "Header fits")
	for node: Node in lab.hud.get_children():
		if node != lab.bar and node is PanelContainer and node.visible:
			check(not bar.intersects(node.get_global_rect()), "Toolbar is clear of controls")
	for corner: Vector2 in [Vector2(-7, -5), Vector2(7, 5), Vector2(-7, 5), Vector2(7, -5)]:
		var point := _screen(corner)
		check(point.y > bar.end.y and point.y < bounds.end.y - Ui.DOCK, "Fit floor at home zoom")


func _house_line() -> void:
	var panel := lab.hud.line_panel
	var bar := lab.bar
	_key(KEY_I)
	await _layout()
	var area := panel.get_global_rect()
	var toolbar := bar.get_global_rect()
	print("House ", root.size, " overlap ", area.intersection(toolbar).size, " history ", panel.history.size.y)
	check(panel.visible and not area.intersects(toolbar), "Negotiation clears the residence bar")
	check(root.get_visible_rect().encloses(area) and area.end.y < root.get_visible_rect().end.y - Ui.DOCK
			and panel.history.size.y > 85, "Readable history above the timeline")
	_press(lab.hud._go)
	_press(panel.call_button)
	lab._process(1)
	await _capture("40-house-line")
	_press(bar.floors[1])
	await _layout()
	check(lab.overlay.level == 1 and panel.visible, "Upper remains clickable during a call")
	_press(bar.floors[0])
	_press(bar.focus_button)
	await _layout()
	check(lab.overlay.level == 0 and lab.overlay.fixture == 1, "Ground and door selection remain clickable")
	_press(panel.send_button)
	check(panel.visible and panel.status.text.contains("Awaiting reply"), "Send after using residence controls")
	await _start_clean()


func _play(headless: bool) -> void:
	var b := lab.bar
	var s := lab.session
	await _fit()
	check(lab.world.markers.is_empty() and b.inspect.disabled, "Initial room contents are private")
	await _capture("36-residence")
	await _house_line()
	_press(b.floors[1])
	await _layout()
	check(lab.overlay.level == 1 and not lab.world.units[0].visible and b.toggle.disabled
			and lab.overlay.pick(_screen(s.positions[0])) == -1, "Floor selection only changes the cutaway")
	_click(_screen(Vector2(-3, 3)))
	check(s.plan.orders.is_empty() and s.contacts().is_empty(), "Reject off-floor ground command")
	_key(KEY_PAGEDOWN)
	await _layout()
	if not headless:
		RenderingServer.force_draw(false)
		_click(lab.overlay.features[1].get_center())
		check(lab.overlay.fixture == 1 and s.plan.orders.is_empty(), "Door hit changes focus only")
		_click(lab.overlay.features[0].get_center())
	_press(b.approach)
	_press(b.toggle)
	check(s.plan.orders.size() == 2 and lab.hud.timeline._cards[1].text.contains("Open D1"), "Queue approach and opening")
	_press(lab.hud.scenario)
	check(lab.hud._notice.text.contains("Reset"), "Changing scenarios cannot discard a plan")
	_key(KEY_ENTER)
	lab._process(2)
	check(b.toggle.text == "Close" and not b.inspect.disabled and lab.world.markers.size() == 1, "Door commits to UI")
	_press(b.inspect)
	lab._process(0.65)
	_key(KEY_SPACE)
	await _fit()
	check(s.plan.paused and lab.hud.timeline._cards[2].text.contains("Inspect D1"), "Inspection in timeline")
	if not headless:
		RenderingServer.force_draw(false)
		check(not lab.overlay.features[0].has_point(_screen(s.contacts()[0].position, 0.7)), "Keep silhouette clear")
	await _capture("37-door-inspection")
	_key(KEY_SPACE)
	lab._process(1)
	_press(b.toggle)
	lab._process(1)
	check(not lab.overlay.contacts[0].visible and lab.hud.contact_panel.speak.disabled, "Closed door leaves memory")
	_key(KEY_4)
	_press(b.stairs)
	await _layout()
	_press(b.approach)
	lab._process(1)
	_press(b.toggle)
	lab._process(0.7)
	_key(KEY_TAB)
	lab._process(8)
	check(s.level_of(3) == 0 and s.plan.paused, "Stairs pause before arrival")
	_key(KEY_SPACE)
	lab._process(1)
	await _fit()
	check(lab.overlay.level == 1 and s.level_of(3) == 1 and not lab.world.markers[0].visible
			and lab.world.units[3].visible and not lab.world.units[0].visible, "Follow completed transfer")
	await _capture("38-upper")
	_press(b.focus_button)
	_press(b.focus_button)
	await _layout()
	check(lab.overlay.fixture == 4, "Cycle to upper study")
	_press(b.approach)
	lab._process(2)
	_press(b.toggle)
	lab._process(1)
	_press(b.inspect)
	lab._process(2)
	check(s.contacts().size() == 2 and s.contacts()[1].level == 1 and s.contacts()[1].role == "Civilian",
			"Independent upper sighting")
	_key(KEY_N)
	await _capture("39-study")
	_key(KEY_1)
	check(lab.overlay.level == 0 and not lab.world.markers[1].visible, "Roster returns to ground")
	_key(KEY_R, true)
	await _layout()
	check(s.contacts().is_empty() and lab.overlay.level == 0 and not s.house.is_open(4), "Reset both plans")
