extends RefCounted
## Short card badges and inspector explanations use the same read-only choices.
const Graph = preload("res://scripts/commands/command_graph.gd")
const Plan = preload("res://scripts/command_plan.gd")
const Order = preload("res://scripts/commands/command_order.gd")

enum Choice { SOURCE, ADD, DETACH, LOCKED, SAME_LANE, SHARED_START, CYCLE }
const BADGES := ["Source", "Link", "Unlink", "Locked", "Same lane", "Shared start", "Cycle"]

var choices: Array[Choice] = []
var source: int


func _init(plan: Plan, id: int) -> void:
	source = id
	var order := plan.orders[id]
	var conflicts := Graph.link_conflicts(plan.orders, order)
	for parent: Order in plan.orders:
		if parent.id == id:
			choices.append(Choice.SOURCE)
		elif order.explicit_dependencies.has(parent.id):
			# J can link within a lane. Unlinking never detaches the FIFO edge.
			choices.append(Choice.DETACH)
		elif not plan.can_edit_timing(parent.id):
			choices.append(Choice.LOCKED)
		elif parent.actor == order.actor:
			choices.append(Choice.SAME_LANE)
		elif conflicts.has(parent.id):
			choices.append(Choice.CYCLE if conflicts[parent.id] == Graph.LinkConflict.CYCLE else Choice.SHARED_START)
		else:
			choices.append(Choice.ADD)


func rejection(id: int) -> String:
	match choices[id]:
		Choice.LOCKED:
			return "Order #%d is active or in history." % (id + 1)
		Choice.SAME_LANE:
			return "Choose a prerequisite in another lane."
		Choice.SHARED_START:
			return "#%d and #%d share a synchronized start. Use Unsync." % [source + 1, id + 1]
		Choice.CYCLE:
			return "Link cycle. #%d already waits for #%d." % [id + 1, source + 1]
	return ""
