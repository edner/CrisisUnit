extends RefCounted
## Public contact IDs follow discovery order. A report is never a live NPC reference.
const Board = preload("res://scripts/world/lab_map.gd")
const House = preload("res://scripts/world/residence.gd")
const Npc = preload("res://scripts/world/npc_state.gd")

class Report:
	enum Confidence { DETECTED, IDENTIFIED, LAST_SEEN }

	var id: int
	var visible := false
	var level := 0
	var position: Vector2
	var sources: Array[int] = []
	var frontal_sources: Array[int] = []
	var round_id: int
	var seen_at: float
	var mission_at: float
	var condition := "Unknown"
	var assessed_at := -1.0
	var assisted := false
	var at_exit := false
	var evacuated := false
	var protected := false
	var cooperative := false
	var interrupted_escort := false
	var safe: bool:
		get:
			return evacuated or protected
	var identity := ""
	var role := ""
	var reaction := ""
	var confidence: Confidence:
		get:
			if not visible:
				return Confidence.LAST_SEEN
			return Confidence.DETECTED if role.is_empty() else Confidence.IDENTIFIED


	func copy() -> Report:
		var result := Report.new()
		result.id = id
		result.visible = visible
		result.level = level
		result.position = position
		result.sources = sources.duplicate()
		result.frontal_sources = frontal_sources.duplicate()
		result.round_id = round_id
		result.seen_at = seen_at
		result.mission_at = mission_at
		result.condition = condition
		result.assessed_at = assessed_at
		result.assisted = assisted
		result.at_exit = at_exit
		result.evacuated = evacuated
		result.protected = protected
		result.cooperative = cooperative
		result.interrupted_escort = interrupted_escort
		result.identity = identity
		result.role = role
		result.reaction = reaction
		return result


# Unverified exercise statement, deliberately not linked to an observed identity.
signal observed(item: Report)

var injury_report := ""
var _records: Array[Report] = []
var _replies: Dictionary[int, String] = {}
var _discovered: Array[int] = []


func reports() -> Array[Report]:
	var result: Array[Report] = []
	for item: Report in _records:
		result.append(item.copy())
	return result


func report(id: int) -> Report:
	return _records[id - 1].copy() if subject(id) >= 0 else null


func confirm(id: int, actor: int, action: StringName, npc: Npc, at: float) -> String:
	# Only a verified local completion writes these fields. Passive samples never do.
	if not faces(id, actor):
		return ""
	var item := _records[id - 1]
	match action:
		Npc.Care.ASSESS, Npc.Care.ASSIST:
			item.condition = npc.care.health.label()
			item.assessed_at = at
			if action == Npc.Care.ASSIST:
				item.assisted = true
			return item.condition
		Npc.Care.ESCORT:
			item.at_exit = true
			item.interrupted_escort = false
			item.protected = npc.care.evacuation == Npc.Care.Evacuation.PROTECTED
			if not item.protected:
				return "At evacuation area"
		Npc.Care.EVACUATE:
			item.evacuated = true
	if item.safe:
		item.visible = false
		item.sources.clear()
		item.frontal_sources.clear()
		return "Protection confirmed" if item.protected else "Evacuation confirmed"
	return ""


func interrupt_escort(id: int) -> void:
	_records[id - 1].interrupted_escort = true


func doorway_occupied(level: int, area: Rect2) -> bool:
	# An interrupted escort keeps the last confirmed point even out of sight.
	# Reacquisition updates that point. Hidden movement never changes a refusal.
	for item: Report in _records:
		if item.level == level and (item.visible or item.interrupted_escort) and area.has_point(item.position):
			return true
	return false


func record_reply(id: int, result: String) -> void:
	_replies[id] = result
	_records[id - 1].cooperative = result == "Resolved"


func subject(id: int) -> int:
	return _discovered[id - 1] if id > 0 and id <= _discovered.size() else -1


func sees(id: int, actor: int) -> bool:
	if subject(id) < 0:
		return false
	var item := _records[id - 1]
	return item.visible and item.sources.has(actor)


func faces(id: int, actor: int) -> bool:
	return sees(id, actor) and _records[id - 1].frontal_sources.has(actor)


func sample(board: Board, agents: Array[Vector2], headings: Array[Vector2], people: Array[Npc],
		round_id: int, at: float, observers: Array[int] = [], mission_at := 0.0, house: House = null) -> void:
	for index: int in range(people.size()):
		var npc := people[index]
		if npc.care.safe():
			continue
		var sources: Array[int] = []
		var frontal: Array[int] = []
		for actor: int in range(agents.size()):
			if house and house.levels[actor] != npc.level:
				continue
			var floor_map := house.boards[npc.level] if house else board
			var zone := floor_map.sight(agents[actor], headings[actor], npc.position)
			if zone != Board.Sight.HIDDEN:
				sources.append(actor)
			if zone == Board.Sight.FRONT:
				frontal.append(actor)
		var slot := _discovered.find(index)
		if sources.is_empty():
			# Never sample the first hidden position, pose or state into memory.
			if slot >= 0:
				_records[slot].visible = false
			continue
		var first := slot < 0
		if first:
			slot = _records.size()
			_discovered.append(index)
			_records.append(Report.new())
		var item := _records[slot]
		item.id = slot + 1
		item.visible = true
		item.level = npc.level
		item.position = npc.position
		item.sources = sources
		item.frontal_sources = frontal
		item.round_id = round_id
		item.seen_at = at
		item.mission_at = mission_at
		if first:
			observed.emit(item.copy())
		for actor: int in observers:
			if frontal.has(actor) and item.role.is_empty():
				item.role = "Suspect" if npc.suspect else "Civilian"
				item.identity = npc.identity
				observed.emit(item.copy())
				break
		# House contacts can deteriorate privately. Publish confirmed dialogue
		# outcomes, never a change of posture that would reveal a private deadline.
		if frontal.is_empty() or item.condition == "Deceased":
			item.reaction = ""
		elif house and item.condition not in ["Healthy", "Stabilized"]:
			item.reaction = _replies.get(item.id, "")
		elif house and npc.state == Npc.State.COMMUNICATING:
			item.reaction = ""
		else:
			item.reaction = npc.reaction(not item.role.is_empty())
