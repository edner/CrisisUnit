class_name NpcState
extends RefCounted
## Private scenario state. Only the domain reads these values.
enum State { UNAWARE, CONCERNED, COMMUNICATING, COMPLIANT, RESOLVED, MOVING, LISTENING, RESTING }
enum Stimulus { DIALOGUE, QUESTION, OFFER, PRESSURE, DISCONNECT }
const Care = preload("res://scripts/crisis/care_state.gd")
var care := Care.new()

var level := 0
var position: Vector2
var identity := ""
var suspect: bool
var stressed: bool
var state := State.UNAWARE
var conversations := 0
var _previous := State.UNAWARE
var agitation := 2
var trust := 1
var openness := 2
var stability := 3


func _init(point: Vector2, is_suspect: bool, high_stress: bool) -> void:
	position = point
	suspect = is_suspect
	stressed = high_stress
	if stressed:
		agitation += 1
		stability -= 1


static func scenario(seed_value: int) -> Array[NpcState]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var people: Array[NpcState] = []
	var sites: Array[Vector2] = [Vector2(-2, -2.5), Vector2(-3, -3), Vector2(3, 2), Vector2(3, -2.5)]
	for i: int in range(sites.size()):
		people.append(NpcState.new(sites[i], i % 2 == 1, rng.randf() < 0.5))
	return people


func available() -> bool:
	return state in [State.UNAWARE, State.CONCERNED, State.MOVING, State.RESTING]


func cooperative_civilian() -> bool:
	return not suspect and state == State.RESOLVED


func deceased() -> bool:
	return care.health.condition == Care.Health.Condition.DECEASED


func begin(remote := false) -> bool:
	if deceased() or not available():
		return false
	_previous = state
	state = State.LISTENING if remote else State.COMMUNICATING
	return true


func interrupt() -> bool:
	if state not in [State.COMMUNICATING, State.LISTENING]:
		return false
	state = _previous
	return true


func complete() -> bool:
	if deceased() or state != State.COMMUNICATING:
		return false
	conversations += 1
	if suspect and stressed and conversations == 1:
		state = State.CONCERNED
	else:
		_agree()
	return true


func settle() -> bool:
	if state != State.LISTENING or trust < 3 or openness < 2 or stability < 2 or agitation > 2:
		return false
	_agree()
	return true


func _agree() -> void:
	# The lab resolves an accepted conversation in the same committed batch.
	state = State.COMPLIANT
	state = State.RESOLVED


func walk(point: Vector2, arrived: bool) -> bool:
	if not available() or not point.is_finite():
		return false
	position = point
	state = State.RESTING if arrived else State.MOVING
	return true


func receive(event: Stimulus) -> bool:
	# Only stimuli actually delivered over the open line affect this person.
	if state != State.LISTENING:
		return false
	match event:
		Stimulus.DIALOGUE:
			trust = mini(4, trust + 1)
			agitation = maxi(0, agitation - 1)
			openness = mini(4, openness + 1)
		Stimulus.QUESTION:
			openness = maxi(0, openness - 1)
		Stimulus.OFFER:
			trust = mini(4, trust + 1)
			stability = mini(4, stability + 1)
		Stimulus.PRESSURE:
			agitation = mini(4, agitation + 1)
			stability = maxi(0, stability - 1)
		Stimulus.DISCONNECT:
			openness = maxi(0, openness - 1)
			interrupt()
		_:
			return false
	return true


func reaction(identified: bool) -> String:
	if deceased():
		return ""
	match state:
		State.COMMUNICATING:
			return "Talking"
		State.RESOLVED:
			return "Resolved"
		State.CONCERNED:
			return "Talk again"
		State.RESTING:
			return "Resting" if identified else ""
		State.MOVING:
			return "Moving" if identified else ""
	if not identified:
		return ""
	return "Wary" if stressed else "Calm"
