extends "res://tests/test_contacts.gd"
const H = Session.House


func _initialize() -> void:
	_openings()
	_interruptions()
	_clearance()
	_delayed_inspection()
	_landings()
	_walker_floors()
	_split_face()
	var reference := _run_house(1.0 / 60)
	for step: float in [0.017, 0.23, 1.0]:
		check(_run_house(step) == reference, "Same events, floors and reports at step %s" % step)
	print("Residence: %d failures" % failures)
	quit(1 if failures else 0)


func _openings() -> void:
	for id: int in range(6):
		var s := Session.new(5, true)
		var actor := 0 if id < 3 else 3
		var team: Array[int] = [actor]
		if id >= 3:
			_upstairs(s)
		var start := H.approach(id, Vector2.DOWN)
		var end := start + Vector2.UP * 2
		var board := s.board_for(actor)
		check(board.route(start, end).is_empty() and not board.has_line_of_sight(start, end), "Closed D%d" % (id + 1))
		check(not s.interact(team, H.OPEN, id, true).is_empty(), "Cannot open from a distance")
		check(s.approach(team, id, false).is_empty(), "Reach D%d" % (id + 1))
		check(not s.interact(team, H.OPEN, (id + 3) % 6, false).is_empty(), "Reject remote floor")
		check(not s.interact(team, H.INSPECT, id, false).is_empty(), "Reject inspection of shut door")
		check(s.interact(team, H.OPEN, id, false).is_empty(), "Draft opening")
		var key := s.plan.orders.size() - 1
		check(s.plan.edit_timing(key, 0.1, &"") and s.plan.orders[key].door_id == id, "Target survives timing edit")
		check(not s.retarget_move(key - 1, Vector2(-3, 2)), "Approach must still reach the door")
		check(not s.queue_move(team, end).is_empty(), "A draft opening grants no route")
		check(s.go(), "Run door queue")
		s.advance(4)
		board = s.board_for(actor)
		check(s.house.is_open(id) and not s.house.is_open((id + 3) % 6), "Independent floors")
		check(board.has_line_of_sight(start, end) and not board.route(start, end).is_empty(), "Open aperture")
		check(s.positions[actor] == start, "Opening does not cross the threshold")
		check(s.live_move(team, end).is_empty(), "Cross committed opening")
		s.advance(1)
		check(s.positions[actor] == end and s.interact(team, H.CLOSE, id, true).is_empty(), "Close from inside")
		s.advance(1)
		check(not s.board_for(actor).has_line_of_sight(start, end) and s.board_for(actor).route(end, start).is_empty(),
				"Closing restores both barriers")


func _interruptions() -> void:
	var s := Session.new(5, true)
	check(s.contacts().is_empty(), "No markers through closed doors")
	s.approach([0], 0, true)
	s.advance(1)
	s.interact([0], H.OPEN, 0, true)
	s.advance(0.6)
	s.pause_mission()
	s.advance(10)
	check(s.contacts().is_empty() and not s.house.is_open(0), "Paused opening stays closed")
	check(s.plan.cancel(1), "Abort opening")
	s.resume_mission()
	check(not s.house.is_open(0) and s.interact([0], H.OPEN, 0, true).is_empty(), "Abort releases door")
	s.advance(1)
	check(s.contacts().size() == 1 and s.contacts()[0].role.is_empty(), "Passive detection only")
	s.interact([0], H.INSPECT, 0, true)
	s.advance(0.5)
	check(s.plan.cancel(3) and s.house.inspecting.is_empty() and s.contacts()[0].role.is_empty(), "Abort retracts")
	check(s.live_move([1], Vector2(-4, 0.5)).is_empty(), "Second agent at D1")
	s.advance(1)
	check(s.interact([0], H.INSPECT, 0, true).is_empty() and s.interact([1], H.CLOSE, 0, true).is_empty(),
			"Another lane can close during inspection")
	s.advance(1)
	check(s.plan.orders[-2].state == State.FAILED and s.house.inspecting.is_empty(), "Closure interrupts inspection")
	var memory := s.contacts()[0]
	check(not memory.visible and memory.role.is_empty() and not s.communicate([0], 1, true).is_empty(),
			"Last seen cannot identify or start Talk")
	s._people[0].position = Vector2(-4.5, -2.5)
	s.advance(1)
	check(s.contacts()[0].position == memory.position, "No hidden update")
	s.interact([0], H.OPEN, 0, true)
	s.advance(1)
	s.interact([0], H.INSPECT, 0, true)
	s.advance(1.3)
	check(s.contacts().size() == 1 and s.contacts()[0].id == memory.id and not s.contacts()[0].role.is_empty()
			and s.positions[0] == Vector2(-4.5, 1), "Reacquisition and identification without crossing")


func _clearance() -> void:
	var s := Session.new(5, true)
	s.approach([0], 0, false)
	s.interact([0], H.OPEN, 0, false)
	s.go()
	s.advance(2)
	var inside := Vector2(-4.5, -1)
	check(s.interact([0], H.CLOSE, 0, true).is_empty(), "Reserve closure")
	check(not s.live_move([1], inside).is_empty(), "No new route through a closing door")
	s.plan.cancel(2)
	check(s.live_move([1], inside).is_empty(), "Released path")
	check(not s.interact([0], H.CLOSE, 0, true).is_empty(), "Cannot close across an active route")
	s.advance(2)
	check(s.live_move([1], Vector2(-4.5, 0)).is_empty(), "Reach threshold")
	s.advance(1)
	check(not s.interact([0], H.CLOSE, 0, true).is_empty() and s.house.is_open(0), "Occupied aperture")


func _delayed_inspection() -> void:
	var s := Session.new(5, true)
	s.approach([0], 0, false)
	s.queue_move([1], Vector2(-4, 0.5))
	s.interact([0], H.OPEN, 0, false)
	s.go()
	s.advance(2)
	var options := Session.Order.Options.new()
	options.delay = 2
	check(s.interact([0], H.INSPECT, 0, false, options).is_empty(), "Delay inspection")
	check(s.interact([1], H.CLOSE, 0, false).is_empty(), "Schedule peer closure")
	s.go()
	s.advance(1)
	check(s.live_action([2], &"Hold").is_empty(), "A stale inspection cannot lock an unrelated agent")
	s.advance(2)
	check(s.plan.orders[3].state == State.FAILED and s.plan.orders[-1].state == State.DONE
			and s.house.inspecting.is_empty(), "Revalidate shut door on delayed start")


func _upstairs(s: Session) -> void:
	check(s.approach([3], -1, false).is_empty() and s.interact([3], H.STAIRS, -1, false).is_empty(), "Queue ascent")
	check(s.go(), "Start ascent")
	s.advance(3)
	check(s.level_of(3) == 1 and s.positions[3] == H.LANDING, "Upper landing")


func _landings() -> void:
	var s := Session.new(5, true)
	check(H.approach(1, Vector2(-4.5, -1)) == Vector2(0, 1), "Reach a different room via the hall")
	check(not s.interact([3], H.STAIRS, -1, true).is_empty(), "No remote stair use")
	s.approach([3], -1, false)
	s.interact([3], H.STAIRS, -1, false)
	check(not s.queue_move([3], Vector2(4, 1)).is_empty(), "Transfer ends the lane")
	s.go()
	s.advance(1.2)
	s.pause_mission()
	s.advance(20)
	check(s.plan.orders[1].state == State.ACTIVE and s.level_of(3) == 0, "No early floor publication")
	s.plan.cancel(1)
	s.resume_mission()
	check(s.level_of(3) == 0 and s.interact([3], H.STAIRS, -1, true).is_empty(), "Retry after cancellation")
	s.advance(2)
	check(s.approach([0], -1, true).is_empty(), "Same X/Z on separate floors")
	check(not s.interact([3], H.STAIRS, -1, true).is_empty(), "Destination reserved")
	s.advance(4)
	for actor: int in [0, 3]:
		check(not s.interact([actor], H.STAIRS, -1, true).is_empty(), "Opposite landing occupied")
	check(not s.live_move([0, 3], Vector2(3, 1)).is_empty(), "No mixed-floor group route")
	s.live_move([0], Vector2(5, 1))
	s.advance(1)
	check(s.interact([3], H.STAIRS, -1, true).is_empty(), "Descend to free landing")
	check(not s.live_move([0], Vector2(5, 3.5)).is_empty(), "Protect landing throughout descent")
	s.advance(2)
	check(s.level_of(3) == 0 and s.positions[3] == H.LANDING, "Return to ground")


func _walker_floors() -> void:
	# The west suite bed only exists upstairs. The dining cabinet only exists downstairs.
	for level: int in [0, 1]:
		var start := Vector2(-4.5, -2) if level == 0 else Vector2(0, -2)
		var goal := Vector2(-4.5, -3.5) if level == 0 else Vector2(-1.5, -2)
		for step: float in [0.017, 2.0]:
			var s := Session.new(5, true)
			var walker := s._people[2]
			walker.level = level
			walker.position = start
			s.crisis.path = [goal, start]
			check(s.house.boards[level].walkable(goal) and not s.house.boards[1 - level].walkable(goal),
					"Destination is clear on just the walker's floor")
			check(s.go(), "Start walker with no orders")
			_advance_by(s, 17, step)
			check(walker.position == goal and walker.state == Npc.State.RESTING,
					"%s walker reached %s, expected %s at step %s" % [H.LEVELS[level], walker.position, goal, step])
			check(s.contacts().is_empty(), "No sightings through closed doors or across floors")


func _split_face() -> void:
	for live: bool in [true, false]:
		var s := Session.new(5, true)
		_upstairs(s)
		if not live:
			s.pause_mission()
			check(s.queue_action([0], "Hold").is_empty(), "Preserve an existing draft")
		var orders := s.plan.orders.duplicate()
		var events := s.plan.events.duplicate()
		var headings := s.headings.duplicate()
		var submission := s.last_submission.duplicate()
		var error := s.face([0, 3], Vector2.ZERO, live)
		var mode := "Live" if live else "Planning"
		check(error == "Select agents on one floor.", mode + " rejects mixed-floor Face")
		s.advance(1)
		check(s.plan.orders == orders and s.plan.events == events and s.headings == headings
				and s.last_submission == submission, mode + " leaves both lanes and headings unchanged")
		check(s.face([0, 1], Vector2.ZERO, live).is_empty(), mode + " accepts same-floor Face")


func _advance_by(s: Session, seconds: float, step: float) -> void:
	while seconds > 0.000001:
		var dt := minf(step, seconds)
		s.advance(dt)
		seconds -= dt


func _run_house(step: float) -> Array:
	var s := Session.new(5, true)
	s.approach([0], 0, false)
	s.interact([0], H.OPEN, 0, false)
	s.approach([3], -1, false)
	s.interact([3], H.STAIRS, -1, false)
	check(s.plan.synchronize([0, 2]) and s.go(), "Shared start")
	check(s.crisis.line.contact(), "Call during simultaneous actions")
	_advance_by(s, 3, step)
	check(s.crisis.line.report().events.size() >= 2, "External line advances during transfer")
	check(s.contacts().size() == 1 and s.contacts()[0].level == 0 and s.level_of(3) == 1, "Ground only")
	s.approach([3], 4, false)
	s.interact([3], H.OPEN, 4, false)
	s.go()
	_advance_by(s, 3, step)
	s.interact([3], H.INSPECT, 4, true)
	_advance_by(s, 2, step)
	check(s.contacts().size() == 2 and s.contacts()[1].level == 1 and s.contacts()[1].sources == [3]
			and s.contacts()[1].role == "Civilian", "Only the upstairs observer sees the study")
	check(not s.communicate([0], 2, true).is_empty(), "No Talk between floors")
	s.interact([3], H.CLOSE, 4, true)
	_advance_by(s, 12, step)
	check(s.contacts()[1].position == Vector2(0, -2) and not s.contacts()[1].visible,
			"Upper walker leaves no hidden trail")
	var result := [s.positions.duplicate(), s.house.levels.duplicate(), _public(s.contacts()), s.crisis.line.report().history]
	for event: Session.Plan.Event in s.plan.events:
		result.append([event.kind, event.order_id, event.round_id, snappedf(event.time, 0.000001), event.reason])
	s.reset()
	check(s.contacts().is_empty() and s.house.levels == [0, 0, 0, 0] and not s.house.is_open(0)
			and not s.clock.started and s.routes.is_empty(), "Reset both floors")
	return result
