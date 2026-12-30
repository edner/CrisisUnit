extends RefCounted
## Per-person state, independent of conversation and behavior.
const Health = preload("res://scripts/crisis/health.gd")
const ASSESS := &"Assess"
const ASSIST := &"Assist"
const ESCORT := &"Escort"
const EVACUATE := &"Evacuate"
const ACTIONS := [ASSESS, ASSIST, ESCORT, EVACUATE]
const SECONDS := {ASSESS: 1.0, ASSIST: 3.0, EVACUATE: 2.0}
enum Assistance { NONE, IN_PROGRESS, CONFIRMED }
enum Evacuation { NONE, ESCORTING, AT_EXIT, TRANSFERRING, CONFIRMED, PROTECTED }

var health := Health.new()
var assistance := Assistance.NONE
var evacuation := Evacuation.NONE
var _owner := -1
var _action: StringName


func busy() -> bool:
	return _owner >= 0


func safe() -> bool:
	return evacuation in [Evacuation.CONFIRMED, Evacuation.PROTECTED]


func can_begin(action: StringName, cooperative_civilian := false) -> bool:
	if busy() or safe():
		return false
	match action:
		ASSESS:
			return true
		ASSIST:
			return health.needs_help() and assistance == Assistance.NONE
		ESCORT:
			return evacuation == Evacuation.NONE and escort_ready(cooperative_civilian)
		EVACUATE:
			return evacuation == Evacuation.AT_EXIT
	return false


func escort_ready(cooperative_civilian: bool) -> bool:
	if health.condition == Health.Condition.HEALTHY:
		return cooperative_civilian
	return assistance == Assistance.CONFIRMED and health.condition == Health.Condition.STABILIZED


func begin(id: int, action: StringName, cooperative_civilian := false) -> bool:
	if id < 0 or not can_begin(action, cooperative_civilian):
		return false
	_owner = id
	_action = action
	match action:
		ASSIST:
			assistance = Assistance.IN_PROGRESS
		ESCORT:
			evacuation = Evacuation.ESCORTING
		EVACUATE:
			evacuation = Evacuation.TRANSFERRING
	return true


func valid(id: int) -> bool:
	return busy() and _owner == id and (_action != ASSIST or health.needs_help())


func finish(id: int, completed: bool) -> bool:
	if not busy() or id != _owner:
		return false
	var success := completed and valid(id)
	match _action:
		ASSIST:
			assistance = Assistance.CONFIRMED if success and health.stabilize() else Assistance.NONE
		ESCORT:
			evacuation = Evacuation.NONE
			if success:
				evacuation = Evacuation.AT_EXIT if assistance == Assistance.CONFIRMED else Evacuation.PROTECTED
		EVACUATE:
			evacuation = Evacuation.CONFIRMED if success else Evacuation.AT_EXIT
	_owner = -1
	_action = &""
	return success
