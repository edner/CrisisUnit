extends SceneTree
## Audit probe (expected to log a SCRIPT ERROR on 1ce3cd0): Reset (plan.clear) requested from a signal handler during a cascade.
const Plan = preload("res://scripts/command_plan.gd")


func _initialize() -> void:
	var plan := Plan.new()
	var root := plan.add_order(0, "Root", 0, 2)
	plan.add_order(1, "Child", 0, 1, root)
	plan.add_order(2, "Grandchild", 0, 1, 1)
	var on_failed := func(_id: int) -> void:
		plan.clear()
	plan.failed.connect(on_failed)
	plan.execute()
	plan.advance(0.5)
	plan.fail(root, "Blocked")
	plan.failed.disconnect(on_failed)
	print("Reentrant clear probe finished: orders=%d running=%s" % [plan.orders.size(), plan.running])
	quit()
