extends SceneTree
## Exercise the public projection and command adapter independently of rendering.
const Session = preload("res://scripts/world/lab_session.gd")
const Board = Session.LabMap
const State = Session.Plan.State
const Npc = preload("res://scripts/world/npc_state.gd")
const Knowledge = preload("res://scripts/world/team_knowledge.gd")
const Report = Knowledge.Report
const Edit = Session.Edit

var failures := 0


func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error(why)


func _initialize() -> void:
	_visibility()
	_privacy()
	_shared_memory()
	_observation()
	_dialogue()
	_replay_steps()
	print("Contacts: %d failures" % failures)
	quit(1 if failures else 0)


func _visibility() -> void:
	var board := Board.new()
	check(not board.has_line_of_sight(Vector2(0, 2), Vector2(4.5, 2)), "Wall occludes nearby contacts")
	check(board.has_line_of_sight(Vector2(-4, 2), Vector2(0.501, 2)), "No cutoff at the old range")
	check(not board.has_line_of_sight(Vector2(-4, 0.5), Vector2(0, 0.5)), "Touching a wall blocks sight")
	var headings: Array[Vector2] = [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.RIGHT]
	var origins: Array[Vector2] = [Vector2(-2, 2), Vector2(-4, -2), Vector2(0, 2), Vector2(3, -1.5)]
	var expected := [[], [0, 1, 3], [2], [2, 3]]
	var actors := Npc.scenario(42)
	for i: int in range(origins.size()):
		var seen: Array[int] = []
		for j: int in range(actors.size()):
			if board.sight(origins[i], headings[i], actors[j].position) != Board.Sight.HIDDEN:
				seen.append(j)
		check(seen == expected[i], "Two-area fixture at %s" % origins[i])


func _public(reports: Array[Report]) -> Array:
	var result := []
	for r: Report in reports:
		result.append([r.id, r.position, r.visible, r.sources.duplicate(), r.frontal_sources.duplicate(), r.role, r.reaction,
				r.round_id, snappedf(r.seen_at, 0.000001)])
	return result


func _privacy() -> void:
	var a := Session.new(3)
	var b := Session.new(11)
	# Same visible silhouettes, different hidden positions, states and profiles.
	b._people[0].position = Vector2(6, -4)
	b._people[0].state = Npc.State.RESOLVED
	b._people[2].suspect = true
	for s: Session in [a, b]:
		s.live_action([0], &"Hold")
		s.advance(2)
	check(_public(a.contacts()) == _public(b.contacts()), "Passive view cannot disclose private profiles or offscreen data")
	check(a.contacts()[0].confidence == Report.Confidence.DETECTED, "Passive contact is only detected")
	for s: Session in [a, b]:
		s.live_action([3], &"Observe")
		s.advance(2)
	check(a.contacts()[0].confidence == Report.Confidence.IDENTIFIED and a.contacts()[0].role != b.contacts()[0].role,
			"Only a successful observation reveals the changed visible profile")


func _shared_memory() -> void:
	var k := Knowledge.new()
	var board := Board.new()
	var headings: Array[Vector2] = [Vector2.RIGHT, Vector2.RIGHT]
	var agents: Array[Vector2] = [Vector2(-2, 2), Vector2(2, 2)]
	var npc := Npc.new(Vector2(-2, -2.5), false, false)
	var people: Array[Npc] = [npc]
	k.sample(board, agents, headings, people, 1, 0)
	check(k.reports().is_empty(), "No records, count or ID before discovery")
	agents[0] = Vector2(-4, -2)
	k.sample(board, agents, headings, people, 1, 1)
	var first := k.reports()[0]
	check(first.visible and first.role.is_empty() and first.sources == [0], "Detection is automatic and anonymous")
	agents[1] = Vector2(-3, -2)
	k.sample(board, agents, headings, people, 1, 2)
	check(k.reports().size() == 1 and k.reports()[0].sources == [0, 1], "Both agents share one contact")
	agents[0] = Vector2(-2, 2)
	npc.position = Vector2(-2, -2)
	k.sample(board, agents, headings, people, 1, 3, [1])
	var last := k.reports()[0]
	check(last.visible and last.sources == [1] and last.role == "Civilian", "Second observer updates the same ID")
	agents[1] = Vector2(2, 2)
	npc.position = Vector2(5, -4)
	npc.state = Npc.State.RESOLVED
	k.sample(board, agents, headings, people, 1, 4)
	var ghost := k.reports()[0]
	check(ghost.confidence == Report.Confidence.LAST_SEEN and ghost.id == first.id and ghost.position == last.position
			and ghost.reaction == last.reaction and ghost.seen_at == 3 and ghost.sources == [1],
			"Ghost is the last visible sample, never the first hidden sample")
	var frozen := _public(k.reports())
	ghost.position = Vector2.ZERO
	ghost.sources.clear()
	ghost.frontal_sources.clear()
	npc.position = Vector2(6, -4)
	k.sample(board, agents, headings, people, 2, 40, [0, 1])
	check(_public(k.reports()) == frozen, "Hidden changes, elapsed time and mutable copies cannot move a ghost")
	agents[0] = Vector2(6, -3)
	headings[0] = Vector2.UP
	k.sample(board, agents, headings, people, 2, 41)
	var found := k.reports()[0]
	check(found.id == first.id and found.visible and found.position == npc.position and found.sources == [0]
			and found.reaction == "Resolved" and k.reports().size() == 1, "Any agent can reacquire without Observe")


func _observation() -> void:
	var s := Session.new(42)
	var p := s.plan
	var initial := _public(s.contacts())
	check(s.contacts().size() == 1 and s.contacts()[0].sources == [2, 3], "Initial view from all agents")
	check(s.live_action([0], &"Observe").is_empty(), "Empty observation starts")
	s.advance(2)
	check(s.contacts()[0].role.is_empty() and p.orders[0].state == State.DONE, "Observer must have personal sight")
	s.live_action([2], &"Observe")
	s.advance(0.3)
	p.cancel(1)
	check(s.contacts()[0].role.is_empty(), "Interrupted observation reveals nothing")
	s.queue_action([2, 3], "Observe")
	p.synchronize([2, 3])
	var snapshots: Array[String] = []
	p.completed.connect(func(_id: int) -> void: snapshots.append(s.contacts()[0].role))
	p.execute()
	s.advance(0.3)
	p.paused = true
	var frozen := _public(s.contacts())
	s.advance(60)
	check(_public(s.contacts()) == frozen and s.contacts()[0].role.is_empty(), "Pause freezes both observation and time")
	p.paused = false
	s.advance(2)
	check(snapshots == ["Civilian", "Civilian"] and s.contacts().size() == 1,
			"Simultaneous observations commit once before callbacks")
	s.reset()
	check(_public(s.contacts()) == initial, "Reset clears acquired details and restores initial detection")
func _dialogue() -> void:
	var s := Session.new()
	var p := s.plan
	check(not s.communicate([0], 1, true).is_empty() and not s.communicate([2, 3], 1, false).is_empty()
			and not s.communicate([3], 42, true).is_empty() and p.orders.is_empty(),
			"Unknown contacts, groups and agents without sight cannot talk")
	check(s.communicate([2], 1, false).is_empty() and p.edit_timing(0, 0.1, &"")
			and p.orders[0].contact_id == 1, "Timing edits retain the stable target")
	var revision := p.revision
	var events := p.events.size()
	var duplicate := Edit.insert(3, Session.TALK, 1.2)
	duplicate.contact_id = 1
	check(not s.communicate([3], 1, false).is_empty() and not p.apply_edits([Edit.insert(0, &"Hold", 1), duplicate])
			and p.revision == revision and p.events.size() == events and p.orders.size() == 1,
			"Double reservation rejects even a raw edit atomically")
	check(p.remove_order(0) and s.communicate([3], 1, true).is_empty(), "Removal releases the target for Live")
	s.advance(0.2)
	check(s.contacts()[0].reaction == "Talking" and not s.communicate([2], 1, true).is_empty(),
			"Conversation is visible and exclusive")
	p.cancel(1)
	check(s.contacts()[0].reaction.is_empty() and s._people[2].conversations == 0,
			"Interrupted conversation restores the previous reaction")
	s.communicate([2], 1, false)
	p.execute()
	s.advance(3)
	check(s.contacts()[0].reaction == "Resolved" and not s.communicate([3], 1, true).is_empty()
			and s._people[2].conversations == 1, "Peaceful resolution commits once")
	s.reset()
	s.communicate([2], 1, true)
	s.advance(0.1)
	s._people[2].position = Vector2(6, -4)
	s.advance(1)
	check(p.orders[0].state == State.FAILED and p.orders[0].failure_reason == "Contact unavailable"
			and s._people[2].conversations == 0 and not s.contacts()[0].visible
			and not s.communicate([2], 1, true).is_empty(), "Sight loss fails cleanly and a ghost is not a target")
	s.reset()
	s.queue_move([2], Vector2(-3, 4))
	s.communicate([2], 1, false)
	s.queue_action([0], "Hold")
	check(p.synchronize([1, 2]), "Group future conversation with another action")
	p.execute()
	s.advance(10)
	check(p.orders[1].state == State.FAILED and p.orders[2].state == State.CANCELLED
			and p.orders[2].since < 0 and s._people[2].conversations == 0,
			"Lost personal sight rejects the whole barrier even when a peer sees the contact")


func _drain(s: Session, step: float) -> void:
	for i: int in range(500):
		if not s.plan.running:
			return
		s.advance(step)
	check(false, "Scenario must drain")


func _replay(s: Session, step: float) -> Array:
	var trace := []
	s.queue_move([1], Vector2(-4, -2))
	s.queue_action([1], "Observe")
	s.plan.execute()
	_drain(s, step)
	var suspect := -1
	for item: Report in s.contacts():
		if item.role == "Suspect":
			suspect = item.id
	check(suspect > 0, "Identify a newly visible suspect")
	trace.append([s.headings.duplicate(), _public(s.contacts())])
	for i: int in range(2):
		check(s.communicate([1], suspect, true).is_empty(), "Start dialogue with identified contact")
		_drain(s, step)
		trace.append([s.headings.duplicate(), _public(s.contacts())])
		if s.contacts()[suspect - 1].reaction == "Resolved":
			break
	check(s.contacts()[suspect - 1].reaction == "Resolved", "One or two conversations resolve the contact")
	s.live_move([1], Board.SPAWNS[1])
	_drain(s, step)
	var lost := s.contacts()[suspect - 1]
	check(not lost.visible and lost.seen_at > 0 and lost.seen_at < s.plan.elapsed,
			"Ghost records the last visible tick even when the whole Move fits in one frame")
	trace.append([s.headings.duplicate(), _public(s.contacts())])
	for npc: Npc in s._people:
		trace.append([npc.position, npc.state, npc.conversations, npc.stressed])
	for event: Session.Plan.Event in s.plan.events:
		trace.append([event.round_id, snappedf(event.time, 0.000001), event.kind, event.order_id, event.reason])
	return trace


func _replay_steps() -> void:
	var outcomes: Array[int] = []
	for value: int in range(8):
		var s := Session.new(value)
		var reference := _replay(s, 2.0)
		if not outcomes.has(s._people[1].conversations):
			outcomes.append(s._people[1].conversations)
		for step: float in [0.03, 0.25, 0.5, 1.0]:
			s.reset()
			check(_replay(s, step) == reference, "Seed %d after Reset at step %s" % [value, step])
	check(outcomes.size() == 2, "The seeded cases cover both dialogue outcomes")
