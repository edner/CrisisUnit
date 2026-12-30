extends RefCounted
## Private fictional condition. Deadlines are absolute MissionClock ticks.
enum Condition { HEALTHY, INJURED, CRITICAL, STABILIZED, DECEASED }

var condition := Condition.HEALTHY
var _critical_at := -1
var _end_at := -1


func injure(tick: int, injured_ticks: int, critical_ticks: int) -> bool:
	if condition != Condition.HEALTHY or tick < 0 or injured_ticks <= 0 or critical_ticks <= 0:
		return false
	condition = Condition.INJURED
	_critical_at = tick + injured_ticks
	_end_at = _critical_at + critical_ticks
	return true


func step(tick: int) -> void:
	if condition == Condition.INJURED and tick >= _critical_at:
		condition = Condition.CRITICAL
	if condition == Condition.CRITICAL and tick >= _end_at:
		condition = Condition.DECEASED


func needs_help() -> bool:
	return condition in [Condition.INJURED, Condition.CRITICAL]


func stabilize() -> bool:
	if not needs_help():
		return false
	condition = Condition.STABILIZED
	return true


func label() -> String:
	return Condition.keys()[condition].capitalize()
