extends SceneTree
const Model = preload("res://scripts/race_model.gd")
const Cup = preload("res://scripts/world_cup.gd")
const Pace = preload("res://scripts/game_pace.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func scoring() -> void:
	var cup := Cup.new()
	cup.reset(4)
	var race := Model.new(false, 4)
	var p := race.players
	p[0].finish = 30
	p[1].finish = 31
	p[2].highest = 90
	p[3].highest = 110
	cup.record(race)
	cup.record(race)
	check(cup.rounds == 1 and cup.points == [5,3,1,2], "No double-counting or invented finish times")
	race.level += 1
	p[0].finish = 32
	p[1].finish = 32
	p[2].finish = 30
	p[3].finish = 31
	cup.record(race)
	check(cup.earned == [2,2,5,3], "Tied arrivals share their placement")
	check(cup.places[1] == 4 and cup.places[3] == 3, "Total progress breaks a tie after wins")
	cup.reset(2)
	race = Model.new(false, 2)
	race.players[0].finish = 17
	race.players[1].finish = 17
	cup.record(race)
	check(cup.places == [1,1], "Joint champions")
	for id in Pace.RATES.size():
		race = Model.new(false, 2)
		var pace := Pace.new()
		pace.reset(race, id)
		race.grace_seconds = pace.rate() * 10
		var top := race.platforms[-1]
		race.players[0].p = Vector2(top.x, top.y - 1)
		race.players[0].v.y = 120
		race.players[0].camera = top.y - 345
		for tick in 599: pace.advance(Pace.STEP, Vector2.ZERO)
		check(race.first_arrival > 0 and not race.complete(), "Give the trailing player ten real seconds")
		for tick in 4: pace.advance(Pace.STEP, Vector2.ZERO)
		check(race.complete() and race.players[1].finish < 0, "Timeout applies at every pace")
		race.cooperative = true
		check(not race.complete(), "Co-op has unlimited time")

func fairness() -> void:
	var race := Model.new(false, 4)
	race.surprise_mode = true
	race.item_rng.seed = 7743
	for i in 4: race.players[i].highest = i * 12
	var utility := [0,0,0,0]
	for box in 1000:
		for i in 4:
			var item := race._choose_item(i, box)
			check(race.players[i].repeat <= 2, "No third repeat")
			if item in [Model.ITEM_SHIELD,Model.ITEM_SPRING]: utility[i] += 1
	check(utility[0] > utility[1] and utility[1] > utility[2] and utility[2] > utility[3], "Assists favor trailing racers")
	for i in 2:
		race.players[0].inventory = Model.ITEM_INK
		var hits := race.use_item(0)
		check(not hits.is_empty() and hits[0].player == i + 1, "Rotate targets")
		race.players[i+1].attack_immunity = 0
	race.players[1].highest = 114
	check(race._attack_target(0) == 3, "Protect the final five percent")
	race.players[1].inventory = Model.ITEM_INVISIBLE
	race.use_item(1)
	check(race.players[1].shield > 0, "Convert offensive items to protection")

func courses() -> void:
	var lifts := [0,0,0]
	var surfaces := [0,0,0,0]
	for level in 15:
		for difficulty in 3:
			var race := Model.new(difficulty == 0, 1, level, difficulty)
			for i in range(1,120):
				var r := race.platforms[i]
				if not r.has("ledge") or not r.ledge.has("surface"): continue
				check(r.durability == 0 and not r.mud and not r.sticky and not r.enemy and not r.orb and not r.moving, "Permanent hazard bypass")
				var kind: int = r.ledge.surface
				surfaces[kind] += 1
				var actor := race.players[0]
				for t in [1.0, 2.9]:
					race.elapsed = 100.8 - i * 0.37 + t
					actor.p = Vector2(r.ledge.x, r.ledge.y - 1)
					actor.v = Vector2(0,120)
					actor.camera = actor.p.y - 340
					race.step(Pace.STEP, Vector2.ZERO)
					if kind == Model.Surface.PHASE:
						check((actor.v.y < 0) == (t < 2.5), "Visual phase matches contact")
					elif kind == Model.Surface.ICE: check(actor.ice > 0, "Ice activates")
					else: check(actor.wind > 0, "Wind activates")
			for id in 3:
				var trial := Model.new(difficulty == 0, 1, level, difficulty)
				var row: int = trial.assist_rows[id]
				var p := trial.players[0]
				p.p = trial._pickup_position(row) + Vector2(0,36)
				p.camera = p.p.y - 345
				p.v.y = -250
				trial.step(Pace.STEP, Vector2.ZERO)
				check(p.assists.has(id), "The visible pickup activates")
				if p.ride < 0:
					lifts[0] += 1
					check(p.feather > 0 and trial.lift_kind(id) == Model.Lift.FEATHER, "No unexpected fallback %d/%d/%d" % [level,difficulty,id])
					continue
				lifts[p.ride] += 1
				var target: int = p.launch_target
				var end: Vector2 = p.ride_end
				check(target >= row + (5 if p.ride == Model.Lift.ROCKET else 3), "Meaningful lift")
				for tick in 12: trial.step(Pace.STEP, Vector2.ZERO)
				var restored = Model.restore(JSON.parse_string(JSON.stringify(trial.snapshot())))
				for tick in 60:
					trial.step(Pace.STEP, Vector2.ZERO)
					restored.step(Pace.STEP, Vector2.ZERO)
					check(p.p.is_equal_approx(restored.players[0].p), "Save restores the in-flight path")
					if p.ride < 0: break
				check(p.landed == target and p.p.is_equal_approx(end) and p.v.y < 0 and p.rescues == 0, "Land on the advertised safe surface %d %d %d %s %s" % [level,difficulty,id,p.p,end])
	print("Lifts ", lifts, " surfaces ", surfaces)

func run() -> void:
	scoring()
	fairness()
	courses()
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.stop_audio()
	game.set_physics_process(false)
	game.demo = true
	game.tv = true
	game.player_count = 4
	game.level = 5
	game.start_race()
	for level in [5,3,4]:
		check(game.level == level, "Start at the selected stage and finish the same world")
		for i in 4: game.model.players[i].finish = 23 + i
		game.show_finish()
		game.build_finish()
		if level != 4: game.advance_adventure()
	check(game.cup.points == [15,9,6,3], "Points survive two transitions and resizing")
	game.modal.get_node("ReplayCup").pressed.emit()
	check(game.level == 3 and game.cup.rounds == 0 and game.cup.points == [0,0,0,0], "Replay clears totals")
	check(game.pad_prompt("DualSense") == "×" and game.pad_prompt("Nintendo Switch") == "B" and game.pad_prompt("Xbox") == "A", "Physical south button labels")
	game.slots = [11,12,13,-1]
	game.remote_player = 3
	game.state = "racing"
	game.controller_changed(11, false)
	check(game.state == "paused", "Unplugging an assigned pad pauses play")
	game.controller_changed(11, true)
	check(game.state == "paused", "Reconnect requires explicit resume")
	game.storage_path = "user://cup-record-test.json"
	game.demo = false
	game.player_count = 1
	game.tv = false
	game.difficulty = 1
	game.game_speed = 4
	game.start_race()
	game.model.players[0].finish = 42
	game.show_finish()
	check(game.personal_best and game.record_seconds == 21.0, "Active time corrected for speed")
	game.modal.get_node("RetryStage").pressed.emit()
	game.model.players[0].finish = 46
	game.show_finish()
	check(not game.personal_best and game.record_seconds == 21.0, "A slower retry preserves the best")
	game.game_speed = 1
	game.start_race()
	game.model.players[0].finish = 50
	game.show_finish()
	game.records = {}
	game.load_options()
	check(game.records["3"].times["1-1"] == 50 and game.records["3"].times["1-4"] == 21, "Separate saved records by pace")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.storage_path))
	game.queue_free()
	await process_frame
	await process_frame
	print("CUP_TESTS failures=",failures)
	quit(1 if failures else 0)
