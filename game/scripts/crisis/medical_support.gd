extends RefCounted
## Mission resource. A completed handoff leaves the same team on site.
const Clock = preload("res://scripts/crisis/mission_clock.gd")
enum Phase { NOT_REQUESTED, REQUESTED, EN_ROUTE, AVAILABLE, ASSIGNED, COMPLETED }

class Report:
	var status: String
	var can_request: bool
	var available: bool
	var history: Array[String] = []


signal published(sequence: int, phase: String)

var _clock: Clock
var _phase := Phase.NOT_REQUESTED
var _arrival := -1
var _owner := -1
var _history: Array[String] = []


func _init(clock: Clock) -> void:
	_clock = clock


func report() -> Report:
	var result := Report.new()
	result.status = Phase.keys()[_phase].capitalize()
	result.can_request = _clock.active and _phase == Phase.NOT_REQUESTED
	result.available = available()
	result.history = _history.duplicate()
	return result


func _publish(phase: Phase) -> void:
	_phase = phase
	_history.append("%.3f %s" % [_clock.elapsed, Phase.keys()[phase]])
	published.emit(_history.size(), Phase.keys()[phase])


func request(response_seconds := 5) -> bool:
	if not _clock.active or _phase != Phase.NOT_REQUESTED or response_seconds < 1:
		return false
	_arrival = _clock.after(response_seconds)
	_publish(Phase.REQUESTED)
	return true


func step(tick: int) -> void:
	if _clock.finished:
		return
	if _phase == Phase.REQUESTED:
		_publish(Phase.EN_ROUTE)
	if _phase == Phase.EN_ROUTE and tick >= _arrival:
		_publish(Phase.AVAILABLE)


func available() -> bool:
	return _phase in [Phase.AVAILABLE, Phase.COMPLETED]


func assigned(order_id: int) -> bool:
	return _phase == Phase.ASSIGNED and _owner == order_id


func assign(order_id: int) -> bool:
	if order_id < 0 or not available() or not _clock.active:
		return false
	_owner = order_id
	_publish(Phase.ASSIGNED)
	return true


func release(order_id: int, completed: bool) -> bool:
	if not assigned(order_id) or (completed and not _clock.active):
		return false
	_owner = -1
	_publish(Phase.COMPLETED if completed else Phase.AVAILABLE)
	return true
