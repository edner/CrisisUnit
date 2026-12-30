extends "res://tests/test_assistance.gd"


func _initialize() -> void:
	_cancel_escort()
	_handoff()
	_two_people()
	var reference := _evacuation(10)
	for step: float in [0.007, 1.0 / 60, 0.017, 0.23, 0.5, 1.0, 2.0]:
		check(_evacuation(step) == reference, "Matching care trace at %s" % step)
	print("Assistance and evacuation replay: 8 steps")
	print("Evacuation: %d failures" % failures)
	quit(1 if failures else 0)


func _assisted(step := 5.0) -> Session:
	var s := _garage(step)
	check(s.crisis.support.request(5) and s.crisis.line.contact(), "Request help and call")
	check(s.care([0], Care.ASSIST, 1, true).is_empty(), "Assist in Live")
	_advance_by(s, 3, step)
	check(s.contacts()[0].assisted and not s.contacts()[0].at_exit, "Assist commits independently")
	check(not s.care([0], Care.EVACUATE, 1, true).is_empty(), "No evacuation before escort")
	return s


func _cancel_escort() -> void:
	var s := _assisted()
	s.pause_mission()
	check(s.care([0], Care.ESCORT, 1, false).is_empty(), "Plan escort")
	check(not s.retarget_move(5, Vector2(-2, 1)), "No retarget outside handoff")
	s.go()
	s.advance(0.35)
	var point := s.committed_position(0)
	s.pause_mission()
	s.advance(20)
	check(s._people[0].position == point and s.committed_position(0) == point, "Pause freezes shared route")
	check(s.plan.cancel(5) and not s.contacts()[0].at_exit and s.pending_contact(1) == null
			and s.routes.is_empty(), "Cancelled escort releases route and target")
	s.resume_mission()
	check(s.care([0], Care.ESCORT, 1, true).is_empty(), "Resume from interruption")
	s.advance(3)
	check(s.contacts()[0].at_exit, "Arrival after retry")


func _handoff() -> void:
	var s := _assisted()
	check(s.care([0], Care.ESCORT, 1, true).is_empty(), "Escort")
	s.advance(1.8)
	check(s.contacts()[0].at_exit and not s.care([0], Care.EVACUATE, 1, true).is_empty(),
			"Arrival alone does not allow handoff")
	s.advance(1)
	check(s.care([0], Care.EVACUATE, 1, true).is_empty(), "Assign team")
	s.advance(1)
	s.pause_mission()
	s.advance(5)
	check(s.crisis.support.report().status == "Assigned" and not s.contacts()[0].evacuated, "Frozen assignment")
	check(s.plan.cancel(6) and s.crisis.support.available() and s.contacts()[0].at_exit, "Release assignment")
	s.resume_mission()
	check(s.care([0], Care.EVACUATE, 1, true).is_empty(), "Retry")
	s.reset()
	check(s.clock.tick == 0 and s.pending_contact(1) == null and s.plan.events.is_empty()
			and s.plan.orders.is_empty() and s.routes.is_empty() and s.contacts().is_empty()
			and s.crisis.support.report().history.is_empty() and s.crisis.line.report().history.is_empty()
			and s._medical.reservations.transfer < 0 and not s._people[0].care.busy(), "Reset during transfer")


func _evacuation(step: float) -> Array:
	var s := _assisted(step)
	var trace := [s.contacts()[0].condition, s.crisis.support.report().status]
	check(s.care([0], Care.ESCORT, 1, true).is_empty(), "Live escort")
	_advance_by(s, 0.45, step)
	trace.append(s.committed_position(0))
	_advance_by(s, 2.55, step)
	check(s.contacts()[0].at_exit and not s.contacts()[0].evacuated, "At exit only")
	s.pause_mission()
	check(s.care([0], Care.EVACUATE, 1, false).is_empty(), "Draft handoff")
	check(s.plan.edit_timing(6, 0.5, &"") and s.go(), "Delay preserved")
	_advance_by(s, 3, step)
	check(s.contacts()[0].evacuated and not s.contacts()[0].visible and s.crisis.support.report().status == "Completed",
			"Confirmed evacuation")
	check(not s.care([0], Care.EVACUATE, 1, true).is_empty() and not s.crisis.support.request(), "No duplicate effects")
	_advance_by(s, 110, step)
	check(not s.contacts()[0].visible and s.contacts()[0].condition == "Stabilized", "No reacquisition after handoff")
	trace.append_array([_public(s.contacts()), s.crisis.support.report().history, s.crisis.line.report().history,
			s._people[0].care.evacuation, s._people[1].care.health.condition, s.clock.tick])
	for event: Session.Plan.Event in s.plan.events:
		trace.append([event.kind, event.order_id, event.round_id, snappedf(event.time, 0.000001), event.reason])
	return trace


func _two_people() -> void:
	var s := _garage()
	s.crisis.support.request(1)
	s.approach([3], 2, true)
	s.advance(1)
	s.interact([3], House.OPEN, 2, true)
	s.advance(1)
	s.live_move([3], Vector2(4.5, -1.5))
	s.advance(1)
	check(s.care([3], Care.ASSESS, 2, true).is_empty(), "Local assessment on D3")
	s.advance(1)
	for action: StringName in [Care.ASSIST, Care.ESCORT]:
		check(s.care([0], action, 1, true).is_empty() and s.care([3], action, 2, true).is_empty(),
				"Concurrent " + action)
		s.advance(3)
	check(s.contacts()[0].at_exit and s.contacts()[1].at_exit, "Independent arrivals")
	s.pause_mission()
	check(s.care([0], Care.EVACUATE, 1, false).is_empty() and not s.care([3], Care.EVACUATE, 2, false).is_empty(),
			"Single team even before GO")
	check(s.plan.remove_order(s.plan.orders.size() - 1) and s.care([3], Care.EVACUATE, 2, false).is_empty(),
			"Removal releases support claim")
	s.go()
	s.advance(2)
	check(s.contacts()[1].evacuated and not s.contacts()[0].evacuated, "Only assigned contact leaves")
	check(s.care([0], Care.EVACUATE, 1, true).is_empty(), "Reuse available team")
	s.advance(2)
	check(s.contacts()[0].evacuated and s.crisis.support.report().history.size() == 7, "One dispatch, two handoffs")
