extends "res://tests/test_command_lab.gd"
## Independent CU-005CR regressions. Use real orders, simulation times and viewport input.
const Session = Lab.Session
const State = Session.Plan.State
const WEST := Vector2(-5.5, 0.5)
const STRAIGHT := Vector2(-1, -4)
const CELL := Vector2(-5.5, 1)


func _run() -> void:
	_delayed_pair()
	_pair_replay()
	_departure()
	_arrival()
	_render_samples()
	_interruptions()
	_focus_loss()
	_lost_wall()
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1152, 720)
	lab = Scene.instantiate()
	lab.session.map = LabMap.new([])
	root.add_child(lab)
	lab.set_process(false)
	await process_frame
	await process_frame
	await _geometry()
	_preview()
	_departure_hud()
	print("Cover reliability window ", root.size)
	print("Cover reliability: %d failures" % failures)
	quit(1 if failures else 0)


func _delayed_pair() -> void:
	var s := Session.new()
	var p := s.plan
	check(s.take_cover([0], WEST, true).is_empty(), "First standing occupant")
	s.advance(3)
	check(s.take_cover([0, 1], WEST, false, false, null, true).is_empty()
			and p.edit_timing(1, 5, &"") and p.execute(), "A1 plans Low later, A2 requests Stand")
	s.advance(3)
	check(p.cancel(1), "Cancel only the delayed order")
	print("T-01 positions=", s.positions.slice(0, 2), " low=", s.low.slice(0, 2),
			" A2=", State.keys()[p.orders[2].state], " ", p.orders[2].failure_reason)
	check(s.positions[0] == CELL and not s.low[0] and s.positions[1] != CELL
			and p.orders[2].state == State.FAILED and p.orders[2].failure_reason.contains("occupied")
			and s.cover.keys() == [0] and s.routes.is_empty(), "T-01: a waiting partner cannot free Stand")


func _pair_replay() -> void:
	for crouched: bool in [false, true]:
		for outcome: String in ["cancel", "fail", "delay", "interrupt", "settle"]:
			var reference := _pair_trace(2.0, crouched, outcome)
			for step: float in [0.007, 0.01, 0.03, 0.25, 0.5, 1.0]:
				check(_pair_trace(step, crouched, outcome) == reference,
						"Pair event and pose replay at %s s, %s" % [step, outcome])
	print("Pair replay: 2 heights x 5 outcomes x 7 frame sizes")


func _pair_trace(step: float, crouched: bool, outcome: String) -> Array:
	var s := Session.new()
	var p := s.plan
	s.take_cover([0], WEST, true, crouched)
	s.advance(3)
	var delay := 0.2 if outcome == "settle" else 5.0
	check(s.take_cover([0, 1], WEST, false, false, null, not crouched).is_empty()
			and p.edit_timing(1, delay, &"") and p.execute(), "Plan two independent lanes")
	check(p.orders[2].dependencies.is_empty() and p.orders[2].sync_id < 0 and p.orders[2].since == 0.0,
			"Pair adds neither a barrier nor an ordering edge")
	_until(s, 0.1, step)
	match outcome:
		"cancel":
			p.cancel(1)
		"fail":
			p.fail(1, "Independent failure")
		"interrupt":
			p.fail(2, "Approach failed")
		"settle":
			_until(s, 0.3, step)
			p.cancel(1)
	_until(s, 6, step)
	check(not p.running and s.routes.is_empty(), "Every Pair case drains")
	if outcome == "settle":
		check(s.partner_of(0) == 1 and s.low[0] != crouched and s.low[1] == crouched
				and not s.cover.has(0) and s.cover.has(1), "A reached height survives interrupted settlement")
	else:
		var completed := outcome in ["delay", "interrupt"]
		check(s.positions[0] == CELL and s.positions[1].distance_to(CELL) >= 2 * LabMap.RADIUS
				and s.low[0] == (not crouched if completed else crouched)
				and p.orders[2].state == State.FAILED and s.partner_of(0) < 0,
				"Only the actor's own order can change the occupied height")
		check((p.orders[1].state == State.DONE) == completed, "One failed lane never cancels the other")
	var trace := [s.positions.duplicate(), s.headings.duplicate(), s.low.duplicate(), s.cover.keys()]
	for event: Session.Plan.Event in p.events:
		trace.append([event.time, event.order_id, event.kind, event.reason])
	return trace


func _until(s: Session, at: float, step: float) -> void:
	while s.plan.running and s.plan.elapsed + Session.Plan.TIME_EPSILON < at:
		var before := s.plan.elapsed
		s.advance(minf(step, at - before))
		if s.plan.elapsed <= before:
			check(false, "Pair replay stalled at %s" % before)
			return
		if s.committed_position(0) == CELL and s.committed_position(1) == CELL:
			check(s.low[0] != s.low[1] and s.partner_of(0) == 1, "Never overlap at the same height")


func _departure() -> void:
	var s := Session.new()
	s.take_cover([0, 1], WEST, true)
	s.advance(3)
	var initial := s.low.duplicate()
	check(not s.take_cover([0, 1], WEST, true, false, null, true).is_empty()
			and s.low == initial, "An in-place swap requires an explicit posture change")
	check(s.live_move([0, 1], Vector2(-4, 3)).is_empty(), "Depart independently")
	s.plan.cancel(2)
	s.plan.fail(3, "Stop before first tick")
	check(s.partner_of(0) == 1 and not s.switch_posture([0]).is_empty() and s.low == initial
			and s.cover.is_empty(), "An aborted departure does not vacate a height")
	s.reset()
	s.live_move([0], CELL)
	s.advance(3)
	s.switch_posture([0])
	s.take_cover([1], WEST, true)
	s.advance(3)
	check(s.queue_move([0], Vector2(-4, 3)).is_empty() and not s.switch_posture([1]).is_empty()
			and s.partner_of(1) == 0, "A queued departure after Move cannot release the occupied height")


func _arrival() -> void:
	for wall: Vector2 in [WEST, STRAIGHT]:
		var s := Session.new()
		s.take_cover([0], wall, true, true)
		var route := s.routes[0]
		s.advance(route.duration + 0.1)
		s.plan.cancel(0)
		print("T-02a wall=", wall, " low=", s.low[0], " protected=", s.cover.has(0))
		check(s.low[0] and s.positions[0] == route.points[-1] and not s.cover.has(0),
				"T-02a: interrupting settlement preserves Low at " + str(wall))
	var s := Session.new()
	s.take_cover([0], WEST, true, true)
	s.advance(s.routes[0].duration + 0.002)
	print("T-02b time=", s.plan.elapsed, " low=", s.low[0], " occupied=", s._corners.has(0), " pos=", s.positions[0])
	check(not s.low[0] and not s._corners.has(0) and s.positions[0] != CELL,
			"T-02b: render time cannot commit an arrival between ticks")
	s.advance(0.005)
	check(s.low[0] and s._corners.has(0) and s.positions[0] == CELL and not s.cover.has(0),
			"Position, height and corner commit together before protection")


func _render_samples() -> void:
	var s := Session.new()
	s.take_cover([0], WEST, true, true)
	s.advance(0.1)
	var point := s.committed_position(0)
	var heading := s._headings[0]
	var events := s.plan.events.duplicate()
	var at := s.contacts()[0].seen_at
	s.advance(0.006)
	check(s.committed_position(0) == point and s._headings[0] == heading and s.positions[0] != point
			and s.headings[0] != heading and s.visible_path(0)[0] == s.positions[0]
			and s.plan.events == events and s.contacts()[0].seen_at == at, "Only the drawn pose advances between samples")
	var distance := point.distance_to(CELL)
	for i: int in range(400):
		s.advance(0.001)
		var gap := s.positions[0].distance_to(CELL)
		check(gap <= distance and s.visible_path(0)[0].is_equal_approx(s.positions[0])
				and (gap == 0) == s.low[0], "Last approach frame and route agree without rewinding")
		distance = gap


func _interruptions() -> void:
	for wall: Vector2 in [WEST, STRAIGHT]:
		for offset: float in [-0.002, 0.002, 0.10]:
			for cancel: bool in [false, true]:
				var s := Session.new()
				s.take_cover([0], wall, true, true)
				var route := s.routes[0]
				s.advance(route.duration + offset)
				s.plan.paused = true
				var original := [s.committed_position(0), s.low[0], s._corners.keys(), s.plan.elapsed]
				s.advance(4)
				check(original == [s.committed_position(0), s.low[0], s._corners.keys(), s.plan.elapsed],
						"Paused interpolation does not commit a pose")
				if cancel:
					s.plan.cancel(0)
				else:
					s.plan.fail(0, "Interrupted")
				var reached := offset > 0
				check((s.committed_position(0) == route.slot.point) == reached and s.low[0] == reached
						and s._corners.has(0) == (reached and wall == WEST) and s.cover.is_empty()
						and s.positions[0] == s.committed_position(0), "Terminal sample preserves exactly the reached pose")
				s.reset()
				check(s.positions == LabMap.SPAWNS and not s.low.has(true) and s._corners.is_empty()
						and s.routes.is_empty() and s.plan.events.is_empty(), "Reset clears both pose layers")


func _focus_loss() -> void:
	var s := Session.new()
	s.take_cover([0], WEST, true)
	s.advance(2)
	s.live_action([0], &"Observe", true)
	var peek := s.plan.orders[1]
	s.release_peek([peek], false)
	print("T-04 zero-age focus loss=", State.keys()[peek.state])
	check(peek.state == State.DONE and peek.finished_at == 0 and s.protected_from(0, Vector2(-5.5, -3)),
			"T-04: immediate focus loss returns without waiting for a frame")
	s.live_action([0], &"Observe", true)
	peek = s.plan.orders[2]
	s.plan.paused = true
	s.release_peek([peek], false)
	check(peek.state == State.ACTIVE and s.plan.paused, "A zero-age release respects pause")
	s.plan.paused = false
	s.advance(0.1)
	check(peek.state == State.DONE and peek.finished_at == 0, "Resume consumes release at the same instant")


func _lost_wall() -> void:
	var s := Session.new()
	s.take_cover([0], WEST, true)
	s.advance(2)
	s.live_action([0], &"Observe", true)
	s.advance(0.3)
	s.map = LabMap.new([])
	s.advance(0.1)
	check(s.plan.orders[1].state == State.FAILED and s.lean(0) == Vector2.ZERO
			and s.cover.is_empty() and not s.can_peek(0), "Removing a wall revokes exposure and protection")


func _seen_by_first(s: Session, point: Vector2) -> bool:
	for report: Session.Knowledge.Report in s.contacts():
		if report.position == point and report.visible and report.sources.has(0):
			return true
	return false


func _geometry() -> void:
	var old := _screen(Vector2(-2, -0.25))
	var s := lab.session
	var obstacles := lab.world.obstacles
	check(not lab.camera.hits_block(old) and obstacles.get_child_count() == 0,
			"The map injected before scene entry supplies the first render")
	s.map = LabMap.new()
	check(lab.camera.hits_block(old) and obstacles.get_child_count() > 0, "Default wall")
	s.map = LabMap.new([])
	print("T-03 empty map, old wall hit=", lab.camera.hits_block(old))
	check(not lab.camera.hits_block(old) and obstacles.get_child_count() == 0,
			"T-03: removed wall no longer blocks picking")
	_click(old)
	check(s.routes.has(0), "Ground click through a removed wall")
	_key(KEY_R, true)
	var block := Rect2(-4.5, -0.5, 1, 1)
	var target := Vector2(-4, -2)
	var origin := LabMap.SPAWNS[0]
	var subject := Vector2(-3, -3)
	check(s.map.route(origin, target).size() == 2 and s.map.has_line_of_sight(origin, target)
			and _seen_by_first(s, subject),
			"Unobstructed control")
	var custom := LabMap.new([block])
	s.live_move([0], target)
	s.advance(0.1)
	var last := s.committed_position(0)
	s.map = custom
	check(s.visible_path(0).is_empty(), "Do not draw a route through the replacement wall")
	await process_frame
	s.advance(2)
	check(s.plan.orders[0].state == State.FAILED and s.committed_position(0) == last
			and s.routes.is_empty(), "A replaced map cannot send an active agent through a new obstacle")
	_key(KEY_R, true)
	check(not _seen_by_first(s, subject), "The replacement also removes A1 from the contact's sources")
	var face := _screen(Vector2(-4, 0.5), 0.4)
	var mesh := obstacles.get_child(0) as MeshInstance3D
	check(Vector2(mesh.position.x, mesh.position.z) == block.get_center() and lab.camera.hits_block(face)
			and lab.camera.cover_point(face).distance_to(Vector2(-4, 0.5)) < 0.05,
			"Custom wall mesh and nearest hit coincide")
	check(not custom.walkable(block.get_center()) and custom.route(origin, target).size() > 2
			and not custom.has_line_of_sight(origin, target), "The same wall detours the route and blocks sight")
	_click(face)
	check(s.plan.orders.is_empty(), "Custom mesh blocks a ground Move")
	_key(KEY_Z)
	_motion(face)
	check(lab.overlay.cover_preview.slots[0].wall == block, "Cover picks the visible wall")
	_click(face)
	_key(KEY_ENTER)
	lab._process(3)
	check(s.cover.has(0) and s.cover[0].wall == block, "The custom wall can be occupied")
	_key(KEY_R, true)
	check(s.map == custom and lab.camera.hits_block(face) and lab.world.units.size() == 4,
			"Reset preserves session geometry and unit identity")
	s.map = LabMap.new()


func _preview() -> void:
	var wall := _screen(WEST, 0.4)
	_key(KEY_Z)
	_click(wall)
	check(lab.session.plan.orders.size() == 1, "A1 reserves the corner")
	print("T-07 disabled with order=", lab.hud._posture.disabled)
	check(lab.hud._posture.disabled, "T-07: posture disabled when committed")
	_key(KEY_2)
	_key(KEY_Z)
	_motion(wall)
	check(lab.overlay.cover_preview.error.contains("reserved"), "A2 sees A1's reservation")
	_key(KEY_DELETE)
	print("T-05 after Delete=", lab.overlay.cover_preview.error)
	check(lab.session.routes.is_empty() and lab.overlay.cover_preview.error.is_empty()
			and lab.hud._notice.text.contains("A2 Stand"), "T-05: stationary preview follows cancellation")

	_key(KEY_ESCAPE)
	_key(KEY_H)
	_key(KEY_ENTER)
	check(lab.hud._posture.disabled, "Active order disables posture")
	_key(KEY_TAB)
	_key(KEY_1)
	check(lab.hud._posture.disabled and lab.hud._posture.tooltip_text.contains("Paused"),
			"Pause also disables an idle agent's immediate change")
	_key(KEY_Z)
	_motion(wall)
	_key(KEY_Z, true)
	check(not lab.hud._posture.disabled and not lab.session.low[0]
			and lab.overlay.cover_preview.slots[0].role == Session.Layout.Role.LOW,
			"Paused planning can change the preview without changing the body")
	_key(KEY_R, true)
	check(not lab.hud._posture.disabled and lab.overlay.cover_preview == null,
			"Reset restores immediate posture and clears preview")


func _departure_hud() -> void:
	_key(KEY_2, true)
	_key(KEY_Z)
	_click(_screen(WEST, 0.4))
	_key(KEY_ENTER)
	lab._process(3)
	_key(KEY_2)
	_click(_screen(Vector2(-2, 3)))
	_key(KEY_1)
	check(lab.session.partner_of(0) == 1 and lab.hud._posture.disabled,
			"A1 cannot switch until A2 vacates the corner")
	lab._process(0.1)
	check(lab.session.plan.running and lab.session.posture_conflict([0]).is_empty()
			and not lab.hud._posture.disabled, "A1 can switch while A2 is still walking away")
