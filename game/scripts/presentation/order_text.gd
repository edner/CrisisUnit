extends RefCounted
## Read-only descriptions shared by the timeline, inspector and planning hints.
const Plan = preload("res://scripts/command_plan.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const State = Order.State


static func _removed(order: Order) -> bool:
	return order.state == State.CANCELLED and order.failure_reason == "Removed by operator"


static func state_name(order: Order) -> String:
	return "Removed" if _removed(order) else State.keys()[order.state].capitalize()


static func action_name(order: Order) -> String:
	if order.door_id >= 0:
		return "%s D%d" % [order.action, order.door_id + 1]
	var action := "Talk" if order.action == &"Communicate" else String(order.action)
	return "%s C%d" % [action, order.contact_id] if order.contact_id > 0 else action


static func duration_text(order: Order) -> String:
	return "Held" if order.held else "%.1f s" % order.duration


static func caption(order: Order) -> String:
	var title := "#%d  %s" % [order.id + 1, action_name(order)]
	if order.immediate:
		title += "  ·  Live"
	if not _removed(order):
		title += "  ·  " + duration_text(order)
	title += "  ·  " + state_name(order)
	if order.sync_id >= 0:
		title += "   Sync #%d" % (order.sync_id + 1)
	if order.state in [State.DRAFT, State.WAITING]:
		if order.delay > 0:
			title += "   +%ss" % order.delay
		if not order.condition.is_empty():
			title += "   Gate"
		if not order.explicit_dependencies.is_empty():
			title += "   " + _after(order.explicit_dependencies, 2)
	return title


static func status(plan: Plan, order: Order) -> String:
	match order.state:
		State.DRAFT:
			return "Draft    •    Ready for GO"
		State.ACTIVE:
			if order.action == &"Inspect":
				return "Paused • Inspect" if plan.paused else "Exposed • %.1f s left" % (order.since + order.duration - plan.elapsed)
			if order.held:
				return "Paused" if plan.paused else "Held    •    Release to return"
			return "%s    •    %.1f s left" % ["Paused" if plan.paused else "Active",
					order.since + order.duration - plan.elapsed]
		State.DONE:
			if not order.result.is_empty():
				return "Done    •    " + order.result
			return "Done    •    Finished at %.1f s" % order.finished_at
		State.FAILED, State.CANCELLED:
			if _removed(order):
				return "%s    •    %.1f s" % [order.failure_reason, order.finished_at]
			return "%s    •    %s" % [state_name(order), order.failure_reason]
	var blocking := _blocked(plan, order)
	if blocking >= 0:
		return "Waiting for #%d to finish" % (blocking + 1)
	if order.delay > plan.elapsed:
		return "Waiting    •    %.1f s until release time" % (order.delay - plan.elapsed)
	if order.sync_id >= 0 and order.condition_since < 0:
		for peer: Order in plan.orders:
			if peer.sync_id == order.sync_id and (peer.delay > plan.elapsed or _blocked(plan, peer) >= 0):
				return "Waiting for sync with #%d" % (peer.id + 1)
	if not plan.condition_met(order):
		var left := order.timeout
		if order.condition_since >= 0:
			left -= plan.elapsed - order.condition_since
		var signal_name := "G" if order.condition == &"release" else String(order.condition)
		return "Waiting for %s    •    %.1f s to timeout" % [signal_name, left]
	if order.sync_id >= 0:
		for peer: Order in plan.orders:
			if peer.sync_id == order.sync_id and peer != order:
				if peer.delay > plan.elapsed or not plan.condition_met(peer) or _blocked(plan, peer) >= 0:
					return "Waiting for sync with #%d" % (peer.id + 1)
	return "Ready on resume" if plan.paused else "Ready to start"


static func _blocked(plan: Plan, order: Order) -> int:
	for id: int in order.dependencies:
		if plan.orders[id].state != State.DONE:
			return id
	return -1


static func details(order: Order) -> String:
	var text := requirements(order.delay, order.condition, order.explicit_dependencies)
	if order.face_point.is_finite():
		text = ("Toward (%.2f, %.2f)    %s" % [order.face_point.x, order.face_point.y, text]).strip_edges()
	if order.sync_id >= 0:
		text = "Sync #%d    %s" % [order.sync_id + 1, text]
	if not order.pending():
		return "History" if text.is_empty() else "History    •    " + text
	if text.is_empty() and order.predecessor >= 0:
		return "In agent queue"
	return "No prerequisites" if text.is_empty() else text


static func requirements(delay: float, condition: StringName, dependencies: Array[int]) -> String:
	var parts := PackedStringArray()
	if delay > 0:
		parts.append("GO + %s s" % delay)
	if not condition.is_empty():
		parts.append("Wait for G" if condition == &"release" else "Gate %s" % condition)
	if not dependencies.is_empty():
		parts.append(_after(dependencies, dependencies.size()))
	return "    •    ".join(parts)


static func _after(ids: Array[int], limit: int) -> String:
	var after := "After"
	for i: int in range(mini(limit, ids.size())):
		after += " #%d" % (ids[i] + 1)
	if ids.size() > limit:
		after += " +%d" % (ids.size() - limit)
	return after
