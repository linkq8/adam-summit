extends RefCounted

const POINTS := [5, 3, 2, 1]
var points: Array[int] = []
var wins: Array[int] = []
var heights: Array[int] = []
var rounds := 0
var last_stage := -1
var order: Array = []
var places: Array[int] = []
var earned: Array[int] = []

func reset(count: int) -> void:
	for field in [points, wins, heights, places, earned]:
		field.resize(count)
		field.fill(0)
	rounds = 0
	last_stage = -1
	order.clear()

func record(race) -> void:
	if race.level == last_stage: return
	last_stage = race.level
	rounds += 1
	# Milliseconds make ties transitive. Unfinished runners share a place
	# when their highest safe landing is equal at the cutoff.
	var result := []
	for p in race.players:
		result.append(-roundi(p.finish * 1000) if p.finish >= 0 else p.highest - race.course_steps)
	order = range(points.size())
	order.sort_custom(func(a, b):
		var a_done: bool = race.players[a].finish >= 0
		var b_done: bool = race.players[b].finish >= 0
		if a_done != b_done: return a_done
		return result[a] > result[b])
	var place := 0
	for i in order.size():
		var id: int = order[i]
		if i == 0 or result[id] != result[order[i - 1]] or (race.players[id].finish >= 0) != (race.players[order[i - 1]].finish >= 0):
			place = i
		earned[id] = POINTS[place]
		points[id] += earned[id]
		wins[id] += int(place == 0)
		heights[id] += race.players[id].highest
	order.sort_custom(func(a, b):
		if points[a] != points[b]: return points[a] > points[b]
		if wins[a] != wins[b]: return wins[a] > wins[b]
		return heights[a] > heights[b])
	for i in order.size():
		var id: int = order[i]
		var prev: int = order[maxi(i - 1, 0)]
		places[id] = places[prev] if i > 0 and points[id] == points[prev] and wins[id] == wins[prev] and heights[id] == heights[prev] else i + 1
