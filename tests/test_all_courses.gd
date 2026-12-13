extends SceneTree
const Model = preload("res://scripts/race_model.gd")
const Pace = preload("res://scripts/game_pace.gd")
var failures := 0
func check(ok: bool, message: String):
	if not ok: failures += 1; printerr("FAIL: " + message)
func touch(model, row: int, x: float, y: float):
	var p: Dictionary = model.players[0]
	p.p = Vector2(x, y - 1); p.v = Vector2(0, 120)
	p.highest = row; p.camera = p.p.y - 345; p.invulnerable = 1
	model.step(Pace.STEP, Vector2.ZERO)
func _initialize():
	check_legacy_layout()
	check_picked_rows()
	check_ledges()
	var signatures := {}
	for chapter in range(15):
		for difficulty in range(3):
			var m = Model.new(difficulty == 0, 1, chapter, difficulty)
			check_distribution(m)
			check(m.course_steps == 120 and m.platforms.size() == 121, "Full-length chapter %d/%d" % [chapter, difficulty])
			check(m.jump_speed == 1200 and m.gravity == 2400 and is_equal_approx(m.actor_height, 110.4), "Shared movement envelope")
			var branches := 0; var drops := 0; var heights := {}; var positions := {}; var layout := []
			for row in range(1, m.course_steps):
				var plat: Dictionary = m.platforms[row]
				layout.append([plat.x, plat.y, plat.get("branch_x", -1), plat.get("ledge", {})])
				positions[snappedf(plat.x, 1)] = true
				var rise: float = m.platforms[row - 1].y - plat.y
				heights[rise] = true
				check(rise >= 56 and rise <= 90, "Bounded varied rise")
				var narrow: bool = plat.has("ledge") and not plat.checkpoint and not plat.mud and not plat.moving and plat.durability == 0 and not plat.spring and not plat.has("trail_kind")
				var reduction: float = [0.0, 24.0, 30.0][difficulty] if narrow else 0.0
				check(plat.w >= 117 - reduction and plat.w <= 136 - reduction, "Only rows with extra choices get tighter landings")
				if plat.has("branch_x"):
					branches += 1
					check(plat.branch_w >= 72 and plat.branch_w <= 88, "Narrow alternate platforms")
					check(absf(plat.branch_x - m.platforms[row - 1].x) <= 270, "Alternate reachable from prior row")
					check(absf(plat.branch_x - m.platforms[row + 1].x) <= 270, "Alternate connects forward")
				if plat.mud or bool(plat.get("instant_break", false)) or plat.durability == 2:
					check(plat.has("branch_x") and plat.branch_safe and plat.branch_durability == 0, "Hazard has permanent bypass %d/%d" % [chapter, row])
				if bool(plat.get("drop_on_contact", false)):
					drops += 1
					var contact = Model.new(difficulty == 0, 1, chapter, difficulty)
					touch(contact, row, float(plat.x), float(plat.y))
					check(contact.players[0].v.y > 0 and not contact.platform_exists(0, row), "Drop floor disappears without a rebound")
					check(contact.branch_exists(0, row), "Drop keeps its bypass")
				if plat.checkpoint:
					check(plat.durability == 0 and not plat.mud and not plat.enemy and not plat.orb, "Safe checkpoint")
			check(branches >= 40 and heights.size() >= 12 and positions.size() >= 80 and drops >= 1, "Dense varied field with immediate drop hazards %d/%d" % [chapter, difficulty])
			if difficulty == 1:
				var signature := hash(layout)
				check(not signatures.has(signature), "Every chapter has a distinct layout")
				signatures[signature] = true
				check(layout == _layout(Model.new(false, 1, chapter, 1)), "Deterministic shared race layout")
			# Destroy every breakable main AND alternate floor. A route made of
			# permanent floors must still reach the actual summit without rescue.
			# Disable creature collisions here to isolate geometric reachability;
			# their stun can deliberately make a careless rider miss a landing.
			for row in range(1, m.course_steps):
				m.platforms[row].enemy = false; m.platforms[row].orb = false
				m.players[0].platform_hits[row] = m.platforms[row].durability
				if int(m.platforms[row].get("branch_durability", 0)) > 0: m.players[0].branch_hits[row] = true
			var pace = Pace.new(); pace.reset(m, [0, 1, 4][difficulty])
			for frame in range(20000):
				var p: Dictionary = m.players[0]
				var target: int = mini(m.course_steps, p.landed + 1)
				var x: float = m.platform_x(target, m.elapsed + 0.2)
				if m.branch_exists(0, target): x = m.platforms[target].branch_x
				pace.advance(Pace.STEP, Vector2(clampf((x - p.p.x) / 35, -1, 1), 0))
				if m.complete(): break
			check(m.complete() and m.players[0].rescues == 0, "Permanent path reaches summit without rescue %d/%d; highest=%d rescues=%d" % [chapter, difficulty, m.players[0].highest, m.players[0].rescues])
			if difficulty == 1: print("COURSE: chapter=", chapter, " alternatives=", branches, " drops=", drops, " safe_finish=", m.players[0].finish)
		var old = Model.new(false, 1, chapter, 1)
		var saved: Dictionary = old.snapshot(); saved.version = 10
		if chapter > 0:
			saved.course_steps = 52; saved.players[0].highest = 39; saved.players[0].checkpoint = 32
			saved.players[0].collected = [3, 5, 17]; saved.players[0].branch_collected = [9, 23]; saved.players[0].rescues = 4
			var migrated = Model.restore(saved)
			check(migrated.players[0].landed == 72 and migrated.players[0].stars == 9 and migrated.players[0].rescues == 4, "Legacy chapter migrates safely with relative progress/rewards")
		else:
			check(Model.restore(saved).players[0].p == old.players[0].p, "Approved chapter zero v10 position stays exact")
		old.players[0].p = Vector2(251, -400)
		check(Model.restore(old.snapshot()).players[0].p == old.players[0].p, "Current save keeps exact position")
		check(old.box_position(3).y < old.platforms[100].y and old.power_position(2).y < old.platforms[95].y, "Items span the full course")
	print("ALL_COURSE_TESTS: ", "PASS" if failures == 0 else str(failures) + " FAILED")
	quit(0 if failures == 0 else 1)
func _layout(m) -> Array:
	var result := []
	for row in range(1, m.course_steps):
		var plat: Dictionary = m.platforms[row]
		result.append([plat.x, plat.y, plat.get("branch_x", -1), plat.get("ledge", {})])
	return result

# Test short windows, not just the extremes of a complete 120-row course.
func check_distribution(m) -> void:
	var span := 0.0
	var outer := [0, 0]
	var last_reward := -10
	var last_star_y := INF
	var side_stars := 0
	var crown_row := -1
	var after_crown := false
	var after_magnet := false
	var rewards := 0
	var boots := 0
	var crowns := 0
	var springs := 0
	var last_large := -2
	var added := 0
	for i in range(1, m.course_steps):
		var row: Dictionary = m.platforms[i]
		var reach: float = row.w * 0.5 + row.get("move_amplitude", 0.0)
		check(minf(row.x, Model.WIDTH - row.x) >= reach, "Moving floors stay in the arena")
		if row.has("ledge"):
			added += 1
			var ledge: Dictionary = row.ledge
			check(ledge.w >= 58 and ledge.w <= 88 and minf(ledge.x, Model.WIDTH - ledge.x) >= ledge.w * 0.5, "Small landing stays inside the arena")
			check(ledge.y < row.y and ledge.y > m.platforms[i + 1].y, "Added platform sits between rows")
			check(absf(ledge.x - row.x) >= reach + ledge.w * 0.5 + 29.99, "Moving floors stay clear of added landings")
			if row.has("branch_x"):
				check(absf(ledge.x - row.branch_x) >= (ledge.w + row.branch_w) * 0.5 + 27.99, "Bypasses keep a clear gap")
		for x in [row.x, row.get("branch_x", Model.CENTER), row.get("ledge", {}).get("x", Model.CENTER)]:
			if x < Model.WIDTH / 3: outer[0] += 1
			if x > Model.WIDTH * 2 / 3: outer[1] += 1
		if i >= 5:
			var left := Model.WIDTH
			var right := 0.0
			for k in range(i - 4, i + 1):
				var r: Dictionary = m.platforms[k]
				left = minf(left, minf(r.x, r.get("branch_x", r.x)))
				right = maxf(right, maxf(r.x, r.get("branch_x", r.x)))
				if r.has("ledge"):
					left = minf(left, r.ledge.x)
					right = maxf(right, r.ledge.x)
			span += right - left
		var kind: int = row.get("trail_kind", Model.Trail.NONE)
		boots += int(kind == Model.Trail.BOOTS)
		if kind == Model.Trail.CROWN: crown_row = i
		crowns += int(kind == Model.Trail.CROWN)
		springs += int(row.spring)
		var pickup := row.has("box_id") or row.has("power_id") or row.has("assist_id")
		if pickup or row.has("trail_kind") or row.spring:
			check(i - last_large >= 2, "Large icons have a clear approach")
			check(not row.enemy and not row.orb and not row.mud and not row.sticky and not row.checkpoint and row.durability == 0, "Large icons never mask hazards")
			last_large = i
		if row.has("bonus_at") or row.get("star", false):
			var pos: Vector2 = row.get("bonus_at", m.star_position(i))
			check(i - last_reward >= 10 and last_star_y - pos.y >= 780, "At most one star in the visible reward band")
			check(i != last_large and row.durability == 0 and not row.moving and not row.checkpoint and not row.mud and not row.sticky and not row.enemy and not row.orb, "Stars stay clear of items and hazards")
			if row.has("bonus_at"):
				check(row.get("branch_safe", false) and not row.get("star", false), "The bonus is on a stable alternate route")
				side_stars += 1
			if crown_row > 0 and i > crown_row and i <= crown_row + 6: after_crown = true
			if i > m.power_rows[1] and i <= m.power_rows[1] + 12: after_magnet = true
			last_star_y = pos.y
			last_reward = i
			rewards += 1
	check(added >= 34, "Course has enough small alternate landings: %d/%d has %d" % [m.level, m.difficulty, added])
	check(span / (m.course_steps - 5) >= 420 and outer.min() >= 42, "Both edges get frequent landings")
	check(rewards == 6 and side_stars == 1, "Five regular stars and one optional bonus per course")
	check(after_crown and after_magnet, "The crown and magnet each have a star ahead")
	check(boots == 2 and crowns == 1 and springs == 2, "Limit large assists in every chapter")
	check(m.power_rows.size() == 3 and m.assist_rows.size() == 3 and m.box_rows.size() == 4, "All special pickups have a free row")

func check_ledges() -> void:
	for endless in [false, true]:
		var m = Model.new(false, 1, 0, 1, endless)
		var idx: int = m.platforms.find_custom(func(row): return row.has("ledge"))
		check(idx > 0, "Both modes add precision landings")
		if idx <= 0: continue
		var ledge: Dictionary = m.platforms[idx].ledge
		var p: Dictionary = m.players[0]
		touch(m, idx, ledge.x + ledge.w * 0.5 + 1, ledge.y)
		check(p.v.y > 0, "No bounce outside the painted width")
		touch(m, idx, ledge.x, ledge.y)
		check(p.landed == idx and is_equal_approx(p.p.y, ledge.y) and p.v.y < 0, "Small floor catches a descending jump")
		p.pending_delay = 0.2
		touch(m, idx, ledge.x, ledge.y)
		m.step(Pace.STEP, Vector2.ZERO)
		check(p.hold > 0 and p.p.is_equal_approx(Vector2(ledge.x, ledge.y)), "A delayed player stays on the actual landing")

func check_legacy_layout() -> void:
	var m = Model.new(false, 1, 0, 1)
	var prior: Dictionary = m.snapshot()
	prior.version = 11
	var src: Dictionary = prior.players[0]
	src.highest = 12
	src.checkpoint = 8
	src.collected = [1, 2, 3]
	src.branch_collected = [2, 3]
	src.extra_stars = 3
	src.rescues = 2
	var resumed = Model.restore(JSON.parse_string(JSON.stringify(prior)))
	var p: Dictionary = resumed.players[0]
	check(p.landed == 12 and is_equal_approx(p.p.x, resumed.platforms[12].branch_x), "Previous layout resumes on the safe bypass of a drop")
	check(not p.bubble and p.rescues == 2 and p.stars == 12 and p.checkpoint == 8, "Resume preserves progress without a free bubble")
	check(Model.restore(resumed.snapshot()).players[0].stars == 12, "Old bonus credits survive a second save")

func check_picked_rows() -> void:
	var m = Model.new(false, 1, 0, 1)
	var p: Dictionary = m.players[0]
	var events: Array[Dictionary] = []
	for i in range(1, m.course_steps):
		var row: Dictionary = m.platforms[i]
		p.p = m.star_position(i) + Vector2(0, 36)
		m._collect_stage_objects(0, events)
		check(p.collected.has(i) == row.get("star", false), "Only a visible main star can be collected")
		if row.has("branch_x"):
			p.p = row.get("bonus_at", Vector2(row.branch_x, row.branch_y - 31)) + Vector2(0, 36)
			m._collect_stage_objects(0, events)
			check(p.branch_collected.has(i) == row.has("bonus_at"), "Side pickups match their displayed positions")
	check(p.stars == p.collected.size() + 3 * p.branch_collected.size() + p.extra_stars, "No invisible bonus points")
	# A missed spring target may still have a reachable floor below the camera.
	p.landed = 50
	p.launch_target = 56
	p.camera = m.platforms[50].y - 840
	p.v.y = 450
	p.p = Vector2(m.platform_x(51), m.platforms[51].y - 10)
	m._update_camera_or_rescue(0, Pace.STEP, events)
	check(p.rescues == 0 and p.p.y < p.camera + 710, "Do not rescue mid-descent on a tall boost")
