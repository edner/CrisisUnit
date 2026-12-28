extends "res://tests/test_hud_feedback.gd"
## CU-005R. Drive the real camera, buttons, keyboard and projected contact labels.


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
		await _planning()
		await _reported_sightline()
		await _periphery(headless)
		print("Facing HUD window ", root.size)
	print("Facing HUD: %d failures" % failures)
	quit(1 if failures else 0)


func _models_match() -> void:
	for i: int in range(lab.world.units.size()):
		var unit := lab.world.units[i]
		check(unit.position == LabMap.world(lab.session.positions[i])
				and unit.basis.z.is_equal_approx(LabMap.world(lab.session.headings[i])),
				"Visor and simulation agree for A%d" % (i + 1))


func _planning() -> void:
	await _start_clean()
	var p := lab.session.plan
	var hud := lab.hud
	var face := hud._actions[3]
	var panel := face.get_parent().get_parent() as PanelContainer
	check(face.text == "Face" and panel.get_global_rect().end.y < root.get_visible_rect().end.y - Ui.DOCK,
			"Face and modifiers fit above the timeline")
	_models_match()
	var initial := _snapshot()
	_key(KEY_F)
	_motion(_screen(Vector2.ZERO))
	_key(KEY_ESCAPE)
	check(initial == _snapshot() and not lab._face_armed and lab.selection == [0], "Escape only disarms Face")
	_key(KEY_F)
	_key(KEY_TAB)
	check(not lab._face_armed and p.orders.is_empty(), "Tab discards pending input")
	_key(KEY_TAB)
	_key(KEY_F)
	var point := _screen(Vector2(-3, 3))
	_mouse(point, MOUSE_BUTTON_LEFT, true)
	_key(KEY_2, true)
	_mouse(point, MOUSE_BUTTON_LEFT, false)
	check(not lab._face_armed and lab.selection == [0, 1] and p.orders.is_empty(),
			"Changing selection disarms Face and swallows an old release")
	_key(KEY_T)
	_press(face)
	_click(_screen(LabMap.SPAWNS[1]))
	check(initial == _snapshot() and lab._face_armed and lab._next.delay == 1.0, "Bad group point keeps modifiers")
	var goal := Vector2(-1, 4)
	_click(_screen(goal))
	check(p.orders.size() == 2 and not lab._face_armed and lab._next.delay == 0.0,
			"Button click queues group turns and consumes modifiers once")
	for order: Lab.Order in p.orders:
		check(order.action == &"Face" and order.delay == 1.0 and order.face_point.is_equal_approx(goal),
				"Facing point and delay recorded")
	_key(KEY_B)
	_key(KEY_ENTER)
	lab._process(1.13)
	_models_match()
	_key(KEY_TAB)
	await _layout()
	var midway := lab.session.headings.duplicate()
	lab._process(4)
	check(p.paused and lab.session.headings == midway and lab.session.positions == LabMap.SPAWNS,
			"Paused group turn stays put")
	await _capture("21-turn-paused")
	_key(KEY_SPACE)
	lab._process(1)
	_models_match()
	check(lab.session.headings[0].is_equal_approx(LabMap.SPAWNS[0].direction_to(goal)),
			"Resume completes the synchronized turn")
	_key(KEY_TAB)
	_key(KEY_1)
	_click(_screen(Vector2(-4, 3)))
	_key(KEY_F)
	_key(KEY_P)
	check(not lab._face_armed and hud.timeline.target_id >= 0, "Retarget takes ownership of the pointer")
	_key(KEY_F)
	check(not lab._face_armed and hud.timeline.target_id >= 0, "Face cannot steal a retarget")
	_key(KEY_ESCAPE)
	_key(KEY_F)
	_key(KEY_L)
	check(not lab._face_armed and hud.timeline.picking(), "Link picker disarms Face")
	_key(KEY_ESCAPE)


func _reported_sightline() -> void:
	await _start_clean()
	_key(KEY_TAB)
	_key(KEY_3)
	_key(KEY_4, true)
	_key(KEY_F)
	_click(_screen(Vector2(-3, 2)))
	lab._process(1)
	_key(KEY_2)
	var at := Vector2(-2.5, 3.5)
	_click(_screen(at))
	lab._process(2)
	_models_match()
	check(lab.session.positions[1] == at and not lab.overlay.contacts[0].visible,
			"C1 is a ghost while everyone looks away")
	_key(KEY_F)
	check(lab.hud._notice.text.contains("Face") and lab._face_armed and lab.hud._live_help.text.contains("turn"),
			"Face click instructions visible in both panels")
	await _capture("22-face-pick")
	_click(_screen(Vector2(3, 2)))
	lab._process(1)
	_models_match()
	var seen := lab.overlay.contacts[0]
	check(lab.session.positions[1] == at and seen.visible and seen.frontal_sources == [1]
			and seen.position == Vector2(3, 2) and not lab.hud.contact_panel.speak.disabled,
			"Turning A2 toward C1 restores frontal sight across the room without moving")
	await _capture("23-a2-c1")
	_click(_screen(Vector2(-2.5, 4.5)))
	check(lab.session.plan.orders.back().action == &"Move", "Next ordinary click still moves")
	_key(KEY_F)
	check(not lab._face_armed and lab.hud._notice.text.contains("moving"), "Active Move protected from Face")


func _periphery(headless: bool) -> void:
	await _start_clean()
	_key(KEY_2)
	_key(KEY_TAB)
	_click(_screen(Vector2(-4, -2)))
	lab._process(3)
	_key(KEY_N)
	_key(KEY_N)
	var panel := lab.hud.contact_panel
	check(panel.details.text.contains("Peripheral") and panel.speak.disabled and panel.sources.text == "A2*",
			"Peripheral source and disabled Talk visible")
	var before := _snapshot()
	_key(KEY_V)
	check(before == _snapshot() and lab.hud._notice.text.contains("Peripheral"), "Explain the personal sight check")
	await _capture("24-peripheral")
	_key(KEY_F)
	var target := lab.overlay.contacts[2].position
	_click(_screen(target) if headless else lab.overlay.contact_tags[3].get_center())
	lab._process(1)
	check(not panel.speak.disabled and panel.sources.text == "A2" and lab.selection == [1]
			and lab.session.headings[1].is_equal_approx(lab.session.positions[1].direction_to(target)),
			"Face the contact's position, including an offset public label")
	_key(KEY_O)
	lab._process(2)
	check(panel.title.text.contains("Civilian"), "Frontal identification after turning")
	_models_match()
