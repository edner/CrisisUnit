extends RefCounted
## CommandPlan is the only delta consumer. A round is a projection of this
## timeline. Integer ticks cannot be emitted twice at a command boundary.
const HZ := 10
const EPSILON := 1.0e-12

var elapsed := 0.0
var tick := 0
var started := false
var finished := false
var paused := false
var round_origin := 0.0
var on_tick: Callable
var active: bool:
	get:
		return started and not paused and not finished


func reset() -> void:
	elapsed = 0.0
	tick = 0
	round_origin = 0.0
	finished = false
	started = false
	paused = false


func resume() -> void:
	if finished:
		return
	started = true
	paused = false


func begin_round() -> void:
	resume()
	round_origin = elapsed


func after(seconds: int) -> int:
	return ceili((elapsed - EPSILON) * HZ) + seconds * HZ


func advance_to(target: float) -> void:
	if not active:
		return
	while (tick + 1.0) / HZ <= target + EPSILON:
		tick += 1
		elapsed = float(tick) / HZ
		on_tick.call(tick)
	elapsed = maxf(elapsed, target)
