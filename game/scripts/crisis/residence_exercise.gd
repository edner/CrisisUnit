extends RefCounted
## Private fixture data, kept off the public floor plan. Durations are game ticks.
const Npc = preload("res://scripts/world/npc_state.gd")
const Clock = preload("res://scripts/crisis/mission_clock.gd")
# The playable outcome drill adds a second healthy role in the existing greybox.
# Keep the original dual-casualty fixture available to the regression laboratory.
var family_drill := false
var sites: Array[Vector2] = [Vector2(-4.5, -2), Vector2(4.5, -2), Vector2(0, -2), Vector2(4.5, -2)]
var levels: Array[int] = [0, 0, 1, 1]
var injuries: Dictionary[int, Vector2i] = {
	0: Vector2i(45, 60) * Clock.HZ,
	1: Vector2i(90, 90) * Clock.HZ,
}
var route: Array[Vector2] = [Vector2(1.5, -2), Vector2(0, -2)]
var statement := "Dispatch   ·   Unverified injury"


func place(people: Array[Npc]) -> void:
	if family_drill:
		people[1].suspect = false
		people[1].identity = "spouse"
	for index: int in range(people.size()):
		people[index].position = sites[index]
		people[index].level = levels[index]
		if injuries.has(index) and not (family_drill and index == 1):
			var durations := injuries[index]
			people[index].care.health.injure(0, durations.x, durations.y)
	if family_drill:
		var child := Npc.new(Vector2(0, -2), false, false)
		child.identity = "child"
		people.append(child)
