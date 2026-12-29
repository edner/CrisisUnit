extends SceneTree

const Session = preload("res://scripts/world/lab_session.gd")
const LabMap = preload("res://scripts/world/lab_map.gd")
const Plan = preload("res://scripts/command_plan.gd")
const MoveRoute = preload("res://scripts/world/move_route.gd")
var failures := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _initialize() -> void:
	_navigation()
	_group()
	_occupied_destination()
	_schedule()
	_named_groups()
	_interrupt_move()
	_navigation_failure()
	_occupied_on_arrival()
	print("Lab session: %d failures" % failures)
	quit(1 if failures else 0)


func _navigation() -> void:
	var map := LabMap.new()
	var start := LabMap.SPAWNS[1]
	var target := LabMap.pad(1)
	var path := map.route(start, target)
	check(path.size() > 2 and path[0] == start and path[-1] == target, "Detour around central block")
	check(path == map.route(start, target), "Stable path")
	check(map.route(start, Vector2(-2, 0)).is_empty(), "Solid cell")
	check(map.route(start, Vector2(-7, 1)).is_empty(), "Board edge clearance")
	var divider: Array[Rect2] = [Rect2(-0.5, -5, 1, 10)]
	var split := LabMap.new(divider)
	check(split.route(start, Vector2(3, 0)).is_empty(), "No partial route across a divider")
	# Check every segment of every reachable route from A2 against the actual footprints.
	for x: int in range(-13, 14):
		for y: int in range(-9, 10):
			var goal := Vector2(x, y) * LabMap.CELL
			var route := map.route(start, goal)
			if route.is_empty():
				continue
			check(route[-1] == goal, "Path reaches requested cell")
			for i: int in range(1, route.size()):
				for block: Rect2 in LabMap.BLOCKS:
					var box := AABB(LabMap.world(block.position), LabMap.world(block.size, 1)).grow(LabMap.RADIUS)
					check(box.intersects_segment(LabMap.world(route[i - 1]), LabMap.world(route[i])) == null,
							"No wall or corner clipping")


func _group() -> void:
	var session := Session.new()
	var team: Array[int] = [0, 1, 2, 3]
	check(not session.queue_move([], Vector2.ZERO).is_empty(), "Empty selection rejected")
	check(not session.queue_move(team, Vector2(10, 0)).is_empty(), "Out of bounds")
	check(not session.queue_move(team, Vector2(-2, 0)).is_empty(), "Blocked goal")
	check(not session.queue_move([0], LabMap.SPAWNS[1]).is_empty(), "Reserved goal")
	check(not session.queue_move([0], Vector2(-2, 2.5)).is_empty(), "Clearance from reserved goal")
	check(not session.queue_move(team, Vector2(-6.5, -4.5)).is_empty(), "Too few adjacent slots")
	check(session.plan.orders.is_empty() and session.routes.is_empty(), "Group rejection is atomic")
	check(session.queue_move(team, Vector2(0.1, 4.1)).is_empty(), "Group on open ground")
	check(session.routes.size() == 4, "One route per actor")
	var ends: Array[Vector2] = []
	for id: int in session.routes:
		var points := session.visible_path(id)
		check(points[0] == LabMap.SPAWNS[id], "Preview begins at spawn")
		check(not ends.has(points[-1]), "Distinct destinations")
		ends.append(points[-1])
	check(ends[0] == Vector2(0, 4), "First actor takes snapped target")
	session.plan.execute()
	session.advance(0.1)
	for order: Plan.Order in session.plan.orders:
		check(order.state == Plan.State.ACTIVE, "Group starts in parallel")
	session.advance(5.0)
	check(session.positions == ends and session.routes.is_empty(), "Long frame reaches all endpoints")
	session.reset()
	check(session.positions == LabMap.SPAWNS and session.plan.orders.is_empty(), "Reset clears plan")


func _occupied_destination() -> void:
	var session := Session.new()
	var occupied := LabMap.SPAWNS[0]
	var intermediate := Vector2(-4, 3)
	var final := Vector2(-4, 4)
	check(session.queue_action([0], "Hold").is_empty(), "A1 holds at spawn")
	check(session.queue_move([0], intermediate).is_empty(), "A1 plans an intermediate stop")
	check(session.queue_action([0], "Hold").is_empty(), "A1 holds at the intermediate stop")
	check(session.queue_move([0], final).is_empty(), "A1 plans to leave both cells")

	check(session.queue_move([1], occupied).contains("blocked"), "A2 cannot target a spawn still occupied by A1")
	check(session.queue_move([1], intermediate).contains("blocked"), "A2 cannot target A1's pending stop")
	check(session.queue_move([1, 0], occupied).contains("blocked"), "Selecting A1 does not release its occupied cell")
	check(session.plan.orders.size() == 4 and session.routes.size() == 2, "Blocked requests leave the queued plan intact")

	check(session.plan.execute(), "Execute A1's plan")
	for i: int in range(5):
		session.advance(2.0)
	check(not session.plan.running and session.positions[0] == final, "A1 arrives at the final stop")
	check(session.positions[1] == LabMap.SPAWNS[1], "A2 does not enter the reserved cells")
	check(session.queue_move([1], occupied).is_empty(), "A2 can target the vacated spawn in the next run")
	check(session.queue_move([1], intermediate).is_empty(), "A2 can target the completed intermediate stop")


func _schedule() -> void:
	var session := Session.new()
	var plan := session.plan
	session.queue_action([1], "Move")
	session.queue_action([1], "Observe")
	session.queue_move([1], Vector2(3, -2))
	session.queue_action([2], "Hold")
	var first := session.routes[0]
	check(first.duration > 4.0 / MoveRoute.SPEED, "Detour extends duration")
	check(session.visible_path(2)[0] == LabMap.pad(1), "Chained origin survives Observe")
	check(plan.orders[2].after == 1, "Chained dependency")
	session.advance(2)
	check(session.positions == LabMap.SPAWNS, "No movement before GO")
	plan.execute()
	session.advance(0.05)
	check(not session.queue_move([0], Vector2.ZERO).is_empty(), "No mutation while running")
	check(plan.orders[1].state == Plan.State.WAITING, "Dependent action waits")
	session.advance(0.5)
	var frozen := session.positions[1]
	check(frozen != LabMap.SPAWNS[1] and frozen == session.visible_path(0)[0], "Preview follows motion")
	plan.paused = true
	session.advance(10)
	check(session.positions[1] == frozen and plan.running, "Pause freezes path and clock")
	plan.paused = false
	session.advance(first.duration)
	check(session.positions[1] == LabMap.pad(1) and not session.routes.has(0), "Reached first goal")
	check(plan.orders[1].state == Plan.State.ACTIVE, "Observe follows arrival")
	session.advance(1.3)
	check(plan.orders[2].state == Plan.State.ACTIVE, "Second move released")
	session.advance(5.0)
	check(session.positions[1] == Vector2(3, -2) and not plan.running, "Final position")
	check(not plan.execute(), "No stale replay")
	session.queue_move([1], Vector2(3, 0))
	check(plan.execute(), "Follow-up GO")
	session.advance(0.1)
	check(plan.orders[0].state == Plan.State.DONE and plan.orders[4].state == Plan.State.ACTIVE,
			"Follow-up keeps history completed")
	session.reset()
	check(not plan.running and session.routes.is_empty(), "Reset while moving")


func _named_groups() -> void:
	var session := Session.new()
	var actors: Array[int] = [1, 3]
	check(session.groups.define(&"Blue", actors), "Create group")
	actors.clear()
	check(not session.groups.define(&"Blue", [1, 1]), "Reject duplicate actor")
	check(not session.groups.define(&"Blue", [1, 4]), "Reject unknown actor")
	var blue := session.groups.members(&"Blue")
	check(blue == [1, 3], "Invalid edits preserve ordered membership")
	var options := Plan.Order.Options.new()
	options.delay = 2.0
	options.condition = &"ready"
	check(session.queue_action(blue, "Move", options).is_empty(), "Group movement with options")
	blue.clear()
	check(session.groups.members(&"Blue") == [1, 3], "Caller cannot mutate roster")
	session.groups.define(&"Blue", [0])
	check(session.queue_action(session.groups.members(&"Blue"), "Observe").is_empty(), "New members")
	var plan := session.plan
	check(plan.synchronize([0, 1]), "Sync both queued moves")
	plan.execute()
	session.advance(2.5)
	check(session.positions == LabMap.SPAWNS, "Gate holds both routes")
	check(plan.orders[2].actor == 0 and plan.orders[2].state == Plan.State.DONE, "Parallel observation")
	plan.set_condition(&"ready", true)
	session.advance(5.0)
	check(session.positions[1] == LabMap.pad(1) and session.positions[3] == LabMap.pad(3),
			"Group edit preserved the original Move assignments")
	session.reset()
	check(session.groups.members(&"Blue").is_empty(), "Reset clears saved groups")


func _interrupt_move() -> void:
	var session := Session.new()
	var plan := session.plan
	session.queue_action([1, 2], "Move")
	session.queue_action([1], "Observe")
	session.queue_move([1], Vector2(3, -2))
	plan.execute()
	session.advance(0.17)
	plan.paused = true
	var stopped := session.positions[1]
	check(plan.cancel(0), "Cancel an active Move while paused")
	check(session.routes.keys() == [1] and plan.orders[3].state == Plan.State.CANCELLED,
			"Remove only the affected previews")
	plan.paused = false
	session.advance(5.0)
	check(session.positions[1] == stopped and stopped != LabMap.SPAWNS[1], "No jump on cancellation")
	check(session.positions[2] == LabMap.pad(2), "Other Move finishes normally")
	check(session.queue_move([1], Vector2(3, -2)).is_empty(), "Cancelled destination is reusable")
	check(session.visible_path(4)[0] == stopped, "Replan from actual off-grid position")
	plan.execute()
	session.advance(0.01)
	check(stopped.distance_to(session.positions[1]) <= 0.041, "Resume without jumping to a cell")
	session.advance(10)
	check(session.positions[1] == Vector2(3, -2), "Replanned route completes")


func _navigation_failure() -> void:
	var session := Session.new()
	var plan := session.plan
	session.queue_action([0, 1], "Move")
	plan.synchronize([0, 1])
	session.queue_action([0], "Hold")
	var blocks: Array[Rect2] = LabMap.BLOCKS.duplicate()
	blocks.append(Rect2(-2.5, -2.5, 1, 1))
	session.map = LabMap.new(blocks)
	plan.execute()
	check(plan.orders[1].state == Plan.State.FAILED and plan.orders[0].state == Plan.State.CANCELLED,
			"Blocked route prevents the entire barrier from starting")
	check(not plan.running and session.positions == LabMap.SPAWNS and session.routes.is_empty(),
			"No partial movement, stale preview or waiting dependent")
	check(session.queue_action([0], "Move").is_empty(), "Recover after preflight failure")
	plan.execute()
	session.advance(0.23)
	var stopped := session.positions[0]
	check(plan.fail(3, "Blocked in transit"), "World can report a runtime failure")
	check(session.positions[0] == stopped and session.routes.is_empty(), "Failure preserves progress")


func _occupied_on_arrival() -> void:
	var session := Session.new()
	var plan := session.plan
	session.queue_move([0], Vector2(-4, 4))
	session.queue_move([1], Vector2(-4, 3))
	plan.execute()
	session.advance(0.25)
	var prior := session.positions[1]
	plan.cancel(0)
	session.advance(0.01)
	check(plan.orders[1].state == Plan.State.FAILED and plan.orders[1].failure_reason.contains("occupied"),
			"Recheck before advancing if another agent stops at the destination")
	check(session.positions[1] == prior and plan.elapsed == 0.25, "No extra movement into occupied cell")
	check(not plan.running and session.routes.is_empty(), "Arrival failure drains the plan")
