extends "res://tests/test_contacts.gd"
const House = Session.House
const Layout = House.Layout


func _initialize() -> void:
	var data := Layout.new()
	data.bounds = Rect2(-13, -11, 26, 22)
	data.spawns[0] = Vector2(9, 3)
	data.floors[0].partitions = [Rect2(9.85, -11, 0.3, 13.25), Rect2(9.85, 3.75, 0.3, 7.25)]
	data.floors[0].fixtures.clear()
	data.floors[0].exits = [Rect2(10.5, 2.5, 1, 1)]
	data.doors = [data.doors[4], Layout.DoorSpec.new(0, "Annex", Rect2(9.85, 2.25, 0.3, 1.5),
			Vector2(9, 3), Vector2(11, 3), Rect2(10, -11, 3, 22))]
	var s := Session.new(5, true, data)
	check(s.map.bounds == data.bounds and s.positions[0] == data.spawns[0], "Instance bounds and spawn")
	check(data.next_door(0) == 1 and data.next_door(1) == 0, "Asymmetric floor descriptors")
	check(s.map.route(s.positions[0], Vector2(11, 3)).is_empty(), "Closed vertical door")
	check(not s.interact([0], House.OPEN, 0, true).is_empty(), "Other floor rejected")
	check(s.interact([0], House.OPEN, 1, true).is_empty(), "Approach outside original bounds")
	s.advance(1)
	check(s.face([0], Vector2(11, 3), true).is_empty(), "Face uses instance bounds")
	s.advance(1)
	check(s.live_move([0], Vector2(11, 3)).is_empty(), "Door rebuild preserves larger map")
	s.advance(1)
	check(s.interact([0], House.CLOSE, 1, true).is_empty(), "Close from second side")
	s.reset()
	check(s.positions[0] == data.spawns[0] and not s.house.is_open(1), "Reset restores configuration")
	check(not Session.new().map.walkable(Vector2(9, 3)), "Lab geometry remains independent")
	print("Scenario: %d failures" % failures)
	quit(1 if failures else 0)
