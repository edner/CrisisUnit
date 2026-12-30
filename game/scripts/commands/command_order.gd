extends RefCounted
## An ID is the index in the plan's append-only history until Reset.
enum State { DRAFT, WAITING, ACTIVE, DONE, CANCELLED, FAILED }

## Values are copied on submission. Delay is relative to the next GO.
class Options:
	var dependencies: Array[int] = []
	var delay := 0.0
	var condition: StringName = &""
	var timeout := 10.0


var id: int
var actor: int
var action: StringName
var door_id := -1
var contact_id := -1
var face_point := Vector2.INF
var result := ""
var immediate := false
# A held live action keeps its lane until the input owner releases it.
var held := false
var duration: float
var delay := 0.0
# Keep operator links even when they duplicate this FIFO edge.
var predecessor := -1
var explicit_dependencies: Array[int] = []
# Compatibility view for CU-002/003 readers and the independent invariants.
var dependencies: Array[int]:
	get:
		if predecessor < 0 or explicit_dependencies.has(predecessor):
			return explicit_dependencies
		var result := explicit_dependencies.duplicate()
		result.push_front(predecessor)
		return result
var condition: StringName = &""
var timeout := 10.0
var sync_id := -1
var state := State.DRAFT
var since := -1.0
var condition_since := -1.0
var finished_at := -1.0
var failure_reason := ""
var cause_id := -1

# CU-002 readers use the first prerequisite as the predecessor.
var after: int:
	get:
		if predecessor >= 0:
			return predecessor
		return dependencies[0] if not dependencies.is_empty() else -1


func _init(order_id: int, actor_id: int, kind: StringName, seconds: float) -> void:
	id = order_id
	actor = actor_id
	action = kind
	duration = seconds


func pending() -> bool:
	return state == State.DRAFT or state == State.WAITING or state == State.ACTIVE


func editable() -> bool:
	return state in [State.DRAFT, State.WAITING]


func start_node() -> int:
	return id if sync_id < 0 or state == State.ACTIVE else sync_id
