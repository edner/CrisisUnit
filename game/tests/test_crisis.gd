extends "res://tests/test_contacts.gd"
## Mission replay exercises the real scheduler and the detached public projections.
const Line = Session.Crisis.Negotiation
const Phase = Line.Phase
const Choice = Line.Approach


func _initialize() -> void:
	_guards()
	_local_parallel()
	_idle()
	_rounds()
	_privacy_and_memory()
	_responses()
	_replays()
	print("Crisis: %d failures" % failures)
	quit(1 if failures else 0)


func _guards() -> void:
	var n := Npc.new(Vector2.ZERO, true, true)
	check(not n.complete() and not n.interrupt() and not n.settle(), "No effects before contact")
	check(not n.receive(Npc.Stimulus.OFFER) and n.trust == 1, "An unheard offer cannot change trust")
	check(n.begin() and not n.begin() and not n.walk(Vector2.ONE, false), "Local contact owns its state")
	check(n.interrupt() and n.state == Npc.State.UNAWARE and n.conversations == 0, "Restore original state")
	check(n.begin() and n.complete() and not n.complete() and n.conversations == 1, "No duplicate completion")
	check(n.begin() and n.complete() and n.state == Npc.State.RESOLVED, "Legacy second Talk")
	check(not n.begin() and not n.interrupt() and not n.complete() and not n.walk(Vector2.ONE, true)
			and n.conversations == 2, "Terminal state cannot reopen")
	var s := Session.new()
	s.communicate([2], 1, false)
	check(s.plan.cancel(0) and s.talk_conflict([3], 1, true).is_empty(), "Cancelled draft releases reservation")


func _local_parallel() -> void:
	var s := Session.new()
	s.go()
	s.advance(15.1)
	var line := s.crisis.line
	var position := s.contacts()[0].position
	check(line.contact() and s.communicate([3], 1, true).is_empty(), "A separate local Talk during the call")
	s.advance(1)
	check(s.contacts()[0].position == position and s.contacts()[0].reaction == "Talking"
			and line.report().phase == Phase.OPEN, "Local Talk holds the walker only")
	s.plan.cancel(0)
	s.advance(0.2)
	check(s.contacts()[0].position != position and s._people[2].conversations == 0, "Resume after interruption")
	check(s.communicate([3], 1, true).is_empty() and line.send(Choice.DIALOGUE), "Concurrent intents")
	s.advance(3)
	check(s._people[2].conversations == 1 and s.contacts()[0].reaction == "Resolved"
			and line.report().events.count(&"accepted") == 1, "Each channel commits exactly once")


func _idle() -> void:
	var s := Session.new()
	var l := s.crisis.line
	s.advance(8)
	check(s.clock.elapsed == 0 and not l.contact(), "Initial planning is frozen")
	check(s.go() and not s.plan.running and not s.go(), "GO without a dummy order or round")
	s.advance(0.035)
	check(l.contact() and not l.contact() and not l.send(0), "Exclusive call")
	s.advance(1.0)
	check(l.report().phase == Phase.CALLING, "A fractional tick never shortens the call")
	s.advance(0.065)
	check(l.report().phase == Phase.OPEN and not l.send(99) and not l.send(-1), "Validate approach")
	check(l.send(Choice.DIALOGUE) and not l.send(Choice.ASSISTANCE), "Only one reply in flight")
	s.advance(0.8)
	s.pause_mission()
	var before := l.report()
	s.advance(50)
	check(s.clock.paused and s.clock.elapsed == before.mission_time and not l.interrupt()
			and l.report().history == before.history and not s.live_action([1], &"Hold").is_empty(),
			"Planning freezes idle contact and blocks live submission")
	s.resume_mission()
	s.advance(1.2)
	check(l.report().events.count(&"accepted") == 1 and s.clock.tick == 31 and s.plan.events.is_empty(),
			"Resume delivers exactly one response with no operator activity")
	l.send(Choice.INFORMATION)
	s.advance(1.5)
	check(l.interrupt() and not l.interrupt(), "Only one interruption")
	s.advance(3)
	check(l.report().statement.is_empty() and l.contact(), "An interrupted question cannot publish later")
	s.advance(1)
	check(l.send(Choice.INFORMATION), "Reconnect retains the previous exchange")
	s.advance(2)
	check(l.report().events.count(&"statement") == 1, "Statement once")
	s.advance(30)
	check(l.report().phase == Phase.LOST and l.contact(), "An idle line can expire and reconnect")


func _rounds() -> void:
	var s := Session.new()
	var p := s.plan
	s.go()
	s.advance(0.037)
	s.live_action([0], &"Hold")
	s.advance(4)
	check(not p.running and p.elapsed == p.orders[0].duration and is_equal_approx(s.clock.elapsed, 4.037),
			"End-of-frame tail counted once after round")
	s.pause_mission()
	s.queue_move([0], Vector2(-4, -3))
	s.queue_move([1], Vector2(2, -3))
	check(p.synchronize([1, 2]) and s.go() and p.elapsed == 0 and p.round_id == 2, "New origin")
	var l := s.crisis.line
	l.contact()
	s.advance(1.1)
	check(p.orders[1].since == p.orders[2].since and p.running and s.positions[0] != Board.SPAWNS[0]
			and l.send(Choice.DIALOGUE), "Independent external line during synchronized movement")
	s.pause_mission()
	var frozen := s.positions.duplicate()
	s.advance(20)
	check(p.elapsed == 1.1 and s.positions == frozen and l.report().phase == Phase.WAITING, "Full pause")
	s.resume_mission()
	s.advance(3)
	check(p.orders[1].state == State.DONE and p.orders[2].state == State.DONE
			and is_equal_approx(s.clock.elapsed, 8.137) and l.report().events.count(&"accepted") == 1,
			"Dialogue crosses the last order without losing time")
	s.reset()
	s.live_action([1], &"Hold")
	p.completed.connect(func(_id: int) -> void: s.reset(), CONNECT_ONE_SHOT)
	s.advance(100)
	check(s.clock.elapsed == 0 and not s.clock.active and p.events.is_empty(), "Listener reset discards the tail")


func _privacy_and_memory() -> void:
	var s := Session.new()
	s.go()
	var l := s.crisis.line
	l.contact()
	s.advance(1)
	var report := l.report()
	for field: String in ["seed", "stability", "position", "trust", "agitation", "openness", "due", "guarded", "caller"]:
		check(not field in report, "Private field omitted: " + field)
	report.events.clear()
	report.history.append("forged")
	check(l.report().events.size() == 2 and not l.report().history.has("forged"), "Detached dialogue log")
	l.send(Choice.DIALOGUE)
	s.advance(2)
	l.send(Choice.INFORMATION)
	s.advance(2)
	check(not l.report().statement.is_empty() and s.contacts().size() == 1 and s.contacts()[0].role.is_empty(),
			"Claims cannot identify or discover a map contact")
	s.live_action([2], &"Observe")
	s.advance(11)
	var moving := s.contacts()[0]
	check(moving.visible and moving.position != Vector2(3, 2) and moving.role == "Civilian", "Autonomous walk")
	s.advance(1.1)
	var ghost := s.contacts()[0]
	s.advance(1.2)
	check(not ghost.visible and ghost.position != s._people[2].position and ghost.position == s.contacts()[0].position
			and ghost.mission_at == s.contacts()[0].mission_at and ghost.mission_at < 17, "Hidden movement freezes memory")
	s.advance(6)
	check(s.contacts()[0].id == ghost.id and s.contacts()[0].visible and s.contacts()[0].role == "Civilian",
			"Identity and knowledge survive reacquisition")
	s.reset()
	check(not s.clock.started and s.clock.tick == 0 and s.crisis.line.report().events.is_empty()
			and s.contacts()[0].position == Vector2(3, 2) and s.contacts()[0].role.is_empty()
			and s.plan.orders.is_empty() and s.plan.events.is_empty(), "Full reset")


func _responses() -> void:
	var s := Session.new()
	s.go()
	var l := s.crisis.line
	l.contact()
	s.advance(1)
	for i: int in range(8):
		if l.report().phase == Phase.LOST:
			l.contact()
			s.advance(1)
		l.send(Choice.AGREEMENT)
		s.advance(2)
	check(l.report().events.has(&"lost") and l.report().events.has(&"refused")
			and not l.report().events.has(&"agreed"), "Repeating a request cannot force a resolution")
	s.reset()
	s.go()
	l = s.crisis.line
	l.contact()
	s.advance(1)
	for choice: int in [Choice.DIALOGUE, Choice.ASSISTANCE, Choice.ASSISTANCE]:
		l.send(choice)
		s.advance(2)
	check(l.report().events.count(&"partial") == 1 and not l.report().commitment.is_empty(),
			"A repeated offer cannot renew the commitment")


func _replays() -> void:
	var outcomes := []
	for value: int in range(16):
		var s := Session.new(value)
		var expected := _trace(s, 30.0)
		outcomes.append(s.crisis.line.report().phase)
		for step: float in [0.016, 0.03, 0.25, 0.71, 2.0]:
			s.reset()
			check(_trace(s, step) == expected, "Replay seed %d at step %s" % [value, step])
	check(outcomes.has(Phase.AGREED) and outcomes.count(Phase.AGREED) < outcomes.size(), "Different outcomes")
	print("Crisis replay: 16 seeds x 6 steps, agreed seeds ", outcomes.count(Phase.AGREED))


func _trace(s: Session, step: float) -> Array:
	var l := s.crisis.line
	s.go()
	_until(s, 0.037, step)
	s.live_move([0], Vector2(-4, -2))
	l.contact()
	var trace := []
	for index: int in range(4):
		_until(s, 1.1 + 2 * index, step)
		l.send(index)
	_until(s, 9.1, step)
	if l.report().phase == Phase.AGREED:
		check(not l.send(3) and not l.contact() and not l.interrupt(), "Terminal agreement")
	_until(s, 15.037, step)
	s.live_action([2], &"Observe")
	for target: float in [16.4, 17.2, 18.5, 23.9, 26.0]:
		_until(s, target, step)
		trace.append([_public(s.contacts()), s.contacts()[0].mission_at, s._people[2].position, s.clock.tick])
	for event: Session.Plan.Event in s.plan.events:
		trace.append([event.kind, event.time, event.order_id])
	var r := l.report()
	trace.append([r.phase, r.events, r.history, r.statement, r.commitment, r.estimate])
	return trace


func _until(s: Session, target: float, step: float) -> void:
	while target - s.clock.elapsed > 1.0e-10:
		s.advance(minf(step, target - s.clock.elapsed))
