extends SceneTree
## Audit probe (expected to log a SCRIPT ERROR on 1ce3cd0): Reset (plan.clear) requested from a signal handler during a cascade.
const Plan = preload("res://scripts/command_plan.gd")


func _initialize() -> void:
	var plan := Plan.new()
	var first := plan.add_order(0, "Root", 0, 2)
	plan.add_order(1, "Child", 0, 1, first)
	plan.add_order(2, "Grandchild", 0, 1, 1)
	var on_failed := func(_id: int) -> void:
		plan.clear()
	plan.failed.connect(on_failed)
	plan.execute()
	plan.advance(0.5)
	plan.fail(first, "Blocked")
	plan.failed.disconnect(on_failed)
	var ok := plan.orders.is_empty() and plan.events.is_empty() and not plan.running
	print("Reentrant clear: %d failures" % (0 if ok else 1))
	quit(0 if ok else 1)
