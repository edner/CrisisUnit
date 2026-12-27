extends SceneTree
## Regression coverage for transactions spanning scheduler, callbacks and routes.
const Plan = preload("res://scripts/command_plan.gd")
const Edit = preload("res://scripts/commands/plan_edit.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const Session = preload("res://scripts/world/lab_session.gd")
const LabMap = preload("res://scripts/world/lab_map.gd")
const State = Order.State

var failures := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _initialize() -> void:
	_atomic_batch()
	_barrier_edits()
	_routes()
	_last_order()
	_signal_batch()
	_exact_boundary()
	_world_cascade()
	var reference := _replay(10.0)
	for step: float in [0.1, 0.25, 0.3, 1.0 / 60.0]:
		check(_replay(step) == reference, "Same event trace after paused revisions and listener release")
	print("Replanning: %d failures" % failures)
	quit(1 if failures else 0)


func _atomic_batch() -> void:
	var plan := Plan.new()
	var done := plan.add_order(0, "Observe", 0, 0.5)
	var active := plan.add_order(0, "Hold", 0, 4)
	var one := plan.add_order(0, "First", 0, 1)
	var two := plan.add_order(0, "Second", 0, 1, one)
	var peer := plan.add_order(1, "Peer", 7, 1)
	plan.execute()
	plan.advance(1)
	check(not plan.move_order(one, 2) and not plan.remove_order(two), "No live edits")
	plan.paused = true
	var history := plan.events.duplicate()
	var version := plan.revision
	var saved := plan.orders.duplicate()
	check(not plan.edit_timing(active, 3, &"gate") and not plan.remove_order(done)
			and not plan.move_order(active, 1) and not plan.remove_order(active),
			"Active and completed orders stay immutable")
	check(not plan.apply_edits([Edit.insert(0, &"Ahead", 1, null, 0)]), "No insertion before active head")
	check(not plan.apply_edits([Edit.timing(peer, 2, &"signal"), Edit.insert(2, &"New", 2),
			Edit.move(two, 1)]), "Final FIFO edge would cycle with an explicit link")
	check(not plan.remove_order(one), "Cannot orphan an explicit prerequisite")
	check(plan.revision == version and plan.orders == saved and plan.events == history
			and plan.queue_for(0) == [active, one, two] and plan.queue_for(2).is_empty(),
			"Rejected transactions publish no partial edits or events")
	check(plan.apply_edits([Edit.link(two, one, false), Edit.move(two, 1),
			Edit.replace_action(one, &"Hold", 2), Edit.insert(0, &"Added", 0.5, null, 2),
			Edit.link(peer, one), Edit.timing(peer, 1, &"")]), "Commit valid multi-operation revision")
	check(plan.queue_for(0) == [active, two, 5, one] and plan.orders[two].predecessor == active
			and plan.orders[two].explicit_dependencies.is_empty() and plan.orders[one].predecessor == 5
			and plan.orders[peer].explicit_dependencies == [one], "Recompute FIFO only")
	check(plan.orders[active] == saved[active] and plan.orders[done] == saved[done]
			and plan.events.slice(0, history.size()) == history and plan.revision == version + 1
			and plan.elapsed == 1 and plan.round_id == 1 and plan.paused, "Keep clock, history and progress")
	check(plan.remove_order(5) and plan.orders[5].state == State.CANCELLED
			and plan.orders[one].predecessor == two, "Removal reconnects the remaining lane")
	plan.paused = false
	plan.advance(20)
	check(plan.orders[active].since == 0.5 and plan.orders[two].since == 4.5
			and plan.orders[one].since == 5.5 and plan.orders[peer].since == 7.5
			and plan.elapsed == 8.5 and not plan.running, "Only the new schedule runs")


func _barrier_edits() -> void:
	var plan := Plan.new()
	var opts := Order.Options.new()
	opts.condition = &"open"
	opts.timeout = 2.0
	var a := plan.enqueue(0, &"A", 1, opts)
	var b := plan.add_order(1, "B", 1, 1)
	var c := plan.add_order(2, "C", 0, 5)
	check(plan.synchronize([a, b]), "Barrier created")
	plan.execute()
	plan.advance(1.75)
	plan.paused = true
	check(not plan.remove_order(b) and not plan.add_dependency(a, b), "No broken barrier")
	check(plan.add_order(3, "New", 0, 1) == 3 and plan.orders[a].condition_since == 1,
			"Unrelated insertion preserves the armed deadline")
	check(plan.edit_timing(b, 1, &"second") and plan.orders[b].condition_since == 1,
			"New condition joins the shared waiting interval")
	plan.advance(60)
	plan.paused = false
	plan.advance(1.25)
	check(plan.orders[a].state == State.FAILED and plan.orders[a].finished_at == 3
			and plan.orders[b].state == State.CANCELLED, "Pause and edits do not extend the deadline")
	plan.paused = true
	var x := plan.add_order(3, "X", 0, 1)
	var y := plan.add_order(4, "Y", 0, 1)
	check(plan.synchronize([x, y]) and plan.apply_edits([Edit.unsync(y), Edit.remove(x),
			Edit.link(y, c)]), "Dissolve a pending barrier and remove one participant")
	plan.paused = false
	plan.advance(20)
	check(plan.orders[y].sync_id == -1 and plan.orders[y].since == 5,
			"Survivor observes its new prerequisite")


func _routes() -> void:
	var session := Session.new()
	var plan := session.plan
	var first := Vector2(-4, 3)
	var second := Vector2(-4, 4)
	var third := Vector2(-3, 4)
	check(session.queue_move([0], first).is_empty() and session.queue_move([0], second).is_empty()
			and session.queue_move([0], third).is_empty(), "Initial chained movement")
	plan.execute()
	session.advance(0.1)
	plan.paused = true
	var position := session.positions[0]
	var active := session.routes[0]
	var initial := session.routes.duplicate()
	var event_count := plan.events.size()
	check(not session.retarget_move(0, third) and not session.retarget_move(1, LabMap.SPAWNS[1]),
			"Cannot change an active target or reserve an occupied endpoint")
	check(not plan.apply_edits([Edit.move(2, 1), Edit.insert(1, &"Move", 1)]),
			"An inserted Move without geometry rejects the whole revision")
	check(session.routes == initial and plan.queue_for(0) == [0, 1, 2]
			and plan.events.size() == event_count, "Rejected edit keeps previews intact")
	check(plan.move_order(2, 1) and session.visible_path(2)[0] == first
			and session.visible_path(1)[0] == third, "Reordered paths start at the new predecessor")
	check(plan.remove_order(2) and not session.routes.has(2) and session.visible_path(1)[0] == first,
			"Removal releases a preview and repairs its successor")
	check(session.retarget_move(1, third) and session.queue_move([0], second).is_empty()
			and session.visible_path(3)[0] == third, "Retarget and extend a paused route")
	check(session.positions[0] == position and session.routes[0] == active and plan.elapsed == 0.1,
			"Revision leaves active path and position untouched")
	plan.paused = false
	session.advance(10)
	check(session.positions[0] == second and session.routes.is_empty() and not plan.running
			and plan.orders[3].state == State.DONE, "Rebuilt paths execute to the last endpoint")


func _last_order() -> void:
	var plan := Plan.new()
	var id := plan.add_order(0, "Hold", 10, 1)
	plan.execute()
	plan.advance(1)
	plan.paused = true
	check(plan.remove_order(id) and not plan.running and not plan.paused and plan.elapsed == 1
			and plan.events[-1].kind == &"finished", "A valid empty revision ends the round once")


func _signal_batch() -> void:
	var plan := Plan.new()
	plan.add_order(0, "A", 0, 1)
	plan.add_order(1, "B", 0, 1)
	plan.synchronize([0, 1])
	var seen: Array[int] = []
	var listener := func(id: int) -> void:
		if id == 0:
			check(plan.cancel(1), "Queue cancellation from a start listener")
			plan.advance(50)
			check(not plan.execute() and not plan.edit_timing(1, 1, &"") and plan.elapsed == 0,
					"No nested execution or structural edits")
		seen.append(plan.orders[1].state)
	plan.started.connect(listener)
	plan.execute()
	plan.started.disconnect(listener)
	check(seen == [State.ACTIVE, State.ACTIVE] and plan.orders[1].state == State.CANCELLED,
			"All listeners see the released barrier before queued cancellation")
	plan.advance(2)
	check(plan.orders[0].state == State.DONE, "Released peer survives")


func _exact_boundary() -> void:
	var plan := Plan.new()
	plan.add_order(0, "First", 0, 1)
	var gate := Order.Options.new()
	gate.condition = &"next"
	var last := plan.enqueue(1, &"Release", 1, gate)
	var release := func(_id: int) -> void:
		plan.set_condition(&"next", true)
	plan.completed.connect(release)
	plan.execute()
	for i: int in range(10):
		plan.advance(0.1)
	check(plan.orders[last].since == 1, "Ten tenths deliver the same boundary as one second")
	plan.advance(2)
	plan.completed.disconnect(release)
	var fresh := plan.enqueue(1, &"New round", 1, gate)
	plan.execute()
	check(plan.orders[fresh].state == State.WAITING,
			"A terminal callback cannot leak a release into the next round")


func _world_cascade() -> void:
	var session := Session.new()
	session.queue_move([0], Vector2(-4, 3))
	session.queue_move([0], Vector2(-4, 4))
	var plan := session.plan
	plan.execute()
	session.advance(0.125)
	var listener := func(_id: int) -> void:
		check(session.routes.is_empty() and session.positions[0] == Vector2(-4, 2.5),
				"World cleanup of a cascade precedes external callbacks")
		session.reset()
	plan.failed.connect(listener)
	plan.fail(0, "Interrupted")
	plan.failed.disconnect(listener)
	check(session.positions == LabMap.SPAWNS and plan.orders.is_empty()
			and not plan.running and session.routes.is_empty(), "Reset from failed listener is safe")


func _replay(step: float) -> Array[String]:
	var plan := Plan.new()
	plan.add_order(0, "Trigger", 0, 1)
	plan.add_order(1, "Gated", 0, 1)
	plan.edit_timing(1, 0, &"c")
	var release := func(id: int) -> void:
		if id == 0:
			plan.set_condition(&"c", true)
	plan.completed.connect(release)
	plan.execute()
	plan.advance(0.5)
	plan.paused = true
	plan.apply_edits([Edit.insert(2, &"Peer", 1), Edit.sync([1, 2])])
	plan.paused = false
	for frame: int in range(200):
		if not plan.running:
			break
		plan.advance(step)
	plan.completed.disconnect(release)
	check(plan.orders[1].since == 1 and plan.orders[2].since == 1 and plan.elapsed == 2,
			"Completion listener releases the edited barrier on the same boundary")
	var trace: Array[String] = []
	for event: Plan.Event in plan.events:
		trace.append("%d %d %.6f %s %d %s" % [event.sequence, event.round_id,
				event.time, event.kind, event.order_id, event.reason])
	return trace
