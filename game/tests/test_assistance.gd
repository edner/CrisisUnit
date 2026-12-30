extends "res://tests/test_contacts.gd"
const Care = Session.Care
const House = Session.House


func _initialize() -> void:
	_memory()
	_interruption()
	_planning()
	_failure()
	_hidden_twins()
	_delayed()
	print("Assistance: %d failures" % failures)
	quit(1 if failures else 0)


func _advance_by(s: Session, duration: float, step: float) -> void:
	var until := s.clock.elapsed + duration
	while until - s.clock.elapsed > 0.0000001 and s.clock.active:
		s.advance(minf(step, until - s.clock.elapsed))


func _garage(step := 5.0) -> Session:
	var s := Session.new(5, true)
	check(s.approach([0], 0, false).is_empty() and s.interact([0], House.OPEN, 0, false).is_empty(), "Open D1")
	s.go()
	_advance_by(s, 2, step)
	check(s.contacts()[0].condition == "Unknown" and not s.care([0], Care.ASSESS, 1, true).is_empty(),
			"Visible but out of reach")
	check(s.live_move([0], Vector2(-4.5, -1)).is_empty(), "Move close")
	_advance_by(s, 1, step)
	check(not s.care([0], Care.ASSIST, 1, true).is_empty(), "No private preflight before assessment")
	check(s.care([0], Care.ASSESS, 1, true).is_empty(), "Assess")
	_advance_by(s, 1, step)
	check(s.contacts()[0].condition == "Injured" and is_equal_approx(s.contacts()[0].assessed_at, 4.0), "Observed locally")
	return s


func _memory() -> void:
	var s := _garage()
	var item := s.contacts()[0]
	item.condition = "Healthy"
	item.assisted = true
	check(s.contacts()[0].condition == "Injured" and not s.contacts()[0].assisted, "Detached report")
	s.face([0], Vector2(-4.5, 2), true)
	s.advance(1)
	var memory := s.contacts()[0]
	check(not memory.visible, "All sources lost")
	s._people[0].position = Vector2(-4.5, -2.5)
	s.advance(46)
	var ghost := s.contacts()[0]
	check(ghost.position == memory.position and ghost.condition == "Injured" and is_equal_approx(ghost.assessed_at, 4.0)
			and ghost.mission_at == memory.mission_at and not ghost.visible, "Private motion and decline frozen")
	check(not s.care([0], Care.ASSESS, 1, true).is_empty(), "No ghost interaction")
	s.live_move([0], Vector2(-4.5, -1.5))
	s.advance(1)
	check(s.contacts()[0].visible and s.contacts()[0].condition == "Injured", "Sight does not reassess")
	check(s.care([0], Care.ASSESS, 1, true).is_empty(), "Reassess")
	s.advance(1)
	check(s.contacts()[0].condition == "Critical", "Fresh condition on assessment only")


func _interruption() -> void:
	var s := _garage()
	var line := s.crisis.line
	check(s.crisis.support.request(2) and line.contact() and s.care([0], Care.ASSIST, 1, true).is_empty(),
			"Independent channels")
	s.advance(1)
	check(line.send(Session.Crisis.Negotiation.Approach.DIALOGUE), "Reply scheduled alongside assistance")
	check(not s.communicate([0], 1, true).is_empty(), "No live overwrite")
	s.pause_mission()
	s.advance(10)
	check(not s.crisis.support.available() and not s.contacts()[0].assisted and s.clock.elapsed == 5, "Freeze all")
	check(s.queue_action([2], "Hold").is_empty(), "Keep the round open while revising")
	check(s.plan.cancel(4) and s._people[0].care.assistance == Care.Assistance.NONE, "Roll back active work")
	check(s.pending_contact(1) == null and s.care([0], Care.ASSIST, 1, false).is_empty(), "Replan in pause")
	s.resume_mission()
	s.advance(2)
	check(line.report().events.count(&"accepted") == 1 and s.crisis.support.available()
			and not s.contacts()[0].assisted, "Neither response completes care")
	s.advance(1)
	check(s.contacts()[0].assisted and not s.contacts()[0].evacuated and s.pending_contact(1) == null,
			"Confirmed assistance alone")
	check(not s.care([0], Care.ASSIST, 1, true).is_empty(), "Cannot apply again")


func _planning() -> void:
	var s := _garage()
	s.pause_mission()
	check(s.care([0], Care.ASSIST, 1, false).is_empty(), "Draft care")
	check(not s.communicate([0], 1, false).is_empty() and not s.care([0], Care.ASSESS, 1, false).is_empty(),
			"Shared exclusive target")
	check(s.plan.remove_order(4) and s.pending_contact(1) == null, "Remove releases")
	s.queue_action([1], "Hold")
	var options := Session.Order.Options.new()
	options.dependencies = [5]
	check(s.care([0], Care.ASSIST, 1, false, options).is_empty(), "Explicit dependency")
	s.queue_action([2], "Observe")
	check(s.plan.synchronize([6, 7]) and s.plan.edit_timing(6, 1.5, &""), "Barrier and timing")
	s.go()
	s.advance(1.4)
	check(s.plan.orders[6].state == State.WAITING, "Blocked before delay")
	s.advance(4)
	check(s.plan.orders[6].since == 1.5 and s.plan.orders[7].since == 1.5 and s.contacts()[0].assisted,
			"Synchronized start with preserved target")


func _failure() -> void:
	var s := _garage()
	s.care([0], Care.ASSIST, 1, true)
	s.advance(0.5)
	s._people[0].level = 1
	s.advance(0.1)
	check(s.plan.orders[-1].state == State.FAILED and s.pending_contact(1) == null
			and not s.contacts()[0].assisted and s.contacts()[0].level == 0, "Private floor change interrupts")
	s = _garage()
	s.approach([3], -1, true)
	s.advance(1)
	s.interact([3], House.STAIRS, -1, true)
	s.advance(2)
	for live: bool in [true, false]:
		if not live:
			s.pause_mission()
		for action: StringName in Care.ACTIONS:
			check(s.care([3], action, 1, live).contains("floor"), "Reject other floor " + action)
	s = _garage()
	s.advance(98)
	check(s.care([0], Care.ASSIST, 1, true).is_empty(), "Last chance fixture")
	s.advance(3)
	check(s.plan.orders[-1].state == State.FAILED and not s.contacts()[0].assisted
			and s.contacts()[0].condition == "Injured", "Tick wins tie without disclosing private condition")

	check(s.communicate([0], 1, true).is_empty(), "No private Talk preflight")
	s.advance(2)
	check(s.plan.orders[-1].state == State.FAILED and s._people[0].conversations == 0, "No post-loss agreement")
	check(s.care([0], Care.ASSESS, 1, true).is_empty(), "Confirm only with another assessment")
	s.advance(1)
	check(s.contacts()[0].condition == "Deceased" and not s.talk_conflict([0], 1, true).is_empty(),
			"Observed loss disables Talk")


func _hidden_twins() -> void:
	var fixture := Session.Exercise.new()
	fixture.injuries.clear()
	fixture.sites[0] = Vector2(-4, -3)
	var a := Session.new(5, true)
	var b := Session.new(5, true, null, fixture)
	for s: Session in [a, b]:
		s.go()
		s.advance(120)
	check(a.contacts().is_empty() and b.contacts().is_empty() and a.injury_report() == b.injury_report(),
			"Report independent of private position, outcome and count of injuries")
	for action: StringName in Care.ACTIONS:
		check(a.care_conflict([0], action, 1, true) == b.care_conflict([0], action, 1, true),
				"Unknown target feedback does not leak " + action)
	check(a.map.route(a.positions[0], Vector2(-4.5, 1)) == b.map.route(b.positions[0], Vector2(-4.5, 1)),
			"No routing side channel")


func _delayed() -> void:
	var s := _garage()
	s.pause_mission()
	var options := Session.Order.Options.new()
	options.delay = 1
	s.care([0], Care.ASSIST, 1, false, options)
	s.queue_action([0], "Observe")
	s.go()
	s.advance(0.5)
	s._people[0].position = Vector2(-4.5, -3)
	s.advance(1)
	check(s.plan.orders[4].state == State.FAILED and s.plan.orders[5].state == State.CANCELLED
			and s.pending_contact(1) == null and not s.contacts()[0].assisted, "Revalidate and release delayed action")
