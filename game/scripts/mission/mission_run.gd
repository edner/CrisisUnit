extends RefCounted
## Bridge between committed exercise facts and reusable public objective rules.
const Goals = preload("res://scripts/mission/mission_objectives.gd")
const Events = preload("res://scripts/mission/mission_events.gd")
const Outcome = preload("res://scripts/mission/mission_outcome.gd")
const Crisis = preload("res://scripts/crisis/lab_crisis.gd")
const Knowledge = preload("res://scripts/world/team_knowledge.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const Care = Crisis.Npc.Care
var _clock: Crisis.Clock
var _goals: Goals
var _public := Events.new()
var _private := Events.new()
var _evaluation := Outcome.new()
var _final: Dictionary = {}
var _loss := false
var _resolved := false
var _agreed := false
var _patient := 0
var revision := 0


func _init(clock: Crisis.Clock, goals: Goals, statement: String) -> void:
	_clock = clock
	_goals = goals
	_add("brief", "Dispatch", "Exercise brief")
	if not statement.is_empty():
		_add("injury_report", "Dispatch", "Unverified report", 0, statement)


func _add(key: String, source: String, kind: String, contact := 0, detail := "") -> bool:
	if not _public.record(key, _clock.elapsed, source, kind, contact, detail):
		return false
	revision += 1
	_goals.apply(key, key)
	return true


func objectives() -> Array[Dictionary]:
	return _goals.projection()


func history() -> Array[Dictionary]:
	return _public.history()


func report() -> Dictionary:
	return _final.duplicate(true)


func complete() -> bool:
	return _goals.complete()


func observe(item: Knowledge.Report) -> void:
	var event := "contact/%d" % item.id
	if item.role.is_empty():
		_add(event, "Team", "Observed", item.id)
		return
	event += "/identified"
	if _add(event, "Team", "Identified", item.id, item.role):
		_person_facts(item, event)


func _person_facts(item: Knowledge.Report, event: String) -> void:
	if not item.identity.is_empty():
		var prefix := item.identity + "."
		_goals.apply(prefix + "identified", event)
		if item.assessed_at >= 0:
			_goals.apply(prefix + "assessed", event)
		if item.safe:
			_goals.apply(prefix + "safe", event)
		if item.condition == "Deceased":
			_goals.apply(prefix + "loss", event)
	if item.role == "Suspect" and item.cooperative:
		_resolve(event)


func _resolve(event: String) -> void:
	if not _resolved:
		_resolved = true
		_add("resolved", "Exercise", "Crisis resolved", 0, event)


func dialogue(sequence: int, kind: StringName, detail: String) -> void:
	var key := "line/%d" % sequence
	if not _add(key, "Line", String(kind).capitalize(), 0, detail):
		return
	_goals.apply(String(kind), key)
	if kind == &"agreed":
		_agreed = true
		_resolve(key)


func support(sequence: int, phase: String) -> void:
	var event := "support/%d" % sequence
	if _add(event, "Support", phase.capitalize()) and phase == "REQUESTED":
		_goals.apply("support", event)


func contact_order(order: Order, item: Knowledge.Report) -> void:
	if order.state != Order.State.DONE or not item:
		return
	var key := "order/%d" % order.id
	var kind := String(order.action)
	if order.action == Care.ESCORT:
		kind = "Protected" if item.protected else "At exit"
	if not _add(key, "A%d" % (order.actor + 1), kind, item.id, order.result):
		return
	_person_facts(item, key)
	# The reported casualty is bound by public assessment, never by a spawn index.
	if _patient == 0 and item.condition in ["Injured", "Critical", "Deceased"]:
		_patient = item.id
		_goals.apply("injury", key)
	if item.id == _patient:
		if item.condition == "Deceased":
			_goals.apply("casualty_loss", key)
		if item.assisted:
			_goals.apply("assisted", key)
		if item.evacuated:
			_goals.apply("evacuated", key)


func consequence(index: int, condition: String) -> void:
	if _private.record("%d/%s" % [index, condition], _clock.elapsed, "Simulation", condition):
		_loss = _loss or condition == "Deceased"


func finish(reports: Array[Knowledge.Report], crisis: Crisis) -> void:
	if not _final.is_empty():
		return
	var done := complete()
	_goals.close()
	_add("end", "Operator", "Mission ended")
	_public.seal()
	_private.seal()
	var line := crisis.line.report()
	var resource := crisis.support.report()
	_final = {"objectives": objectives(), "events": history(), "duration": snappedf(_clock.elapsed, 0.000001),
			"people": [], "assisted": 0, "protected": 0, "evacuated": 0, "support": resource.status,
			"dispatches": int(not resource.history.is_empty()), "crisis_resolved": _resolved, "agreed": _agreed,
			"negotiation": Crisis.Negotiation.Phase.keys()[line.phase].capitalize(), "commitment": line.commitment,
			"later": ""}
	var known_loss := false
	for item: Knowledge.Report in reports:
		known_loss = known_loss or item.condition == "Deceased"
		_final.assisted += int(item.assisted)
		_final.protected += int(item.protected)
		_final.evacuated += int(item.evacuated)
		_final.people.append({"id": item.id, "role": item.role, "identity": item.identity,
				"condition": item.condition, "assessed": snappedf(item.assessed_at, 0.000001),
				"assisted": item.assisted, "protected": item.protected, "evacuated": item.evacuated,
				"at_exit": item.at_exit, "cooperative": item.cooperative})
	if _loss and not known_loss:
		_final.later = "Post-mission review confirmed loss of life. Identity withheld."
	_final.evaluation = _evaluation.evaluate(_final, _loss or known_loss, done)
