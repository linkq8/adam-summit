extends SceneTree
const Model = preload("res://scripts/race_model.gd")
const Pace = preload("res://scripts/game_pace.gd")
const Trail = Model.Trail
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	for level in range(Model.Worlds.COUNT):
		for difficulty in range(3):
			var course = Model.new(difficulty == 0, 4, level, difficulty)
			var kinds := {}
			var previous := -10
			for i in range(course.platforms.size()):
				var row: Dictionary = course.platforms[i]
				if not row.has("trail_kind"): continue
				kinds[row.trail_kind] = i
				check(i - previous >= 4, "Avoid adjacent specials")
				previous = i
				check(not row.moving and not row.mud and not row.sticky and not row.orb and not row.enemy and not row.spring and not row.checkpoint and row.durability == 0, "Stable dry path")
				if row.trail_kind in [Trail.PUFF, Trail.STORM]:
					check(row.get("branch_safe", false) and row.get("branch_durability", 1) == 0 and course.branch_exists(0, i), "Permanent bypass on every stage")
					check(i >= (25 if difficulty == 0 else 18), "Learn movement before timed obstacles")
			check(kinds.size() == 4, "Four kinds at %d/%d" % [level,difficulty])
	test_contacts()
	test_pickups()
	test_endless()
	call_deferred("test_view")

func place(m, row: int, x: float, y: float, index: int = 0) -> void:
	var p: Dictionary = m.players[index]
	p.p = Vector2(x, y - 1)
	p.v = Vector2(0, 120)
	p.highest = row - 1
	p.camera = y - 345
	p.hold = 0.0
	p.invulnerable = 0.0

func test_contacts() -> void:
	var m = Model.new(false, 1, 0, 1)
	var p: Dictionary = m.players[0]
	for j in range(m.course_steps):
		var row: Dictionary = m.platforms[j]
		if row.get("trail_kind", 0) not in [Trail.PUFF, Trail.STORM]: continue
		var hit_time := 60.0
		if row.trail_kind == Trail.STORM:
			hit_time = 20 * 3.2 - j * 0.53 + 2.8
			check(m.weather(j, hit_time - 0.8) == Model.Weather.WARNING, "Warning precedes flash")
			m.elapsed = hit_time - 1.5
			place(m, j, row.x, row.y)
			m.step(Pace.STEP, Vector2.ZERO)
			check(p.hold == 0 and p.v.y == -Model.JUMP, "Sleeping cloud is harmless")
		else:
			m.elapsed = hit_time
			place(m, j, row.x + (48 if m.puff_x(j, hit_time) < row.x else -48), row.y)
			m.step(Pace.STEP, Vector2.ZERO)
			check(p.hold == 0 and p.v.y == -Model.JUMP, "Clear side of puff is safe")
		var target_x: float = row.x if row.trail_kind == Trail.STORM else m.puff_x(j, hit_time)
		m.elapsed = hit_time
		place(m, j, target_x, row.y)
		m.step(Pace.STEP, Vector2.ZERO)
		check(p.hold > 0 and p.hold <= 0.45 and p.v == Vector2.ZERO, "Trap only delays takeoff")
		for tick in range(30):
			m.step(Pace.STEP, Vector2.ZERO)
			if p.hold <= 0: break
		check(p.hold == 0 and p.v.y == -Model.JUMP, "Full strength after delay")
		m.elapsed = hit_time
		place(m, j, target_x, row.y)
		p.shield = 2.0
		m.step(Pace.STEP, Vector2.ZERO)
		check(p.hold == 0 and p.v.y == -Model.JUMP and p.shield == 0, "Shield blocks exactly once")
		m.elapsed = hit_time
		place(m, j, row.branch_x, row.branch_y)
		m.step(Pace.STEP, Vector2.ZERO)
		check(p.hold == 0 and p.v.y == -Model.JUMP, "Taking the bypass avoids a live trap")
		place(m, j, row.branch_x, row.branch_y)
		p.pending_delay = 0.4
		p.pending_kind = "sticky"
		m.step(Pace.STEP, Vector2.ZERO)
		m.step(Pace.STEP, Vector2.ZERO)
		check(p.p == Vector2(row.branch_x, row.branch_y), "A separate delay never pulls a runner onto the hazard")

func test_pickups() -> void:
	var m = Model.new(false, 4, 0, 1)
	var p: Dictionary = m.players[0]
	var boots_id: int = m.platforms.find_custom(func(r): return r.get("trail_kind") == Trail.BOOTS)
	var row: Dictionary = m.platforms[boots_id]
	place(m, boots_id, row.x, row.y)
	m.step(Pace.STEP, [0,0,0,0])
	check(p.boots == Model.BOOT_TIME and m.players[1].boots == 0, "Personal speed pickup")
	for i in range(11): m.step(Pace.STEP, [1,0,0,0])
	check(p.v.x == Model.BOOT_SPEED, "Boost changes lateral speed")
	place(m, boots_id, row.x, row.y)
	m.step(Pace.STEP, [0,0,0,0])
	check(p.boots < Model.BOOT_TIME, "No farming a collected shoe")
	var solo = Model.new(false, 1, 0, 1)
	p = solo.players[0]
	var crown_id := 0
	for i in range(solo.course_steps):
		if solo.platforms[i].get("trail_kind", 0) == Trail.CROWN:
			crown_id = i
			break
	row = solo.platforms[crown_id]
	place(solo, crown_id, row.x, row.y)
	p.highest = 0
	solo.step(Pace.STEP, Vector2.ZERO)
	check(p.crown == Model.CROWN_TIME, "Airborne query reaches beyond last landed row")
	var bonus_id: int = solo.platforms.find_custom(func(r): return r.has("bonus_at"))
	p.p = solo.platforms[bonus_id].bonus_at + Vector2(0, 36)
	var stars: int = p.stars
	var events: Array[Dictionary] = []
	solo._collect_stage_objects(0, events)
	check(p.stars == stars + 6 and p.branch_collected.has(bonus_id), "Side bonus doubles to six")
	var saved = Model.restore(JSON.parse_string(JSON.stringify(solo.snapshot())))
	check(saved.players[0].stars == p.stars and saved.players[0].crown == p.crown and saved.players[0].trail_taken.has(crown_id), "Save preserves the timer, pickup and points")
	solo._tick_effects(p, 7.0)
	check(p.crown == 0 and p.boots == 0, "Timers expire")

func test_endless() -> void:
	var m = Model.new(false, 1, 0, 1, true)
	var p: Dictionary = m.players[0]
	var kinds := {}
	for cycle in range(24):
		for row in m.platforms:
			if not row.has("trail_kind"): continue
			kinds[row.trail_kind] = true
			if row.trail_kind != Trail.BOOTS:
				check(row.branch_safe and row.branch_durability == 0, "Safe endless bypass")
		p.trail_taken = {3: true, 19: true}
		p.highest = 30
		m._extend_endless()
		check(p.trail_taken == {3: true}, "Claims follow endless rebasing")
	check(kinds.has(Trail.BOOTS) and kinds.has(Trail.PUFF) and kinds.has(Trail.STORM) and not kinds.has(Trail.CROWN), "Endless stays height-only")

func test_view() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.demo = true
	game.stop_audio()
	game.tv = false
	game.set_physics_process(false)
	game.game_speed = 4
	game.start_race()
	game.state = "racing"
	game.clear_modal()
	game.layout_ui()
	await process_frame
	await process_frame
	var stage = game.stages[0]
	var counts := {"reward":0}
	stage.reward_canvas.draw.connect(func(): counts.reward += 1)
	game.model.players[0].camera -= 0.1
	await process_frame
	await process_frame
	check(counts.reward == 0, "Small pan reuses rewards")
	game.model.players[0].collected[1] = true
	await process_frame
	await process_frame
	check(counts.reward > 0, "Claim invalidates cached reward")
	game.drag_id = 0
	game.drag_target = 495
	var p: Dictionary = game.model.players[0]
	p.boots = 3.0
	for tick in range(25):
		game.pace.advance(Pace.STEP, game.read_directions())
		check(p.p.x <= 497, "Fast drag stops at finger")
	check(absf(p.p.x - 495) < 2.0, "Fast drag settles at finger")
	game.queue_free()
	await process_frame
	await process_frame
	print("TRAIL_TESTS failures=", failures)
	quit(1 if failures else 0)
