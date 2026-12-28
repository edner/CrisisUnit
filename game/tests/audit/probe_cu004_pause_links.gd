extends "res://tests/test_command_lab.gd"
## R-01 regression. Use the actual viewport for both sides of a paused link.
const State = preload("res://scripts/commands/command_order.gd").State


func _run() -> void:
	lab = Scene.instantiate()
	root.add_child(lab)
	lab.set_process(false)
	await process_frame
	await process_frame
	_key(KEY_H)
	_key(KEY_O)
	_key(KEY_2)
	_key(KEY_T)
	_key(KEY_H)
	_key(KEY_ENTER)
	lab._process(0.1)
	_key(KEY_SPACE)
	var plan := lab.session.plan
	var timeline := lab.hud.timeline
	check(plan.paused and plan.orders[1].state == State.WAITING and plan.orders[2].state == State.WAITING,
			"Two waiting orders in different lanes")
	_key(KEY_Q)
	check(timeline.inspected == 1 and not timeline._link.disabled, "Waiting order can start picking a link")
	_key(KEY_L)
	_key(KEY_3)
	check(timeline._link_from == 1, "Selection refresh preserves the paused picker")
	_key(KEY_E)
	_key(KEY_L)
	check(plan.orders[1].explicit_dependencies == [2] and plan.orders[1].predecessor == 0,
			"Cross-lane link and FIFO coexist")
	var rev := plan.revision
	var count := plan.events.size()
	_key(KEY_E)
	_key(KEY_L)
	_key(KEY_Q)
	_key(KEY_L)
	check(plan.orders[2].explicit_dependencies.is_empty() and lab.hud._notice.text.contains("cycle")
			and plan.revision == rev and plan.events.size() == count, "Cycle rejection is atomic")
	_key(KEY_DELETE, true)
	check(lab.hud._notice.text.contains("Unlink") and plan.revision == rev, "Explicit prerequisite protected")
	_key(KEY_Q)
	await process_frame
	await process_frame
	_click(timeline._link.get_global_rect().get_center())
	_click(timeline._cards[2].get_global_rect().get_center())
	check(plan.orders[1].explicit_dependencies.is_empty() and plan.orders[1].predecessor == 0,
			"Mouse detaches the link and preserves FIFO")
	_key(KEY_L)
	_key(KEY_E)
	_key(KEY_L)
	check(plan.elapsed == 0.1 and plan.paused and lab.selection == [2], "Neither clock nor selection drifts")
	_key(KEY_SPACE)
	lab._process(10)
	check(plan.orders[1].since == plan.orders[2].finished_at and plan.orders[1].state == State.DONE,
			"Retained link governs execution on resume")
	print("Paused links: %d failures" % failures)
	quit(1 if failures else 0)
