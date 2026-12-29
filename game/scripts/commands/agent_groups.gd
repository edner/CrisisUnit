extends RefCounted
## Groups are named, ordered selections. Editing a group never retargets queued orders.
var _size: int
var _groups: Dictionary[StringName, Array] = {}


func _init(actor_count: int) -> void:
	_size = actor_count


func valid_members(actors: Array[int]) -> bool:
	if actors.is_empty():
		return false
	for actor: int in actors:
		if actor < 0 or actor >= _size or actors.count(actor) != 1:
			return false
	return true


func define(group: StringName, actors: Array[int]) -> bool:
	if String(group).strip_edges().is_empty() or not valid_members(actors):
		return false
	_groups[group] = actors.duplicate()
	return true


func members(group: StringName) -> Array[int]:
	if not _groups.has(group):
		return []
	return _groups[group].duplicate()


func remove(group: StringName) -> bool:
	return _groups.erase(group)


func clear() -> void:
	_groups.clear()
