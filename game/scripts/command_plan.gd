extends RefCounted
## Deterministic scheduler. All graph mutations finish before observers run.
const Clock = preload("res://scripts/crisis/mission_clock.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const Graph = preload("res://scripts/commands/command_graph.gd")
const Event = preload("res://scripts/commands/command_event.gd")
const Edit = preload("res://scripts/commands/plan_edit.gd")
const State = Order.State
const CHECK_HZ := 60.0
# Absorb floating-point drift when a frame ends exactly on a scheduled instant.
const TIME_EPSILON := 1.0e-12

# Read-only per-actor handoff boundary. Only an independent live Move may
# yield to another Move. A future manual controller must also check ownership.
enum ControlState { AVAILABLE, REDIRECTABLE, COMMITTED, SYNCHRONIZED }

signal started(id: int)
signal completed(id: int)
signal failed(id: int)
signal cancelled(id: int)
signal cleared

var mission: Clock
var orders: Array[Order] = []
var events: Array[Event] = []
var running := false
var paused := false:
	set(value):
		if _dispatching:
			_requests.append(_apply_pause.bind(value))
			return
		if paused == value or (value and not running):
			return
		paused = value
		if running and mission:
			mission.paused = value
		if running:
			_dirty = true
			_record(&"pause" if value else &"resume")
var elapsed := 0.0
var round_id := 0
var revision := 0
var start_check: Callable
var execution_check: Callable
var sample_world: Callable
# Apply terminal world changes for the entire batch before notifying observers.
var commit_world: Callable
# Last validator. May publish prepared routes only on success.
var prepare_edit: Callable

var _queues: Dictionary[int, Array] = {}
var _conditions: Dictionary[StringName, bool] = {}
var _starts: Array[Graph.Start] = []
var _busy := false
var _dispatching := false
var _dirty := false
var _reset_requested := false
var _signals: Array[Event] = []
var _requests: Array[Callable] = []


func _apply_pause(value: bool) -> void:
	paused = value


func queue_for(actor: int) -> Array[int]:
	if not _queues.has(actor):
		return []
	return _queues[actor].duplicate()


func first_pending(actor: int) -> int:
	return _queues[actor][0] if _queues.has(actor) else -1


func valid_options(options: Order.Options) -> bool:
	return Edit.valid_options(options, orders)


func add_order(actor: int, action: String, delay: float, duration: float, after: int = -1) -> int:
	if after < -1:
		return -1
	var options := Order.Options.new()
	options.delay = delay
	if after >= 0:
		options.dependencies.append(after)
	return enqueue(actor, action, duration, options)


func enqueue(actor: int, action: StringName, duration: float, options: Order.Options = null) -> int:
	if not can_plan():
		return -1
	var op := Edit.insert(actor, action, duration, options)
	var id := orders.size()
	if running or prepare_edit.is_valid():
		return id if apply_edits([op]) else -1
	# Appending a single draft with only existing parents cannot introduce a cycle.
	var order := Edit.new_order(op, orders)
	if not order:
		return -1
	if not _queues.has(actor):
		var queue: Array[int] = []
		_queues[actor] = queue
	else:
		order.predecessor = _queues[actor].back()
	orders.append(order)
	_queues[actor].append(id)
	revision += 1
	_record(&"draft", id)
	return id


func close_mission() -> bool:
	# One terminal batch releases all reservations. Reset from a listener still wins.
	if _busy or not mission or not mission.started or mission.finished:
		return false
	_busy = true
	mission.finished = true
	for order: Order in orders:
		if order.pending():
			_finish(order, State.CANCELLED, "Mission ended")
	_flush()
	_busy = false
	return mission.finished


func can_plan() -> bool:
	return not _busy and (not mission or not mission.finished) and (not running or paused)


func can_edit_timing(id: int) -> bool:
	return can_plan() and _valid_id(id) and orders[id].editable()


func edit_timing(id: int, delay: float, condition: StringName) -> bool:
	return apply_edits([Edit.timing(id, delay, condition)])


func move_order(id: int, index: int) -> bool:
	return apply_edits([Edit.move(id, index)])


func remove_order(id: int) -> bool:
	return apply_edits([Edit.remove(id)])


func add_dependency(id: int, prerequisite: int) -> bool:
	return apply_edits([Edit.link(id, prerequisite)])


func remove_dependency(id: int, prerequisite: int) -> bool:
	return apply_edits([Edit.link(id, prerequisite, false)])


func synchronize(ids: Array[int]) -> bool:
	return apply_edits([Edit.sync(ids)])


func unsync(id: int) -> bool:
	return apply_edits([Edit.unsync(id)])


func apply_edits(changes: Array[Edit.Change]) -> bool:
	if not can_plan() or changes.is_empty():
		return false
	var draft := Edit.new(orders, _queues, running, elapsed if running else 0.0)
	if not draft.apply(changes):
		return false
	return _commit_edit(draft, changes)


func control_state(actor: int) -> ControlState:
	var id := first_pending(actor)
	if id < 0:
		return ControlState.AVAILABLE
	var head := orders[id]
	if head.sync_id >= 0:
		return ControlState.SYNCHRONIZED
	if not head.immediate or head.state != State.ACTIVE or head.action != &"Move" \
			or _queues[actor].size() != 1 or not head.dependencies.is_empty():
		return ControlState.COMMITTED
	for owner: int in _queues:
		for pending_id: int in _queues[owner]:
			if orders[pending_id].explicit_dependencies.has(id):
				return ControlState.COMMITTED
	return ControlState.REDIRECTABLE


func can_dispatch() -> bool:
	return not _busy and not paused and (not mission or (not mission.paused and not mission.finished)) and (running or _queues.is_empty())


func accepts_live(actor: int, action: StringName) -> bool:
	if actor < 0 or not can_dispatch():
		return false
	var state := control_state(actor)
	return state == ControlState.AVAILABLE or (state == ControlState.REDIRECTABLE and action == &"Move")


func dispatch_live(changes: Array[Edit.Change]) -> bool:
	# This path cannot submit drafts, edit timing or bypass an explicit GO.
	if not can_dispatch() or changes.is_empty():
		return false
	var actors: Array[int] = []
	var draft := Edit.new(orders, _queues, true, elapsed if running else 0.0, true)
	for op: Edit.Change in changes:
		if not op or op.kind != &"insert" or op.index != -1 or op.options or actors.has(op.actor):
			return false
		if not accepts_live(op.actor, op.action) or not draft.stage_live(op):
			return false
		actors.append(op.actor)
	return _commit_edit(draft, changes)


func _commit_edit(draft: Edit, changes: Array[Edit.Change]) -> bool:
	var schedule := Graph.compile(draft.orders)
	if not schedule:
		return false
	_busy = true
	var first := orders.size()
	# Immediate commands have no prerequisites. Preflight every member before
	# the world can publish routes, including when replacing an active Move.
	if draft.live and start_check.is_valid():
		for id: int in range(first, draft.orders.size()):
			var reason: String = start_check.call(draft.orders[id])
			if not reason.is_empty():
				_busy = false
				return false
	if prepare_edit.is_valid() and not prepare_edit.call(draft):
		_busy = false
		return false
	for id: int in draft.redirected:
		orders[id].cause_id = id
		_finish(orders[id], State.CANCELLED, "Redirected by operator")
		draft.orders[id] = orders[id]
	var next_id := first
	orders = draft.orders
	_queues = draft.queues
	revision += 1
	if draft.live and not running:
		_begin_round(&"live")
	if running:
		_starts = schedule.starts
		for node: Graph.Start in _starts:
			if node.members[0].state == State.WAITING:
				_restore_wait(node)
		if not draft.live:
			_dirty = true
	for op: Edit.Change in changes:
		match op.kind:
			&"insert":
				_record(&"waiting" if running else &"draft", next_id)
				next_id += 1
			&"timing":
				_record(op.kind, op.id, "delay=%s condition=%s" % [op.options.delay, op.options.condition])
			&"sync":
				_record(op.kind, op.id, str(op.members))
			&"remove":
				_notify(&"cancelled", op.id, orders[op.id].failure_reason)
			&"replace":
				_record(op.kind, op.id, str(op.action))
			&"unsync":
				_record(op.kind, op.id)
			_:
				_record(op.kind, op.id, str(op.index))
	if draft.live:
		# Independent new starts share this instant. Publish redirects and starts
		# as one batch, without adding off-tick execution checks on other agents.
		for id: int in range(first, orders.size()):
			_activate(orders[id])
	_flush()
	if draft.live and _dirty and running and not paused:
		_settle()
	_busy = false
	return true


func _valid_id(id: int) -> bool:
	return id >= 0 and id < orders.size()


func set_condition(key: StringName, value: bool) -> bool:
	if (mission and mission.finished) or key.is_empty() or (_busy and (not _dispatching or not running)):
		return false
	if _dispatching:
		_requests.append(_set_condition.bind(key, value))
	else:
		_set_condition(key, value)
	return true


func _set_condition(key: StringName, value: bool) -> void:
	if not _conditions.has(key) or _conditions[key] != value:
		_dirty = true
	_conditions[key] = value
	_record(&"condition", -1, "%s=%s" % [key, value])


func condition_met(order: Order) -> bool:
	return order.condition.is_empty() or _conditions.get(order.condition, false)


func can_execute() -> bool:
	return not _busy and not running and not _queues.is_empty()


func execute() -> bool:
	if not can_execute():
		return false
	var schedule := Graph.compile(orders)
	if not schedule or schedule.starts.is_empty():
		return false
	_busy = true
	_starts = schedule.starts
	_begin_round(&"go")
	for order: Order in orders:
		if order.state == State.DRAFT:
			order.state = State.WAITING
			_record(&"waiting", order.id)
	_settle()
	_busy = false
	return true


func _begin_round(kind: StringName) -> void:
	if mission:
		mission.begin_round()
	round_id += 1
	elapsed = 0.0
	running = true
	_record(kind)


func advance(delta: float) -> void:
	if _busy or paused or not is_finite(delta) or delta <= 0.0:
		return
	if not running and (not mission or not mission.active or not _queues.is_empty()):
		return
	_busy = true
	var end := elapsed + delta
	var target := 0.0
	if mission:
		target = mission.round_origin + end if running else mission.elapsed + delta
	if _dirty:
		_settle()
	while running and not paused and elapsed < end:
		var boundary := _next_boundary()
		# A mission tick between two scheduler checks samples the last
		# committed pose without adding off-grid order checks.
		if mission:
			var next_tick := (mission.tick + 1.0) / Clock.HZ
			var relative := next_tick - mission.round_origin
			if relative < boundary - Clock.EPSILON and relative <= end + TIME_EPSILON:
				elapsed = relative
				mission.advance_to(next_tick)
				continue
		if boundary > end + TIME_EPSILON:
			elapsed = end
			break
		elapsed = boundary
		if mission:
			mission.advance_to(mission.round_origin + elapsed)
		_settle()
	# A completed round leaves the tail of this frame to the mission. A
	# listener that paused or reset the session discards that tail instead.
	if mission and mission.active:
		mission.advance_to(target)
	_busy = false


func _next_boundary() -> float:
	var boundary := INF
	var moving := false
	for node: Graph.Start in _starts:
		for order: Order in node.members:
			if order.state == State.ACTIVE:
				moving = true
				if not order.held:
					boundary = minf(boundary, order.since + order.duration)
			elif order.state == State.WAITING:
				if order.delay > elapsed:
					boundary = minf(boundary, order.delay)
				var deadline := order.condition_since + order.timeout
				if order.condition_since >= 0 and deadline > elapsed:
					boundary = minf(boundary, deadline)
	# World checks run on the same absolute ticks regardless of render cadence.
	if moving and execution_check.is_valid():
		var tick := floori(elapsed * CHECK_HZ) + 1
		if tick / CHECK_HZ <= elapsed:
			tick += 1
		boundary = minf(boundary, tick / CHECK_HZ)
	return boundary


func _settle() -> void:
	# A listener may release another start at this very instant. Never advance
	# the clock between committing the batch and consuming those requests.
	_dirty = true
	while _dirty and running and not paused:
		_dirty = false
		if sample_world.is_valid():
			sample_world.call(elapsed)
		for node: Graph.Start in _starts:
			for order: Order in node.members:
				if order.state != State.ACTIVE:
					continue
				var reason: String = execution_check.call(order) if execution_check.is_valid() else ""
				if not reason.is_empty():
					_abort(order.id, State.FAILED, reason)
				elif not order.held and elapsed >= order.since + order.duration:
					_finish(order, State.DONE, "")
		_flush()
		if not running or paused or _dirty:
			continue
		for node: Graph.Start in _starts:
			if node.members[0].state == State.WAITING:
				_try_start(node)
		_flush()


func _eligible(node: Graph.Start) -> bool:
	for order: Order in node.members:
		if order.delay > elapsed:
			return false
		if order.predecessor >= 0 and orders[order.predecessor].state != State.DONE:
			return false
		for id: int in order.explicit_dependencies:
			if orders[id].state != State.DONE:
				return false
	return true


func _restore_wait(node: Graph.Start) -> void:
	# An unrelated edit must not buy an already eligible barrier a fresh timeout.
	if _eligible(node):
		for member: Order in node.members:
			if member.condition_since >= 0:
				node.wait_since = member.condition_since
				break
	for member: Order in node.members:
		if not member.condition.is_empty():
			member.condition_since = node.wait_since


func _try_start(node: Graph.Start) -> void:
	if not _eligible(node):
		return
	if node.wait_since < 0:
		node.wait_since = elapsed
	var ready := true
	for order: Order in node.members:
		if order.condition.is_empty():
			continue
		order.condition_since = node.wait_since
		if not condition_met(order):
			ready = false
			if elapsed >= order.condition_since + order.timeout:
				_abort(order.id, State.FAILED, "Condition timed out: %s" % order.condition)
				return
	if not ready:
		return
	if start_check.is_valid():
		for order: Order in node.members:
			var reason: String = start_check.call(order)
			if not reason.is_empty():
				_abort(order.id, State.FAILED, reason)
				return
	for order: Order in node.members:
		_activate(order)


func _activate(order: Order) -> void:
	order.state = State.ACTIVE
	order.since = elapsed
	_notify(&"active", order.id)


func release_held(pressed: Array[Order], tap_window: float) -> void:
	if not running or tap_window < 0.0 or not is_finite(tap_window):
		return
	if _dispatching:
		_requests.append(_apply_release.bind(pressed.duplicate(), tap_window))
		return
	if _busy:
		return
	_busy = true
	_apply_release(pressed, tap_window)
	if _dirty and not paused:
		_settle()
	_busy = false


func _apply_release(pressed: Array[Order], tap_window: float) -> void:
	# Release the original live batch, even if selection changed. Object identity
	# prevents a delayed release from matching reused IDs after Reset.
	for order: Order in pressed:
		if not order or not order.held or not order.immediate or order.state != State.ACTIVE \
				or not _valid_id(order.id) or orders[order.id] != order:
			continue
		order.held = false
		var age := elapsed - order.since
		if age + TIME_EPSILON < tap_window and age < order.duration:
			continue
		# A forced release in the press batch has genuinely zero elapsed time.
		order.duration = age
		_dirty = true


func cancel(id: int, reason: String = "Cancelled by operator") -> bool:
	return _request_abort(id, State.CANCELLED, reason)


func fail(id: int, reason: String) -> bool:
	return _request_abort(id, State.FAILED, reason)


func _request_abort(id: int, outcome: Order.State, reason: String) -> bool:
	if not _valid_id(id) or not orders[id].pending() or reason.is_empty():
		return false
	if _dispatching:
		_requests.append(_abort.bind(id, outcome, reason))
		return true
	if _busy:
		return false
	_busy = true
	_abort(id, outcome, reason)
	_flush()
	_busy = false
	return true


func _abort(id: int, outcome: Order.State, reason: String) -> void:
	if not orders[id].pending():
		return
	# Build reverse edges once. Both the FIFO suffix and operator links propagate.
	var children: Dictionary[int, Array] = {}
	var peers: Dictionary[int, Array] = {}
	for order: Order in orders:
		if not order.pending():
			continue
		for parent: int in order.dependencies:
			if not children.has(parent):
				children[parent] = []
			children[parent].append(order.id)
		if order.sync_id >= 0 and order.editable():
			if not peers.has(order.sync_id):
				peers[order.sync_id] = []
			peers[order.sync_id].append(order.id)
	var affected: Array[int] = [id]
	var cursor := 0
	while cursor < affected.size():
		var current := affected[cursor]
		cursor += 1
		var order := orders[current]
		if not order.pending():
			continue
		if peers.has(order.sync_id):
			affected.append_array(peers[order.sync_id])
			peers.erase(order.sync_id)
		if children.has(current):
			affected.append_array(children[current])
		order.cause_id = id
		if current == id:
			_finish(order, outcome, reason)
		else:
			_finish(order, State.CANCELLED, "Blocked by #%d" % (id + 1))
	_dirty = true


func _finish(order: Order, outcome: Order.State, reason: String) -> void:
	order.held = false
	order.state = outcome
	order.finished_at = elapsed if running else 0.0
	order.failure_reason = reason
	_queues[order.actor].erase(order.id)
	if _queues[order.actor].is_empty():
		_queues.erase(order.actor)
	_notify(State.keys()[outcome].to_lower(), order.id, reason)


func _notify(kind: StringName, id: int, reason := "") -> void:
	_record(kind, id, reason)
	_signals.append(events.back())


func _flush() -> void:
	while true:
		if running and _queues.is_empty():
			_record(&"finished")
			running = false
			paused = false
			_conditions.clear()
		if commit_world.is_valid() and not _signals.is_empty():
			commit_world.call(_signals)
		_dispatching = true
		for event: Event in _signals:
			match event.kind:
				&"active":
					started.emit(event.order_id)
				&"done":
					completed.emit(event.order_id)
				&"failed":
					failed.emit(event.order_id)
				&"cancelled":
					cancelled.emit(event.order_id)
		_dispatching = false
		_signals.clear()
		if _reset_requested:
			_reset()
			return
		if _requests.is_empty():
			return
		for request: Callable in _requests:
			request.call()
		_requests.clear()


func _record(kind: StringName, id: int = -1, reason: String = "") -> void:
	var batch := round_id if running else round_id + 1
	events.append(Event.new(events.size(), batch, elapsed if running else 0.0, kind, id, reason))


func clear() -> void:
	if _busy:
		_reset_requested = true
		return
	_busy = true
	_reset()
	_busy = false


func _reset() -> void:
	if mission:
		mission.reset()
	running = false
	paused = false
	elapsed = 0.0
	round_id = 0
	revision = 0
	orders.clear()
	_queues.clear()
	_starts.clear()
	_conditions.clear()
	events.clear()
	_requests.clear()
	_dirty = false
	cleared.emit()
	_reset_requested = false
