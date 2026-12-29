extends RefCounted
## Stable sequence across GO rounds. Simulation time restarts for each round.
var sequence: int
var round_id: int
var time: float
var kind: StringName
var order_id: int
var reason: String


func _init(index: int, batch: int, at: float, event_kind: StringName, id: int, detail: String) -> void:
	sequence = index
	round_id = batch
	time = at
	kind = event_kind
	order_id = id
	reason = detail
