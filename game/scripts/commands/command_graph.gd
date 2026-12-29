extends RefCounted
## Orders sharing a start barrier form one vertex. This catches cycles that
## only exist when FIFO edges and synchronization are considered together.
const Order = preload("res://scripts/commands/command_order.gd")
enum LinkConflict { SHARED_START, CYCLE }

class Start:
	var members: Array[Order] = []
	var wait_since := -1.0
	var prerequisites: Array[int] = []


class Schedule:
	var starts: Array[Start] = []


# Read the same collapsed vertices and FIFO + explicit edges used at commit.
# A new parent closes a cycle iff it already depends on the chosen start.
# In topological order, all reachable parents are known before their children.
static func link_conflicts(orders: Array[Order], dependent: Order) -> Dictionary[int, LinkConflict]:
	var conflicts: Dictionary[int, LinkConflict] = {}
	var schedule := compile(orders)
	for start: Start in schedule.starts:
		var shared := start.members.has(dependent)
		if not shared and not start.prerequisites.any(func(key: int) -> bool: return conflicts.has(key)):
			continue
		# Each vertex key is also the ID of a member of that vertex.
		for member: Order in start.members:
			conflicts[member.id] = LinkConflict.SHARED_START if shared else LinkConflict.CYCLE
	return conflicts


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
