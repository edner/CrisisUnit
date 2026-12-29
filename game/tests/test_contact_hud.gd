extends "res://tests/test_hud_feedback.gd"
## Real viewport controls and the rendered contact lifecycle.
const Report = preload("res://scripts/world/team_knowledge.gd").Report
const Npc = preload("res://scripts/world/npc_state.gd")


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
		await _memory(headless)
		await _communication()
		print("Contact HUD window ", root.size)
	print("Contact HUD: %d failures" % failures)
	quit(1 if failures else 0)


func _fit() -> void:
	await _layout()
	var panel := lab.hud.contact_panel
	var area := panel.get_global_rect()
	check(root.get_visible_rect().encloses(area) and area.end.y < root.get_visible_rect().end.y - Ui.DOCK,
			"Contact panel fits above the timeline")
	for other: Node in lab.hud.get_children():
		if other is PanelContainer and other != panel:
			check(not area.intersects(other.get_global_rect()), "Contacts do not cover the roster or dock")
	check(lab.world.markers.size() == lab.overlay.contacts.size(), "Only discovered contacts have models")


func _memory(headless: bool) -> void:
	await _start_clean()
	var panel := lab.hud.contact_panel
	var p := lab.session.plan
	check(lab.world.markers.size() == 1 and panel.title.text == "C1   Unknown" and panel.sources.text == "A3 A4",
			"Map and HUD expose only automatically detected contacts")
	_key(KEY_2)
	_key(KEY_TAB)
	_click(_screen(Vector2(-4, -2)))
	lab._process(3)
	await _fit()
	check(lab.world.markers.size() == 4 and lab.selection == [1], "Long sightline adds three contacts without Observe")
	var before := _snapshot()
	_key(KEY_N)
	check(lab.contact_id == 2 and _snapshot() == before and panel.title.text.contains("Unknown"),
			"Inspect public contact separately from agents and plan")
	await _capture("16-detected")
	if not headless:
		RenderingServer.force_draw(false)
		var tags := lab.overlay.contact_tags
		check(tags.size() == 4 and not tags[2].intersects(tags[3]), "Contact labels remain distinct")
		_click(tags[3].get_center())
		check(lab.contact_id == 3 and _snapshot() == before, "Clicking a visible label only changes focus")
		_click(tags[2].get_center())
	_key(KEY_O)
	lab._process(1.3)
	# This path clears the line of sight to the western suspect first.
	check(panel.title.text.contains("Suspect") and lab.overlay.contacts[2].role.is_empty()
			and lab.overlay.contacts[3].role.is_empty()
			and lab.hud.timeline._reason.text.contains("C2"), "Observe identifies only frontal contacts")
	await _capture("17-observed")
	var model := lab.world.markers[1]
	_click(_screen(LabMap.SPAWNS[1]))
	lab._process(4)
	await _fit()
	var ghost := lab.overlay.contacts[1]
	var at := model.position
	check(not ghost.visible and panel.sources.text.contains("Last seen") and panel.speak.disabled
			and model._coat.albedo_color.a < 0.5, "Loss freezes a translucent silhouette and disables talk")
	await _capture("18-last-seen")
	before = _snapshot()
	_key(KEY_V)
	check(_snapshot() == before, "A ghost cannot receive orders")
	if not headless:
		check(lab.overlay.pick_contact(lab.overlay.contact_tags[2].get_center()) < 0, "Ghost is not a live hit target")
	var npc := lab.session._people[1]
	npc.position = Vector2(-1, -3.5)
	npc.state = Npc.State.CONCERNED
	_key(KEY_H)
	lab._process(2)
	_key(KEY_HOME)
	await _layout()
	check(model.position == at and ghost.seen_at == lab.overlay.contacts[1].seen_at
			and ghost.reaction == lab.overlay.contacts[1].reaction and panel.speak.disabled,
			"A hidden move and reaction change cannot leak into the world or HUD")
	_key(KEY_1)
	_click(_screen(Vector2(-4, -2)))
	lab._process(3)
	await _fit()
	check(model.position == LabMap.world(npc.position) and lab.overlay.contacts[1].visible
			and panel.speak.disabled and panel.details.text.contains("Peripheral"),
			"Reacquisition at the edge restores presence before reaction")
	_key(KEY_F)
	_click(_screen(npc.position))
	lab._process(1)
	check(lab.world.markers[1] == model and model.position == LabMap.world(npc.position)
			and model._coat.albedo_color.a == 1 and lab.overlay.contacts[1].sources == [0]
			and not panel.speak.disabled and panel.details.text == "Talk again",
			"Different agent reacquires same public ID without Observe")
	await _capture("19-reacquired")
	_key(KEY_R, true)
	check(p.orders.is_empty() and lab.contact_id == 1 and lab.world.markers.size() == 1
			and panel.title.text.contains("Unknown"), "Reset drops ghosts and previous identities")


func _communication() -> void:
	await _start_clean()
	var panel := lab.hud.contact_panel
	var p := lab.session.plan
	_key(KEY_3)
	_key(KEY_T)
	_press(panel.speak)
	check(p.orders.size() == 1 and p.orders[0].contact_id == 1 and p.orders[0].delay == 1
			and lab.hud.timeline._heading.text.contains("Talk C1"), "Queue a named contact with the armed delay")
	_key(KEY_ENTER)
	lab._process(1.1)
	_key(KEY_TAB)
	var before := _snapshot()
	lab._process(20)
	check(_snapshot() == before and panel.details.text == "Talking" and panel.speak.disabled, "Freeze conversation")
	await _capture("20-communicating")
	_key(KEY_SPACE)
	lab._process(3)
	check(panel.details.text == "Resolved" and lab.hud.timeline._reason.text.contains("Resolved"),
			"Result reaches card inspector and panel")
	_key(KEY_R, true)
	_key(KEY_TAB)
	_key(KEY_4)
	_key(KEY_V)
	check(p.orders.size() == 1 and p.orders[0].immediate and panel.details.text == "Talking", "Live keyboard talk")
	_key(KEY_X)
	check(p.orders[0].state == State.CANCELLED and not panel.speak.disabled, "Explicit cancellation releases talk")
	_key(KEY_V)
	lab._process(0.1)
	var marker := lab.world.markers[0]
	var last_pose := marker._arm.rotation.z
	var last_position := marker.position
	lab.session._people[2].position = Vector2(6, -4)
	lab._process(1)
	check(p.orders[1].state == State.FAILED and last_pose > 0 and marker._arm.rotation.z == last_pose
			and marker.position == last_position and panel.sources.text.contains("Last seen"),
			"Interrupted hidden conversation cannot reveal the private return to an idle pose")
