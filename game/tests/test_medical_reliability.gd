extends "res://tests/test_evacuation.gd"
const NEAR := Vector2(-3, 3.5)
const FAR := Vector2(4.5, 3.5)


func _initialize() -> void:
	_exits()
	_attempts()
	_cancel_attempt()
	_valid_edits()
	for action: StringName in Care.ACTIONS:
		_reorder(action)
	print("Medical reliability: %d failures" % failures)
	quit(1 if failures else 0)


func _escort(s: Session, live: bool, expected: Vector2, label: String) -> void:
	var count := s.plan.orders.size()
	var ledger := s._medical.reservations
	var preview := s.care_conflict([0], Care.ESCORT, 1, live)
	check(s.plan.orders.size() == count and s._medical.reservations == ledger and s._targets.is_empty(),
			"Read-only preview")
	var result := s.care([0], Care.ESCORT, 1, live)
	var order := s.pending_contact(1)
	var goal := s.routes[order.id].points[-1] if order else Vector2.INF
	print("CU6C-01 ", label, " preview=[", preview, "] submit=[", result, "] goal=", goal)
	check(preview == result and result.is_empty() == expected.is_finite() and goal == expected,
			"CU6C-01 " + label)


func _exits() -> void:
	var s := _assisted()
	check(s.live_move([1], NEAR).is_empty(), "Occupy preferred exit")
	s.advance(1)
	_escort(s, true, FAR, "occupied")
	s.advance(4)
	check(s.contacts()[0].at_exit and s.committed_position(0) == FAR, "CU6C-01 arrival at alternative")
	s = _assisted()
	s.pause_mission()
	check(s.queue_move([1], NEAR).is_empty(), "Reserve preferred exit")
	_escort(s, false, FAR, "reserved")
	s = _assisted()
	check(s.live_move([1], NEAR).is_empty() and s.live_move([3], FAR).is_empty(), "Reserve both exits")
	_escort(s, true, Vector2.INF, "both reserved")
	check(s.plan.cancel(s.plan.first_pending(1)), "Release preferred exit")
	_escort(s, true, NEAR, "cancelled reservation")
	s = _assisted()
	s.pause_mission()
	check(s.interact([0], House.CLOSE, 0, false).is_empty(), "Reserve closure")
	_escort(s, false, Vector2.INF, "pending Close")
	s.go()
	s.advance(1)
	check(not s.house.is_open(0), "D1 closed")
	_escort(s, true, Vector2.INF, "unreachable")
	s = _assisted()
	s._people[1].position = NEAR
	_escort(s, true, NEAR, "unobserved position")
	s = _assisted()
	s._people[1].position = NEAR
	check(s.face([1], NEAR, true).is_empty(), "Observe occupied exit")
	s.advance(1)
	check(s.contacts().size() == 2 and s.contacts()[1].visible, "Public occupant")
	_escort(s, true, FAR, "visible contact")
	s = _assisted()
	# D1 will close, so only the longer route inside the garage remains valid.
	s._layout.floors[0].exits = [Rect2(-5, 0.5, 1, 1), Rect2(-5, -4.5, 1, 1)]
	s.pause_mission()
	check(s.interact([0], House.CLOSE, 0, false).is_empty(), "Reserve the short path")
	_escort(s, false, Vector2(-4.5, -4), "route conflict")


func _attempts() -> void:
	var traces := []
	for start: float in [105.0, 104.6, 100.0]:
		var s := _garage()
		s.advance(start - s.clock.elapsed)
		check(s.communicate([0], 1, true).is_empty(), "Talk with stale assessment")
		var order := s.plan.orders[-1]
		var trace := []
		for delta: float in [0.0, 0.5, 0.69]:
			s.advance(delta)
			var item := s.contacts()[0]
			trace.append([item.reaction, item.condition, order.state, order.duration, order.failure_reason,
					s.talk_conflict([0], 1, true)])
			if delta == 0.5:
				print("CU6C-02 start=", start, " mid=", item.reaction, " state=", Npc.State.keys()[s._people[0].state])
			if s.clock.tick >= 1050:
				check(s._people[0].state != Npc.State.COMMUNICATING, "CU6C-02 terminal cannot communicate")
			check(item.reaction.is_empty() and item.condition == "Injured" and order.state == State.ACTIVE,
					"CU6C-02 no synthetic response")
		traces.append(trace)
		s.advance(0.01)
		check(is_equal_approx(order.finished_at - order.since, 1.2) and s.pending_contact(1) == null,
				"CU6C-02 equal duration and release")
		if start == 100:
			check(order.state == State.DONE and s.contacts()[0].reaction == "Resolved", "Real answer")
		else:
			check(order.failure_reason == "No reply" and s.contacts()[0].condition == "Injured"
					and s._people[0].conversations == 0, "No reply without reassessment")
	check(traces[0] == traces[1] and traces[1] == traces[2], "CU6C-02 equivalent pending reports")


func _reorder(action: StringName) -> void:
	var s := _garage() if action in [Care.ASSESS, Care.ASSIST] else _assisted()
	if action == Care.EVACUATE:
		check(s.care([0], Care.ESCORT, 1, true).is_empty(), "Reach exit")
		s.advance(3)
	s.pause_mission()
	check(s.queue_action([1], "Hold").is_empty(), "Independent lane")
	var options := Session.Order.Options.new()
	options.dependencies = [s.plan.orders.size() - 1]
	check(s.care([0], action, 1, false, options).is_empty(), "Draft " + action)
	check(s.queue_move([0], Vector2(-4.5, 1)).is_empty(), "Move after " + action)
	if action == Care.ASSIST:
		check(s.go(), "Enter waiting state")
		s.pause_mission()
	var orders := s.plan.orders.duplicate()
	var events := s.plan.events.duplicate()
	var queue := s.plan.queue_for(0)
	var routes := s.routes.duplicate()
	var ledger := s._medical.reservations
	var revision := s.plan.revision
	var moved := s.plan.move_order(orders[-1].id, 0)
	print("CU6C-03 ", action, " accepted=", moved, " queue=", s.plan.queue_for(0))
	check(not moved and s.plan.queue_for(0) == queue and orders == s.plan.orders and events == s.plan.events
			and s.plan.revision == revision and s.routes == routes and ledger == s._medical.reservations
			and s.pending_contact(1).explicit_dependencies == options.dependencies
			and (action != Care.EVACUATE or ledger.transfer == orders[-2].id), "CU6C-03 atomic " + action)


func _valid_edits() -> void:
	for private_point: Vector2 in [Vector2(-4.5, -2), Vector2(-4, -4)]:
		var s := _garage()
		s.pause_mission()
		check(s.care([0], Care.ASSIST, 1, false).is_empty()
				and s.queue_move([0], Vector2(-4.5, -1.5)).is_empty(), "Nearby draft")
		# Different unsampled positions must not affect planning.
		s._people[0].position = private_point
		check(s.plan.move_order(5, 0) and s.plan.queue_for(0) == [5, 4], "Valid public reordering")
		check(not s.retarget_move(5, Vector2(-4.5, 1)) and s.routes[5].points[-1] == Vector2(-4.5, -1.5),
				"CU6C-03 invalid retarget retains previous route")
		if private_point == Vector2(-4.5, -2):
			s.go()
			s.advance(4)
			check(s.contacts()[0].assisted, "Reordered assistance completes")


func _cancel_attempt() -> void:
	var s := _garage()
	check(s.live_action([0], &"Observe").is_empty(), "Identify before a private deadline")
	s.advance(101)
	check(s.contacts()[0].role == "Civilian" and s.contacts()[0].reaction.is_empty(), "No private reaction")
	check(s.communicate([0], 1, true).is_empty(), "Start unanswered attempt")
	s.advance(0.5)
	s.pause_mission()
	var order := s.pending_contact(1)
	s.advance(2)
	check(order.state == State.ACTIVE and order.failure_reason.is_empty() and s.plan.cancel(order.id)
			and s.pending_contact(1) == null and s.contacts()[0].condition == "Injured"
			and s.contacts()[0].reaction.is_empty(), "CU6C-02 cancellation does not produce a reply")
	s.reset()
	check(s.contacts().is_empty() and s.plan.events.is_empty() and s.pending_contact(1) == null,
			"Reset after cancellation")
