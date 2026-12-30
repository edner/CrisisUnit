extends "res://tests/test_contacts.gd"
const Health = Npc.Care.Health
const Condition = Health.Condition


func _initialize() -> void:
	var health := Health.new()
	check(not health.stabilize() and not health.injure(0, -1, 2), "Guard healthy and invalid settings")
	check(health.injure(1, 2, 3) and not health.injure(3, 1, 1), "One transition per injury")
	health.step(3)
	check(health.condition == Condition.CRITICAL and health.stabilize(), "Stabilize at critical threshold")
	health.step(100)
	check(health.condition == Condition.STABILIZED and not health.stabilize(), "Stable is durable")
	_idle_health()
	_response()
	print("Health: %d failures" % failures)
	quit(1 if failures else 0)


func _idle_health() -> void:
	var s := Session.new(5, true)
	var first := s._people[0].care.health
	var second := s._people[1].care.health
	check(s.crisis.add_route(1, [Vector2(4, -2), Vector2(4.5, -2)]), "Independent second walker")
	s.go()
	s.advance(16)
	check(s._people[1].position == Vector2(4, -2) and s._people[2].position.is_equal_approx(Vector2(1.1, -2)),
			"Concurrent motion on separate boards")
	s.advance(29)
	check(first.condition == Condition.CRITICAL and second.condition == Condition.INJURED, "Separate deadlines")
	s.pause_mission()
	s.advance(200)
	check(s.clock.tick == 450 and second.condition == Condition.INJURED, "Idle pause freezes both")
	s.resume_mission()
	s.advance(60)
	check(first.condition == Condition.DECEASED and not first.stabilize() and second.condition == Condition.CRITICAL,
			"Terminal state is irreversible")
	check(s.contacts().is_empty() and s.plan.events.is_empty(), "No private events or discovery")
	s.reset()
	check(s._people[0].care.health.condition == Condition.INJURED and s.clock.tick == 0, "Reset injuries")


func _response() -> void:
	var s := Session.new()
	var support := s.crisis.support
	check(not support.request(), "No request before mission")
	s.go()
	s.advance(0.05)
	check(not support.request(0) and support.request(2) and not support.request(), "Single configurable request")
	s.advance(0.05)
	check(support.report().status == "En Route", "Dispatch at next tick")
	s.pause_mission()
	s.advance(100)
	check(not support.request() and not support.available(), "No dispatch during pause")
	s.resume_mission()
	s.advance(1.99)
	check(not support.available(), "Fractional request never arrives early")
	s.advance(0.01)
	var copy := support.report()
	copy.history.clear()
	check(support.available() and support.report().history.size() == 3 and not support.request(),
			"Available exactly once, detached history")
	check(not support.release(0, true) and support.assign(1) and not support.assign(2)
			and not support.release(2, true) and support.release(1, true) and not support.release(1, true),
			"Only owner can finish once")
