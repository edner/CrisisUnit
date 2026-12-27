extends RefCounted
## Deterministic abstract scheduler; no scene or input dependencies.
signal started(id: int)
signal completed(id: int)

enum State { DRAFT, WAITING, ACTIVE, DONE, CANCELLED }
var orders: Array[Dictionary] = []
var running: bool = false
var paused: bool = false
var elapsed: float = 0.0

func add_order(actor: int, action: String, delay: float, duration: float, after: int = -1) -> int:
	if running or actor < 0 or action.is_empty() or delay < 0.0 or duration <= 0.0:
		return -1
	if after < -1 or after >= orders.size():
		return -1
	var id: int = orders.size()
	orders.append({"id": id, "actor": actor, "action": action, "delay": delay,
		"duration": duration, "after": after, "state": State.DRAFT, "since": 0.0})
	return id

func can_execute() -> bool:
	return not running and not orders.is_empty() and orders.back().state == State.DRAFT

func execute() -> bool:
	if not can_execute():
		return false
	elapsed = 0.0
	paused = false
	running = true
	for order: Dictionary in orders:
		if order.state == State.DRAFT:
			order.state = State.WAITING
	return true

func advance(delta: float) -> void:
	if not running or paused or delta <= 0.0:
		return
	elapsed += delta
	for order: Dictionary in orders:
		if order.state == State.ACTIVE and elapsed - float(order.since) >= float(order.duration):
			order.state = State.DONE
			completed.emit(int(order.id))
	for order: Dictionary in orders:
		if order.state != State.WAITING or elapsed < float(order.delay):
			continue
		var dependency: int = int(order.after)
		if dependency >= 0 and orders[dependency].state != State.DONE:
			continue
		var busy: bool = false
		for other: Dictionary in orders:
			if other.actor == order.actor and other.state == State.ACTIVE:
				busy = true
				break
		if not busy:
			order.state = State.ACTIVE
			order.since = elapsed
			started.emit(int(order.id))
	for order: Dictionary in orders:
		if order.state == State.WAITING or order.state == State.ACTIVE:
			return
	running = false

func clear() -> void:
	running = false
	paused = false
	elapsed = 0.0
	orders.clear()
