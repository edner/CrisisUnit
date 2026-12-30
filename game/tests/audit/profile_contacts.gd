extends SceneTree
## Diagnostic only. Measure the hot queries separately from setup, drawing and input.
const Lab = preload("res://scripts/command_lab.gd")
const Scene = preload("res://scenes/command_lab.tscn")
const SAMPLES := 1000
var lab: Lab


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	lab = Scene.instantiate()
	root.add_child(lab)
	lab.set_process(false)
	await process_frame
	lab._toggle_mode()
	lab._select(2, false)
	var s := lab.session
	for count: int in [1, 120, 400]:
		while s.plan.orders.size() < count:
			var target := Vector2(-4 + s.plan.orders.size() % 2, 4)
			if not s.live_move([0], target).is_empty():
				push_error("Redirect failed")
				quit(1)
				return
		_profile("history %d" % count)
	s.reset()
	for i: int in range(100):
		for actor: int in [0, 1, 3, 0]:
			s.queue_action([actor], "Hold")
	s.plan.execute()
	_profile("400 pending")
	quit()


func _profile(label: String) -> void:
	var s := lab.session
	print(label, " | sync / talk / control (us) ", _measure(lab._sync_contacts), " / ",
			_measure(s.talk_conflict.bind(lab.selection, 1, true)), " / ", _measure(s.plan.control_state.bind(0)))
	var before := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var keep := []
	for i: int in range(100):
		keep.append(s.contacts())
	print("Objects retained for 100 snapshots: ", int(Performance.get_monitor(Performance.OBJECT_COUNT)) - before)


func _measure(query: Callable) -> float:
	var samples: Array[float] = []
	for run: int in range(5):
		var start := Time.get_ticks_usec()
		for i: int in range(SAMPLES):
			query.call()
		samples.append(float(Time.get_ticks_usec() - start) / SAMPLES)
	samples.sort()
	return samples[2]
