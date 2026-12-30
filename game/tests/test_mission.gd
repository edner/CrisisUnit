extends "res://tests/test_evacuation.gd"
const Goals = Session.MissionRun.Goals
const Line = Session.Crisis.Negotiation


func _initialize() -> void:
	_rules()
	_privacy()
	_early()
	_failure()
	_stop_during_handoff()
	var local := _full(1.0, false)
	check(local.get("evaluation", {}).get("outcome") == "Successful Resolution", "Local resolution path")
	var expected := _full(10.0)
	for step: float in [0.007, 0.017, 0.23, 0.5, 1.0, 2.0]:
		check(_full(step) == expected, "Matching objectives, events and evaluation at %s" % step)
	print("Mission replay: 7 steps")
	print("Mission outcomes: %d failures" % failures)
	quit(1 if failures else 0)


func _drill() -> Session:
	var exercise := Session.Exercise.new()
	exercise.family_drill = true
	return Session.new(5, true, null, exercise)


func _rules() -> void:
	var events := Session.MissionRun.Events.new()
	check(events.record("a", 1, "Team", "first") and events.record("b", 1, "Team", "second")
			and not events.record("a", 2, "Team", "repeat") and events.history().size() == 2,
			"Independent simultaneous IDs and deduplication")
	var goals := Goals.new()
	var first := Goals.Rule.new("alpha", "Test", 1, "Confirm signal")
	first.confirmed = ["heard"]
	first.completes = ["answered"]
	var second := Goals.Rule.new("beta", "Test", 2, "Return")
	second.dependencies = ["alpha"]
	second.completes = ["returned"]
	check(not goals.define(second) and goals.define(first) and not goals.define(first) and goals.define(second),
			"Ordered dependencies and unique IDs")
	goals.apply("heard", "a")
	goals.apply("returned", "b")
	check(not goals.complete() and goals.projection()[0].knowledge == Goals.Knowledge.CONFIRMED
			and goals.projection()[1].progress == Goals.Progress.IN_PROGRESS, "Knowledge separate from progress")
	goals.apply("answered", "c")
	check(goals.complete() and goals.projection()[1].resolution == "b", "Deferred resolution preserves evidence")


func _privacy() -> void:
	var a := _drill()
	var b := _drill()
	b._people[0].position = Vector2(-5, -3)
	b._people[0].care = Care.new()
	check(a.objectives()[0].knowledge == Goals.Knowledge.REPORTED
			and a.objectives()[1].knowledge == Goals.Knowledge.UNKNOWN, "Reported and unknown")
	a.go()
	b.go()
	a.advance(106)
	b.advance(106)
	check(a.mission_events() == b.mission_events() and a.objectives() == b.objectives()
			and a.contacts().is_empty() and not a.end_mission() and not b.end_mission(), "Hidden twins")
	var detached := a.objectives()
	detached[0].description = "tampered"
	check(a.objectives() == b.objectives(), "Detached tracker")
	check(a.end_mission(true) and b.end_mission(true), "Operator stop")
	var final := a.mission_report()
	check(final.people.is_empty() and not final.later.is_empty() and final.evaluation.outcome == "Mission Failure"
			and final.evaluation.score <= 15 and final.events.size() == 3, "No identities or hidden event offsets")
	check(b.mission_report().evaluation.outcome == "Aborted Mission", "No progress abort")


func _agree(s: Session, step: float) -> void:
	var line := s.crisis.line
	check(line.contact(), "Start line")
	_advance_by(s, 1, step)
	if line.report().phase == Line.Phase.LOST:
		line.contact()
		_advance_by(s, 1, step)
	for approach: int in [Line.Approach.DIALOGUE, Line.Approach.ASSISTANCE, Line.Approach.AGREEMENT]:
		check(line.send(approach), "Send")
		_advance_by(s, 2, step)
	check(line.report().phase == Line.Phase.AGREED, "External agreement")


func _early() -> void:
	var s := _drill()
	s.go()
	s.crisis.support.request(1)
	_agree(s, 1)
	check(not s.end_mission() and s.objectives()[-1].progress == Goals.Progress.RESOLVED
			and s.objectives()[3].progress == Goals.Progress.IN_PROGRESS, "Agreement and support leave care pending")
	s.live_action([0], "Hold")
	s.pause_mission()
	check(s.end_mission(true) and not s.plan.running, "Close paused mission")
	var final := s.mission_report()
	check(final.evaluation.outcome == "Partial Success" and final.evacuated == 0
			and final.objectives[0].progress == Goals.Progress.UNRESOLVED_AT_END, "Partial report")
	var copy := s.mission_report()
	copy.events.clear()
	copy.evaluation.factors[0].reason = "edited"
	s.advance(50)
	s.resume_mission()
	check(not s.end_mission(true) and not s.go() and not s.crisis.line.contact() and not s.crisis.support.request()
			and not s.live_action([0], "Hold").is_empty() and not s.queue_action([0], "Hold").is_empty()
			and s.clock.elapsed == final.duration and s.mission_report() == final, "Frozen until reset")
	s.reset()
	check(s.mission_report().is_empty() and s.mission_events().size() == 2 and s.go(), "Reset")


func _failure() -> void:
	var s := _drill()
	s.go()
	_agree(s, 1)
	s.advance(106)
	s.approach([0], 0, true)
	s.advance(1)
	s.interact([0], House.OPEN, 0, true)
	s.advance(1)
	s.live_move([0], Vector2(-4.5, -1))
	s.advance(1)
	s.care([0], Care.ASSESS, 1, true)
	s.advance(1)
	check(s.objectives()[2].progress == Goals.Progress.FAILED and s.objectives()[3].progress == Goals.Progress.FAILED,
			"Confirmed failure and dependency")
	s.end_mission(true)
	var final := s.mission_report()
	check(final.evaluation.outcome == "Adverse Outcome" and final.evaluation.score <= 35 and final.later.is_empty(),
			"Agreement cannot hide a loss")


func _stop_during_handoff() -> void:
	var s := _assisted()
	s.care([0], Care.ESCORT, 1, true)
	s.advance(3)
	s.care([0], Care.EVACUATE, 1, true)
	s.advance(1)
	check(s.crisis.support.report().status == "Assigned" and s.end_mission(true), "Stop during handoff")
	var final := s.mission_report()
	check(final.evacuated == 0 and final.assisted == 1 and final.support == "Available"
			and s._medical.reservations.transfer < 0 and s.pending_contact(1) == null
			and s.routes.is_empty() and s.plan.orders[-1].state == State.CANCELLED,
			"Terminal batch releases claims without completing handoff")
	check(not s.plan.set_condition(&"release", true) and not s.crisis.line.send(0)
			and not s.plan.cancel(6) and final.events.back().id == "end", "No terminal effects")
	s.reset()
	check(not s.clock.finished and s.plan.orders.is_empty(), "Reset after handoff stop")


func _full(step: float, remote := true) -> Dictionary:
	var s := _drill()
	s.go()
	if remote:
		_agree(s, step)
	s.crisis.support.request(1)
	for door: int in range(3):
		var x := float(door - 1) * 4.5
		check(s.approach([0], door, true).is_empty(), "Approach %d" % door)
		_advance_by(s, 4, step)
		check(s.interact([0], House.OPEN, door, true).is_empty(), "Open %d" % door)
		_advance_by(s, 1, step)
		check(s.live_move([0], Vector2(x, -1)).is_empty(), "Near %d" % door)
		_advance_by(s, 1, step)
		var id := door + 1
		if door != 0:
			s.live_action([0], "Observe")
			_advance_by(s, 1.3, step)
			check(s.objectives()[door - 1].knowledge == Goals.Knowledge.OBSERVED, "Observed role")
			s.communicate([0], id, true)
			_advance_by(s, 1.3, step)
		s.pause_mission()
		check(s.care([0], Care.ASSESS, id, false).is_empty() and s.go(), "Assessment from planning")
		_advance_by(s, 1.2, step)
		if door == 0:
			s.care([0], Care.ASSIST, id, true)
			_advance_by(s, 3.1, step)
		check(s.care([0], Care.ESCORT, id, true).is_empty(), "Escort %d" % id)
		_advance_by(s, 4, step)
		if door == 0:
			s.care([0], Care.EVACUATE, id, true)
			_advance_by(s, 2.1, step)
	if not remote:
		s.approach([3], -1, true)
		s.advance(2)
		s.interact([3], House.STAIRS, -1, true)
		s.advance(2)
		s.approach([3], 5, true)
		s.advance(2)
		s.interact([3], House.OPEN, 5, true)
		s.advance(1)
		s.face([3], Vector2(4.5, -2), true)
		s.advance(1)
		s.live_action([3], "Observe")
		s.advance(2)
		for attempt: int in range(2):
			if s.communicate([3], 4, true).is_empty():
				s.advance(2)
	check(s.end_mission(), "All goals complete")
	var final := s.mission_report()
	if not final.is_empty():
		check(final.protected == 2 and final.evacuated == 1 and final.assisted == 1 and final.dispatches == 1
				and (not remote or (final.evaluation.outcome == "Peaceful Resolution" and final.evaluation.score == 100)),
				"Independent confirmed totals")
	return final
