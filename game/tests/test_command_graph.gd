extends SceneTree

const Plan = preload("res://scripts/command_plan.gd")
const Graph = preload("res://scripts/commands/command_graph.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const State = Order.State

var failures := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _initialize() -> void:
	_fifo_and_join()
	_cycles()
	_link_conflicts()
	_edit_plan()
	_barrier()
	_conditions()
	_abort()
	_replay()
	print("Command graph: %d failures" % failures)
	quit(1 if failures else 0)


func _link_conflicts() -> void:
	# Compare each prediction to a single real edit on a fresh graph. Two
	# synchronized vertices connect different FIFO lanes and an explicit child.
	var comparisons := 0
	for paused: bool in [false, true]:
		for source: int in range(7):
			for parent: int in range(7):
				if source == parent or (source == 6 and parent == 4):
					continue
				var plan := Plan.new()
				for actor: int in [0, 0, 1, 1, 2, 2, 3]:
					plan.add_order(actor, "Hold", 1, 1)
				check(plan.synchronize([1, 2]) and plan.synchronize([3, 4])
						and plan.add_dependency(6, 4), "Build linked barriers")
				if paused:
					plan.execute()
					plan.advance(0.1)
					plan.paused = true
				var conflicts := Graph.link_conflicts(plan.orders, plan.orders[source])
				var accepted := plan.add_dependency(source, parent)
				check(accepted == (not conflicts.has(parent)), "Link query agrees with commit %d <- %d" % [source, parent])
				if not accepted and conflicts.has(parent):
					var shared := plan.orders[source].start_node() == plan.orders[parent].start_node()
					check((conflicts[parent] == Graph.LinkConflict.SHARED_START) == shared, "Reject by the correct cause")
				comparisons += 1
	print("Link query / commit comparisons: ", comparisons)


func _fifo_and_join() -> void:
	var plan := Plan.new()
	var a := plan.add_order(0, "Observe", 2, 1)
	var b := plan.add_order(0, "Hold", 0, 1)
	var c := plan.add_order(1, "Move", 0, 3.5)
	var options := Order.Options.new()
	options.dependencies = [b, c]
	var join := plan.enqueue(2, &"Observe", 1, options)
	options.dependencies.clear()
	check(plan.queue_for(0) == [a, b] and plan.queue_for(1) == [c], "Independent FIFO lanes")
	check(plan.execute(), "Valid plan starts")
	check(not plan.execute() and not plan.add_dependency(join, a), "Running plan is locked")
	plan.advance(1)
	check(plan.orders[b].state == State.WAITING, "Cannot overtake a delayed head")
	check(plan.orders[c].state == State.ACTIVE, "Other lane is free")
	plan.advance(2.5)
	check(plan.orders[a].finished_at == 3 and plan.orders[b].since == 3, "Sequential boundary")
	check(plan.orders[join].state == State.WAITING, "Join still needs the later predecessor")
	plan.advance(1)
	check(plan.orders[join].since == 4 and plan.orders[join].state == State.ACTIVE, "Join released")
	plan.advance(50)
	check(not plan.running and plan.elapsed == 5, "Clock stops at actual completion")
	check(plan.queue_for(0).is_empty() and not plan.can_execute(), "No stale queue entries")


func _edit_plan() -> void:
	var plan := Plan.new()
	var a := plan.add_order(0, "A", 0, 1)
	var b := plan.add_order(0, "B", 0, 1)
	var c := plan.add_order(1, "C", 0, 1)
	check(plan.add_dependency(b, c) and plan.remove_dependency(b, c), "Detach a cross-lane prerequisite")
	check(not plan.remove_dependency(b, c) and not plan.remove_dependency(b, a)
			and plan.orders[b].dependencies == [a], "Protect movement and FIFO edges")
	check(not plan.edit_timing(a, NAN, &"go") and not plan.edit_timing(b, -1, &"go")
			and not plan.edit_timing(-1, 0, &""), "Reject invalid timing edits")
	check(plan.edit_timing(a, 1, &"go") and plan.add_dependency(b, c), "Edit before GO")
	plan.execute()
	check(not plan.edit_timing(a, 0, &""), "Waiting order locked while clock runs")
	plan.paused = true
	check(not plan.edit_timing(c, 1, &"") and not plan.remove_order(c),
			"Pause protects the active order")
	check(plan.remove_dependency(b, c) and plan.orders[b].predecessor == a
			and plan.orders[b].explicit_dependencies.is_empty() and plan.add_dependency(b, c),
			"Pause permits validated revisions of the waiting graph")
	plan.paused = false
	plan.advance(3)
	plan.paused = true
	check(plan.edit_timing(a, 2, &"go") and plan.orders[a].condition_since == 1,
			"Editing a satisfied delay preserves the gate timeout")
	check(plan.edit_timing(a, 5, &"go") and plan.orders[a].condition_since == -1,
			"Future delay disarms the gate until eligible")
	check(plan.events[-1].kind == &"timing" and plan.events[-1].time == 3
			and plan.events[-1].order_id == a, "Record timing edits on the shared clock")
	plan.paused = false
	plan.advance(11.5)
	check(plan.orders[a].condition_since == 5, "Gate armed at new delay")
	plan.advance(0.5)
	check(plan.orders[a].state == State.FAILED and not plan.edit_timing(a, 0, &"")
			and not plan.edit_timing(c, 0, &""), "Completed and failed history stays locked")


func _cycles() -> void:
	var plan := Plan.new()
	var a := plan.add_order(0, "A", 0, 1)
	var b := plan.add_order(0, "B", 0, 1)
	var c := plan.add_order(1, "C", 0, 1)
	var d := plan.add_order(2, "D", 0, 1)
	check(plan.add_dependency(a, c), "Forward prerequisite")
	check(plan.add_dependency(d, b), "Cross-actor prerequisite")
	check(not plan.add_dependency(c, d), "Reject cycle through an actor queue")
	check(not plan.synchronize([c, d]), "Reject implicit cycle when collapsing a barrier")
	check(not plan.synchronize([a, b]), "No simultaneous commands for one actor")
	check(not plan.add_dependency(a, a) and not plan.add_dependency(c, 99), "Reject bad edges")
	check(plan.orders[c].dependencies.is_empty() and plan.orders[c].sync_id == -1, "Edits roll back")
	check(not plan.synchronize([a, d]), "Transitive wait cannot share a start")
	check(plan.add_order(3, "Invalid", NAN, 1) == -1, "Reject non-finite delay")
	check(plan.add_order(3, "Invalid", 0, INF) == -1, "Reject non-finite duration")
	check(plan.execute(), "Prior valid plan survives failed edits")
	plan.advance(10)
	check(plan.orders[d].finished_at == 4 and not plan.running, "Forward graph drains")
	plan.clear()
	a = plan.add_order(0, "A", 0, 1)
	b = plan.add_order(1, "B", 0, 1)
	check(plan.synchronize([a, b]), "Independent pair can sync")
	check(not plan.add_dependency(a, b), "Reject edge inside existing sync point")
	plan.orders[a].dependencies.append(b)
	check(not plan.execute() and not plan.running and plan.orders[a].state == State.DRAFT,
			"GO validates the graph before changing any state")


func _barrier() -> void:
	var plan := Plan.new()
	var first := plan.add_order(0, "Observe", 0, 2)
	var a := plan.add_order(0, "A", 0, 3)
	var b := plan.add_order(1, "B", 4, 1)
	var c := plan.add_order(2, "C", 0, 1)
	check(plan.synchronize([a, b]), "Shared start created")
	plan.execute()
	plan.advance(3)
	check(plan.orders[first].state == State.DONE and plan.orders[c].state == State.DONE, "Free lanes run")
	check(plan.orders[a].state == State.WAITING, "Barrier respects peer's delay")
	plan.advance(1)
	check(plan.orders[a].since == 4 and plan.orders[b].since == 4, "Same start time")
	check(plan.cancel(a) and plan.orders[b].state == State.ACTIVE, "Released peer keeps running")
	plan.advance(1)
	check(plan.orders[b].state == State.DONE and not plan.running, "Released peer finishes")


func _conditions() -> void:
	var plan := Plan.new()
	var gate := Order.Options.new()
	gate.condition = &"ready"
	gate.delay = 1.0
	gate.timeout = 2.0
	var a := plan.enqueue(0, &"A", 1, gate)
	var b := plan.add_order(1, "B", 0, 1)
	plan.synchronize([a, b])
	plan.execute()
	plan.advance(1.5)
	plan.paused = true
	plan.set_condition(&"ready", true)
	plan.advance(60)
	check(plan.elapsed == 1.5 and plan.orders[b].state == State.WAITING, "Pause freezes barrier")
	plan.paused = false
	plan.advance(1.0)
	check(plan.orders[a].since == 1.5 and plan.orders[b].finished_at == 2.5, "Signal releases both")
	var previous := plan.add_order(2, "Wait", 0, 4)
	var timeout := plan.enqueue(2, &"Timed", 1, gate)
	var peer := plan.add_order(3, "Peer", 0, 1)
	plan.synchronize([timeout, peer])
	plan.execute()
	plan.advance(10)
	check(plan.orders[previous].state == State.DONE, "Prerequisite runs before timeout starts")
	check(plan.orders[timeout].state == State.FAILED and plan.orders[timeout].finished_at == 6,
			"Round-local condition times out only after prerequisite")
	check(plan.orders[peer].state == State.CANCELLED and not plan.running, "No stranded barrier")
	check(plan.orders[timeout].failure_reason.contains("ready"), "Condition failure reason")
	gate.timeout = 0
	check(plan.enqueue(0, &"No deadline", 1, gate) == -1, "Reject an unbounded conditional wait")


func _abort() -> void:
	var plan := Plan.new()
	var a := plan.add_order(0, "A", 1, 2)
	var b := plan.add_order(1, "B", 0, 1)
	var c := plan.add_order(2, "C", 0, 1, b)
	var d := plan.add_order(2, "D", 0, 1)
	plan.synchronize([a, b])
	check(plan.cancel(a) and not plan.can_execute(), "Cancel drafts and dependent queues")
	for id: int in [a, b, c, d]:
		check(plan.orders[id].state == State.CANCELLED, "Transitive draft cancellation")
	check(not plan.cancel(a) and not plan.fail(99, "Missing"), "Terminal or unknown ID is stable")
	var active := plan.add_order(0, "Move", 0, 2)
	var dependent := plan.add_order(1, "Observe", 0, 1, active)
	var independent := plan.add_order(2, "Hold", 0, 4)
	plan.execute()
	plan.advance(1)
	check(plan.fail(active, "Route blocked"), "Runtime failure accepted")
	check(plan.orders[active].failure_reason == "Route blocked", "Reason preserved")
	check(plan.orders[dependent].state == State.CANCELLED, "Failure cancels dependent")
	check(plan.orders[independent].state == State.ACTIVE, "Independent command survives")
	check(plan.events[-2].kind == &"failed" and plan.events[-2].order_id == active
			and plan.events[-2].reason == "Route blocked" and plan.events[-1].kind == &"cancelled",
			"Event log attributes failure and cancellation")
	plan.paused = true
	check(plan.cancel(independent) and not plan.running and not plan.paused, "Cancel last while paused")
	check(plan.add_order(0, "Fresh", 0, 1) >= 0 and plan.execute(), "Fresh GO after failure")
	plan.advance(1)
	check(not plan.running and plan.orders[active].state == State.FAILED, "History preserved")


func _trace(step: float) -> Array[String]:
	var plan := Plan.new()
	plan.add_order(0, "Move", 0.5, 1.25)
	plan.add_order(1, "Hold", 0.25, 1.5)
	plan.add_order(0, "Observe", 0, 1)
	plan.add_order(1, "Observe", 0, 2)
	plan.synchronize([2, 3])
	plan.execute()
	for i: int in range(100):
		if not plan.running:
			break
		plan.advance(step)
	var result: Array[String] = []
	for event: Plan.Event in plan.events:
		result.append("%d/%d %.6f %s %d" % [event.sequence, event.round_id,
				event.time, event.kind, event.order_id])
	check(not plan.running and plan.events[-1].kind == &"finished", "Trace complete")
	plan.clear()
	check(plan.events.is_empty() and plan.round_id == 0, "Reset clears event log")
	return result


func _replay() -> void:
	check(_trace(0.1) == _trace(10), "Frame size does not change event order or times")
