extends RefCounted
## Separate instances for team evidence and private consequences.
var _history: Array[Dictionary] = []
var _seen: Dictionary[String, bool] = {}
var _sealed := false


func record(key: String, at: float, source: String, kind: String, contact := 0, detail := "") -> bool:
	if _sealed or key.is_empty() or _seen.has(key) or not is_finite(at) or at < 0:
		return false
	_seen[key] = true
	_history.append({
		"id": key, "time": snappedf(at, 0.000001), "source": source, "kind": kind,
		"contact": contact, "detail": detail
	})
	return true


func history() -> Array[Dictionary]:
	return _history.duplicate(true)


func seal() -> void:
	_sealed = true
