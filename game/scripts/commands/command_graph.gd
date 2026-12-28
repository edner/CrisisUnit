extends RefCounted
## Orders sharing a start barrier form one vertex. This catches cycles that
## only exist when FIFO edges and synchronization are considered together.
const Order = preload("res://scripts/commands/command_order.gd")

class Start:
	var members: Array[Order] = []
	var wait_since := -1.0
	var prerequisites: Array[int] = []


class Schedule:
	var starts: Array[Start] = []


# Null means invalid. Removing the last pending order yields a valid empty schedule.
static func compile(orders: Array[Order]) -> Schedule:
	var nodes: Dictionary[int, Start] = {}
	for order: Order in orders:
		if not order.pending():
			continue
		var key := order.start_node()
		if not nodes.has(key):
			nodes[key] = Start.new()
		var node := nodes[key]
		node.members.append(order)
		for id: int in order.dependencies:
			if id < 0 or id >= orders.size():
				return null
			var parent := orders[id]
			if parent.state == Order.State.DONE:
				continue
			if not parent.pending() or parent.start_node() == key:
				return null
			if not node.prerequisites.has(parent.start_node()):
				node.prerequisites.append(parent.start_node())

	# Stable topological order. A pass with no progress means a cycle.
	var schedule := Schedule.new()
	while not nodes.is_empty():
		var before := nodes.size()
		for key: int in nodes.keys():
			var ready := true
			for parent: int in nodes[key].prerequisites:
				if nodes.has(parent):
					ready = false
					break
			if ready:
				schedule.starts.append(nodes[key])
				nodes.erase(key)
		if nodes.size() == before:
			return null
	return schedule
