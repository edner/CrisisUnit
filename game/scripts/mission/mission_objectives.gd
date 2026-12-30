extends RefCounted
## Public rules consume named evidence. Dependencies refer to earlier definitions.
enum Knowledge { UNKNOWN, REPORTED, OBSERVED, CONFIRMED }
enum Progress { PENDING, IN_PROGRESS, RESOLVED, FAILED, UNRESOLVED_AT_END }

class Rule:
	var id: String
	var category: String
	var priority: int
	var description: String
	var dependencies: Array[String] = []
	var reported: Array[String] = []
	var observed: Array[String] = []
	var confirmed: Array[String] = []
	var started: Array[String] = []
	var completes: Array[String] = []
	var fails: Array[String] = []

	func _init(key: String, group: String, rank: int, label: String) -> void:
		id = key
		category = group
		priority = rank
		description = label


var _rows: Array[Dictionary] = []
var _rules: Array[Rule] = []
var _known: Dictionary[String, int] = {}
var _facts: Dictionary[String, String] = {}
var _closed := false


func define(rule: Rule) -> bool:
	if _closed or not _facts.is_empty() or rule.id.is_empty() or _known.has(rule.id) or rule.completes.is_empty():
		return false
	for dependency: String in rule.dependencies:
		if not _known.has(dependency):
			return false
	_known[rule.id] = _rows.size()
	_rules.append(rule)
	_rows.append({"id": rule.id, "category": rule.category, "priority": rule.priority,
			"description": rule.description, "knowledge": Knowledge.UNKNOWN,
			"progress": Progress.PENDING, "resolution": ""})
	return true


func _match(keys: Array[String]) -> String:
	for key: String in keys:
		if _facts.has(key):
			return _facts[key]
	return ""


func apply(fact: String, event_id: String) -> void:
	if _closed or _facts.has(fact) or event_id.is_empty():
		return
	_facts[fact] = event_id
	for i: int in range(_rules.size()):
		var rule := _rules[i]
		var row := _rows[i]
		if not _match(rule.confirmed).is_empty():
			row.knowledge = Knowledge.CONFIRMED
		elif not _match(rule.observed).is_empty():
			row.knowledge = Knowledge.OBSERVED
		elif not _match(rule.reported).is_empty():
			row.knowledge = Knowledge.REPORTED
		if row.progress in [Progress.RESOLVED, Progress.FAILED]:
			continue
		var failure := _match(rule.fails)
		var ready := true
		for dependency: String in rule.dependencies:
			var prior := _rows[_known[dependency]]
			if prior.progress == Progress.FAILED:
				failure = prior.resolution
			if prior.progress != Progress.RESOLVED:
				ready = false
		var success := _match(rule.completes)
		if not failure.is_empty():
			row.progress = Progress.FAILED
			row.resolution = failure
		elif ready and not success.is_empty():
			row.progress = Progress.RESOLVED
			row.resolution = success
		elif not _match(rule.started).is_empty() or not success.is_empty():
			row.progress = Progress.IN_PROGRESS


func complete() -> bool:
	for row: Dictionary in _rows:
		if row.priority == 1 and row.progress != Progress.RESOLVED:
			return false
	return not _rows.is_empty()


func close() -> void:
	_closed = true
	for row: Dictionary in _rows:
		if row.progress in [Progress.PENDING, Progress.IN_PROGRESS]:
			row.progress = Progress.UNRESOLVED_AT_END


func projection() -> Array[Dictionary]:
	return _rows.duplicate(true)
