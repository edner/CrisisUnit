extends "res://tests/test_contacts.gd"
## Public geometry, command ownership, cover and temporary observation.
const Role = Session.Layout.Role
const CORNER := Vector2(-5.5, 1)
const BEHIND_WALL := Vector2(-5.5, -3)
const TEAM: Array[int] = [0, 1, 2, 3]


func _initialize() -> void:
	_solo()
	_layouts()
	_shared_corner()
	_interrupted_join()
	_conflicts()
	_replan_cover()
	_held_peek()
	var reference := _trace_cover(2)
	for step: float in [0.01, 0.03, 0.25, 0.5, 1]:
		check(_trace_cover(step) == reference, "Same cover, reports and events at step %s" % step)
	print("Cover: %d failures" % failures)
	quit(1 if failures else 0)


func _solo() -> void:
	var s := Session.new()
	var p := s.plan
	check(s.live_move([0], CORNER).is_empty(), "Get to the reported corner")
	s.advance(3)
	check(s.cover.is_empty(), "Ordinary arrivals keep Move semantics")
	check(s.take_cover([0], CORNER, true).is_empty() and s.routes[1].points.size() == 1,
			"An agent already there can settle without another walk")
	s.advance(2)
	check(s.positions[0] == CORNER and s.cover[0].role == Role.STAND and s.protected_from(0, BEHIND_WALL)
			and not s.protected_from(0, Vector2(-4, 1)), "Only the actual wall shields the settled agent")
	s.live_action([0], &"Observe")
	s.advance(0.2)
	p.paused = true
	var at := s.lean(0)
	var seen := _public(s.contacts())
	s.advance(10)
	check(at.length() > 0 and at.length() < s.cover[0].lean.length() and at == s.lean(0)
			and seen == _public(s.contacts()), "Pause freezes the partial peek")
	p.paused = false
	s.advance(0.35)
	check(s.positions[0] == CORNER and not s.protected_from(0, BEHIND_WALL) and s.contacts()[1].visible,
			"Peek gains a real sightline, temporarily giving up protection")
	p.cancel(2)
	check(s.lean(0).is_zero_approx() and not s.contacts()[1].visible and s.contacts()[1].role.is_empty()
			and s.protected_from(0, BEHIND_WALL), "Interrupted observation returns without identifying")
	s.live_action([0], &"Observe")
	s.advance(2)
	var ghost := s.contacts()[1]
	check(ghost.id == 2 and ghost.role == "Suspect" and not ghost.visible and p.orders[3].result.contains("C2")
			and not s.communicate([0], 2, true).is_empty(), "Identify at the exposed viewpoint, then freeze the ghost")
	s.face([0], Vector2(-6, 3), true)
	s.advance(1)
	check(s.cover.has(0) and s.protected_from(0, BEHIND_WALL), "Face does not abandon cover")
	s.live_move([0], Board.SPAWNS[0])
	check(s.cover.is_empty() and not s.protected_from(0, BEHIND_WALL), "Move leaves immediately")
	s.reset()
	check(s.cover.is_empty() and s.routes.is_empty() and s.lean(0) == Vector2.ZERO, "No state after Reset")


func _layouts() -> void:
	var s := Session.new()
	var revision := s.plan.revision
	var original := _public(s.contacts())
	var preview := s.preview_cover(TEAM, CORNER, true)
	check(preview.error.is_empty() and preview.slots.size() == TEAM.size() and s.plan.revision == revision
			and s.plan.events.is_empty() and _public(s.contacts()) == original and s.routes.is_empty(),
			"Preview cannot publish contacts, events or routes")
	check(s.take_cover(TEAM, CORNER, true).is_empty(), "A pair and two support positions fit the short wall")
	s.advance(6)
	check(s.cover.size() == 4 and s.cover[0].role == Role.STAND and s.cover[1].role == Role.LOW
			and s.cover[2].role == Role.SUPPORT and s.cover[3].role == Role.SUPPORT,
			"Roles match the selection order")
	for actor: int in TEAM:
		var goal := s.positions[actor]
		var count := 2 if actor < 2 else 1
		check(goal == preview.slots[actor].point and s.map.walkable(goal) and s.positions.count(goal) == count,
				"Only the complementary front pair shares the previewed point")
	check(not s.protected_from(2, BEHIND_WALL), "Support never inherits the front pair's protection")
	s.reset()
	check(s.take_cover(TEAM, Vector2(-1, 1), false, true).is_empty(), "Line fits a longer wall")
	s.plan.execute()
	s.advance(6)
	for actor: int in TEAM:
		check(s.positions[actor].y == 1.0 and s.cover[actor].role != Role.SUPPORT, "Line follows the wall")
	s.reset()
	s.take_cover([0], CORNER, true, true)
	s.advance(4)
	check(s.cover[0].role == Role.LOW, "A lone agent can crouch")


func _shared_corner() -> void:
	var s := Session.new()
	var p := s.plan
	var at := p.elapsed
	var count := p.events.size()
	check(s.switch_posture([0]).is_empty() and s.low[0] and s.switch_posture([0]).is_empty()
			and not s.low[0] and p.elapsed == at and p.events.size() == count, "Posture toggles twice without a tick")
	s.take_cover([0], CORNER, true, true)
	s.advance(3)
	check(s.cover[0].role == Role.LOW and s.low[0], "First arrival crouches")
	var revision := p.revision
	check(not s.take_cover([1], CORNER, true, true).is_empty() and not s.live_move([1], CORNER).is_empty()
			and p.revision == revision, "Same posture and ordinary Move cannot stack")
	var preview := s.preview_cover([1], CORNER, true)
	check(preview.joining == 0 and preview.error.is_empty() and p.revision == revision,
			"Read-only preview offers the standing place")
	check(s.take_cover([1], CORNER, true).is_empty(), "Independent standing agent can join")
	check(not s.switch_posture([0]).is_empty() and s.low[0], "Preserve the incoming reservation")
	s.advance(3)
	check(s.positions[0] == CORNER and s.positions[1] == CORNER and s.partner_of(1) == 0
			and s.cover[1].role == Role.STAND, "Two separate orders share exactly one cell")
	check(not s.take_cover([2], CORNER, true).is_empty() and not s.take_cover([2], CORNER, true, true).is_empty(),
			"Both heights reserved, never allow a third agent")
	check(not s.switch_posture([1]).is_empty() and not s.low[1], "Cannot duplicate the occupied height")
	var frozen := s.positions.duplicate()
	check(s.switch_posture([0, 1]).is_empty() and not s.low[0] and s.low[1] and s.positions == frozen
			and s.cover[0].role == Role.STAND and s.cover[1].role == Role.LOW, "Immediate paired swap stays in place")
	s.live_move([0], Board.SPAWNS[0])
	s.advance(3)
	check(s.partner_of(1) < 0 and s.cover[1].role == Role.LOW and s.take_cover([2], CORNER, true).is_empty(),
			"Only departing member releases a place")
	s.advance(4)
	check(s.partner_of(1) == 2, "Replacement member joins")
	s.reset()
	s.live_move([0], CORNER)
	s.advance(3)
	s.switch_posture([0])
	check(s.take_cover([1], CORNER, true).is_empty(), "Standing member can join an idle crouched agent")
	s.advance(3)
	check(s.partner_of(1) == 0 and not s.protected_from(0, BEHIND_WALL), "No protection granted by proximity")
	s.reset()
	s.take_cover([0], CORNER, false, true)
	check(s.take_cover([1], CORNER, false).is_empty() and not s.take_cover([2], CORNER, false).is_empty(),
			"Two separate draft orders reserve one height each")
	check(p.edit_timing(1, 2.0, &""), "Retain compatibility after editing")
	p.execute()
	s.advance(1)
	p.paused = true
	check(not s.switch_posture([0]).is_empty() and s.low[0] and p.edit_timing(1, 2.5, &""),
			"Paused edits keep the first occupant and the reserved height")
	p.paused = false
	s.advance(5)
	check(s.partner_of(1) == 0 and p.orders[1].state == State.DONE, "Delayed arrival remains valid")
	s.reset()
	s.take_cover([0, 1], CORNER, true, false, null, true)
	s.advance(0.1)
	p.cancel(1)
	s.advance(4)
	check(s.cover.size() == 1 and s.low[0] and s.partner_of(0) < 0 and s.routes.is_empty(),
			"Cancelled partner frees the other posture")
	s.reset()
	s.take_cover([0, 1], Vector2(-2, 1), true)
	s.advance(4)
	check(s.positions[0] != s.positions[1], "Pair stays separate away from a corner")
	s.reset()
	s.take_cover([0, 1], CORNER, true, true)
	s.advance(4)
	check(s.positions[0] != s.positions[1], "Line keeps distinct destinations")
	var second_end := s.positions[1]
	check(s.low[1] and s.take_cover([2], second_end, true).is_empty(),
			"An independent standing agent can join the low member at the other end of a line")
	s.advance(5)
	check(s.partner_of(1) == 2 and s.positions[0] != second_end, "Keep the first member in place")
	s.reset()
	s.take_cover([0], Vector2(-2, 1), true, true)
	s.advance(4)
	check(not s.take_cover([1], s.positions[0], true).is_empty(), "No sharing in the middle of a wall")


func _interrupted_join() -> void:
	var s := Session.new()
	s.take_cover([0], CORNER, true)
	s.advance(3)
	s.take_cover([1], CORNER, true, true)
	s.advance(s.routes[1].duration + 0.1)
	check(s.low[1] and not s.cover.has(1), "Adopt the reserved height before settling")
	s.plan.cancel(1)
	check(s.positions[0] == s.positions[1] and s.partner_of(0) == 1 and not s.cover.has(1)
			and not s.take_cover([2], CORNER, true, true).is_empty(),
			"Interrupted settling keeps complementary heights without awarding cover")
	s.reset()
	s.take_cover([0], CORNER, true, true)
	s.advance(3)
	s.take_cover([1], CORNER, true)
	s.advance(0.1)
	s.plan.cancel(1)
	check(s.switch_posture([0]).is_empty() and s.take_cover([2], CORNER, true, true).is_empty(),
			"An interrupted approach releases the height reservation immediately")
	check(not s.switch_posture([3, 2]).is_empty() and not s.low[3], "Mixed availability rejects the whole switch")


func _held_peek() -> void:
	var s := Session.new()
	var p := s.plan
	s.take_cover([0], CORNER, true)
	s.advance(4)
	s.live_action([0], &"Observe", true)
	var first := p.orders.back() as Session.Order
	s.advance(0.6)
	check(first.held and s.contacts()[1].visible and s.contacts()[1].role.is_empty(),
			"Only public detection is available during a partial peek")
	s.release_peek([first])
	check(not p.running and first.state == State.DONE and first.result.contains("before identification")
			and s.lean(0).is_zero_approx() and s.contacts()[1].role.is_empty()
			and not s.contacts()[1].visible and s.protected_from(0, BEHIND_WALL),
			"Early release retracts without granting identification")
	s.live_action([0], &"Observe", true)
	var tap := p.orders.back() as Session.Order
	s.advance(0.24)
	s.release_peek([tap])
	s.advance(2)
	check(tap.finished_at == Session.OBSERVE_SECONDS and s.contacts()[1].role == "Suspect",
			"A brief tap keeps Observe timing and identification")
	s.live_action([0], &"Observe", true)
	var threshold := p.orders.back() as Session.Order
	s.advance(0.25)
	s.release_peek([threshold])
	check(threshold.finished_at == 0.25, "The hold threshold is inclusive")
	s.reset()
	s.take_cover([0, 1], CORNER, true)
	s.advance(4)
	s.live_action([0, 1], &"Observe", true)
	var stale := p.orders[3]
	s.reset()
	s.take_cover([0, 1], CORNER, true)
	s.advance(4)
	s.live_action([0, 1, 2], &"Observe", true)
	var pair: Array[Session.Order] = [p.orders[2], p.orders[3]]
	s.advance(3)
	check(pair[0].held and pair[1].held and p.orders[4].state == State.DONE
			and not s.lean(0).is_zero_approx() and not s.lean(1).is_zero_approx()
			and not s.live_move([0], Board.SPAWNS[0]).is_empty(),
			"Only the two corner members keep their lanes while the third finishes normally")
	p.cancel(pair[0].id)
	s.release_peek([stale])
	check(s.lean(0).is_zero_approx() and not s.lean(1).is_zero_approx() and pair[1].held,
			"Cancellation is selective and a stale ID cannot release another order")
	p.paused = true
	s.queue_action([1], "Hold")
	s.release_peek(pair)
	check(p.paused and pair[1].state == State.ACTIVE and p.orders[5].state == State.WAITING,
			"Releasing does not unpause or start the next order")
	p.paused = false
	s.advance(0.1)
	check(pair[0].state == State.CANCELLED and pair[1].state == State.DONE and pair[1].finished_at == 3
			and p.orders[5].since == 3 and s.lean(1).is_zero_approx(), "Resume publishes return before the successor")
	s.reset()
	s.take_cover([0], CORNER, true)
	s.advance(4)
	s.live_action([0], &"Observe", true)
	var held := p.orders[1]
	s.live_action([1], &"Hold")
	p.completed.connect(func(id: int) -> void:
		if id == 2:
			s.release_peek([held])
	, CONNECT_ONE_SHOT)
	s.advance(3)
	check(not p.running and held.finished_at == 1.2, "Release requested from a completion signal is retained")


func _conflicts() -> void:
	var s := Session.new()
	var p := s.plan
	var revision := p.revision
	check(not s.take_cover(TEAM, CORNER, false, true).is_empty()
			and not s.take_cover([0], Vector2(6, 4), false).is_empty()
			and not s.take_cover(TEAM, Vector2(-4.5, 0), true).is_empty()
			and not s.take_cover([0], Vector2.INF, true).is_empty()
			and not p.apply_edits([Edit.insert(0, Session.COVER, 1)])
			and p.revision == revision and p.orders.is_empty() and s.routes.is_empty(), "Invalid layouts are atomic")
	s.queue_move([3], CORNER)
	check(not s.take_cover([0], CORNER, false).is_empty() and p.orders.size() == 1,
			"Cover honors pending Move reservations")
	s.reset()
	s.take_cover([0], CORNER, true)
	s.advance(0.1)
	check(not s.live_move([0, 1], Vector2(-2, 4)).is_empty() and p.first_pending(1) < 0,
			"A live redirect cannot interrupt Cover")
	var here := s.positions[0]
	p.cancel(0)
	check(s.positions[0] == here and s.cover.is_empty() and s.routes.is_empty(), "Aborted approach grants no cover")
	s.take_cover([1], CORNER, true)
	s.advance(5)
	check(s.cover.has(1), "Cancellation releases the position")
	s.reset()
	s.take_cover([0], CORNER, false)
	s.queue_action([1], "Hold")
	check(p.synchronize([0, 1]), "Protect the cover start as a barrier")
	s.map = Board.new([])
	p.execute()
	s.advance(5)
	check(p.orders[0].state == State.FAILED and p.orders[1].state == State.CANCELLED and s.cover.is_empty()
			and s.routes.is_empty(), "A removed wall rejects the whole start even if the floor stays open")
	check(not s.take_cover([0], CORNER, true).is_empty(), "No invented walls in an empty map")


func _replan_cover() -> void:
	var s := Session.new()
	var p := s.plan
	s.queue_action([0], "Hold")
	p.execute()
	s.advance(0.1)
	p.paused = true
	check(s.take_cover([0, 1], CORNER, false).is_empty() and p.synchronize([1, 2])
			and p.edit_timing(1, 0.3, &"") and not s.retarget_move(1, Vector2(-3, 3)),
			"Paused Cover preserves slots through timing and synchronization")
	check(p.elapsed == 0.1 and s.cover.is_empty() and s.positions == Board.SPAWNS, "Draft poses stay private")
	p.paused = false
	s.advance(6)
	check(p.orders[1].since == p.orders[2].since and s.cover.size() == 2, "Shared start and independent arrivals")
	s.reset()
	s.take_cover([0], CORNER, false)
	s.queue_move([0], Vector2(-4, 4))
	check(p.remove_order(0) and not s.routes.has(0) and s.routes[1].points[0] == Board.SPAWNS[0],
			"Removing Cover rebuilds the next route and drops its reservation")


func _trace_cover(step: float) -> Array:
	var s := Session.new()
	s.take_cover([0], CORNER, false)
	s.queue_action([0], "Observe")
	s.plan.execute()
	_drain(s, step)
	var trace := [s.positions.duplicate(), s.headings.duplicate(), _public(s.contacts()), s.cover[0].role]
	s.take_cover([1], CORNER, true, true)
	_drain(s, step)
	check(s.partner_of(0) == 1 and s.switch_posture([0, 1]).is_empty(), "Independent arrivals and swap")
	trace.append([s.positions.duplicate(), s.headings.duplicate(), s.low.duplicate(), _public(s.contacts())])
	s.live_action([0, 1], &"Observe", true)
	var held: Array[Session.Order] = [s.plan.orders[s.plan.first_pending(0)], s.plan.orders[s.plan.first_pending(1)]]
	s.live_action([2], &"Hold")
	for i: int in range(300):
		if s.plan.elapsed >= 2.5 - Session.Plan.TIME_EPSILON:
			break
		s.advance(minf(2.5 - s.plan.elapsed, step))
	trace.append([s.lean(0), s.lean(1), _public(s.contacts())])
	s.release_peek(held)
	check(not s.plan.running and held[0].finished_at == held[1].finished_at
			and is_equal_approx(held[0].finished_at, 2.5), "Release a pair in one batch")
	trace.append([s.lean(0), s.lean(1), _public(s.contacts())])
	for event: Session.Plan.Event in s.plan.events:
		trace.append([event.time, event.kind, event.order_id])
	return trace
