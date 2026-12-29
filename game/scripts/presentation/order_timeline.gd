extends HBoxContainer
## The inspected order is independent of the team selected for new commands.
signal timing_requested(id: int, toggle_gate: bool)
signal link_requested(id: int, prerequisite: int)
signal cancel_requested(id: int)
signal reorder_requested(id: int, direction: int)
signal remove_requested(id: int)
signal unsync_requested(id: int)
signal target_changed(id: int)
signal pick_started

const Ui = preload("res://scripts/presentation/lab_ui.gd")
const Plan = preload("res://scripts/command_plan.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const LabMap = preload("res://scripts/world/lab_map.gd")
const OrderText = preload("res://scripts/presentation/order_text.gd")
const Picker = preload("res://scripts/presentation/link_picker.gd")
const State = Order.State
const ROW_HEIGHT := 37
const COLORS := [Ui.MUTED, Ui.AMBER, Ui.CYAN, Ui.GREEN, Ui.MUTED, Ui.CORAL]

var inspected := -1
var _planning := true
var target_id := -1
var _link_from := -1
var _picker: Picker
var _plan: Plan
var _scroll := ScrollContainer.new()
var _names: Array[Label] = []
var _lanes: Array[HBoxContainer] = []
var _empty: Array[Label] = []
var _history: Array[Label] = []
var _visual_ids: Array[int] = []
var _cards: Array[Button] = []
var _bars: Array[ColorRect] = []
var _progress: Dictionary[int, ColorRect] = {}
var _heading: Label
var _reason: Label
var _details: Label
var _delay: Button
var _gate: Button
var _link: Button
var _cancel: Button
var _earlier: Button
var _later: Button
var _remove: Button
var _retarget: Button
var _unsync: Button
var _prev: Button
var _next: Button


func _ready() -> void:
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)
	var names := VBoxContainer.new()
	add_child(names)
	add_child(_scroll)
	_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var lanes := VBoxContainer.new()
	lanes.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.add_child(lanes)
	for actor: int in range(LabMap.SPAWNS.size()):
		var name_tag := Ui.label(names, "A%d" % (actor + 1), 15)
		name_tag.custom_minimum_size = Vector2(34, ROW_HEIGHT)
		name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_names.append(name_tag)
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = ROW_HEIGHT
		lanes.add_child(row)
		_lanes.append(row)
		_empty.append(Ui.label(row, "    No orders", 14, Ui.MUTED))
		var history := Ui.label(row, "  HISTORY  ", 12, Ui.MUTED)
		history.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_history.append(history)
		var track := ColorRect.new()
		track.color = Ui.PANEL
		track.custom_minimum_size = Vector2(4, 2)
		track.size_flags_vertical = SIZE_SHRINK_CENTER
		track.size_flags_horizontal = SIZE_EXPAND_FILL
		track.mouse_filter = MOUSE_FILTER_IGNORE
		row.add_child(track)
	add_child(VSeparator.new())
	_inspector()


func _inspector() -> void:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 392
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	var title := HBoxContainer.new()
	column.add_child(title)
	_heading = Ui.label(title, "", 15, Ui.CYAN)
	_heading.size_flags_horizontal = SIZE_EXPAND_FILL
	_unsync = Ui.button(title, "Unsync", _unsync_order, "U   Dissolve this pending start group", true)
	_prev = Ui.button(title, "‹", _step.bind(-1), "Q   Previous order", true)
	_next = Ui.button(title, "›", _step.bind(1), "E   Next order", true)
	_prev.custom_minimum_size.x = 32
	_next.custom_minimum_size.x = 32
	_reason = Ui.label(column, "", 14)
	_details = Ui.label(column, "", 14, Ui.MUTED)
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.max_lines_visible = 2
	for item: Label in [_heading, _reason, _details]:
		item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		item.mouse_filter = MOUSE_FILTER_STOP
	var space := Control.new()
	space.size_flags_vertical = SIZE_EXPAND_FILL
	column.add_child(space)
	var buttons := GridContainer.new()
	buttons.columns = 4
	column.add_child(buttons)
	_delay = Ui.button(buttons, "", _edit.bind(false), "Shift + T   Change delay from GO", true)
	_gate = Ui.button(buttons, "", _edit.bind(true), "Shift + C   Toggle wait for G", true)
	_link = Ui.button(buttons, "", _pick_link, "L   Link another lane or detach an existing prerequisite", true)
	_retarget = Ui.button(buttons, "Retarget", _pick_target, "P   Change the destination of this Move", true)
	_earlier = Ui.button(buttons, "Earlier", _reorder.bind(-1), "Shift + Q   Move one slot earlier", true)
	_later = Ui.button(buttons, "Later", _reorder.bind(1), "Shift + E   Move one slot later", true)
	_remove = Ui.button(buttons, "Remove", _remove_order, "Shift + Delete   Remove only this order and reconnect the queue", true)
	_cancel = Ui.button(buttons, "Cancel", _cancel_order, "Delete   Cancel this order and its dependents", true)
	for button: Button in [_remove, _cancel]:
		Ui.semantic_text(button, Ui.AMBER if button == _remove else Ui.CORAL)
		button.add_theme_stylebox_override("hover", Ui.style(Ui.PANEL, 8, 5))
		button.add_theme_stylebox_override("pressed", Ui.style(Ui.NAVY, 8, 5))
	for button: Button in [_delay, _gate, _link, _retarget, _earlier, _later, _remove, _cancel]:
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.custom_minimum_size.x = 88


func handle_key(event: InputEventKey) -> bool:
	if event.is_command_or_control_pressed() or event.alt_pressed:
		return false
	match event.keycode:
		KEY_Q, KEY_E:
			var direction := -1 if event.keycode == KEY_Q else 1
			if event.shift_pressed:
				_reorder(direction)
			else:
				_step(direction)
		KEY_T, KEY_C:
			if not event.shift_pressed:
				return false
			_edit(event.keycode == KEY_C)
		KEY_L:
			_pick_link()
		KEY_U:
			_unsync_order()
		KEY_P:
			_pick_target()
		KEY_ESCAPE:
			if target_id >= 0:
				stop_targeting()
				return true
			if _link_from < 0:
				return false
			_link_from = -1
			_show_inspector()
		KEY_BACKSPACE, KEY_DELETE:
			if event.shift_pressed:
				_remove_order()
			else:
				_cancel_order()
		_:
			return false
	return true


func _edit(toggle_gate: bool) -> void:
	if not _delay.disabled:
		timing_requested.emit(inspected, toggle_gate)


func _cancel_order() -> void:
	if not _cancel.disabled:
		cancel_requested.emit(inspected)


func _reorder(direction: int) -> void:
	var button := _earlier if direction < 0 else _later
	if not button.disabled:
		reorder_requested.emit(inspected, direction)
		_reveal_after_layout()


func _remove_order() -> void:
	if not _remove.disabled:
		remove_requested.emit(inspected)


func _unsync_order() -> void:
	if _unsync.visible and not _unsync.disabled:
		unsync_requested.emit(inspected)


func _pick_target() -> void:
	if _retarget.disabled:
		return
	if target_id >= 0:
		stop_targeting()
	else:
		pick_started.emit()
		target_id = inspected
		target_changed.emit(target_id)
		_show_inspector()


func picking() -> bool:
	return target_id >= 0 or _link_from >= 0


func stop_targeting() -> void:
	if target_id >= 0:
		target_id = -1
		target_changed.emit(-1)
		_show_inspector()


func _step(direction: int) -> void:
	if _cards.is_empty():
		return
	stop_targeting()
	inspected = _visual_ids[posmod(_visual_ids.find(inspected) + direction, _visual_ids.size())]
	_show_inspector()
	_reveal()


func _pick_link() -> void:
	if _link.disabled:
		return
	if _link_from < 0:
		pick_started.emit()
		_link_from = inspected
		_show_inspector()
	else:
		_choose(inspected)


func _choose(id: int) -> void:
	stop_targeting()
	if _link_from >= 0:
		inspected = _link_from
		_link_from = -1
		if inspected != id:
			link_requested.emit(inspected, id)
			_reveal()
			return
	else:
		inspected = id
	_show_inspector()
	_reveal()


func _reveal() -> void:
	if inspected >= 0:
		_scroll.ensure_control_visible(_cards[inspected])


func refresh(plan: Plan, selection: Array[int], planning := true) -> void:
	_plan = plan
	_planning = planning
	# stop_targeting can refresh the inspector synchronously after Reset.
	_progress.clear()
	_picker = null
	if plan.orders.is_empty():
		inspected = -1
		_link_from = -1
		for card: Button in _cards:
			card.get_parent().remove_child(card)
			card.queue_free()
		_cards.clear()
		_bars.clear()
		_scroll.scroll_horizontal = 0
	if not _planning or not plan.can_edit_timing(_link_from):
		_link_from = -1
	if target_id >= 0 and (not _planning or not plan.can_edit_timing(target_id) or _cards.size() != plan.orders.size()):
		stop_targeting()
	for i: int in range(_lanes.size()):
		_names[i].add_theme_color_override("font_color", Ui.CYAN if selection.has(i) else Ui.MUTED)
		_empty[i].visible = true
	for order: Order in plan.orders:
		if order.id == _cards.size():
			_append(order)
			inspected = order.id
			_link_from = -1
		_empty[order.actor].visible = false
	_layout_lanes()
	_show_inspector()


func _layout_lanes() -> void:
	# Share a single traversal order between the child controls and Q/E.
	_visual_ids.clear()
	for actor: int in range(_lanes.size()):
		var ids := _plan.queue_for(actor)
		var pending := ids.size()
		for order: Order in _plan.orders:
			if order.actor == actor and not order.pending():
				ids.append(order.id)
		_history[actor].visible = ids.size() > pending
		for i: int in range(ids.size()):
			# The empty-lane label is always first, followed by the FIFO.
			if i == pending:
				_lanes[actor].move_child(_history[actor], i + 1)
			var index := i + 1 if i < pending else i + 2
			var card := _cards[ids[i]]
			if card.get_index() != index:
				_lanes[actor].move_child(card, index)
				if inspected == ids[i]:
					_reveal_after_layout()
		_visual_ids.append_array(ids)


func _append(order: Order) -> void:
	var row := _lanes[order.actor]
	var card := Ui.button(row, "", _choose.bind(order.id), "", true)
	row.move_child(card, row.get_child_count() - 2)
	card.toggle_mode = true
	card.custom_minimum_size.x = 190
	var focus := Ui.style(Ui.PANEL, 8, 5)
	focus.set_border_width_all(2)
	focus.border_color = Ui.TEXT
	card.add_theme_stylebox_override("pressed", focus)
	card.add_theme_stylebox_override("hover_pressed", focus)
	card.add_theme_stylebox_override("hover", Ui.style(Ui.PANEL, 8, 5))
	_cards.append(card)
	var progress := ColorRect.new()
	progress.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(progress)
	_bars.append(progress)
	progress.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	progress.offset_top = -3
	card.minimum_size_changed.connect(_card_resized.bind(order.id))


func _card_resized(id: int) -> void:
	# Wait for the row and scroll range to include new or edited text.
	if inspected == id:
		_reveal_after_layout()


func _reveal_after_layout() -> void:
	if not get_tree().process_frame.is_connected(_reveal):
		get_tree().process_frame.connect(_reveal, CONNECT_ONE_SHOT)


func _render_card(order: Order) -> void:
	var card := _cards[order.id]
	var caption := OrderText.caption(order)
	card.tooltip_text = caption + "\n" + OrderText.details(order)
	if not order.failure_reason.is_empty():
		card.tooltip_text += "\n" + order.failure_reason
	var color: Color = COLORS[order.state]
	if _picker:
		var choice := _picker.choices[order.id]
		caption = "[%s]  #%d %s · %s" % [Picker.BADGES[choice], order.id + 1, OrderText.action_name(order), OrderText.state_name(order)]
		if order.id != inspected:
			if choice == Picker.Choice.ADD:
				color = Ui.GREEN
			elif choice == Picker.Choice.DETACH:
				color = Ui.AMBER
			elif choice != Picker.Choice.SOURCE:
				color = Ui.MUTED
	card.text = caption
	Ui.semantic_text(card, color)
	var progress := _bars[order.id]
	progress.visible = order.state == State.ACTIVE and not order.held and order.duration > 0.0
	if progress.visible:
		_progress[order.id] = progress


func _show_inspector() -> void:
	var linking := _link_from >= 0
	if not linking:
		_picker = null
	elif not _picker:
		_picker = Picker.new(_plan, _link_from)
	for i: int in range(_cards.size()):
		_render_card(_plan.orders[i])
		_cards[i].set_pressed_no_signal(i == inspected)
	_prev.disabled = _cards.size() < 2
	_next.disabled = _prev.disabled
	var order: Order = _plan.orders[inspected] if inspected >= 0 else null
	var targeting := target_id >= 0
	var editable := _planning and _plan.can_edit_timing(inspected)
	var locked := linking or targeting or not editable
	_delay.disabled = locked
	_gate.disabled = locked
	_link.disabled = targeting or (not linking and not editable)
	_cancel.disabled = linking or targeting or not order or not order.pending() or (not _planning and not _plan.can_dispatch())
	_remove.disabled = locked
	_unsync.visible = editable and order.sync_id >= 0
	_unsync.disabled = locked
	_retarget.disabled = linking or not editable or order.action != &"Move"
	_retarget.text = "Exit pick" if targeting else "Retarget"
	_earlier.disabled = true
	_later.disabled = true
	if not locked:
		var lane := _plan.queue_for(order.actor)
		var index := lane.find(inspected)
		_earlier.disabled = index <= 0 or not _plan.orders[lane[index - 1]].editable()
		_later.disabled = index < 0 or index + 1 >= lane.size()
	_delay.text = "Delay +%ss" % order.delay if order else "Delay"
	_gate.text = "Gate ON" if order and not order.condition.is_empty() else "Gate OFF"
	_link.text = "Link"
	if linking:
		_link.text = "Exit link" if inspected == _link_from else Picker.BADGES[_picker.choices[inspected]]
		if not _picker.rejection(inspected).is_empty():
			_link.text = "Blocked"
	if order:
		_heading.text = "#%d    A%d  /  %s    %s" % [inspected + 1, order.actor + 1, OrderText.action_name(order), OrderText.duration_text(order)]
		_details.text = OrderText.details(order)
	else:
		_heading.text = "ORDER DETAILS"
		_details.text = "M   Move      O   Observe      H   Hold"
	_heading.tooltip_text = _heading.text
	_details.tooltip_text = _details.text
	if linking or targeting:
		_reason.add_theme_color_override("font_color", Ui.AMBER)
	else:
		_reason.add_theme_color_override("font_color", COLORS[order.state] if order else Ui.TEXT)
	update_clock()


func show_error(message: String) -> void:
	_reason.text = message
	_reason.tooltip_text = message
	_reason.add_theme_color_override("font_color", Ui.AMBER)


func update_clock() -> void:
	for id: int in _progress:
		var order := _plan.orders[id]
		_progress[id].color = Ui.CYAN
		_progress[id].anchor_right = clampf((_plan.elapsed - order.since) / order.duration, 0.0, 1.0)
	if target_id >= 0:
		_reason.text = "Click ground or use arrows + Enter    •    Esc to exit"
	elif _picker:
		_reason.text = _picker.rejection(inspected)
		if _reason.text.is_empty():
			_reason.text = "#%d waits for…  Pick Link or Unlink    •    Esc to exit" % (_link_from + 1)
	elif inspected >= 0:
		_reason.text = OrderText.status(_plan, _plan.orders[inspected])
	else:
		_reason.text = "Queue an action to begin."
	_reason.tooltip_text = _reason.text
