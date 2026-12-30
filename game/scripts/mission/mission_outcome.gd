extends RefCounted
## Exercise weights and ceilings are provisional. Time is descriptive only.
const Goals = preload("res://scripts/mission/mission_objectives.gd")
const DEFAULT_WEIGHTS := {
	"Lives": 35, "Protection": 20, "Peace": 15, "Care": 12,
	"Objectives": 10, "Resources": 4, "Information": 4
}
var weights: Dictionary = DEFAULT_WEIGHTS.duplicate()


func evaluate(summary: Dictionary, loss: bool, complete: bool) -> Dictionary:
	var resolved := 0
	var confirmed := 0
	var failed := false
	var protection := 0
	var secured := 0
	for row: Dictionary in summary.objectives:
		var done: bool = row.progress == Goals.Progress.RESOLVED
		resolved += int(done)
		confirmed += int(row.knowledge == Goals.Knowledge.CONFIRMED)
		failed = failed or row.progress == Goals.Progress.FAILED
		if row.category == "Protection":
			protection += 1
			secured += int(done)
	var count: int = summary.objectives.size()
	var progress: bool = resolved > 0 or summary.assisted > 0 or summary.protected > 0
	var outcome := "Aborted Mission"
	var ceiling := 25
	if loss or failed:
		outcome = "Adverse Outcome" if summary.crisis_resolved else "Mission Failure"
		ceiling = 35 if summary.crisis_resolved else 15
	elif complete:
		outcome = "Peaceful Resolution" if summary.agreed else "Successful Resolution"
		ceiling = 100
	elif progress:
		outcome = "Partial Success"
		ceiling = 65
	var factors: Array[Dictionary] = []
	_factor(factors, "Lives", float(complete and not loss),
			"Loss recorded" if loss else ("No loss at completion" if complete else "Safety still open"))
	_factor(factors, "Protection", float(secured) / maxi(1, protection) if protection else float(complete),
			"%d of %d safety goals" % [secured, protection])
	_factor(factors, "Peace", float(summary.agreed), "Agreement" if summary.agreed else "No external agreement")
	var care := 0.5 * (int(summary.assisted > 0) + int(summary.evacuated > 0))
	_factor(factors, "Care", care, "%d assisted, %d handed over" % [summary.assisted, summary.evacuated])
	_factor(factors, "Objectives", float(resolved) / maxi(1, count), "%d of %d resolved" % [resolved, count])
	_factor(factors, "Resources", float(summary.evacuated > 0), "Support · " + summary.support)
	_factor(factors, "Information", float(confirmed) / maxi(1, count), "%d of %d confirmed" % [confirmed, count])
	var total := 0.0
	var maximum := 0.0
	for factor: Dictionary in factors:
		total += factor.points
		maximum += factor.weight
	var raw := roundi(100.0 * total / maxf(1, maximum))
	return {"outcome": outcome, "score": mini(raw, ceiling), "ceiling": ceiling, "factors": factors,
			"resolved": resolved, "total": count}


func _factor(rows: Array[Dictionary], label: String, fraction: float, reason: String) -> void:
	var weight := maxf(0, weights.get(label, 0))
	rows.append({"name": label, "reason": reason, "weight": weight, "points": weight * fraction})
