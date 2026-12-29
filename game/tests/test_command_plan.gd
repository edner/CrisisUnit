extends SceneTree

const Plan = preload("res://scripts/command_plan.gd")
var failures: int = 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var plan: RefCounted = Plan.new()
	check(not plan.execute(), "Empty plans must not execute")
	check(plan.add_order(-1, "Move", 0.0, 1.0) == -1, "Invalid actor rejected")
	check(plan.add_order(0, "Move", 0.0, 1.0) == 0, "First order")
	check(plan.add_order(1, "Observe", 0.0, 1.0) == 1, "Parallel order")
	check(plan.add_order(0, "Hold", 0.0, 1.0, 0) == 2, "Dependent order")
	check(plan.add_order(0, "Hold", 0.0, 1.0, 99) == -1, "Invalid dependency")
	check(plan.execute(), "GO")
	plan.advance(0.1)
	check(plan.orders[0].state == Plan.State.ACTIVE and plan.orders[1].state == Plan.State.ACTIVE, "Parallel start")
	check(plan.orders[2].state == Plan.State.WAITING, "Dependency waits")
	plan.paused = true
	plan.advance(3.0)
	check(plan.elapsed < 0.2, "Pause freezes scheduler")
	plan.paused = false
	plan.advance(1.1)
	check(plan.orders[2].state == Plan.State.ACTIVE, "Dependency releases")
	plan.advance(1.1)
	check(not plan.running, "Plan completes")
	plan.clear()
	check(plan.orders.is_empty(), "Reset")
	print("Command plan: %d failures" % failures)
	quit(1 if failures else 0)
