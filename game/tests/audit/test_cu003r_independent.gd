extends SceneTree
## Independent probe: a paused revision between peer readiness and gate deadline.
const Plan = preload("res://scripts/command_plan.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const Edit = preload("res://scripts/commands/plan_edit.gd")
const State = Order.State
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	for step: float in [0.125, 0.3, 0.7, 10.0]:
		var plan := Plan.new()
		var opt := Order.Options.new()
		opt.condition = &"a"
		opt.timeout = 2.0
		var a := plan.enqueue(0, &"Hold", 1, opt)
		opt.condition = &"b"
		opt.delay = 2.0
		var b := plan.enqueue(1, &"Hold", 1, opt)
		var later := plan.add_order(2, "Later", 9, 1)
		check(plan.synchronize([a, b]), "Barrier")
		plan.execute()
		advance_to(plan, 2.5, step)
		plan.set_condition(&"a", true)
		plan.paused = true
		var rev := plan.revision
		var size := plan.events.size()
		check(not plan.apply_edits([Edit.timing(later, 5, &""), Edit.link(a, b)]), "Reject mixed revision with internal barrier edge")
		check(plan.revision == rev and plan.events.size() == size and plan.orders[later].delay == 9, "Rejection is atomic")
		check(plan.edit_timing(later, 6, &""), "Accept unrelated revision")
		plan.advance(100)
		check(plan.elapsed == 2.5 and plan.orders[a].condition_since == 2, "Paused edit must not restart deadline")
		plan.paused = false
		advance_to(plan, 3.25, step)
		plan.set_condition(&"a", false)
		advance_to(plan, 4.25, step)
		check(plan.orders[a].state == State.FAILED and is_equal_approx(plan.orders[a].finished_at, 4.0), "Oscillation must not extend barrier timeout")
		check(plan.orders[b].state == State.CANCELLED, "Barrier peer cancelled")
		advance_to(plan, 8.0, step)
		check(plan.orders[later].state == State.DONE and is_equal_approx(plan.orders[later].since, 6.0), "Unrelated actor keeps revised schedule")
	print("Independent scheduler: %d failures" % failures)
	quit(1 if failures else 0)

func advance_to(plan: Plan, target: float, step: float) -> void:
	while plan.running and plan.elapsed < target - 0.000001:
		plan.advance(minf(step, target - plan.elapsed))
