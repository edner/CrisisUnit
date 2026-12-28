extends HBoxContainer
## The inspected order is independent of the team selected for new commands.
signal timing_requested(id: int, toggle_gate: bool)
signal link_requested(id: int, prerequisite: int)
signal cancel_requested(id: int)

const Ui = preload("res://scripts/presentation/lab_ui.gd")
const Plan = preload("res://scripts/command_plan.gd")
const Order = preload("res://scripts/commands/command_order.gd")
const LabMap = preload("res://scripts/world/lab_map.gd")
const OrderText = preload("res://scripts/presentation/order_text.gd")
const State = Order.State
const ROW_HEIGHT := 37
const COLORS := [Ui.MUTED, Ui.AMBER, Ui.CYAN, Ui.GREEN, Ui.MUTED, Ui.CORAL]

var inspected := -1
var _link_from := -1
var _plan: Plan
var _scroll := ScrollContainer.new()
var _names: Array[Label] = []
var _lanes: Array[HBoxContainer] = []
var _empty: Array[Label] = []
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
	column.custom_minimum_size.x = 348
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	var title := HBoxContainer.new()
	column.add_child(title)
	_heading = Ui.label(title, "", 15, Ui.CYAN)
	_heading.size_flags_horizontal = SIZE_EXPAND_FILL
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
	buttons.columns = 2
	column.add_child(buttons)
	_delay = Ui.button(buttons, "", _edit.bind(false), "Shift + T   Change delay from GO")
	_gate = Ui.button(buttons, "", _edit.bind(true), "Shift + C   Toggle wait for G")
	_link = Ui.button(buttons, "", _pick_link, "L   Add or remove a prerequisite from another lane")
	_cancel = Ui.button(buttons, "Cancel order", _cancel_order, "Delete   Cancel this order and dependents")
	_cancel.add_theme_color_override("font_color", Ui.CORAL)
	for button: Button in [_delay, _gate, _link, _cancel]:
		button.size_flags_horizontal = SIZE_EXPAND_FILL


func handle_key(event: InputEventKey) -> bool:
	if event.is_command_or_control_pressed() or event.alt_pressed:
		return false
	match event.keycode:
		KEY_Q:
			_step(-1)
		KEY_E:
			_step(1)
		KEY_T, KEY_C:
			if not event.shift_pressed:
				return false
			_edit(event.keycode == KEY_C)
		KEY_L:
			_pick_link()
		KEY_ESCAPE:
			if _link_from < 0:
				return false
			_link_from = -1
			_show_inspector()
		KEY_BACKSPACE, KEY_DELETE:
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


func _step(direction: int) -> void:
	if _cards.is_empty():
		return
	inspected = posmod(inspected + direction, _cards.size())
	_show_inspector()
	_reveal()


func _pick_link() -> void:
	if _link.disabled:
		return
	if _link_from < 0:
		_link_from = inspected
		_show_inspector()
	else:
		_choose(inspected)


func _choose(id: int) -> void:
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


func refresh(plan: Plan, selection: Array[int]) -> void:
	_plan = plan
	if plan.orders.is_empty():
		inspected = -1
		_link_from = -1
		for card: Button in _cards:
			card.get_parent().remove_child(card)
			card.queue_free()
		_cards.clear()
		_bars.clear()
		_scroll.scroll_horizontal = 0
	if plan.running or (_link_from >= 0 and not plan.orders[_link_from].pending()):
		_link_from = -1
	for i: int in range(_lanes.size()):
		_names[i].add_theme_color_override("font_color", Ui.CYAN if selection.has(i) else Ui.MUTED)
		_empty[i].visible = true
	_progress.clear()
	for order: Order in plan.orders:
		if order.id == _cards.size():
			_append(order)
			inspected = order.id
			_link_from = -1
		_empty[order.actor].visible = false
		_render_card(order)
	# Stable IDs are no longer the lane order after a paused revision.
	for actor: int in range(_lanes.size()):
		var previous := -1
		for id: int in plan.queue_for(actor):
			var card := _cards[id]
			if card.get_index() < previous:
				_lanes[actor].move_child(card, previous)
			previous = card.get_index()
	_show_inspector()


func _append(order: Order) -> void:
	var row := _lanes[order.actor]
	var card := Ui.button(row, "", _choose.bind(order.id), "", true)
	row.move_child(card, row.get_child_count() - 2)
	card.toggle_mode = true
	card.custom_minimum_size.x = 190
	card.add_theme_stylebox_override("hover_pressed", Ui.style(Ui.CYAN, 8, 5))
	card.add_theme_color_override("font_hover_pressed_color", Ui.NAVY)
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
	if inspected == id and not get_tree().process_frame.is_connected(_reveal):
		get_tree().process_frame.connect(_reveal, CONNECT_ONE_SHOT)


func _render_card(order: Order) -> void:
	var card := _cards[order.id]
	card.text = OrderText.caption(order)
	var details := OrderText.details(order)
	card.tooltip_text = card.text + "\n" + details
	if not order.failure_reason.is_empty():
		card.tooltip_text += "\n" + order.failure_reason
	card.add_theme_color_override("font_color", COLORS[order.state])
	var progress := _bars[order.id]
	progress.visible = order.state == State.ACTIVE
	if progress.visible:
		_progress[order.id] = progress


func _show_inspector() -> void:
	for i: int in range(_cards.size()):
		_cards[i].set_pressed_no_signal(i == inspected)
	_prev.disabled = _cards.size() < 2
	_next.disabled = _prev.disabled
	var linking := _link_from >= 0
	var order: Order = _plan.orders[inspected] if inspected >= 0 else null
	_delay.disabled = linking or not _plan.can_edit_timing(inspected)
	_gate.disabled = _delay.disabled
	_link.disabled = not linking and (not order or order.state != State.DRAFT)
	_cancel.disabled = linking or not order or not order.pending()
	_delay.text = "Delay   +%s s" % order.delay if order else "Delay"
	_gate.text = "Gate   ON" if order and not order.condition.is_empty() else "Gate   OFF"
	_link.text = "Link order"
	if linking:
		_link.text = "Cancel link" if inspected == _link_from else "Apply link"
	if order:
		_heading.text = "#%d    A%d  /  %s    %.1f s" % [inspected + 1, order.actor + 1, order.action, order.duration]
		_details.text = OrderText.details(order)
	else:
		_heading.text = "ORDER DETAILS"
		_details.text = "M   Move      O   Observe      H   Hold"
	_heading.tooltip_text = _heading.text
	_details.tooltip_text = _details.text
	if linking:
		_reason.add_theme_color_override("font_color", Ui.AMBER)
	else:
		_reason.add_theme_color_override("font_color", COLORS[order.state] if order else Ui.TEXT)
	update_clock()


func update_clock() -> void:
	for id: int in _progress:
		var order := _plan.orders[id]
		_progress[id].color = Ui.NAVY if inspected == id else Ui.CYAN
		_progress[id].anchor_right = clampf((_plan.elapsed - order.since) / order.duration, 0.0, 1.0)
	if _link_from >= 0:
		_reason.text = "#%d waits for…  Pick another lane or Esc" % (_link_from + 1)
	elif inspected >= 0:
		_reason.text = OrderText.status(_plan, _plan.orders[inspected])
	else:
		_reason.text = "Queue an action to begin."
	_reason.tooltip_text = _reason.text
