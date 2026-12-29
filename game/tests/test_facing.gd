extends "res://tests/test_contacts.gd"
## CU-005R. Perception, body direction and order history share one simulation clock.
const Sight = Board.Sight


func _initialize() -> void:
	_indoor()
	_reacquire()
	_automatic()
	_turn_orders()
	_replan()
	var reference := _turn_trace(2.0)
	for step: float in [0.01, 0.03, 0.25, 0.5, 1.0]:
		check(_turn_trace(step) == reference, "Same turns, sightings, ghosts and events at step %s" % step)
	print("Facing: %d failures" % failures)
	quit(1 if failures else 0)


func _indoor() -> void:
	var board := Board.new()
	var origin := Vector2(-2.5, 3.5)
	var contact := Vector2(3, 2)
	check(board.sight(origin, Vector2.RIGHT, contact) == Sight.FRONT,
			"A2 sees C1 across the unobstructed 5.70-unit gap in the reported scene")
	check(board.sight(Vector2(-6, 3.5), Vector2.RIGHT, Vector2(6, 3.5)) == Sight.FRONT,
			"Open indoor sightline extends beyond eight units")
	check(board.sight(Vector2(-2, 1), Vector2.UP, Vector2(-2, -1.5)) == Sight.HIDDEN,
			"A nearer wall still blocks the front")
	check(board.sight(origin, Vector2.RIGHT, origin) == Sight.FRONT, "Shared cell")
	for sign_value: float in [-1.0, 1.0]:
		for angle: float in [0.0, 59.9, 60.0, 60.1, 89.9, 90.0, 90.1, 180.0]:
			var direction := Vector2.from_angle(deg_to_rad(angle * sign_value))
			var expected := Sight.FRONT if angle <= 60 else Sight.PERIPHERAL if angle <= 90 else Sight.HIDDEN
			check(board.sight(origin, direction, origin + Vector2.RIGHT) == expected,
					"Both edges at %s degrees" % (angle * sign_value))


func _reacquire() -> void:
	var s := Session.new()
	var actors: Array[int] = [2, 3]
	var p := s.plan
	s.face([2], Vector2(0, -2), true)
	s.advance(1)
	check(s.contacts()[0].sources == actors and s.contacts()[0].frontal_sources == [3],
			"A3 has peripheral sight while A4 has frontal sight")
	s.live_action([2], &"Observe")
	s.advance(2)
	check(s.contacts()[0].role.is_empty() and not p.orders.back().result.contains("C1")
			and s.talk_conflict([2], 1, true).contains("Peripheral") and s.talk_conflict([3], 1, true).is_empty(),
			"A3 cannot borrow A4's frontal sight to identify or speak")
	s.face([3], Vector2(2, -2), true)
	s.advance(1)
	s._people[2].state = Npc.State.CONCERNED
	s.live_action(actors, &"Observe")
	s.advance(2)
	var edge := s.contacts()[0]
	check(edge.visible and edge.frontal_sources.is_empty() and edge.reaction.is_empty() and edge.role.is_empty()
			and not s.communicate([3], 1, true).is_empty(), "Peripheral presence never leaks profile or reaction")
	s.face(actors, Vector2(-3, 2), true)
	s.advance(2)
	var lost := s.contacts()[0]
	check(not lost.visible and lost.position == edge.position and lost.seen_at < Session.TURN_SECONDS,
			"The last agent turning away creates a ghost during the turn")
	s._people[2].position = Vector2(3.5, 2)
	s.live_action([3], &"Hold")
	s.advance(2)
	check(s.contacts()[0].position == edge.position, "Facing away protects the old position")
	s.face([1], edge.position, true)
	s.advance(1)
	var seen := s.contacts()[0]
	check(seen.id == edge.id and seen.visible and seen.position == Vector2(3.5, 2) and seen.frontal_sources == [1]
			and seen.reaction == "Talk again", "A2 restores the same public identity from 5.5 units away")
	s.live_action([1], &"Observe")
	s.advance(2)
	check(s.contacts()[0].role == "Civilian", "Frontal observation reveals the profile")
	s.face([1], Vector2(-2, -2), true)
	s.advance(1)
	check(s.contacts()[0].role == "Civilian" and s.contacts()[0].reaction.is_empty(),
			"Known identity survives a return to peripheral sight")


func _automatic() -> void:
	var s := Session.new()
	var start := s.headings[1]
	s.live_move([1], Vector2(-4, -2))
	var route := s.routes[0]
	check(route.points.size() >= 4, "Fixture crosses multiple bends")
	s.advance(0.1)
	var first := route.points[0].direction_to(route.points[1])
	check(s.headings[1] != start and s.headings[1] != first and s.headings[1].is_normalized(),
			"First segment rotates gradually")
	s.advance(0.2)
	check(s.headings[1].is_equal_approx(first), "First segment aligned")
	var bend := (sqrt(2.0) + 1.0) / Session.MoveRoute.SPEED
	s.advance(bend - s.plan.elapsed)
	check(s.headings[1].is_equal_approx(Vector2.LEFT), "Intermediate segment points west")
	s.advance(3)
	check(s.headings[1].is_equal_approx(Vector2.UP), "Arrival retains the last segment")
	s.live_action([1], &"Hold")
	s.advance(2)
	check(s.headings[1].is_equal_approx(Vector2.UP), "Hold preserves the heading across rounds")
	s.live_move([1], Vector2(-1, -2))
	s.advance(0.12)
	var heading := s.headings[1]
	var at := s.positions[1]
	check(not s.face([1, 3], Vector2.ZERO, true).is_empty() and s.plan.first_pending(3) == -1,
			"Face cannot redirect a live Move or partially commit a group")
	check(s.live_move([1], Vector2(-4, 3)).is_empty() and s.headings[1] == heading and s.positions[1] == at,
			"Redirect begins at the current pose")
	s.advance(0.06)
	heading = s.headings[1]
	s.plan.cancel(s.plan.first_pending(1))
	s.advance(1)
	check(s.headings[1] == heading, "Cancellation freezes an in-progress automatic turn")


func _turn_orders() -> void:
	var s := Session.new()
	var p := s.plan
	var initial := s.headings.duplicate()
	var target := Vector2(-1, 4)
	check(not s.face([0, 1], s.positions[1], true).is_empty() and not s.face([0], Vector2.INF, false).is_empty()
			and not s.face([0], Vector2(30, 0), true).is_empty() and p.orders.is_empty(), "Atomic validation")
	check(s.face([0, 1], target, false).is_empty() and p.synchronize([0, 1]) and p.edit_timing(0, 0.5, &"")
			and p.orders[0].face_point == target and s.headings == initial, "Planned point survives timing and sync")
	p.execute()
	s.advance(0.4)
	check(s.headings == initial, "Synchronized turn waits for both agents")
	s.advance(0.2)
	var halfway := s.headings.duplicate()
	check(halfway != initial and s.positions == Board.SPAWNS and not s.live_move([0], Vector2(-4, 3)).is_empty(),
			"Both agents turn without translating, protected from interruption")
	p.paused = true
	var frozen := _public(s.contacts())
	s.advance(30)
	check(s.headings == halfway and frozen == _public(s.contacts()), "Paused turn freezes knowledge and heading")
	p.paused = false
	s.advance(1)
	for actor: int in [0, 1]:
		check(s.headings[actor].is_equal_approx(s.positions[actor].direction_to(target))
				and p.orders[actor].state == State.DONE, "Group members turn from their own positions")
	s.face([0], Vector2(-5, 1), true)
	s.advance(0.13)
	var angle := s.headings[0]
	p.cancel(2)
	s.advance(5)
	check(s.headings[0] == angle and s.positions == Board.SPAWNS, "Cancelled turn stays at the sampled angle")
	s.reset()
	check(s.headings == initial and s.plan.orders.is_empty(), "Reset restores the starting view")


func _replan() -> void:
	var s := Session.new()
	var p := s.plan
	s.queue_move([0], Vector2(-4, 4))
	s.face([0], Board.SPAWNS[0], false)
	var revision := p.revision
	check(not p.move_order(1, 0) and not p.remove_order(0) and p.revision == revision,
			"Moving the origin onto its own target is rejected atomically")
	check(not s.retarget_move(0, Board.SPAWNS[0]) and not p.apply_edits([Edit.insert(0, Session.FACE, 1)]),
			"Invalid destination and raw turn without point cannot commit")
	p.execute()
	s.advance(0.1)
	p.paused = true
	check(s.face([0], Vector2(-5, 4), false).is_empty(), "Append a turn while the route is frozen")
	p.paused = false
	s.advance(5)
	check(s.positions[0] == Vector2(-4, 4) and s.headings[0].is_equal_approx(Vector2.LEFT),
			"Turn uses the actual arrival point")


func _turn_trace(step: float) -> Array:
	var s := Session.new()
	s.queue_move([1], Vector2(-4, -2))
	s.face([1], Vector2(-2, -2.5), false)
	s.queue_action([1], "Observe")
	s.face([1], Vector2(-6, -2), false)
	s.face([2, 3], Vector2(-1, 2), false)
	s.plan.execute()
	_drain(s, step)
	var trace := [s.positions.duplicate(), s.headings.duplicate(), _public(s.contacts())]
	for order: Session.Order in s.plan.orders:
		check(order.state == State.DONE, "Complete replayed order")
		trace.append([order.id, order.since, order.finished_at, order.result])
	for event: Session.Plan.Event in s.plan.events:
		trace.append([event.time, event.kind, event.order_id])
	return trace
