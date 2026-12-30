extends "res://tests/test_evacuation.gd"


func _initialize() -> void:
	_healthy_only()
	_separate_exits()
	for step: float in [0.007, 0.23, 1.0, 10.0]:
		_door(step)
	print("Civil protection: %d failures" % failures)
	quit(1 if failures else 0)


func _healthy_only() -> void:
	var scenario := Session.Exercise.new()
	scenario.injuries.clear()
	var s := Session.new(5, true, null, scenario)
	s.approach([0], 0, false)
	s.interact([0], House.OPEN, 0, false)
	s.go()
	s.advance(2)
	s.live_move([0], Vector2(-4.5, -1))
	s.advance(1)
	s.care([0], Care.ASSESS, 1, true)
	s.advance(1)
	check(not s.care([0], Care.ESCORT, 1, true).is_empty(), "Health alone cannot authorize")
	s.live_action([0], "Observe")
	s.advance(1.3)
	check(not s.care([0], Care.ESCORT, 1, true).is_empty(), "Cooperation required")
	s.communicate([0], 1, true)
	s.advance(1.3)
	check(s.care([0], Care.ESCORT, 1, true).is_empty(), "Healthy escort")
	s.advance(0.2)
	s.plan.cancel(s.plan.orders.size() - 1)
	check(not s.contacts()[0].safe and s.routes.is_empty(), "Cancelled before protection")
	s.pause_mission()
	s._people[0].suspect = true
	check(s.care_conflict([0], Care.ESCORT, 1, false).is_empty()
			and s.care([0], Care.ESCORT, 1, false).is_empty(), "Preflight uses public profile")
	s.go()
	check(s.plan.orders[-1].state == State.FAILED, "Revalidate privately on departure")
	s._people[0].suspect = false
	check(s.care([0], Care.ESCORT, 1, true).is_empty(), "Recover after failure")
	s.advance(3)
	check(s.contacts()[0].protected and not s.contacts()[0].evacuated and not s.contacts()[0].assisted
			and not s.contacts()[0].visible and s.crisis.support.report().history.is_empty()
			and s._medical.reservations.transfer == -1, "Protected without dispatch or assignment")


func _separate_exits() -> void:
	var s := _assisted()
	s.care([0], Care.ESCORT, 1, true)
	s.advance(3)
	s._people[1] = Npc.new(Vector2(4.5, -2), false, false)
	s.approach([3], 2, true)
	s.advance(1)
	s.interact([3], House.OPEN, 2, true)
	s.advance(1)
	s.live_move([3], Vector2(4.5, -1))
	s.advance(1)
	s.care([3], Care.ASSESS, 2, true)
	s.advance(1)
	s.communicate([3], 2, true)
	s.advance(1.3)
	check(not s.care([3], Care.ESCORT, 2, true).is_empty(), "Cooperation cannot identify a profile")
	s.live_action([3], "Observe")
	s.advance(1.3)
	check(s.care([0], Care.EVACUATE, 1, true).is_empty() and s.care([3], Care.ESCORT, 2, true).is_empty(),
			"Protect while assigned")
	var history := s.crisis.support.report().history
	s.advance(1.8)
	check(s.contacts()[1].protected and not s.contacts()[0].safe and s.crisis.support.report().history == history
			and s.crisis.support.report().status == "Assigned", "No interference")
	s.advance(1)
	check(s.contacts()[0].evacuated and not s.contacts()[1].evacuated, "Separate outcomes")


func _door(step: float) -> void:
	var s := _assisted(step)
	s.care([0], Care.ESCORT, 1, true)
	_advance_by(s, 0.2, step)
	check(s.plan.cancel(5) and s.routes.is_empty(), "Cancel crossing")
	var point := s.contacts()[0].position
	check(point.is_equal_approx(Vector2(-4.5, -0.2)), "Original doorway position")
	s.live_move([0], Vector2(-4.5, 1))
	_advance_by(s, 1, step)
	check(not s.interact([0], House.CLOSE, 0, true).is_empty(), "No closure after withdrawal")
	for actor: int in range(4):
		check(s.face([actor], s.committed_position(actor) + Vector2.DOWN, true).is_empty(), "Turn all sources away")
	_advance_by(s, 1, step)
	check(not s.contacts()[0].visible and s._people[0].position == point, "Withdraw agent")
	for hidden: Vector2 in [point, Vector2(-4.5, -3)]:
		s._people[0].position = hidden
		check(not s.interact([0], House.CLOSE, 0, true).is_empty() and s.house.is_open(0),
				"Same public crossing blocks Close across hidden twins")
	s._people[0].position = point
	s.face([0], point, true)
	_advance_by(s, 1, step)
	check(s.care([0], Care.ESCORT, 1, true).is_empty(), "Reacquire and resume")
	_advance_by(s, 3, step)
	s.approach([0], 0, true)
	_advance_by(s, 2, step)
	for action: StringName in [House.CLOSE, House.OPEN]:
		check(s.interact([0], action, 0, true).is_empty(), "Recovered doorway " + action)
		_advance_by(s, 1, step)
	check(s.house.is_open(0) and s.contacts()[0].at_exit, "Reopened without moving casualty")
