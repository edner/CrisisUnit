extends "res://tests/test_medical_hud.gd"


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			_capture_dir = arg.trim_prefix("--capture-dir=")
	var headless := DisplayServer.get_name() == "headless"
	if headless and not _capture_dir.is_empty():
		quit(1)
		return
	lab = HouseScene.instantiate()
	root.add_child(lab)
	current_scene = lab
	lab.set_process(false)
	for dimensions: Vector2i in SIZES if headless else [root.size]:
		if headless:
			root.size = dimensions
		await _start_clean()
		await _exercise_goals()
		print("Mission HUD window ", root.size)
	_press(lab._residence.debrief.lab_button)
	await scene_changed
	check(not current_scene.residential, "Report returns to Lab")
	print("Mission HUD: %d failures" % failures)
	quit(1 if failures else 0)


func _exercise_goals() -> void:
	var s := lab.session
	var tracker := lab._residence.tracker
	var report := lab._residence.debrief
	var before := s.mission_events()
	_press(lab.bar.objectives)
	await _layout()
	var rect := tracker.get_global_rect()
	check(tracker.visible and tracker.stop.disabled and tracker.finish.disabled
			and not lab.bar.get_global_rect().intersects(rect) and rect.end.y < root.get_visible_rect().end.y - Ui.DOCK
			and root.get_visible_rect().encloses(rect), "Tracker fits and requires mission start")
	check(tracker.grid.get_child(4).text == "Reported · Unverified" and tracker.grid.get_child(7).text == "Unknown",
			"Report distinct from unknown")
	await _capture("46-objectives")
	_press(lab.bar.objectives)
	check(before == s.mission_events() and not s.clock.started and s.plan.orders.is_empty(), "Pure projection")
	_key(KEY_ENTER)
	s.crisis.line.contact()
	lab._process(1)
	for choice: int in [0, 2, 3]:
		s.crisis.line.send(choice)
		lab._process(2)
	_key(KEY_TAB)
	_press(lab.bar.objectives)
	await _layout()
	check(tracker.visible and tracker.finish.disabled and not tracker.stop.disabled and s.clock.paused,
			"Agreement leaves pending care in Planning")
	_press(tracker.stop)
	await _layout()
	check(not s.clock.finished and tracker.stop.text == "Confirm end", "No accidental end")
	_press(tracker.stop)
	await _layout()
	check(report.visible and report.title.text == "Partial Success" and not tracker.visible, "Partial debrief")
	await _capture("47-partial")
	var snapshot := s.mission_report()
	_key(KEY_TAB)
	_key(KEY_ENTER)
	_key(KEY_H)
	lab._process(30)
	check(snapshot == s.mission_report() and not s.clock.active and s.plan.orders.is_empty(), "No input after end")
	_press(report.reset_button)
	await _layout()
	check(not report.visible and not tracker.visible and s.mission_report().is_empty(), "Fresh exercise")
	_key(KEY_ENTER)
	s.crisis.line.contact()
	s.crisis.support.request()
	lab._process(1)
	for choice: int in [0, 2, 3]:
		s.crisis.line.send(choice)
		lab._process(2)
	for door: int in range(3):
		s.approach([0], door, true)
		lab._process(4)
		s.interact([0], s.House.OPEN, door, true)
		lab._process(1)
		s.live_move([0], Vector2((door - 1) * 4.5, -1))
		lab._process(1)
		if door > 0:
			s.live_action([0], "Observe")
			lab._process(1.3)
			s.communicate([0], door + 1, true)
			lab._process(1.3)
		s.care([0], Care.ASSESS, door + 1, true)
		lab._process(1.2)
		if door == 0:
			s.care([0], Care.ASSIST, 1, true)
			lab._process(3.1)
		if door == 1:
			_key(KEY_N)
			_key(KEY_K)
			await _layout()
			_press(lab.medical.actions[Care.ESCORT])
			lab._process(0.45)
			check(lab.overlay.contact_point(s.contacts()[1]) != s.contacts()[1].position,
					"Healthy escort separates silhouettes")
			await _capture("48-protection")
			_key(KEY_K)
		else:
			s.care([0], Care.ESCORT, door + 1, true)
		lab._process(4)
		if door == 0:
			s.care([0], Care.EVACUATE, 1, true)
			lab._process(2.1)
	_press(lab.bar.objectives)
	await _layout()
	check(not tracker.finish.disabled and lab.bar.objectives.text == "Objectives  5/5", "Complete tracker")
	_press(tracker.finish)
	await _layout()
	check(report.visible and report.title.text == "Peaceful Resolution"
			and root.get_visible_rect().encloses(report.sheet.get_global_rect())
			and report.events.get_parsed_text().contains("Mission ended"), "All results and scrollable history")
	await _capture("49-debrief")
