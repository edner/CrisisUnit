extends RefCounted
## Orders sharing a start barrier form one vertex. This catches cycles that
## only exist when FIFO edges and synchronization are considered together.
const Order = preload("res://scripts/commands/command_order.gd")

class Start:
	var members: Array[Order] = []
	var prerequisites: Array[int] = []


static func compile(orders: Array[Order]) -> Array[Start]:
	var nodes: Dictionary[int, Start] = {}
	for order: Order in orders:
		if order.state != Order.State.DRAFT:
			continue
		var key := order.start_node()
		if not nodes.has(key):
			nodes[key] = Start.new()
		var node := nodes[key]
		node.members.append(order)
		for id: int in order.dependencies:
			if id < 0 or id >= orders.size():
				return []
			var parent := orders[id]
			if parent.state == Order.State.DONE:
				continue
			if parent.state != Order.State.DRAFT or parent.start_node() == key:
				return []
			if not node.prerequisites.has(parent.start_node()):
				node.prerequisites.append(parent.start_node())

	# Stable topological order. A pass with no progress means a cycle.
	var sorted: Array[Start] = []
	while not nodes.is_empty():
		var before := nodes.size()
		for key: int in nodes.keys():
			var ready := true
			for parent: int in nodes[key].prerequisites:
				if nodes.has(parent):
					ready = false
					break
			if ready:
				sorted.append(nodes[key])
				nodes.erase(key)
		if nodes.size() == before:
			return []
	return sorted
