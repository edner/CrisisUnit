extends RefCounted
## One external line in the training scenario. No scheduler orders or scene timers.
const Npc = preload("res://scripts/world/npc_state.gd")
const Clock = preload("res://scripts/crisis/mission_clock.gd")
enum Phase { OFFLINE, CALLING, OPEN, WAITING, INTERRUPTED, LOST, AGREED }
enum Approach { DIALOGUE, INFORMATION, ASSISTANCE, AGREEMENT }
const LABELS := ["Keep talking", "Ask for information", "Offer assistance", "Seek agreement"]
const PROMPTS := [
	"Can we keep talking, %s?", "What can you tell us, %s?",
	"Would you accept help, %s?", "Can we agree on a peaceful end, %s?"
]
const SILENCE := 30 * Clock.HZ
const NEGOTIATOR := "Mira"
const CALLER := "Ari"

class Report:
	var phase := Phase.OFFLINE
	var approach := -1
	var estimate := "No assessment"
	var statement := ""
	var commitment := ""
	var history: Array[String] = []
	var events: Array[StringName] = []
	var active := false
	var paused := false
	var mission_time := 0.0


signal published(sequence: int, kind: StringName, message: String)

var revision := 0
var _phase := Phase.OFFLINE
var _approach := -1
var _due := -1
var _caller: Npc
var _clock: Clock
var _history: Array[String] = []
var _events: Array[StringName] = []
var _estimate := "No assessment"
var _statement := ""
var _commitment := ""
var _heard: Array[int] = []
var _guarded: bool
var _declines_first: bool


func _init(seed_value: int, clock: Clock) -> void:
	_clock = clock
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	# A voice in this fixture has no map identity or observation record.
	_caller = Npc.new(Vector2.INF, false, rng.randf() < 0.5)
	_guarded = rng.randf() < 0.25
	_declines_first = rng.randf() < 0.2


func report() -> Report:
	var result := Report.new()
	result.phase = _phase
	result.approach = _approach
	result.estimate = _estimate
	result.statement = _statement
	result.commitment = _commitment
	result.history = _history.duplicate()
	result.events = _events.duplicate()
	result.active = _clock.active
	result.paused = _clock.paused
	result.mission_time = _clock.elapsed
	return result


func _publish(kind: StringName, message: String) -> void:
	_events.append(kind)
	_history.append("%05.1f   %s" % [_clock.elapsed, message])
	revision += 1
	published.emit(revision, kind, message)


func contact() -> bool:
	if not _clock.active or _phase not in [Phase.OFFLINE, Phase.INTERRUPTED, Phase.LOST]:
		return false
	_phase = Phase.CALLING
	_due = _clock.after(1)
	_publish(&"calling", "%s • Calling %s…" % [NEGOTIATOR, CALLER])
	return true


func interrupt() -> bool:
	if not _clock.active or _phase not in [Phase.CALLING, Phase.OPEN, Phase.WAITING]:
		return false
	if _phase != Phase.CALLING:
		_caller.interrupt()
	_due = -1
	_phase = Phase.INTERRUPTED
	_publish(&"interrupted", "%s • Call interrupted." % NEGOTIATOR)
	return true


func send(approach: int) -> bool:
	if not _clock.active or _phase != Phase.OPEN or approach < 0 or approach >= LABELS.size():
		return false
	_phase = Phase.WAITING
	_approach = approach
	_due = _clock.after(2)
	_publish(&"sent", "%s • %s" % [NEGOTIATOR, PROMPTS[approach] % CALLER])
	return true


func step(tick: int) -> void:
	if not _clock.active or tick != _clock.tick or tick != _due:
		return
	_due = -1
	if _phase == Phase.CALLING:
		if _declines_first:
			_declines_first = false
			_phase = Phase.LOST
			_publish(&"refused", "The call was declined.")
			return
		if not _caller.begin(true):
			_phase = Phase.LOST
			_publish(&"lost", "Line unavailable.")
			return
		_phase = Phase.OPEN
		_reply(&"connected", "I'm here." if _caller.stressed else "I can hear you.")
	elif _phase == Phase.WAITING:
		_phase = Phase.OPEN
		_respond()
	elif _phase == Phase.OPEN:
		_caller.receive(Npc.Stimulus.DISCONNECT)
		_phase = Phase.LOST
		_publish(&"lost", "The line went quiet.")
	if _phase == Phase.OPEN:
		_due = tick + SILENCE


func _respond() -> void:
	if _heard.has(_approach):
		_refuse("You already asked me that.")
		return
	match _approach:
		Approach.DIALOGUE:
			_caller.receive(Npc.Stimulus.DIALOGUE)
			_reply(&"accepted", "All right. I'll listen.")
		Approach.INFORMATION:
			if _caller.trust < 2:
				_refuse("I don't know you yet.")
				return
			_caller.receive(Npc.Stimulus.QUESTION)
			_statement = "Someone needs help."
			_reply(&"statement", _statement)
		Approach.ASSISTANCE:
			if _caller.trust < 2:
				_refuse("I'm not ready for that.")
				return
			_caller.receive(Npc.Stimulus.OFFER)
			_commitment = "Help accepted."
			_reply(&"partial", "I'll accept help. That's all for now.")
		Approach.AGREEMENT:
			if _guarded or _commitment.is_empty() or not _caller.settle():
				_refuse("I can't promise that.")
				return
			_phase = Phase.AGREED
			_commitment = "Help and peaceful end agreed."
			_reply(&"agreed", "Yes. Let's end this peacefully.")
	_heard.append(_approach)


func _refuse(line: String) -> void:
	_caller.receive(Npc.Stimulus.PRESSURE)
	_reply(&"refused", line)
	if _caller.stability == 0 or _caller.agitation == 4:
		_caller.receive(Npc.Stimulus.DISCONNECT)
		_phase = Phase.LOST
		_publish(&"lost", "Contact lost.")


func _reply(kind: StringName, line: String) -> void:
	# Snapshot only when an audible response arrives. Never publish a forecast.
	var tone := "tense" if _caller.agitation >= 3 else "steady"
	var voice := "receptive" if _caller.trust >= 2 and _caller.openness >= 2 else "reserved"
	_estimate = "%s · %s" % [tone, voice]
	_publish(kind, "%s • %s" % [CALLER, line])
