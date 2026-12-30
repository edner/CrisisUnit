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
enum Evacuation { NONE, ESCORTING, AT_EXIT, TRANSFERRING, CONFIRMED }

var health := Health.new()
var assistance := Assistance.NONE
var evacuation := Evacuation.NONE
var _owner := -1
var _action: StringName


func busy() -> bool:
	return _owner >= 0


func can_begin(action: StringName) -> bool:
	if busy() or evacuation == Evacuation.CONFIRMED:
		return false
	match action:
		ASSESS:
			return true
		ASSIST:
			return health.needs_help() and assistance == Assistance.NONE
		ESCORT:
			return assistance == Assistance.CONFIRMED and evacuation == Evacuation.NONE
		EVACUATE:
			return evacuation == Evacuation.AT_EXIT
	return false


func begin(id: int, action: StringName) -> bool:
	if id < 0 or not can_begin(action):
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
			evacuation = Evacuation.AT_EXIT if success else Evacuation.NONE
		EVACUATE:
			evacuation = Evacuation.CONFIRMED if success else Evacuation.AT_EXIT
	_owner = -1
	_action = &""
	return success
