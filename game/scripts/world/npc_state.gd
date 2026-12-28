class_name NpcState
extends RefCounted
## Private scenario state. Only the session and the perception query read it.
enum State { UNAWARE, CONCERNED, COMMUNICATING, COMPLIANT, RESOLVED }

var position: Vector2
var suspect: bool
var stressed: bool
var state := State.UNAWARE
var conversations := 0
var _previous := State.UNAWARE


func _init(point: Vector2, is_suspect: bool, high_stress: bool) -> void:
	position = point
	suspect = is_suspect
	stressed = high_stress


static func scenario(seed_value: int) -> Array[NpcState]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var people: Array[NpcState] = []
	var sites: Array[Vector2] = [Vector2(-2, -2.5), Vector2(-3, -3), Vector2(3, 2), Vector2(3, -2.5)]
	for i: int in range(sites.size()):
		people.append(NpcState.new(sites[i], i % 2 == 1, rng.randf() < 0.5))
	return people


func begin() -> void:
	_previous = state
	state = State.COMMUNICATING


func interrupt() -> void:
	if state == State.COMMUNICATING:
		state = _previous


func complete() -> void:
	conversations += 1
	if suspect and stressed and conversations == 1:
		state = State.CONCERNED
	else:
		state = State.COMPLIANT
		# The lab resolves an accepted conversation in the same committed batch.
		state = State.RESOLVED


func reaction(identified: bool) -> String:
	match state:
		State.COMMUNICATING:
			return "Talking"
		State.RESOLVED:
			return "Resolved"
		State.CONCERNED:
			return "Talk again"
	if not identified:
		return ""
	return "Wary" if stressed else "Calm"
