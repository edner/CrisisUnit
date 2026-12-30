extends RefCounted
## Typed requests and private working set for one all-or-nothing edit.
const Order = preload("res://scripts/commands/command_order.gd")
const State = Order.State


class Change:
	var kind: StringName
	var id: int
	var index := -1
	var actor := -1
	var action: StringName
	var door_id := -1
	var contact_id := -1
	var face_point := Vector2.INF
	var duration: float
	var hold_open := false
	var options: Order.Options
	var members: Array[int] = []


	func _init(operation: StringName, target := -1) -> void:
		kind = operation
		id = target


static func insert(actor: int, action: StringName, duration: float, options: Order.Options = null,
		index := -1) -> Change:
	var op := Change.new(&"insert")
	op.actor = actor
	op.action = action
	op.duration = duration
	op.options = options
	op.index = index
	return op


static func move(id: int, index: int) -> Change:
	var op := Change.new(&"move", id)
	op.index = index
	return op


static func remove(id: int) -> Change:
	return Change.new(&"remove", id)


static func replace_action(id: int, action: StringName, duration: float) -> Change:
	var op := Change.new(&"replace", id)
	op.action = action
	op.duration = duration
	return op


static func timing(id: int, delay: float, condition: StringName) -> Change:
	var op := Change.new(&"timing", id)
	op.options = Order.Options.new()
	op.options.delay = delay
	op.options.condition = condition
	return op


static func link(id: int, prerequisite: int, add := true) -> Change:
	var op := Change.new(&"dependency" if add else &"unlink", id)
	op.index = prerequisite
	return op


static func sync(ids: Array[int]) -> Change:
	var op := Change.new(&"sync", ids[0] if not ids.is_empty() else -1)
	op.members = ids.duplicate()
	return op


static func unsync(id: int) -> Change:
	return Change.new(&"unsync", id)


var orders: Array[Order]
var queues: Dictionary[int, Array]
var redirected: Array[int] = []
var live := false
var _running: bool
var _time: float


func _init(source: Array[Order], lanes: Dictionary[int, Array], running: bool, at: float,
		immediate := false) -> void:
	_running = running
	_time = at
	queues = lanes.duplicate(true)
	orders = source.duplicate()
	live = immediate
	if live:
		# Live submissions replace whole free lanes. Never edit an existing record
		# or recompute another lane's FIFO while its clock is running.
		return
	# Active and historical orders retain object identity and are never edited.
	for lane: Array in queues.values():
		for id: int in lane:
			var old := source[id]
			if not old.editable():
				continue
			var copy := Order.new(id, old.actor, old.action, old.duration)
			copy.state = old.state
			copy.immediate = old.immediate
			copy.door_id = old.door_id
			copy.contact_id = old.contact_id
			copy.face_point = old.face_point
			copy.delay = old.delay
			copy.condition = old.condition
			copy.timeout = old.timeout
			copy.condition_since = old.condition_since
			copy.explicit_dependencies = old.explicit_dependencies.duplicate()
			copy.sync_id = old.sync_id
			copy.predecessor = old.predecessor
			orders[id] = copy


func stage_live(op: Change) -> bool:
	# The scheduler has checked ownership and excluded every dependent.
	if not live:
		return false
	if queues.has(op.actor):
		var old := orders[queues[op.actor][0]]
		# Exclude this vertex from compilation. The original record remains
		# active until all new starts and their routes have been accepted.
		orders[old.id] = Order.new(old.id, old.actor, old.action, old.duration)
		orders[old.id].state = State.CANCELLED
		redirected.append(old.id)
		queues.erase(op.actor)
	if not _apply_one(op):
		return false
	orders.back().immediate = true
	orders.back().held = op.hold_open
	return true


static func valid_options(options: Order.Options, source: Array[Order]) -> bool:
	if options == null:
		return true
	if not is_finite(options.delay) or options.delay < 0.0:
		return false
	if not is_finite(options.timeout) or options.timeout <= 0.0:
		return false
	for id: int in options.dependencies:
		if id < 0 or id >= source.size() or source[id].state in [State.CANCELLED, State.FAILED]:
			return false
	return true


static func new_order(op: Change, source: Array[Order]) -> Order:
	if op.actor < 0 or op.action.is_empty() or not is_finite(op.duration) or op.duration <= 0:
		return null
	if not valid_options(op.options, source):
		return null
	var order := Order.new(source.size(), op.actor, op.action, op.duration)
	order.door_id = op.door_id
	order.contact_id = op.contact_id
	order.face_point = op.face_point
	if op.options:
		order.delay = op.options.delay
		order.condition = op.options.condition
		order.timeout = op.options.timeout
		for id: int in op.options.dependencies:
			if not order.explicit_dependencies.has(id):
				order.explicit_dependencies.append(id)
	return order


func apply(changes: Array[Change]) -> bool:
	if live:
		return false
	for op: Change in changes:
		if not op or not _apply_one(op):
			return false
	for lane: Array in queues.values():
		var previous := -1
		for id: int in lane:
			if orders[id].state == State.ACTIVE and previous >= 0:
				return false
			if orders[id].editable():
				orders[id].predecessor = previous
			previous = id
	return true


func _editable(id: int) -> bool:
	return id >= 0 and id < orders.size() and orders[id].editable()


func _apply_one(op: Change) -> bool:
	if op.kind == &"insert":
		var added := new_order(op, orders)
		if not added:
			return false
		if not queues.has(op.actor):
			var ids: Array[int] = []
			queues[op.actor] = ids
		var queue: Array[int] = queues[op.actor]
		if op.index < -1 or op.index > queue.size():
			return false
		queue.insert(queue.size() if op.index == -1 else op.index, added.id)
		added.state = State.WAITING if _running else State.DRAFT
		orders.append(added)
		return true
	if not _editable(op.id):
		return false
	var order := orders[op.id]
	var lane: Array[int] = queues[order.actor]
	match op.kind:
		&"move":
			if op.index < 0 or op.index >= lane.size():
				return false
			lane.erase(op.id)
			lane.insert(op.index, op.id)
		&"remove":
			# Unsync and detach explicit children in the same transaction first.
			if order.sync_id >= 0:
				return false
			order.state = State.CANCELLED
			order.failure_reason = "Removed by operator"
			order.cause_id = op.id
			order.finished_at = _time
			lane.erase(op.id)
			if lane.is_empty():
				queues.erase(order.actor)
		&"replace":
			if op.action.is_empty() or not is_finite(op.duration) or op.duration <= 0:
				return false
			if order.action != op.action:
				order.door_id = -1
				order.contact_id = -1
				order.face_point = Vector2.INF
			order.action = op.action
			order.duration = op.duration
		&"timing":
			if op.options == null or not valid_options(op.options, orders):
				return false
			if order.condition != op.options.condition:
				order.condition_since = -1
			order.condition = op.options.condition
			order.delay = op.options.delay
		&"dependency", &"unlink":
			if op.index < 0 or op.index >= orders.size() or op.id == op.index:
				return false
			if op.kind == &"dependency":
				if order.explicit_dependencies.has(op.index):
					return false
				order.explicit_dependencies.append(op.index)
			else:
				if not order.explicit_dependencies.has(op.index):
					return false
				order.explicit_dependencies.erase(op.index)
		&"sync":
			if op.members.size() < 2 or op.members[0] != op.id:
				return false
			var actors: Array[int] = []
			for id: int in op.members:
				if not _editable(id) or orders[id].sync_id >= 0 or actors.has(orders[id].actor):
					return false
				orders[id].sync_id = op.id
				orders[id].condition_since = -1
				actors.append(orders[id].actor)
		&"unsync":
			var group := order.sync_id
			if group < 0:
				return false
			for peer: Order in orders:
				if peer.sync_id == group and peer.editable():
					peer.sync_id = -1
					peer.condition_since = -1
		_:
			return false
	return true
