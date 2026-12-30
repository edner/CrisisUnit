extends "res://tests/test_hud_feedback.gd"
const HouseScene = preload("res://scenes/residence.tscn")
const Care = preload("res://scripts/crisis/care_state.gd")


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
	lab.set_process(false)
	for dimensions: Vector2i in SIZES if headless else [root.size]:
		if headless:
			root.size = dimensions
		await _start_clean()
		await _exercise()
		print("Medical HUD window ", root.size)
	print("Medical HUD: %d failures" % failures)
	quit(1 if failures else 0)


func _fit_panel() -> void:
	await _layout()
	var rect := lab.medical.get_global_rect()
	check(root.get_visible_rect().encloses(rect) and rect.end.y < root.get_visible_rect().end.y - Ui.DOCK,
			"Care fits above the timeline")
	for node: Node in lab.hud.get_children():
		if node != lab.medical and node is PanelContainer and node.visible:
			check(not rect.intersects(node.get_global_rect()), "Care clears %s" % node.name)
	for button: Button in lab.medical.actions.values():
		check(rect.encloses(button.get_global_rect()) and not button.tooltip_text.is_empty(), "Button and reason")


func _exercise() -> void:
	var panel := lab.medical
	var line := lab.hud.line_panel
	_press(lab.bar.care)
	_key(KEY_I)
	await _fit_panel()
	check(panel.visible and panel.request.disabled and panel.claim.text.contains("Unverified")
			and panel.condition.text.contains("Unknown") and lab.world.markers.is_empty(), "Unlinked report")
	_press(lab.bar.approach)
	_press(lab.bar.toggle)
	_key(KEY_ENTER)
	_press(panel.request)
	_press(line.call_button)
	lab._process(2)
	check(panel.request.disabled and panel.status.text == "En Route" and panel.actions[Care.ASSESS].disabled,
			"Dispatch independent of sight and distance")
	_key(KEY_I)
	await _layout()
	_click(_screen(Vector2(-4.5, -1.5)))
	lab._process(1)
	check(not panel.actions[Care.ASSESS].disabled and panel.actions[Care.ASSIST].disabled, "Close enough to assess")
	_press(panel.actions[Care.ASSESS])
	lab._process(1.1)
	await _fit_panel()
	check(panel.condition.text.contains("Injured"), "Assessment published")
	await _capture("41-assessment")
	_key(KEY_TAB)
	_press(panel.actions[Care.ASSIST])
	_key(KEY_ENTER)
	lab._process(1.25)
	_key(KEY_I)
	await _layout()
	_press(line.send_button)
	_key(KEY_SPACE)
	await _fit_panel()
	check(panel.feedback.text.contains("Assist") and panel.status.text == "Available"
			and line.status.text.contains("Awaiting reply"), "Negotiation parallel to paused assistance")
	await _capture("42-care-paused")
	_key(KEY_I)
	_key(KEY_SPACE)
	lab._process(2)
	check(panel.condition.text.contains("Stabilized") and panel.actions[Care.EVACUATE].disabled, "Still on site")
	_press(panel.actions[Care.ESCORT])
	lab._process(0.65)
	check(lab.world.markers[0].position.distance_to(lab.world.units[0].position) > 0.45
			and lab.overlay.contacts[0].position == lab.session.committed_position(0), "Display offset only")
	await _capture("43-escort")
	lab._process(2)
	check(panel.evacuation.text.contains("At exit"), "Arrival and transfer distinct")
	_press(panel.actions[Care.EVACUATE])
	lab._process(2.1)
	await _fit_panel()
	check(panel.status.text == "Completed" and panel.evacuation.text.contains("Confirmed")
			and not lab.world.markers[0].visible and lab.hud.contact_panel.speak.disabled, "No ghost after evacuation")
	await _capture("44-evacuated")
	await _start_clean()
	check(not panel.visible and lab.world.markers.is_empty(), "Reset clears contact and closes care")
	_key(KEY_K)
	check(panel.status.text == "Not Requested" and panel.condition.text.contains("Unknown"), "No stale support")
