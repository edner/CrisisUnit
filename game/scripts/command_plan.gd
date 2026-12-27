extends RefCounted
## Command graph and shared simulation clock. No scene, input or pathfinding dependencies.
const Order = preload("res://scripts/commands/command_order.gd")
const Graph = preload("res://scripts/commands/command_graph.gd")
const Event = preload("res://scripts/commands/command_event.gd")
const State = Order.State

signal started(id: int)
signal completed(id: int)
signal failed(id: int)
signal cancelled(id: int)

var orders: Array[Order] = []
var events: Array[Event] = []
var running := false
var paused := false:
	set(value):
		if paused == value or (value and not running):
			return
		paused = value
		if running:
			_record(&"pause" if value else &"resume")
var elapsed := 0.0
var round_id := 0
# Optional world checks return an empty string on success, or a failure reason.
var start_check: Callable
var execution_check: Callable

var _queues: Dictionary[int, Array] = {}
var _conditions: Dictionary[StringName, bool] = {}
var _starts: Array[Graph.Start] = []


func queue_for(actor: int) -> Array[int]:
	if not _queues.has(actor):
		return []
	return _queues[actor].duplicate()


func first_pending(actor: int) -> int:
	return _queues[actor][0] if _queues.has(actor) else -1


func valid_options(options: Order.Options) -> bool:
	if options == null:
		return true
	if not is_finite(options.delay) or options.delay < 0.0:
		return false
	if not is_finite(options.timeout) or options.timeout <= 0.0:
		return false
	for id: int in options.dependencies:
		if not _valid_id(id) or orders[id].state in [State.CANCELLED, State.FAILED]:
			return false
	return true


func add_order(actor: int, action: String, delay: float, duration: float, after: int = -1) -> int:
	if after < -1:
		return -1
	var options := Order.Options.new()
	options.delay = delay
	if after >= 0:
		options.dependencies.append(after)
	return enqueue(actor, action, duration, options)


func enqueue(actor: int, action: StringName, duration: float, options: Order.Options = null) -> int:
	if running or actor < 0 or action.is_empty() or not is_finite(duration) or duration <= 0.0:
		return -1
	if not valid_options(options):
		return -1
	var order := Order.new(orders.size(), actor, action, duration)
	if not _queues.has(actor):
		var queue: Array[int] = []
		_queues[actor] = queue
	if not _queues[actor].is_empty():
		order.dependencies.append(_queues[actor].back())
	if options != null:
		order.delay = options.delay
		order.condition = options.condition
		order.timeout = options.timeout
		for id: int in options.dependencies:
			if not order.dependencies.has(id):
				order.dependencies.append(id)
	orders.append(order)
	_queues[actor].append(order.id)
	_record(&"draft", order.id)
	return order.id


func _valid_id(id: int) -> bool:
	return id >= 0 and id < orders.size()


func can_edit_timing(id: int) -> bool:
	if not _valid_id(id):
		return false
	var state := orders[id].state
	return (not running and state == State.DRAFT) or (paused and state == State.WAITING)


func edit_timing(id: int, delay: float, condition: StringName) -> bool:
	if not can_edit_timing(id) or not is_finite(delay) or delay < 0.0:
		return false
	var order := orders[id]
	# Preserve a running timeout unless the gate changes or is no longer eligible.
	if condition != order.condition or delay > elapsed:
		order.condition_since = -1.0
	order.delay = delay
	order.condition = condition
	_record(&"timing", id, "delay=%s condition=%s" % [delay, condition])
	return true


func remove_dependency(id: int, prerequisite: int) -> bool:
	if running or not _valid_id(id) or not _valid_id(prerequisite):
		return false
	var order := orders[id]
	if order.state != State.DRAFT or not order.dependencies.has(prerequisite):
		return false
	# Never detach the predecessor that establishes this agent's route origin.
	if order.actor == orders[prerequisite].actor:
		return false
	order.dependencies.erase(prerequisite)
	_record(&"unlink", id, str(prerequisite))
	return true


func add_dependency(id: int, prerequisite: int) -> bool:
	if running or not _valid_id(id) or not _valid_id(prerequisite) or id == prerequisite:
		return false
	var order := orders[id]
	if order.state != State.DRAFT or order.dependencies.has(prerequisite):
		return false
	order.dependencies.append(prerequisite)
	if Graph.compile(orders).is_empty():
		order.dependencies.pop_back()
		return false
	_record(&"dependency", id, str(prerequisite))
	return true


func synchronize(ids: Array[int]) -> bool:
	if running or ids.size() < 2:
		return false
	var actors: Array[int] = []
	for id: int in ids:
		if not _valid_id(id):
			return false
		var order := orders[id]
		if order.state != State.DRAFT or order.sync_id >= 0 or actors.has(order.actor):
			return false
		actors.append(order.actor)
	for id: int in ids:
		orders[id].sync_id = ids[0]
	if Graph.compile(orders).is_empty():
		for id: int in ids:
			orders[id].sync_id = -1
		return false
	_record(&"sync", ids[0], str(ids))
	return true


func set_condition(key: StringName, value: bool) -> bool:
	if key.is_empty():
		return false
	_conditions[key] = value
	_record(&"condition", -1, "%s=%s" % [key, value])
	return true


func condition_met(order: Order) -> bool:
	return order.condition.is_empty() or _conditions.get(order.condition, false)


func can_execute() -> bool:
	return not running and not _queues.is_empty()


func execute() -> bool:
	if not can_execute():
		return false
	_starts = Graph.compile(orders)
	if _starts.is_empty():
		return false
	round_id += 1
	elapsed = 0.0
	running = true
	_record(&"go")
	for order: Order in orders:
		if order.state == State.DRAFT:
			order.state = State.WAITING
			_record(&"waiting", order.id)
	_settle()
	return true


func advance(delta: float) -> void:
	if not running or paused or not is_finite(delta) or delta <= 0.0:
		return
	# Visit each boundary even when a frame spans several complete commands.
	var end := elapsed + delta
	_settle()
	while running and not paused and elapsed < end:
		var next := end
		for node: Graph.Start in _starts:
			for order: Order in node.members:
				if order.state == State.ACTIVE:
					next = minf(next, order.since + order.duration)
				elif order.state == State.WAITING:
					if order.delay > elapsed:
						next = minf(next, order.delay)
					if order.condition_since >= 0.0:
						next = minf(next, order.condition_since + order.timeout)
		elapsed = next
		_settle()


func _settle() -> void:
	for node: Graph.Start in _starts:
		for order: Order in node.members:
			if order.state != State.ACTIVE:
				continue
			var reason: String = execution_check.call(order) if execution_check.is_valid() else ""
			if not reason.is_empty():
				fail(order.id, reason)
			elif elapsed >= order.since + order.duration:
				_finish(order, State.DONE, "")
	for node: Graph.Start in _starts:
		if node.members[0].state == State.WAITING:
			_try_start(node)
	_stop_if_finished()


func _try_start(node: Graph.Start) -> void:
	var ready := true
	for order: Order in node.members:
		if elapsed < order.delay or not _dependencies_done(order):
			ready = false
			continue
		if condition_met(order):
			order.condition_since = -1.0
			continue
		ready = false
		if order.condition_since < 0.0:
			order.condition_since = elapsed
		if elapsed >= order.condition_since + order.timeout:
			fail(order.id, "Condition timed out: %s" % order.condition)
			return
	if not ready:
		return
	if start_check.is_valid():
		for order: Order in node.members:
			var reason: String = start_check.call(order)
			if not reason.is_empty():
				fail(order.id, reason)
				return
	# Publish starts only after every member has been admitted.
	for order: Order in node.members:
		order.state = State.ACTIVE
		order.since = elapsed
		_record(&"active", order.id)
	for order: Order in node.members:
		started.emit(order.id)


func _dependencies_done(order: Order) -> bool:
	for id: int in order.dependencies:
		if orders[id].state != State.DONE:
			return false
	return true


func cancel(id: int, reason: String = "Cancelled by operator") -> bool:
	return _abort(id, State.CANCELLED, reason)


func fail(id: int, reason: String) -> bool:
	return _abort(id, State.FAILED, reason)


func _abort(id: int, outcome: Order.State, reason: String) -> bool:
	if not _valid_id(id) or not orders[id].pending() or reason.is_empty():
		return false
	# Only unreleased barriers are indivisible. After release peers run independently.
	var affected: Array[int] = [id]
	var included: Dictionary[int, bool] = {id: true}
	var cursor := 0
	while cursor < affected.size():
		var order := orders[affected[cursor]]
		cursor += 1
		var unreleased := order.sync_id >= 0 and order.state != State.ACTIVE
		for other: Order in orders:
			if not other.pending() or included.has(other.id):
				continue
			if other.dependencies.has(order.id) or (unreleased and other.sync_id == order.sync_id):
				affected.append(other.id)
				included[other.id] = true
	for affected_id: int in affected:
		if affected_id == id:
			_finish(orders[id], outcome, reason)
		else:
			_finish(orders[affected_id], State.CANCELLED, "Blocked by #%d" % (id + 1))
	_stop_if_finished()
	return true


func _finish(order: Order, outcome: Order.State, reason: String) -> void:
	order.state = outcome
	order.finished_at = elapsed if running else 0.0
	order.failure_reason = reason
	_queues[order.actor].erase(order.id)
	if _queues[order.actor].is_empty():
		_queues.erase(order.actor)
	_record(State.keys()[outcome].to_lower(), order.id, reason)
	match outcome:
		State.DONE:
			completed.emit(order.id)
		State.CANCELLED:
			cancelled.emit(order.id)
		State.FAILED:
			failed.emit(order.id)


func _stop_if_finished() -> void:
	if running and _queues.is_empty():
		_record(&"finished")
		running = false
		paused = false
		_conditions.clear()


func _record(kind: StringName, id: int = -1, reason: String = "") -> void:
	var batch := round_id if running else round_id + 1
	events.append(Event.new(events.size(), batch, elapsed if running else 0.0, kind, id, reason))


func clear() -> void:
	running = false
	paused = false
	elapsed = 0.0
	round_id = 0
	orders.clear()
	_queues.clear()
	_starts.clear()
	_conditions.clear()
	events.clear()
