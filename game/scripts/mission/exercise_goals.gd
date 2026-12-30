extends RefCounted
## Public exercise brief. No world indices, cast queries or locations.
const Goals = preload("res://scripts/mission/mission_objectives.gd")


static func build(family_drill: bool) -> Goals:
	var goals := Goals.new()
	if family_drill:
		for role: String in ["child", "spouse"]:
			var protect := Goals.Rule.new(role, "Protection", 1,
					"Protect the child" if role == "child" else "Confirm the spouse is safe")
			if role == "child":
				protect.reported = ["brief"]
			protect.observed = [role + ".identified"]
			protect.confirmed = [role + ".assessed"]
			protect.started = [role + ".identified"]
			protect.completes = [role + ".safe"]
			protect.fails = [role + ".loss"]
			goals.define(protect)
	var assist := Goals.Rule.new("aid", "Assistance", 1, "Assist the reported casualty")
	assist.reported = ["injury_report"]
	assist.confirmed = ["injury", "casualty_loss"]
	assist.started = ["injury"]
	assist.completes = ["assisted"]
	assist.fails = ["casualty_loss"]
	goals.define(assist)
	var transfer := Goals.Rule.new("transfer", "Evacuation", 1, "Confirm medical handoff")
	transfer.dependencies = ["aid"]
	transfer.reported = ["injury_report"]
	transfer.confirmed = ["injury", "casualty_loss"]
	transfer.started = ["support", "assisted"]
	transfer.completes = ["evacuated"]
	transfer.fails = ["casualty_loss"]
	goals.define(transfer)
	var crisis := Goals.Rule.new("crisis", "Resolution", 1, "Resolve the crisis")
	crisis.reported = ["brief"]
	crisis.observed = ["connected"]
	crisis.confirmed = ["partial", "resolved"]
	crisis.started = ["calling", "connected"]
	crisis.completes = ["resolved"]
	goals.define(crisis)
	return goals
