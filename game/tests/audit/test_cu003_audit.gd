extends SceneTree
## Independent CU-003 audit (docs/reviews/CU-003_TECHNICAL_REVIEW.md).
## The original fuzz, replay and performance scenarios remain intact.
## Findings are now failing contracts under the approved D-1 to D-3 rules.
const Plan = preload("res://scripts/command_plan.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const Session = preload("res://scripts/world/lab_session.gd")
const LabMap = preload("res://scripts/world/lab_map.gd")
const MoveRoute = preload("res://scripts/world/move_route.gd")
const State = Order.State
const FUZZ_SEEDS := 400
const FUZZ_STEPS: Array[float] = [0.25, 0.5, 1.0, 2.0]

var failures := 0
var _fz_plan: Plan
var _fz_busy: Dictionary[int, int] = {}
var _fz_violations: Array[String] = []


func check(condition: bool, message: String) -> void:
	if condition:
		print("CONTRACT pass  ", message)
	else:
		failures += 1
		push_error("CONTRACT fail  " + message)


func _initialize() -> void:
	_fuzz()
	_session_replay()
	_lifecycle()
	_listener_condition()
	_world_failure_position()
	_barrier_timeout()
	_condition_restart()
	_listener_snapshot()
	_replan_while_paused()
	_suffix_cancellation()
	_fifo_edges()
	_skipped_move_target()
	_performance()
	print("CU-003 audit: %d failures" % failures)
	quit(1 if failures else 0)


# --- Randomized contract checks -------------------------------------------------

func _build(plan: Plan, seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var actors := rng.randi_range(2, 6)
	var count := rng.randi_range(4, 24)
	for i: int in range(count):
		var options := Order.Options.new()
		options.delay = rng.randi_range(0, 8) * 0.25
		if i > 0 and rng.randf() < 0.35:
			options.dependencies.append(rng.randi_range(0, i - 1))
		if rng.randf() < 0.2:
			options.condition = [&"alpha", &"beta"][rng.randi_range(0, 1)]
			options.timeout = rng.randi_range(1, 16) * 0.5
		plan.enqueue(rng.randi_range(0, actors - 1), &"Act", rng.randi_range(1, 12) * 0.25, options)
	for i: int in range(rng.randi_range(0, 3)):
		var pair: Array[int] = [rng.randi_range(0, count - 1), rng.randi_range(0, count - 1)]
		plan.synchronize(pair)
	for i: int in range(rng.randi_range(0, 3)):
		plan.add_dependency(rng.randi_range(0, count - 1), rng.randi_range(0, count - 1))
	var interventions: Array = []
	for i: int in range(rng.randi_range(0, 4)):
		interventions.append([rng.randi_range(0, 10) * 2.0, rng.randi_range(0, 3), rng.randi_range(0, count - 1)])
	interventions.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return interventions


func _fuzz_started(id: int) -> void:
	var order := _fz_plan.orders[id]
	if _fz_busy.has(order.actor):
		_fz_violations.append("actor %d runs #%d and #%d" % [order.actor, _fz_busy[order.actor], id])
	_fz_busy[order.actor] = id
	if _fz_plan.elapsed < order.delay:
		_fz_violations.append("#%d started before its delay" % id)
	for dependency: int in order.dependencies:
		if _fz_plan.orders[dependency].state != State.DONE:
			_fz_violations.append("#%d started before prerequisite #%d" % [id, dependency])
	for other: Order in _fz_plan.orders:
		if other.actor == order.actor and other.id < id and other.pending():
			_fz_violations.append("#%d overtook #%d in its queue" % [id, other.id])
		if order.sync_id >= 0 and other.sync_id == order.sync_id and other.since != order.since:
			_fz_violations.append("barrier %d split start" % order.sync_id)


func _fuzz_ended(id: int) -> void:
	var actor := _fz_plan.orders[id].actor
	if _fz_busy.get(actor, -1) == id:
		_fz_busy.erase(actor)


func _fuzz_run(seed_value: int, step: float) -> Array[String]:
	var plan := Plan.new()
	_fz_plan = plan
	_fz_busy.clear()
	plan.started.connect(_fuzz_started)
	plan.completed.connect(_fuzz_ended)
	plan.failed.connect(_fuzz_ended)
	plan.cancelled.connect(_fuzz_ended)
	var interventions := _build(plan, seed_value)
	var trace: Array[String] = []
	if not plan.execute():
		_fz_violations.append("seed %d: valid plan refused" % seed_value)
	var clock := 0.0
	var next := 0
	var frames := 0
	while plan.running and frames < 4000:
		while next < interventions.size() and interventions[next][0] <= clock:
			var item: Array = interventions[next]
			next += 1
			match item[1]:
				0:
					plan.set_condition(&"alpha", true)
				1:
					plan.set_condition(&"beta", true)
				2:
					plan.cancel(item[2])
				3:
					var frozen := plan.elapsed
					plan.paused = true
					plan.advance(100.0)
					if plan.running and plan.elapsed != frozen:
						_fz_violations.append("seed %d: pause advanced the clock" % seed_value)
					plan.paused = false
		plan.advance(step)
		clock += step
		frames += 1
	if plan.running:
		_fz_violations.append("seed %d: round did not finish (deadlock)" % seed_value)
	for order: Order in plan.orders:
		if order.pending():
			_fz_violations.append("seed %d: #%d left pending" % [seed_value, order.id])
		if order.state == State.DONE:
			for dependency: int in order.dependencies:
				if plan.orders[dependency].state != State.DONE:
					_fz_violations.append("seed %d: #%d done without #%d" % [seed_value, order.id, dependency])
		if order.state == State.CANCELLED and order.failure_reason.begins_with("Blocked by"):
			var linked := false
			for dependency: int in order.dependencies:
				linked = linked or plan.orders[dependency].state in [State.CANCELLED, State.FAILED]
			for other: Order in plan.orders:
				if order.sync_id >= 0 and other.sync_id == order.sync_id and other.id != order.id:
					linked = linked or other.state in [State.CANCELLED, State.FAILED]
			if not linked:
				_fz_violations.append("seed %d: #%d cancelled without a failed cause" % [seed_value, order.id])
	for event: Plan.Event in plan.events:
		trace.append("%d %d %.9f %s %d %s" % [event.sequence, event.round_id, event.time,
				event.kind, event.order_id, event.reason])
	_fz_plan = null
	return trace


func _fuzz() -> void:
	var divergent := 0
	var finished := 0
	var tally: Dictionary[String, int] = {}
	for seed_value: int in range(FUZZ_SEEDS):
		var reference := _fuzz_run(seed_value, FUZZ_STEPS[0])
		for line: String in reference:
			var kind := line.split(" ")[3]
			if line.contains("Condition timed out"):
				kind = "timeout"
			elif line.contains("Blocked by"):
				kind = "propagated"
			tally[kind] = tally.get(kind, 0) + 1
		for i: int in range(1, FUZZ_STEPS.size()):
			if _fuzz_run(seed_value, FUZZ_STEPS[i]) != reference:
				divergent += 1
				print("  divergent trace: seed %d step %.2f" % [seed_value, FUZZ_STEPS[i]])
		finished += 1
	print("  coverage: ", tally)
	for violation: String in _fz_violations.slice(0, 10):
		print("  violation: ", violation)
	check(_fz_violations.is_empty(), "Fuzz invariants over %d seeds x %d frame sizes (%d violations)"
			% [finished, FUZZ_STEPS.size(), _fz_violations.size()])
	check(divergent == 0, "Fuzz event traces identical across frame sizes 0.25/0.5/1/2 s")


# --- World-level determinism and lifecycle -------------------------------------

func _session_trace(step: float) -> String:
	var session := Session.new()
	var plan := session.plan
	var team: Array[int] = [1, 3]
	session.queue_action(team, "Move")
	plan.synchronize([0, 1])
	var join := Order.Options.new()
	join.dependencies = [0, 1]
	session.queue_action([0], "Observe", join)
	session.queue_move([2], Vector2(2, 4))
	session.queue_action([2], "Hold")
	session.queue_move([2], Vector2(-1, 4))
	plan.execute()
	var frames := 0
	while plan.running and frames < 10000:
		session.advance(step)
		frames += 1
	var result := str(session.positions)
	for event: Plan.Event in plan.events:
		result += "|%s %d %.6f" % [event.kind, event.order_id, event.time]
	return result


func _session_replay() -> void:
	var reference := _session_trace(1.0 / 64.0)
	check(_session_trace(0.25) == reference and _session_trace(10.0) == reference,
			"World plan with barrier, join and chained moves is frame-size independent")


func _lifecycle() -> void:
	var session := Session.new()
	session.queue_action([0, 1], "Move")
	session.plan.execute()
	session.advance(0.3)
	var session_ref: WeakRef = weakref(session)
	var plan_ref: WeakRef = weakref(session.plan)
	session = null
	check(session_ref.get_ref() == null and plan_ref.get_ref() == null,
			"Session and plan are freed without explicit disconnection")


# --- Findings --------------------------------------------------------------------

func _listener_run(step: float) -> float:
	var plan := Plan.new()
	var gate := Order.Options.new()
	gate.condition = &"c"
	var waiting := plan.enqueue(1, &"Gated", 1.0, gate)
	plan.enqueue(0, &"First", 1.0)
	var trigger := plan.enqueue(0, &"Trigger", 1.0)
	var on_start := func(id: int) -> void:
		if id == trigger:
			plan.set_condition(&"c", true)
	plan.started.connect(on_start)
	plan.execute()
	for i: int in range(200):
		if not plan.running:
			break
		plan.advance(step)
	plan.started.disconnect(on_start)
	return plan.orders[waiting].since


func _listener_condition() -> void:
	var starts: Array[float] = []
	for step: float in [0.25, 0.3, 10.0]:
		starts.append(_listener_run(step))
	check(starts == [1.0, 1.0, 1.0],
			"F-01 condition set by a started listener at t=1.0 releases the gated order at %s for steps 0.25/0.3/10"
			% str(starts))


func _world_failure_run(step: float) -> Array[float]:
	var session := Session.new()
	session.queue_move([0], Vector2(2, 4))
	var path := session.routes[0].points
	var plan := session.plan
	var original := plan.execution_check
	plan.execution_check = func(order: Order) -> String:
		return "Dynamic blocker" if plan.elapsed >= 0.5 else original.call(order)
	plan.execute()
	for i: int in range(100):
		if not plan.running:
			break
		session.advance(step)
	plan.execution_check = Callable()
	var failed_at := plan.orders[0].finished_at
	var expected := MoveRoute.new(path).remaining(failed_at)[0]
	return [failed_at, session.positions[0].distance_to(expected)]


func _world_failure_position() -> void:
	var report := PackedStringArray()
	var stale := false
	for step: float in [0.1, 0.25, 1.0]:
		var result := _world_failure_run(step)
		report.append("step %.2f fails at %.2f s, %.3f u from the failure-time position" % [step, result[0], result[1]])
		stale = stale or result[1] > 0.001 or result[0] != 0.5
	check(not stale, "F-02 " + " / ".join(report))


func _barrier_timeout() -> void:
	var plan := Plan.new()
	var gate := Order.Options.new()
	gate.condition = &"go"
	gate.timeout = 2.0
	var a := plan.enqueue(0, &"Gated", 1.0, gate)
	var late := Order.Options.new()
	late.delay = 4.0
	var b := plan.enqueue(1, &"Delayed peer", 1.0, late)
	plan.synchronize([a, b])
	plan.execute()
	plan.advance(3.0)
	plan.set_condition(&"go", true)
	plan.advance(5.0)
	check(plan.orders[a].state == State.DONE and plan.orders[a].since == 4 and plan.orders[b].since == 4,
			"F-03 signal sent at 3 s, barrier ready at 4 s, gated member %s at %.1f s (%s)" % [
			State.keys()[plan.orders[a].state], plan.orders[a].finished_at, plan.orders[a].failure_reason])


func _condition_restart() -> void:
	var plan := Plan.new()
	var gate := Order.Options.new()
	gate.condition = &"c"
	gate.timeout = 2.0
	var a := plan.enqueue(0, &"Gated", 1.0, gate)
	var late := Order.Options.new()
	late.delay = 9.0
	var b := plan.enqueue(1, &"Peer", 1.0, late)
	plan.synchronize([a, b])
	plan.execute()
	for second: int in range(8):
		plan.set_condition(&"c", second % 2 == 0)
		plan.advance(1.0)
	# D-1 deliberately keeps this group waiting until t=9. Once eligible, a
	# second gate holds the group while c changes false/true/false.
	check(plan.orders[a].condition_since == -1 and plan.orders[a].state == State.WAITING,
			"F-04 no timeout before peer delay")
	plan.paused = true
	check(plan.edit_timing(b, 9, &"peer"), "F-04 add a second condition before eligibility")
	plan.paused = false
	plan.advance(1)
	plan.set_condition(&"c", true)
	plan.advance(1)
	plan.set_condition(&"c", false)
	plan.advance(1)
	check(plan.orders[a].state == State.FAILED and plan.orders[a].finished_at == 11
			and plan.orders[b].state == State.CANCELLED, "F-04 toggling c cannot extend the deadline")


func _listener_snapshot() -> void:
	var plan := Plan.new()
	var root := plan.add_order(0, "Root", 0, 2)
	var child := plan.add_order(1, "Child", 0, 1, root)
	var seen: Array[int] = []
	var on_failed := func(_id: int) -> void:
		seen.append(plan.orders[child].state)
	plan.failed.connect(on_failed)
	plan.execute()
	plan.advance(0.5)
	plan.fail(root, "Blocked")
	plan.failed.disconnect(on_failed)
	check(seen == [State.CANCELLED], "F-05 failed listener sees the committed cancellation")


func _replan_while_paused() -> void:
	var plan := Plan.new()
	var a := plan.add_order(0, "A", 0, 5)
	var b := plan.add_order(1, "B", 0, 5)
	plan.execute()
	plan.advance(1.0)
	plan.paused = true
	var c := plan.enqueue(2, &"New", 1.0)
	var d := plan.enqueue(3, &"Peer", 1.0)
	check(c == 2 and d == 3 and plan.add_dependency(c, a) and plan.synchronize([c, d])
			and not plan.add_dependency(b, a) and not plan.synchronize([a, b]),
			"F-06 edit waiting orders and protect active orders")
	plan.paused = false
	plan.advance(10)
	check(plan.orders[c].since == 5 and plan.orders[d].since == 5, "F-06 resume the same clock")


func _suffix_cancellation() -> void:
	var plan := Plan.new()
	var observe := plan.add_order(0, "Observe", 0, 1)
	var hold := plan.add_order(0, "Hold", 0, 1)
	var later := plan.add_order(0, "Observe", 0, 1)
	plan.execute()
	plan.advance(0.5)
	plan.cancel(observe)
	check(plan.orders[hold].state == State.CANCELLED and plan.orders[later].state == State.CANCELLED
			and plan.orders[later].cause_id == observe,
			"F-07 approved policy, cancelling an active Observe also cancels the actor's later Hold and Observe")


func _fifo_edges() -> void:
	var plan := Plan.new()
	var first := plan.add_order(0, "A", 0, 1)
	var implicit := plan.add_order(0, "B", 0, 1)
	var options := Order.Options.new()
	options.dependencies = [implicit]
	var explicit := plan.enqueue(0, &"C", 1.0, options)
	check(plan.orders[implicit].predecessor == first and plan.orders[implicit].explicit_dependencies.is_empty()
			and plan.orders[explicit].predecessor == implicit
			and plan.orders[explicit].explicit_dependencies == [implicit],
			"F-08 an explicit edge survives even when it duplicates FIFO")


func _skipped_move_target() -> void:
	var session := Session.new()
	session.queue_action([0], "Move")
	session.plan.execute()
	session.advance(10.0)
	var team: Array[int] = [0, 1]
	session.queue_action(team, "Observe")
	var result := session.queue_action(team, "Move")
	var last := session.plan.orders[session.plan.queue_for(0)[-1]].action
	check(result.is_empty() and last == &"Observe" and session.last_submission.get(0) == -1
			and session.skipped(0) and session.last_submission[1] == session.plan.queue_for(1)[-1],
			"F-09 skipped move has no link target despite a previous Observe")


# --- Performance -----------------------------------------------------------------

func _performance() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var plan := Plan.new()
	var start := Time.get_ticks_usec()
	for i: int in range(1024):
		var options := Order.Options.new()
		if i > 64 and rng.randf() < 0.3:
			options.dependencies.append(rng.randi_range(0, i - 1))
		plan.enqueue(i % 64, &"Act", rng.randi_range(1, 8) * 0.25, options)
	var enqueue_us := Time.get_ticks_usec() - start
	start = Time.get_ticks_usec()
	plan.add_dependency(1023, 0)
	var edit_us := Time.get_ticks_usec() - start
	start = Time.get_ticks_usec()
	plan.execute()
	var go_us := Time.get_ticks_usec() - start
	var worst := 0
	var total := 0
	var frames := 0
	while plan.running and frames < 100000:
		var frame := Time.get_ticks_usec()
		plan.advance(1.0 / 60.0)
		var spent := Time.get_ticks_usec() - frame
		worst = maxi(worst, spent)
		total += spent
		frames += 1
	print("PERF 64 actors x 16 orders: enqueue %.1f ms total, add_dependency %.2f ms, GO %.2f ms, %d frames, advance avg %.3f ms, max %.3f ms"
			% [enqueue_us / 1000.0, edit_us / 1000.0, go_us / 1000.0, frames, total / 1000.0 / frames, worst / 1000.0])
	check(not plan.running, "Large randomized plan drains")
	plan.clear()
	for i: int in range(1000):
		plan.add_order(0, "Chain", 0, 1)
	start = Time.get_ticks_usec()
	plan.cancel(0)
	print("PERF cancel head of a 1000-order queue: %.2f ms" % ((Time.get_ticks_usec() - start) / 1000.0))
	var session := Session.new()
	start = Time.get_ticks_usec()
	var team: Array[int] = [0, 1, 2, 3]
	for target: Vector2 in [Vector2(0, 4), Vector2(-5, -3), Vector2(5.5, 0), Vector2(0, -3.5)]:
		session.queue_move(team, target)
		session.queue_action(team, "Observe")
	var plan_us := Time.get_ticks_usec() - start
	session.plan.execute()
	worst = 0
	frames = 0
	while session.plan.running and frames < 100000:
		var frame := Time.get_ticks_usec()
		session.advance(1.0 / 60.0)
		worst = maxi(worst, Time.get_ticks_usec() - frame)
		frames += 1
	print("PERF lab session 4 agents x 4 group moves: planning %.2f ms, %d frames, advance max %.3f ms"
			% [plan_us / 1000.0, frames, worst / 1000.0])
