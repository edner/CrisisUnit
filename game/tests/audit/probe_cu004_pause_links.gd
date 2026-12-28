extends "res://tests/test_command_lab.gd"
## Diagnostic coverage of a known scope gap; no production changes.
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
	check(plan.paused and plan.orders[1].state == State.WAITING and plan.orders[2].state == State.WAITING, "Two waiting orders in different lanes")
	_key(KEY_Q)
	check(timeline.inspected == 1 and plan.can_edit_timing(1), "Pending order editable in domain")
	_key(KEY_L)
	var blocked := timeline._link.disabled and timeline._link_from == -1
	print("HUD pause link blocked: ", blocked)
	_key(KEY_E)
	_key(KEY_L)
	check(plan.orders[1].explicit_dependencies.is_empty(), "No link created by the paused keyboard path")
	check(plan.add_dependency(1, 2) and plan.orders[1].explicit_dependencies == [2], "Same link accepted directly by the domain")
	print("HUD pause link gap reproduced: ", blocked and plan.orders[1].explicit_dependencies == [2])
	print("Independent HUD probe: %d failures" % failures)
	quit(1 if failures else 0)
