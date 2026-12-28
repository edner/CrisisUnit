extends SceneTree
## Scene-independent ownership, transaction and clock contracts for CU-004L.
const Session = preload("res://scripts/world/lab_session.gd")
const Plan = preload("res://scripts/command_plan.gd")
const Edit = Plan.Edit
const State = Plan.State
const ControlState = Plan.ControlState
const LabMap = Session.LabMap
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _initialize() -> void:
	_redirect()
	_groups()
	_rejected_start()
	_protected_lanes()
	_planned_move()
	_gate_deadline()
	_dependent_move()
	_delivery()
	var reference := _replay(2.0)
	for step: float in [0.25, 0.5, 1.0, 0.03]:
		check(_replay(step) == reference, "Mixed live/plan trace at step %s" % step)
	print("Live commands: %d failures" % failures)
	quit(1 if failures else 0)


func _snapshot(session: Session) -> Array:
	var plan := session.plan
	var result := [plan.revision, plan.round_id, plan.elapsed, plan.running, plan.paused,
			plan.orders.duplicate(), plan.events.duplicate(), session.positions.duplicate(),
			session.routes.duplicate(), session.last_submission.duplicate()]
	for order: Plan.Order in plan.orders:
		result.append([order.state, order.since, order.finished_at, order.sync_id, order.condition_since,
				order.predecessor, order.explicit_dependencies.duplicate(), order.duration])
	for actor: int in range(4):
		result.append(plan.queue_for(actor))
	return result


func _redirect() -> void:
	var s := Session.new()
	var p := s.plan
	check(s.live_move([1], LabMap.pad(1)).is_empty(), "A2 begins a live move")
	var first := p.orders[0]
	check(first.state == State.ACTIVE and first.immediate and first.since == 0 and s.routes[0].points.size() > 2,
			"Immediate start and detour around the central block")
	s.advance(0.1)
	var at := s.positions[1]
	var before := _snapshot(s)
	for goal: Vector2 in [Vector2(-2, 0), LabMap.SPAWNS[0], Vector2(9, 9), Vector2.INF]:
		check(not s.live_move([1], goal).is_empty() and _snapshot(s) == before, "Reject invalid redirect atomically")
	check(not s.live_action([1], &"Hold").is_empty() and _snapshot(s) == before, "Only Move can redirect")
	var accepted := s.live_move([1], Vector2(-2, 4))
	check(accepted.is_empty() and p.revision == 2 and p.round_id == 1 and p.elapsed == 0.1,
			"Redirect continues the same round and clock")
	check(p.orders[0].state == State.CANCELLED and p.orders[0].finished_at == 0.1
			and p.orders[0].failure_reason.contains("Redirected") and p.queue_for(1) == [1],
			"Redirect retires precisely one order and retains history")
	check(first == p.orders[0] and first.state == State.CANCELLED, "Published active record ends on redirect")
	check(s.positions[1] == at and s.routes[1].points[0] == at and s.routes.size() == 1
			and p.orders[1].since == 0.1, "New route begins exactly at the moving position")
	s.advance(5)
	check(s.positions[1] == Vector2(-2, 4) and p.orders[1].state == State.DONE and not p.running,
			"Redirected agent reaches its new goal")


func _groups() -> void:
	var s := Session.new()
	var p := s.plan
	var team: Array[int] = [0, 1, 2, 3]
	check(s.live_move(team, Vector2(0, 4)).is_empty() and p.revision == 1, "Group commits once")
	s.advance(0.1)
	var before := _snapshot(s)
	check(not s.live_move(team, Vector2(-6.5, -4.5)).is_empty() and _snapshot(s) == before,
			"Too few slots preserve all in-flight commands")
	check(not s.live_move([0, 0], Vector2(1, 4)).is_empty() and _snapshot(s) == before, "Reject duplicate actors")
	check(not p.dispatch_live([Edit.insert(0, &"Move", 1), Edit.insert(2, &"Move", 0)])
			and _snapshot(s) == before, "Invalid final item cannot redirect the first")
	check(not p.dispatch_live([Edit.insert(0, &"Move", 1)]) and _snapshot(s) == before,
			"A missing staged route cannot displace a valid movement")
	check(s.live_move(team, Vector2(-3, -2)).is_empty() and p.revision == 2, "Redirect the whole team")
	var ends: Array[Vector2] = []
	for actor: int in team:
		var id := p.first_pending(actor)
		check(p.queue_for(actor) == [id] and p.orders[id].since == 0.1 and p.orders[id].state == State.ACTIVE,
				"One active command per member at the same time")
		var target := s.routes[id].points[-1]
		check(not ends.has(target) and s.routes[id].points[0] == s.positions[actor], "Distinct reserved endpoints")
		ends.append(target)
	s.advance(5)
	check(s.positions == ends and s.routes.is_empty() and not p.running, "Whole group arrives")


func _rejected_start() -> void:
	var s := Session.new()
	s.live_move([0], Vector2(-4, 4))
	s.advance(0.1)
	var before := _snapshot(s)
	s.plan.start_check = func(order: Plan.Order) -> String:
		return "Unavailable" if order.actor == 1 else ""
	check(not s.live_move([0, 1], Vector2(0, 4)).is_empty() and _snapshot(s) == before,
			"Last actor failing its start check preserves the whole group, including a redirect")


func _protected_lanes() -> void:
	var s := Session.new()
	var p := s.plan
	var opts := Plan.Order.Options.new()
	opts.condition = &"release"
	s.queue_action([0, 1], "Move", opts)
	check(p.synchronize([0, 1]), "Set up synchronized moves")
	s.queue_action([0], "Hold")
	var before := _snapshot(s)
	check(not s.live_action([2], &"Observe").is_empty() and _snapshot(s) == before,
			"An unused lane cannot start a pending plan")
	p.execute()
	s.advance(0.3)
	var route := s.routes[0]
	var wait := p.orders[0]
	check(p.control_state(0) == ControlState.SYNCHRONIZED, "Waiting barrier owns the lane")
	before = _snapshot(s)
	check(not s.live_move([2, 0], Vector2(0, 4)).is_empty() and _snapshot(s) == before,
			"Mixed group never issues a partial order")
	check(s.live_move([2], Vector2(0, 4)).is_empty() and s.live_action([3], &"Observe").is_empty(),
			"Free agents receive immediate commands during a plan")
	check(wait == p.orders[0] and wait.condition_since == 0 and s.routes[0] == route
			and p.orders[2].predecessor == 0, "Preserve the original gate clock, route and automatic edge")
	p.set_condition(&"release", true)
	s.advance(0.1)
	before = _snapshot(s)
	check(p.orders[0].since == 0.3 and p.orders[1].since == 0.3 and p.control_state(1) == ControlState.SYNCHRONIZED,
			"Shared start preserved through independent live submissions")
	check(not s.live_move([1], Vector2(1, 4)).is_empty() and _snapshot(s) == before,
			"No accidental redirect of an active synchronized Move")
	p.paused = true
	before = _snapshot(s)
	s.advance(20)
	check(not s.live_move([2], Vector2(-1, 4)).is_empty() and _snapshot(s) == before, "Pause locks all dispatch")
	p.paused = false
	s.advance(10)
	check(p.orders[2].since == p.orders[0].finished_at and p.orders[2].state == State.DONE
			and s.positions[0] == LabMap.pad(0) and s.positions[1] == LabMap.pad(1), "The original queue drains")


func _planned_move() -> void:
	var s := Session.new()
	var p := s.plan
	s.queue_move([0], Vector2(-4, 4))
	p.execute()
	s.advance(0.1)
	var before := _snapshot(s)
	check(p.control_state(0) == ControlState.COMMITTED and not s.live_move([0], Vector2(-3, 3)).is_empty()
			and _snapshot(s) == before, "Even a solitary planned Move requires explicit cancellation")
	check(not s.live_move([2], Vector2(-4, 4)).is_empty() and _snapshot(s) == before,
			"A free actor cannot take another lane's reserved destination")
	check(p.cancel(0) and p.control_state(0) == ControlState.AVAILABLE, "Explicit cancel releases the lane")
	var stopped := s.positions[0]
	check(s.live_move([0], Vector2(-3, 3)).is_empty() and s.routes[1].points[0] == stopped
			and p.round_id == 2 and p.orders[0].finished_at == 0.1, "Next live round keeps the interrupted position and history")


func _gate_deadline() -> void:
	var s := Session.new()
	var p := s.plan
	var gate := Plan.Order.Options.new()
	gate.condition = &"release"
	s.queue_action([0, 1], "Hold", gate)
	p.synchronize([0, 1])
	p.execute()
	s.advance(9.8)
	s.live_move([2], Vector2(0, 4))
	s.advance(0.1)
	s.live_move([2], Vector2(-1, 4))
	s.advance(0.2)
	check(p.orders[0].state == State.FAILED and p.orders[1].state == State.CANCELLED
			and p.orders[0].finished_at == 10 and p.orders[1].finished_at == 10
			and p.orders[3].state == State.ACTIVE, "Live starts and redirects preserve the exact barrier deadline")


func _dependent_move() -> void:
	var s := Session.new()
	var p := s.plan
	s.live_move([0], Vector2(-4, 4))
	p.paused = true
	s.queue_action([1], "Hold")
	check(p.add_dependency(1, 0), "Attach an explicit dependent during pause")
	p.paused = false
	var before := _snapshot(s)
	check(p.control_state(0) == ControlState.COMMITTED and not s.live_move([0], Vector2(-3, 3)).is_empty()
			and _snapshot(s) == before, "A live move with a dependent cannot be redirected")
	p.paused = true
	p.remove_dependency(1, 0)
	s.queue_action([0], "Observe")
	p.paused = false
	check(p.control_state(0) == ControlState.COMMITTED and not s.live_move([0], Vector2(-3, 3)).is_empty(),
			"A queued successor also protects its moving head")
	s.advance(5)
	check(p.orders[2].state == State.DONE, "Protected successor still executes")


func _delivery() -> void:
	var s := Session.new()
	var p := s.plan
	s.live_move([0], Vector2(-4, 4))
	var observe := func(id: int) -> void:
		check(id == 0 and p.orders[1].state == State.ACTIVE and p.orders[2].state == State.ACTIVE
				and s.routes.has(1) and s.routes.has(2) and not s.routes.has(0), "Listener sees the entire replacement")
		check(not s.live_action([3], &"Hold").is_empty(), "Listener cannot dispatch recursively")
	p.cancelled.connect(observe)
	s.live_move([0, 1], Vector2(-3, 4))
	p.cancelled.disconnect(observe)
	check(p.orders.size() == 3 and p.queue_for(0) == [1], "Nested request never leaks into a lane")
	var reset := func(_id: int) -> void: s.reset()
	p.started.connect(reset)
	s.live_action([2], &"Hold")
	p.started.disconnect(reset)
	check(p.orders.is_empty() and s.routes.is_empty() and s.last_submission.is_empty(), "Reset wins during dispatch")


func _replay(step: float) -> Array[String]:
	var s := Session.new()
	var p := s.plan
	s.queue_action([0], "Hold")
	s.queue_action([1], "Observe")
	p.synchronize([0, 1])
	p.execute()
	s.live_move([2], Vector2(0, 4))
	while p.running and not p.paused and p.elapsed < 0.2:
		s.advance(minf(step, 0.2 - p.elapsed))
	s.live_move([2], Vector2(-1, 4))
	p.paused = true
	s.advance(1)
	s.queue_action([1], "Hold")
	p.paused = false
	for frame: int in range(200):
		if not p.running:
			break
		s.advance(step)
	check(not p.running and p.orders[4].state == State.DONE and s.positions[2] == Vector2(-1, 4),
			"Mixed replay drains at %s" % step)
	var trace: Array[String] = []
	for event: Plan.Event in p.events:
		trace.append("%d %d %.6f %s %d %s" % [event.sequence, event.round_id, event.time,
				event.kind, event.order_id, event.reason])
	return trace
