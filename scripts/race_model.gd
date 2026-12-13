extends RefCounted
## Deterministic 60 Hz simulation; no graphics or controller dependencies.

const Worlds = preload("res://scripts/worlds.gd")
const AUTHOR_WIDTH := 560.0
const WIDTH := 680.0
const CENTER := WIDTH * 0.5
const COURSE_OFFSET := (WIDTH - AUTHOR_WIDTH) * 0.5
const START_Y := 540.0
const GAP := 102.0
const STEPS := 52
const GRAVITY := 2400.0
const JUMP := 1200.0
const SPEED := 310.0
const FINISH_Y := START_Y - STEPS * GAP
const SPRING_CLEARANCE := [26.0, 34.0, 42.0]
const MUD_DELAY := 0.55
const STICKY_DELAY := 0.40
const ENEMY_LANDING_DELAY := 0.40
const INK_DURATION := 1.80
const INVISIBLE_DURATION := 1.20
const BATTLE_SHIELD_DURATION := 6.0
const ATTACK_GRACE := 2.0
const FORK_STARTS := [9, 25, 37]
const POWER_STEPS := [6, 22, 38]
const BOX_STEPS := [11, 23, 35, 43]
const STEERING_GATES := [1, 13, 19, 29, 45]
const FIRST_STAGE_FRAGILE := [6, 12, 18, 28, 34, 42, 47]
const FIRST_STAGE_MUD := [21, 36]
const FIRST_STAGE_EXTRA_ROUTES := [4, 15, 23, 32, 41, 49]
const FIRST_STAGE_DROP := [12, 28, 42]
enum Trail { NONE, BOOTS, CROWN, PUFF, STORM }
enum Weather { REST, WARNING, FLASH }
const BOOT_TIME := 4.0
const CROWN_TIME := 6.0
const BOOT_SPEED := SPEED * 1.25
const ADVENTURE_POWERS := [12, 58, 96]
const ASSIST_ROWS := [22, 62, 103]
const ADVENTURE_BOXES := [19, 43, 73, 105]
const ITEM_SHIELD := 0
const ITEM_INK := 1
const ITEM_STICKY := 2
const ITEM_SPRING := 3
const ITEM_INVISIBLE := 4

var platforms: Array[Dictionary] = []
var power_rows: Array[int] = []
enum Lift { FEATHER, ROCKET, BUBBLE }
enum Surface { PLAIN, ICE, WIND, PHASE }
const FEATHER_TIME := 4.0
const TIMERS := ["invulnerable", "shield", "magnet", "stun", "ink", "invisible", "attack_immunity", "landing_flash", "boots", "crown", "feather", "ice", "wind"]
var item_rng := RandomNumberGenerator.new()
var grace_seconds := 10.0
var first_arrival := -1.0
var assist_rows: Array[int] = []
var box_rows: Array[int] = []
# All main rows are sorted by increasing altitude. Side ledges may differ
# in height, so include their maximum offset on either side of a query.
var row_depths := PackedFloat64Array()
var branch_margin := 0.0
var players: Array[Dictionary] = []
var elapsed := 0.0
var easy := true
var level := 0
var world := 0
var difficulty := 0
var player_count := 2
var cooperative := false
var surprise_mode := false
var endless := false
var endless_base := 0
var endless_score := 0
var ended := false
# Shared jump envelope in every chapter and endless.
const ADVENTURE_STEPS := 120
const FIRST_STAGE_STEPS := ADVENTURE_STEPS
var course_steps := STEPS
var gravity := GRAVITY
var jump_speed := JUMP
var actor_height := 110.4
var landing_half_width := 10.4

func _init(assisted: bool = true, count: int = 2, chapter: int = 0, challenge: int = -1, infinite: bool = false) -> void:
	easy = assisted
	endless = infinite
	player_count = 1 if endless else clampi(count, 1, 4)
	level = clampi(chapter, 0, Worlds.COUNT - 1)
	world = level / 3
	difficulty = (0 if assisted else 1) if challenge < 0 else clampi(challenge, 0, 2)
	landing_half_width = [10.4, 7.0, 4.0][difficulty]
	if not endless:
		course_steps = ADVENTURE_STEPS
	if endless:
		for step_index in range(STEPS + 1):
			platforms.append(_endless_platform(step_index, START_Y if step_index == 0 else float(platforms[-1].y)))
	else:
		_build_adventure_platforms()
		_place_trails()
	_fill_gaps(1, course_steps - (1 if endless else 0))
	_index_platforms()
	for i in range(player_count):
		players.append({
			"p": Vector2(CENTER, START_Y), "v": Vector2.ZERO,
			"checkpoint": 0, "highest": 0, "landed": 0, "stars": 0,
			"branch_hits": {}, "branch_collected": {}, "powers_taken": {},
			"shield": 0.0, "magnet": 0.0, "bubble": false,
			"platform_hits": [], "collected": {}, "secrets": {}, "boxes_taken": {},
			"camera": 0.0, "finish": -1.0, "face": 1.0,
			"invulnerable": 0.0, "attack_immunity": 0.0,
			"rescues": 0, "squash": 0.0, "stun": 0.0, "trail": [],
			"boots": 0.0, "crown": 0.0, "extra_stars": 0, "trail_taken": {},
			"hold_branch": false, "hold_ledge": false, "hold": 0.0, "hold_platform": -1, "pending_jump_scale": 1.0, "pending_jump_target": -1, "pending_jump_target_x": CENTER,
			"hold_kind": "", "pending_delay": 0.0, "pending_kind": "", "boost_jumps": 0,
			"launch_target": -1, "launch_target_x": CENTER,
			"ink": 0.0, "invisible": 0.0, "landing_flash": 0.0,
			"ink_seed": 0, "inventory": -1, "last_target": -1, "last_item": -1, "repeat": 0,
			"assists": {}, "feather": 0.0, "ice": 0.0, "wind": 0.0, "gust": 0.0,
			"ride": -1, "ride_id": -1, "ride_time": 0.0, "ride_start": Vector2.ZERO, "ride_end": Vector2.ZERO
		})
		players[i].platform_hits.resize(platforms.size())
		players[i].platform_hits.fill(0)

# Score a horizontal landing against the last few heights, not just the
# previous X. Reusing a column too soon creates a ladder or a zigzag.
func _space_score(x: float, reach: float) -> float:
	var score := 0.0
	var separation := absf(x - platforms[-1].x)
	score += minf(separation, reach * 0.85) * 0.20
	# Slightly favor the outer thirds, which have fewer reachable neighbors.
	score += absf(x - CENTER) * 0.16
	for back in range(1, mini(6, platforms.size()) + 1):
		var other := platforms[-back]
		var distance := absf(x - other.x)
		if other.has("branch_x"): distance = minf(distance, absf(x - other.branch_x))
		score -= maxf(0.0, 145.0 - distance) / back
	return score

# Both surfaces stay within a regular jump of the previous pair, including
# after a fragile floor disappears. Choose a wide fork when there is room.
func _spread_row(row: Dictionary, rng: RandomNumberGenerator, fork: bool, reach: float) -> void:
	var previous := platforms[-1]
	var other_x := float(previous.get("branch_x", previous.x))
	var low := maxf(78, maxf(previous.x, other_x) - reach)
	var high := minf(WIDTH - 78, minf(previous.x, other_x) + reach)
	var best := -INF
	var spacing := 134.0
	for sample in range(16):
		# Sample a candidate, then fit a pair jointly for split rows.
		var x := rng.randf_range(low, high)
		var side := 0.0
		if fork:
			var right := sample % 2 == 0
			if right:
				x = rng.randf_range(low, high - spacing)
				side = rng.randf_range(x + spacing, minf(x + reach * 1.23, high))
			else:
				x = rng.randf_range(low + spacing, high)
				side = rng.randf_range(maxf(low, x - reach * 1.23), x - spacing)
		var score := _space_score(x, reach) + rng.randf_range(0, 36)
		if fork:
			score += _space_score(side, reach) * 0.85 + minf(absf(side - x), 250) * 0.24
		if score > best:
			best = score
			row.x = x
			if fork: row.branch_x = side

# Keep the main and bypass routes intact. Fill the largest open patch at each
# height with a smaller, unmarked landing. Look ahead to the next two rows so
# the added landing also has an exit, including when a drop floor is gone.
func _fill_gaps(first: int, end: int) -> void:
	var rng := RandomNumberGenerator.new()
	var seed_offset := 1007 if endless else (821 if world == 3 else 1177)
	for i in range(first, end):
		var row := platforms[i]
		rng.seed = seed_offset + (i + endless_base) * 7919 + level * 1543
		var width := rng.randf_range(68, 88) - difficulty * 5
		var above := platforms[i + 1]
		var lift := rng.randf_range(8, minf(54, (row.y - above.y) * 0.55))
		var y: float = row.y - lift
		var best := -INF
		var chosen := 0.0
		for sample in range(14):
			var x := 52.0 + (WIDTH - 104.0) * (sample + rng.randf()) / 14.0
			if i <= 3 and endless_base == 0 and absf(x - CENTER) <= width * 0.5 + 16: continue
			if not _connects(x, i - 1, -1) or not _connects(x, i + 1, 1): continue
			var score := _clearance(i, x, y, width) + rng.randf_range(0, 28) + absf(x - CENTER) * 0.18
			if score <= best: continue
			score -= _column_cost(i, x, width)
			if score > best:
				best = score
				chosen = x
		if best > -INF:
			row.ledge = {"x": chosen, "y": y, "w": width}

	# Narrow ordinary landings only where another choice exists. Calculate
	# spacing first, so the easy route and the original safety gaps survive.
	if endless or difficulty == 0: return
	for i in range(first, end):
		var row := platforms[i]
		if row.has("ledge") and not row.checkpoint and not row.mud and not row.moving and row.durability == 0 and not row.spring and not row.has("trail_kind"):
			row.w -= 24.0 if difficulty == 1 else 30.0

# Penalize overlapping catch zones within a jump above and below the new ledge.
func _column_cost(i: int, x: float, w: float) -> float:
	if endless: return 0
	var cost := 0.0
	for j in range(maxi(1, i - 3), mini(platforms.size(), i + 4)):
		if i == j: continue
		var other := platforms[j]
		var gap: float = absf(other.x - x) - other.w * 0.5 - landing_half_width
		if other.has("branch_x"): gap = minf(gap, absf(other.branch_x - x) - other.branch_w * 0.5 - landing_half_width)
		if other.has("ledge"): gap = minf(gap, absf(other.ledge.x - x) - other.ledge.w * 0.5)
		cost += clampf(1.0 - gap / (w * 0.5), 0.0, 2.0)
	if cost > 3.0: return INF
	return cost * 66

func _connects(x: float, start: int, direction: int) -> bool:
	for j in [start, start + direction]:
		if j < 0 or j >= platforms.size(): continue
		var row := platforms[j]
		var reach := 169.0 if endless else 220.0
		if row.durability == 0 and absf(row.x - x) <= reach + row.w * 0.35: return true
		if row.get("branch_safe", false) and absf(row.branch_x - x) <= reach + row.branch_w * 0.35: return true
		if endless: break
	return false

func _clearance(i: int, x: float, y: float, w: float) -> float:
	var room := INF
	for j in range(maxi(0, i - 2), mini(platforms.size(), i + 3)):
		var row := platforms[j]
		var dx := absf(row.x - x)
		var dy := absf(row.y - y)
		var margin: float = (row.w + w) * 0.5 + row.get("move_amplitude", 0)
		if dx < margin + 30 and (j == i or dy < 54): return -INF
		if j == i + 1 and dx < 84: return -INF
		room = minf(room, dx + dy * 1.45 - margin)
		if row.has("branch_x"):
			dx = absf(row.branch_x - x)
			dy = absf(row.branch_y - y)
			margin = (row.branch_w + w) * 0.5
			if dx < margin + 28 and (j == i or dy < 52): return -INF
			if j == i + 1 and dx < 60: return -INF
			room = minf(room, dx + dy * 1.45 - margin)
		if row.has("ledge"):
			dx = absf(row.ledge.x - x)
			dy = absf(row.ledge.y - y)
			if dx < 92 and dy < 95: return -INF
			room = minf(room, dx + dy * 1.25 - w)
	return room

func _endless_platform(absolute_index: int, previous_y: float) -> Dictionary:
	var plat := {"x": CENTER, "y": START_Y, "w": 400.0, "durability": 0, "moving": false, "checkpoint": false,
		"spring": false, "mud": false, "sticky": false, "orb": false, "enemy": false}
	if absolute_index == 0: return plat
	var rng := RandomNumberGenerator.new()
	rng.seed = 507719 + absolute_index * 104729
	var tier := float(absolute_index) / (float(absolute_index) + 100.0)
	var gap := rng.randf_range(100.0, 168.0) + tier * 24.0
	plat.y = previous_y - gap
	plat.w = maxf(74.0, ([178.0, 150.0, 132.0, 158.0][absolute_index % 4] - tier * 39.0) * 0.82)
	var drop := absolute_index > 8 and absolute_index % 11 == 6
	var mud := not drop and absolute_index > 12 and absolute_index % 17 == 9
	var fork := drop or mud or (absolute_index > 2 and rng.randf() < 0.31)
	# Tall gaps leave less time to reverse direction as the ledges narrow.
	_spread_row(plat, rng, fork, 178.0)
	if fork:
		plat.branch_y = plat.y - (minf(16.0, maxf(0.0, 162.0 - gap)) if mud else 0.0)
		plat.branch_w = 86.0 - tier * 12.0
		plat.branch_durability = 0
		plat.branch_safe = true
	if drop:
		plat.durability = 1
		plat.drop_on_contact = true
	elif mud:
		plat.mud = true
		plat.mud_half_width = plat.w * 0.16
	elif not fork and absolute_index > 18 and absolute_index % 13 == 4:
		plat.moving = true
		plat.move_amplitude = 15.0
	# Endless is scored purely by height. Only occasional speed boosts.
	elif absolute_index % 36 == 14:
		plat.trail_kind = Trail.BOOTS
	elif absolute_index >= 18 and fork and absolute_index % 9 == 0:
		plat.trail_kind = Trail.STORM if absolute_index % 18 == 0 else Trail.PUFF
	return plat

func _place_trails() -> void:
	# Place the harder-to-fit hazards first. Preserve the seeded geometry and
	# keep the full alternative landing, with no moving or breakable surface.
	var available: Array[int] = []
	var bypass: Array[int] = []
	for i in range(3, course_steps - 3):
		var row := platforms[i]
		if row.moving or row.checkpoint or row.spring or row.mud or row.sticky or row.orb or row.enemy or row.durability > 0:
			continue
		available.append(i)
		if i >= (25 if easy else 18) and row.get("branch_safe", false):
			bypass.append(i)
	var occupied: Array[int] = []
	# Reserve two isolated launch pads with a clear approach.
	for target in [33 + level % 3, 78 - level % 3]:
		var launch := _nearest_free(available, target, occupied)
		if launch > 0:
			platforms[launch].spring = true
			occupied.append(launch)
	for i in range(5):
		var row_id := _nearest_free(bypass, 26 + 20 * i, occupied)
		if row_id < 0: break
		platforms[row_id].trail_kind = Trail.PUFF if (level + i) % 2 == 0 else Trail.STORM
		occupied.append(row_id)
	for target in [21, 52, 89]:
		var row_id := _nearest_free(available, target, occupied)
		if row_id < 0: break
		platforms[row_id].trail_kind = Trail.CROWN if target == 52 else Trail.BOOTS
		occupied.append(row_id)

	# Space all the large icons away from hazards and other pickups. Reserve
	# box positions for every racer so changing mode never changes the layout.
	_place_pickups("power_id", ADVENTURE_POWERS, power_rows, available, occupied)
	_place_pickups("assist_id", ASSIST_ROWS, assist_rows, available, occupied)
	_place_pickups("box_id", ADVENTURE_BOXES, box_rows, available, occupied)

func _place_pickups(key: String, targets: Array, rows: Array[int], available: Array[int], occupied: Array[int]) -> void:
	for target in targets:
		var id := _nearest_free(available, target, occupied, 2)
		if id < 0: id = _nearest_free(available, target, occupied, 1)
		assert(id > 0, "No free landing for " + key)
		platforms[id][key] = rows.size()
		rows.append(id)
		occupied.append(id)

func _nearest_free(rows: Array[int], target: int, occupied: Array[int], spacing: int = 4) -> int:
	var best := -1
	var distance := course_steps
	for i in rows:
		if absi(i - target) >= distance: continue
		var clear := true
		for other in occupied:
			if absi(i - other) < spacing:
				clear = false
				break
		if clear:
			best = i
			distance = absi(i - target)
	return best

func puff_x(row: int, time: float) -> float:
	var plat := platforms[row]
	return plat.x + sin(time * (2.1 + difficulty * 0.45) + row + endless_base) * (plat.w * 0.5 - 23.0)

func weather(row: int, time: float) -> int:
	var phase := fposmod(time + (row + endless_base) * 0.53, 3.2)
	var start := 2.5 - 0.16 * difficulty
	if phase >= start: return Weather.FLASH
	if phase >= start - 0.65: return Weather.WARNING
	return Weather.REST

func _clear_platform_hazards(plat: Dictionary) -> void:
	plat.durability = 0
	plat.moving = false
	plat.spring = false
	plat.mud = false
	plat.sticky = false
	plat.enemy = false
	plat.orb = false

func _build_adventure_platforms() -> void:
	var rng := RandomNumberGenerator.new()
	var opening := level == 0
	var kind := level % 3
	rng.seed = 81820261001 + level * 104729
	# The first jump must demand input even when the player skips three rows.
	var offset := float(level / 3) * 4
	var start := [CENTER, 594.0 + offset * 0.5, 426.0 + kind * 3, 218.0 + offset, 432.0 - kind * 4]
	var height := START_Y
	for i in range(course_steps + 1):
		if i > 0:
			var gap_shift := 0 if opening else kind * 2
			var rise := rng.randi_range(28, 41)
			var extra_rise := rng.randi_range(28, 41)
			if rng.randf() < [0.0, 0.55, 0.75][difficulty]: rise = maxi(rise, extra_rise)
			if i % 17 == 0: rise = 28
			if i % 19 == 0: rise = 41
			height -= float([64, 78, 70, 80][i - 1] if i <= 4 else rise * 2) + gap_shift * 2
		var checkpoint := i > 0 and i < course_steps and i % 8 == 0
		var fragile: bool = i < course_steps and (i in FIRST_STAGE_FRAGILE or (i > STEPS and i % 13 == 3 and not checkpoint)) if opening else i > 16 and i < course_steps - 4 and not checkpoint and i % [19, 15, 13][kind] == [7, 6, 3][kind]
		var muddy: bool = i in FIRST_STAGE_MUD or i in [63, 87, 109] if opening else world in [0, 3] and i > 16 and i < course_steps - 5 and i % [27, 23, 19][kind] == [13, 14, 9][kind]
		var extra_route: bool = i in FIRST_STAGE_EXTRA_ROUTES if opening else i > 16 and i < course_steps - 6 and i % [19, 17, 15][kind] == [5, 6, 7][kind]
		var two_use: bool = (i in [5, 17, 31, 44] or i > STEPS and i % 17 == 5) and not checkpoint if opening else i > 16 and i < course_steps - 4 and not checkpoint and i % [23, 19, 17][kind] == 5
		var hazard_start := 24 if easy else 17
		var phase_width: float = [1.0, 0.985, 0.97][kind]
		var plat := {"x": CENTER, "y": height, "w": float([136.0, 128.0, 126.0][difficulty]) * float([1.0, 0.99, 0.96][i % 3]) * phase_width,
			"durability": 0, "moving": false, "checkpoint": checkpoint,
			"spring": false,
			"mud": muddy, "sticky": false if opening else world == 4 and i > hazard_start and i < course_steps - 5 and i % [29, 23, 19][kind] == 9,
			"orb": i in [39, 83] if opening else i > hazard_start and i < course_steps - 6 and i % [37, 29, 23][kind] == [19, 17, 15][kind],
			"enemy": i in [19, 67, 101] if opening else i > hazard_start and i < course_steps - 6 and i % [31, 25, 21][kind] == [12, 13, 11][kind]}
		if i == 0 or i == course_steps:
			plat.x = CENTER
			plat.w = 400.0 if i == 0 else 250.0
		elif i < start.size():
			plat.x = start[i] if level % 2 == 0 else WIDTH - start[i]
			if i == 1 or i == 4:
				var side := 220.0 + kind * 8 if i == 1 else 150.0 + offset
				plat.branch_x = side if level % 2 == 0 else WIDTH - side
				plat.branch_y = height - 18
				plat.branch_w = 85.0
				plat.branch_durability = 0
				plat.branch_safe = true
		else:
			var split := fragile or muddy or two_use or extra_route or i in FORK_STARTS or i - 1 in FORK_STARTS
			_spread_row(plat, rng, split or rng.randf() < 0.32, 218.0)
			if plat.has("branch_x"):
				plat.branch_y = height - float(rng.randi_range(7 + kind, 15 + kind) * 2)
				plat.branch_w = [88.0, 80.0, 76.0][difficulty] * phase_width
				plat.branch_durability = 1 if extra_route or i in FORK_STARTS else 0
				plat.branch_safe = plat.branch_durability == 0
				plat.branch_fragile = plat.branch_durability == 1
				plat.shortcut = extra_route
		if two_use:
			_clear_platform_hazards(plat)
			plat.durability = 2
			plat.branch_durability = 0; plat.branch_safe = true; plat.branch_fragile = false
		if fragile:
			_clear_platform_hazards(plat)
			plat.durability = 1
			plat.instant_break = true
			plat.drop_on_contact = i in FIRST_STAGE_DROP or i > STEPS and i % 2 == 1 if opening else i % 2 == 1 or i % 3 == kind
			plat.branch_durability = 0
			plat.branch_safe = true
			plat.branch_fragile = false
		if plat.mud:
			plat.mud_half_width = float(plat.w) * 0.16
			plat.branch_fragile = false
			plat.branch_durability = 0
			plat.branch_safe = true
		if not opening:
			if i > hazard_start and i < course_steps - 5 and plat.has("branch_x") and not checkpoint and plat.durability == 0 and not plat.mud and not plat.sticky and not plat.spring:
				plat.moving = i % ([17, 13, 11][kind] if world in [1, 3] else [29, 23, 19][kind]) == 3
				if plat.moving:
					var amplitude: float = [18.0, 21.0, 24.0][kind] if world in [1, 3] else [10.0, 12.0, 14.0][kind]
					plat.move_amplitude = minf(amplitude, minf(plat.x, WIDTH - plat.x) - plat.w * 0.5 - 2)
			if checkpoint or i == course_steps: _clear_platform_hazards(plat)
		platforms.append(plat)

func _index_platforms() -> void:
	if not endless:
		_place_rewards()
		_place_surfaces()
	row_depths.resize(platforms.size())
	branch_margin = 0.0
	for i in range(platforms.size()):
		var plat: Dictionary = platforms[i]
		row_depths[i] = -float(plat.y)
		if plat.has("ledge"):
			branch_margin = maxf(branch_margin, plat.y - plat.ledge.y)
		if plat.has("branch_y"):
			branch_margin = maxf(branch_margin, absf(plat.branch_y - plat.y))
		# Only permanent springs need a guide. Item launches always compute
		# their own profile at contact using the actual takeoff position.
		if plat.spring: plat.spring_target_x = spring_profile(i).target_x

# Six collectibles per climb. Space them around the actual crown and magnet
# so each power still has a nearby star. All racers share the same layout.
func _place_rewards() -> void:
	var clear: Array[int] = []
	var forks: Array[int] = []
	var crown := 0
	for i in range(1, course_steps):
		var row := platforms[i]
		if row.get("trail_kind", Trail.NONE) == Trail.CROWN: crown = i
		if row.checkpoint or row.spring or row.mud or row.sticky or row.enemy or row.orb or row.moving or row.has("trail_kind") or row.durability > 0: continue
		if row.has("power_id") or row.has("box_id") or row.has("assist_id"): continue
		var above := platforms[i + 1]
		var half: float = above.w * 0.5 + above.get("move_amplitude", 0.0) + 18.0
		if row.y - 34 - above.y >= 28 or absf(row.x - above.x) >= half:
			clear.append(i)
		if row.get("branch_safe", false):
			var at := _bonus_position(i, row)
			if at.y - above.y >= 31 or absf(at.x - above.x) >= half - 0.01:
				forks.append(i)

	var occupied: Array[int] = []
	var bonus := _nearest_free(forks, 26, occupied)
	if bonus > 0:
		platforms[bonus].bonus_at = _bonus_position(bonus, platforms[bonus])
		occupied.append(bonus)
	for target in [crown + 4, power_rows[1] + 11, 4, 90, course_steps - 7]:
		var i := _nearest_free(clear, target, occupied, 10)
		if i > 0:
			platforms[i].star = true
			occupied.append(i)

func _bonus_position(i: int, row: Dictionary) -> Vector2:
	# A high side path can come very close to the next main ledge.
	# Place its badge just outside the lip when there is no vertical room.
	var above := platforms[i + 1]
	var x: float = row.branch_x
	var y: float = row.branch_y - 31
	var half: float = above.w * 0.5 + above.get("move_amplitude", 0.0) + 18.0
	if y - above.y < 34 and absf(x - above.x) < half:
		var edge: float = above.x + (half if x >= above.x else -half)
		x = clampf(edge, maxf(26.0, x - 46), minf(WIDTH - 26, x + 46))
	return Vector2(x, y)

func spring_profile(from_index: int, launch_y: float = INF, launch_x: float = INF) -> Dictionary:
	var start := clampi(from_index, 0, platforms.size() - 2)
	var source_y: float = platforms[start].y if is_inf(launch_y) else launch_y
	var source_x: float = platform_x(start, 0.0) if is_inf(launch_x) else launch_x
	var adventure := not endless
	var clearance: float = 50.0 if adventure else SPRING_CLEARANCE[level % 3]
	# Try a farther ledge before settling for a short, slow boost when the
	# normal landing region happens to be across the field.
	var advances := [6, 5, 7, 4, 3, 2] if adventure else ([3, 2] if level % 3 == 2 else [2])
	for advance in advances:
		var target := mini(platforms.size() - 1, start + int(advance))
		if target <= start + 1:
			continue
		var surfaces := []
		if bool(platforms[target].get("shortcut", false)) or (not endless and platforms[target].has("branch_x")):
			surfaces.append({"x": float(platforms[target].branch_x), "y": float(platforms[target].branch_y), "w": float(platforms[target].branch_w), "shortcut": true})
		if not adventure or not bool(platforms[target].get("drop_on_contact", false)):
			surfaces.append({"x": platform_x(target, 0.0), "y": float(platforms[target].y), "w": float(platforms[target].w), "shortcut": false})
		for surface in surfaces:
			var rise: float = source_y - float(surface.y)
			var scale := sqrt(2.0 * gravity * (rise + clearance)) / jump_speed
			if adventure and scale > 1.58: continue
			if adventure: scale = maxf(scale, 0.65)
			var launch_speed := jump_speed * scale
			# Semi-implicit 60 Hz integration loses half a gravity tick from the
			# continuous launch envelope; include it in adventure reach checks.
			if adventure: launch_speed -= gravity / 120.0
			var discriminant := maxf(0.0, launch_speed * launch_speed - 2.0 * gravity * rise)
			var flight_time := (launch_speed + sqrt(discriminant)) / gravity
			var horizontal_gap := absf(float(surface.x) - source_x)
			var landing_allowance := float(surface.w) * 0.5 + landing_half_width
			if horizontal_gap <= SPEED * flight_time * 0.88 + landing_allowance:
				return {"target": target, "target_x": surface.x, "target_y": surface.y, "shortcut": surface.shortcut,
					"scale": scale if not endless else clampf(scale, 1.16, 1.58), "flight_time": flight_time}
	var fallback := mini(platforms.size() - 1, start + 2)
	var fallback_rise: float = source_y - platforms[fallback].y
	var fallback_scale := sqrt(2.0 * gravity * (fallback_rise + clearance)) / jump_speed
	return {"target": fallback, "target_x": platform_x(fallback, 0.0), "target_y": platforms[fallback].y, "shortcut": false,
		"scale": clampf(fallback_scale, 0.65 if not endless else 1.16, 1.58), "flight_time": 0.0}

func remaining_jumps(index: int, platform: int) -> int:
	var capacity: int = platforms[platform].durability
	return -1 if capacity == 0 else maxi(0, capacity - int(players[index].platform_hits[platform]))

func platform_exists(index: int, platform: int) -> bool:
	return remaining_jumps(index, platform) != 0

func branch_exists(index: int, platform: int) -> bool:
	if platform < 0 or platform >= platforms.size() or not platforms[platform].has("branch_x"):
		return false
	return int(platforms[platform].get("branch_durability", 1)) == 0 or not players[index].branch_hits.has(platform)

func platform_x(i: int, at_time: float = -1.0) -> float:
	var t := elapsed if at_time < 0 else at_time
	return float(platforms[i].x) + (sin(t * (1.2 + world * 0.1) + i + endless_base) * float(platforms[i].get("move_amplitude", 42.0 if world in [1, 3] else 34.0)) if platforms[i].moving else 0.0)

func enemy_x(i: int) -> float:
	return platform_x(i) + sin(elapsed * 1.6 + i) * 46.0

static func steering_acceleration(p: Dictionary, direction: float) -> float:
	var accel := 3100.0 if p.boots > 0 else (2850.0 if direction * p.v.x < 0 else 2100.0)
	if p.ice > 0: accel *= 0.58
	if p.feather > 0: accel *= 1.75
	return accel

func step(dt: float, directions) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if endless and ended:
		return events
	elapsed += dt
	if endless:
		_extend_endless()
	for index in range(player_count):
		var p: Dictionary = players[index]
		if p.finish >= 0:
			continue
		_tick_effects(p, dt)
		var direction := clampf(float(directions[index]), -1, 1)
		if absf(direction) > 0.1:
			p.face = signf(direction)
		if p.ride >= 0:
			_ride(index, dt, events)
			_update_camera_or_rescue(index, dt, events)
			continue
		if p.hold > 0:
			_hold_on_platform(index, dt, events)
			_update_camera_or_rescue(index, dt, events)
			continue
		if p.stun <= 0:
			var fast: bool = p.boots > 0
			var accel := steering_acceleration(p, direction)
			var drift: float = p.gust * p.wind
			p.v.x = move_toward(p.v.x, direction * (BOOT_SPEED if fast else SPEED) + drift, dt * accel)
		var previous: Vector2 = p.p
		p.v.y += gravity * dt
		p.p += p.v * dt
		p.p.x = clampf(p.p.x, 24, WIDTH - 24)
		if endless:
			endless_score = maxi(endless_score, roundi(START_Y - p.p.y))
		if p.v.y >= 0:
			_land_player(index, previous, dt, events)
		if not ended and p.finish < 0: _collect_stage_objects(index, events)
		_update_camera_or_rescue(index, dt, events)
	return events

func _extend_endless() -> void:
	var p: Dictionary = players[0]
	if int(p.highest) < 28:
		return
	for n in range(16):
		var absolute_index := endless_base + platforms.size()
		platforms.append(_endless_platform(absolute_index, float(platforms[-1].y)))
		p.platform_hits.append(0)
	for n in range(16):
		platforms.pop_front()
		p.platform_hits.pop_front()
	endless_base += 16
	# Only populate newly generated rows with a full look-ahead window.
	_fill_gaps(course_steps - 17, course_steps - 1)
	for key in ["highest", "landed", "checkpoint", "hold_platform", "launch_target", "pending_jump_target"]:
		if int(p[key]) >= 0:
			p[key] = maxi(0, int(p[key]) - 16)
	for field in ["branch_hits", "trail_taken"]:
		var shifted := {}
		for old_id in p[field]:
			if int(old_id) >= 16:
				shifted[int(old_id) - 16] = true
		p[field] = shifted
	_index_platforms()

func _tick_effects(p: Dictionary, dt: float) -> void:
	for key in TIMERS:
		var left: float = p[key]
		if left > 0: p[key] = maxf(0.0, left - dt)
	p.squash = maxf(0.0, p.squash - dt * 6.0)

func _hold_on_platform(index: int, dt: float, events: Array[Dictionary]) -> void:
	var p: Dictionary = players[index]
	var platform_id: int = clampi(int(p.hold_platform), 0, course_steps)
	p.hold = maxf(0.0, p.hold - dt)
	var row := platforms[platform_id]
	var x := platform_x(platform_id)
	var half: float = row.w * 0.5
	p.p.y = row.y
	if p.hold_ledge:
		x = row.ledge.x
		half = row.ledge.w * 0.5
		p.p.y = row.ledge.y
	elif p.hold_branch:
		x = row.branch_x
		half = row.branch_w * 0.5
		p.p.y = row.branch_y
	p.p.x = clampf(p.p.x, x - half, x + half)
	p.v = Vector2.ZERO
	if p.hold <= 0:
		p.v.y = -jump_speed * float(p.pending_jump_scale)
		p.launch_target = int(p.pending_jump_target)
		p.launch_target_x = float(p.pending_jump_target_x)
		p.pending_jump_scale = 1.0
		p.pending_jump_target = -1
		p.hold_platform = -1
		p.hold_branch = false
		p.hold_ledge = false
		p.hold_kind = ""
		p.squash = 1.0
		events.append({"kind": "bounce", "player": index})

func _land_player(index: int, previous: Vector2, dt: float, events: Array[Dictionary]) -> void:
	var p: Dictionary = players[index]
	# Include both endpoints and the same tolerance as the narrow phase.
	var first := row_depths.bsearch(-p.p.y - branch_margin)
	var end := row_depths.bsearch(-previous.y + branch_margin + 0.01, false)
	for j in range(end - 1, first - 1, -1):
		var plat: Dictionary = platforms[j]
		var branch_y: float = float(plat.get("branch_y", plat.y))
		var branch_crossed: bool = plat.has("branch_x") and previous.y <= branch_y + 0.01 and p.p.y >= branch_y
		var main_crossed: bool = previous.y <= plat.y + 0.01 and p.p.y >= plat.y
		# Broad phase: only compute horizontal contact and moving-platform math
		# for surfaces crossed by this exact physics tick. Keep descending row
		# order, continuous collision fractions, and drop-through behavior intact.
		var ledge_crossed: bool = plat.has("ledge") and previous.y <= plat.ledge.y + 0.01 and p.p.y >= plat.ledge.y
		if not main_crossed and not branch_crossed and not ledge_crossed: continue
		var main_fraction := clampf((plat.y - previous.y) / maxf(0.001, p.p.y - previous.y), 0, 1) if main_crossed else 2.0
		var main_x := lerpf(previous.x, p.p.x, main_fraction) if main_crossed else -999.0
		var platform_contact := platform_x(j, elapsed - dt + main_fraction * dt) if main_crossed else platform_x(j)
		var on_main: bool = main_crossed and platform_exists(index, j) and absf(main_x - platform_contact) <= plat.w * 0.5 + landing_half_width
		var branch_fraction := clampf((branch_y - previous.y) / maxf(0.001, p.p.y - previous.y), 0, 1) if branch_crossed else 2.0
		var branch_x := lerpf(previous.x, p.p.x, branch_fraction) if branch_crossed else -999.0
		var on_branch: bool = not on_main and branch_crossed and branch_exists(index, j) and absf(branch_x - float(plat.branch_x)) <= float(plat.branch_w) * 0.5 + landing_half_width
		var ledge_fraction := 0.0
		var on_ledge := false
		if ledge_crossed and not on_main and not on_branch:
			ledge_fraction = clampf((plat.ledge.y - previous.y) / maxf(0.001, p.p.y - previous.y), 0, 1)
			var foot_x := lerpf(previous.x, p.p.x, ledge_fraction)
			# Narrow shortcuts require the feet to be over the painted surface.
			on_ledge = absf(foot_x - plat.ledge.x) <= plat.ledge.w * 0.5 and ledge_active(j, elapsed)
		if not on_main and not on_branch and not on_ledge: continue
		if on_main and bool(plat.get("drop_on_contact", false)):
			p.platform_hits[j] += 1
			events.append({"kind": "crumble", "player": index, "position": Vector2(platform_contact, plat.y), "width": plat.w})
			# The platform vanishes on impact. Keep the falling velocity and
			# crossing position so a lower platform may catch an adventure racer.
			continue
		var fraction: float = main_fraction if on_main else branch_fraction
		var landing_y: float = plat.y if on_main else branch_y
		if on_ledge:
			fraction = ledge_fraction
			landing_y = plat.ledge.y
		if endless and j < int(p.highest):
			_end_endless(events)
			return
		p.p.y = landing_y
		var surface: int = plat.ledge.get("surface", 0) if on_ledge else 0
		if surface == Surface.ICE: p.ice = 0.42
		if surface == Surface.WIND:
			p.gust = 185.0 if plat.ledge.x < CENTER else -185.0
			p.wind = 0.52
		p.launch_target = -1
		if p.invisible > 0:
			p.landing_flash = 0.14
		if on_branch:
			if int(plat.get("branch_durability", 1)) > 0:
				p.branch_hits[j] = true
				events.append({"kind": "crumble", "player": index, "position": Vector2(plat.branch_x, branch_y), "width": plat.branch_w})
		if on_main and plat.durability > 0:
			p.platform_hits[j] += 1
			events.append({"kind": "crumble" if not platform_exists(index, j) else "crack", "player": index, "position": Vector2(platform_contact, plat.y), "width": plat.w})
		p.squash = 1.0
		p.landed = j
		p.highest = maxi(p.highest, j)
		if surprise_mode and progress(index) >= 0.95:
			if p.inventory in [ITEM_INK, ITEM_STICKY, ITEM_INVISIBLE]: p.inventory = ITEM_SHIELD
			p.ink = 0.0
			p.invisible = 0.0
			if p.pending_kind == "sticky":
				p.pending_kind = ""
				p.pending_delay = 0.0
		if on_main and plat.checkpoint and j > p.checkpoint:
			p.checkpoint = j
			if cooperative:
				for friend in players:
					friend.checkpoint = maxi(friend.checkpoint, j)
					friend.shield = maxf(friend.shield, 5)
			events.append({"kind": "checkpoint", "player": index})
		if j == course_steps and not endless:
			p.finish = elapsed - dt + fraction * dt
			if first_arrival < 0 or p.finish < first_arrival: first_arrival = p.finish
			p.v = Vector2.ZERO
			events.append({"kind": "finish", "player": index})
			return
		var spring_launch: bool = on_main and plat.spring
		var jump_profile := spring_profile(j, landing_y, p.p.x) if spring_launch or p.boost_jumps > 0 else {}
		var jump_scale := float(jump_profile.scale) if spring_launch else 1.0
		var jump_target := int(jump_profile.target) if spring_launch else -1
		var jump_target_x := float(jump_profile.target_x) if spring_launch else platform_contact
		if p.boost_jumps > 0:
			jump_scale = float(jump_profile.scale) if not endless else maxf(jump_scale, float(jump_profile.scale))
			jump_target = int(jump_profile.target)
			jump_target_x = float(jump_profile.target_x)
			spring_launch = true
			p.boost_jumps -= 1
		var landing_delay := float(p.pending_delay)
		var delay_kind := str(p.pending_kind)
		p.pending_delay = 0.0
		p.pending_kind = ""
		var mud_half_width: float = float(plat.get("mud_half_width", INF))
		var touches_mud: bool = on_main and plat.mud and absf(main_x - platform_contact) <= mud_half_width
		if touches_mud:
			if MUD_DELAY >= landing_delay: delay_kind = "mud"
			landing_delay = maxf(landing_delay, MUD_DELAY)
		if on_main and plat.sticky:
			if STICKY_DELAY >= landing_delay: delay_kind = "sticky"
			landing_delay = maxf(landing_delay, STICKY_DELAY)
		if on_main and p.invulnerable <= 0 and plat.has("trail_kind"):
			var contact_time := elapsed - dt + main_fraction * dt
			var puff: bool = plat.trail_kind == Trail.PUFF and absf(main_x - puff_x(j, contact_time)) <= 24.0
			var flash: bool = plat.trail_kind == Trail.STORM and weather(j, contact_time) == Weather.FLASH
			if puff or flash:
				if p.shield > 0:
					p.shield = 0.0
					p.invulnerable = 1.4
					events.append({"kind": "shield_block", "player": index})
				else:
					var delay := (0.26 if puff else 0.32) + 0.06 * difficulty
					if delay > landing_delay:
						delay_kind = "puff" if puff else "storm"
						landing_delay = delay
		if landing_delay > 0:
			p.hold_branch = on_branch
			p.hold_ledge = on_ledge
			p.hold = landing_delay
			p.hold_platform = j
			p.pending_jump_scale = jump_scale
			p.pending_jump_target = jump_target
			p.pending_jump_target_x = jump_target_x
			p.hold_kind = delay_kind
			p.v = Vector2.ZERO
			events.append({"kind": "trap", "player": index, "duration": landing_delay})
		else:
			p.v.y = -jump_speed * jump_scale
			p.launch_target = jump_target
			p.launch_target_x = jump_target_x
			events.append({"kind": "spring" if spring_launch else "bounce", "player": index, "target": jump_target, "surface": surface, "wood": on_branch or on_ledge})
		if endless:
			endless_score = maxi(endless_score, roundi(START_Y - minf(landing_y, p.p.y)))
		return

func _collect_stage_objects(index: int, events: Array[Dictionary]) -> void:
	var p: Dictionary = players[index]
	# Query the actual airborne body, not the row of its last bounce. The
	# lower bound includes assists and the highest raised side route.
	var body: Vector2 = p.p - Vector2(0, 36)
	var magnet: bool = p.magnet > 0
	var first := maxi(1, row_depths.bsearch(-p.p.y - (maxf(164, 115 + branch_margin) if magnet else 110)))
	var end := mini(course_steps, row_depths.bsearch(-p.p.y + (150 if magnet else 50), false))
	for j in range(first, end):
		var plat: Dictionary = platforms[j]
		var trail: int = plat.get("trail_kind", Trail.NONE)
		if (trail == Trail.BOOTS or trail == Trail.CROWN) and not p.trail_taken.has(j):
			var pickup := Vector2(plat.x, plat.y - 36)
			if body.distance_squared_to(pickup) < 42 * 42:
				p.trail_taken[j] = true
				if trail == Trail.BOOTS: p.boots = BOOT_TIME
				else: p.crown = CROWN_TIME
				events.append({"kind": "power", "player": index, "position": pickup})
		if endless: continue
		if platform_exists(index, j):
			if plat.get("star", false) and not p.collected.has(j):
				var star_pos := star_position(j)
				if body.distance_squared_to(star_pos) < (145 * 145 if magnet else 42 * 42):
					p.collected[j] = true
					_award_star(index, 1, star_pos, events)
			if plat.enemy and p.invulnerable <= 0:
				var enemy_pos := Vector2(enemy_x(j), plat.y - 12)
				if (p.p - Vector2(0, 25)).distance_squared_to(enemy_pos) < 32 * 32:
					var blocked := bump(p)
					events.append({"kind": "shield_block" if blocked else "bump", "player": index})
			if plat.orb and p.invulnerable <= 0 and (p.p - Vector2(0, 34)).distance_squared_to(orb_position(j)) < 34 * 34:
				var blocked := bump(p)
				events.append({"kind": "shield_block" if blocked else "bump", "player": index})
		if plat.has("bonus_at") and not p.branch_collected.has(j):
			var bonus: Vector2 = plat.bonus_at
			if body.distance_squared_to(bonus) < (115 * 115 if magnet else 38 * 38):
				p.branch_collected[j] = true
				_award_star(index, 3, bonus, events)
		if plat.has("power_id") and not p.powers_taken.has(plat.power_id):
			var power: int = plat.power_id
			var pickup := power_position(power)
			if body.distance_squared_to(pickup) < 35 * 35:
				p.powers_taken[power] = true
				if cooperative:
					for friend in range(player_count): grant_power(friend, power)
				else: grant_power(index, power)
				events.append({"kind": "power", "player": index, "position": pickup})
		if plat.has("assist_id") and not p.assists.has(plat.assist_id) and p.hold <= 0:
			var id: int = plat.assist_id
			var at := _pickup_position(j)
			if body.distance_squared_to(at) < 37 * 37:
				p.assists[id] = true
				p.ride_id = id
				grant_lift(index, j, lift_kind(id))
				events.append({"kind": "power", "player": index, "position": at})
				if p.ride >= 0: return
		if surprise_mode and p.inventory < 0 and plat.has("box_id") and not p.boxes_taken.has(plat.box_id):
			var box_id: int = plat.box_id
			var pickup := box_position(box_id)
			if body.distance_squared_to(pickup) < 43 * 43:
				p.boxes_taken[box_id] = true
				p.inventory = _choose_item(index, box_id)
				events.append({"kind": "battle_box", "player": index, "item": p.inventory, "position": pickup})

func star_position(j: int) -> Vector2:
	return Vector2(platform_x(j), platforms[j].y - 34)

func _award_star(index: int, value: int, at: Vector2, events: Array[Dictionary]) -> void:
	var p := players[index]
	p.stars += value
	if p.crown > 0:
		p.stars += value
		p.extra_stars += value
	events.append({"kind": "star", "player": index, "position": at})

func _update_camera_or_rescue(index: int, dt: float, events: Array[Dictionary]) -> void:
	var p: Dictionary = players[index]
	var target_camera: float = minf(0.0, p.p.y - 345.0)
	p.camera = lerpf(p.camera, minf(p.camera, target_camera), minf(1, dt * 7))
	# A high launch must not leave a reachable landing behind the camera
	# or trigger a premature rescue while the rider descends.
	if not endless and p.launch_target > p.landed and p.v.y > 0:
		p.camera = maxf(p.camera, minf(p.p.y, platforms[p.landed].y) - 665.0)
	if endless and p.p.y > float(platforms[int(p.highest)].y) + 150.0:
		_end_endless(events)
		return
	if p.p.y > p.camera + 710:
		if endless:
			_end_endless(events)
			return
		rescue(index)
		events.append({"kind": "rescue", "player": index})

func _end_endless(events: Array[Dictionary]) -> void:
	if ended:
		return
	ended = true
	events.append({"kind": "endless_loss", "player": 0, "score": endless_score})

func orb_position(i: int) -> Vector2:
	return Vector2(platform_x(i) + sin(elapsed * (0.85 if easy else 1.15) + i) * 92, platforms[i].y - 68)

func power_position(power: int) -> Vector2:
	return _pickup_position(POWER_STEPS[power] if endless else power_rows[power])

func box_position(box_id: int) -> Vector2:
	return _pickup_position(BOX_STEPS[box_id] if endless else box_rows[box_id])

func _pickup_position(i: int) -> Vector2:
	var row := platforms[i]
	var above := platforms[i + 1]
	var x: float = row.x
	if row.y - above.y < 84 and absf(x - above.x) < 98:
		x += clampf(98.0 - absf(x - above.x), 0, 42) * (1 if x >= above.x else -1)
	return Vector2(clampf(x, 40, WIDTH - 40), row.y - 36)

func grant_power(index: int, power: int) -> void:
	match power:
		0: players[index].shield = 12.0
		1: players[index].magnet = 8.0
		2: players[index].bubble = true

func complete() -> bool:
	for p in players:
		if p.finish < 0:
			return not cooperative and first_arrival >= 0 and elapsed >= first_arrival + grace_seconds
	return true

func bump(p: Dictionary) -> bool:
	if p.shield > 0:
		p.shield = 0.0
		p.invulnerable = 1.4
		return true
	p.invulnerable = 1.8 if easy else 1.4
	p.pending_delay = maxf(p.pending_delay, ENEMY_LANDING_DELAY)
	p.pending_kind = "hit"
	p.stun = maxf(p.stun, 0.16 if easy else 0.22)
	return false

func use_item(index: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not surprise_mode or index < 0 or index >= player_count:
		return events
	var p: Dictionary = players[index]
	var item := int(p.inventory)
	if item < 0 or p.finish >= 0:
		return events
	if progress(index) >= 0.95 and item in [ITEM_INK, ITEM_STICKY, ITEM_INVISIBLE]:
		item = ITEM_SHIELD
	if item in [ITEM_INK, ITEM_STICKY, ITEM_INVISIBLE]:
		var target := _attack_target(index)
		if target < 0:
			return events
		p.inventory = -1
		p.last_target = target
		var target_player: Dictionary = players[target]
		if target_player.shield > 0:
			target_player.shield = 0.0
			target_player.attack_immunity = ATTACK_GRACE
			events.append({"kind": "shield_block", "player": target, "source": index})
			return events
		match item:
			ITEM_INK:
				target_player.ink = INK_DURATION
				target_player.ink_seed = int(elapsed * 1000.0) + index * 7919 + target * 101 + level * 37
				target_player.attack_immunity = INK_DURATION + ATTACK_GRACE
			ITEM_STICKY:
				target_player.pending_delay = maxf(target_player.pending_delay, STICKY_DELAY)
				target_player.pending_kind = "sticky"
				target_player.attack_immunity = 3.0
			ITEM_INVISIBLE:
				target_player.invisible = INVISIBLE_DURATION
				target_player.attack_immunity = INVISIBLE_DURATION + ATTACK_GRACE
		events.append({"kind": "item_hit", "player": target, "source": index, "item": item})
		return events
	p.inventory = -1
	if item == ITEM_SHIELD:
		p.shield = maxf(p.shield, BATTLE_SHIELD_DURATION)
	elif item == ITEM_SPRING:
		p.boost_jumps = 2
	events.append({"kind": "item_used", "player": index, "item": item})
	return events

func _attack_target(source: int) -> int:
	var best := -1
	var cost := INF
	for i in range(player_count):
		if i == source or players[i].finish >= 0 or players[i].attack_immunity > 0 or progress(i) >= 0.95: continue
		if player_count > 2 and players[source].last_target == i: continue
		var delta := progress(i) - progress(source)
		var score := absf(delta) + (0.0 if delta > 0 else 1.0)
		if score < cost:
			best = i
			cost = score
	return best

func _choose_item(index: int, _box_id: int) -> int:
	var p := players[index]
	var ahead := 0
	for i in range(player_count):
		if progress(i) > progress(index): ahead += 1
	var pool := [ITEM_SHIELD, ITEM_INK, ITEM_STICKY, ITEM_INVISIBLE]
	for rank in range(ahead):
		pool.append_array([ITEM_SPRING, ITEM_SPRING, ITEM_SHIELD])
	if p.repeat >= 2:
		while pool.has(p.last_item): pool.erase(p.last_item)
	var item: int = pool[item_rng.randi_range(0, pool.size() - 1)]
	p.repeat = p.repeat + 1 if item == p.last_item else 1
	p.last_item = item
	return item

static func item_name(item: int) -> String:
	return ["درع", "حبر", "لاصق", "زنبرك ×٢", "اختفاء"][item] if item >= 0 and item <= ITEM_INVISIBLE else ""

func rescue(index: int) -> void:
	var p: Dictionary = players[index]
	_resume_at(p, p.highest if easy or p.bubble else p.checkpoint)
	p.bubble = false
	p.rescues += 1

func _resume_at(p: Dictionary, saved: int) -> void:
	for j in p.branch_hits.keys():
		if int(j) >= saved:
			p.branch_hits.erase(j)
	for i in range(saved, course_steps + 1):
		p.platform_hits[i] = 0
	p.highest = saved
	p.landed = saved
	p.ride = -1
	p.p = Vector2(platform_x(saved), platforms[saved].y - 3)
	p.v = Vector2(0, -jump_speed)
	p.camera = minf(0, p.p.y - 345)
	p.invulnerable = 1.8
	p.hold = 0.0
	p.hold_platform = -1
	p.hold_branch = false
	p.hold_ledge = false
	p.hold_kind = ""
	p.launch_target = -1
	p.launch_target_x = platform_x(saved)
	p.pending_jump_target = -1
	p.pending_jump_target_x = platform_x(saved)
	p.pending_delay = 0.0
	p.pending_kind = ""

func progress(index: int) -> float:
	return clampf(float(players[index].highest) / course_steps, 0, 1)

func autopilot(index: int) -> float:
	var p: Dictionary = players[index]
	var target: int = int(p.launch_target) if int(p.launch_target) > p.landed else mini(platforms.size() - 1, p.landed + 1)
	if p.v.y >= 0 and p.p.y > platforms[target].y + 145:
		target = p.checkpoint
	var target_x: float = float(p.launch_target_x) if target == int(p.launch_target) else platform_x(target, elapsed + 0.2)
	if bool(platforms[target].get("drop_on_contact", false)) and branch_exists(index, target):
		target_x = float(platforms[target].branch_x)
	# A precision shortcut can land across the lane from the next main
	# floor. Use a reachable exit instead of steering past it into a fall.
	if p.launch_target < 0 and target > p.landed and absf(target_x - p.p.x) > 238:
		for j in range(target, mini(target + 3, course_steps + 1)):
			var r := platforms[j]
			var options := []
			if r.durability == 0: options.append(r.x)
			if r.get("branch_safe", false): options.append(r.branch_x)
			if r.has("ledge") and not r.ledge.has("surface"): options.append(r.ledge.x)
			for x in options:
				if absf(x - p.p.x) <= 213:
					return clampf((x - p.p.x) / 35.0, -1.0, 1.0)
	var dx: float = target_x - p.p.x
	return clampf(dx / 35.0, -1.0, 1.0)

# Extras occupy precision ledges only. Never alter the permanent route,
# a mud bypass, a checkpoint, or the exit from a collapsing platform.
func _place_surfaces() -> void:
	if world == 0: return
	var choices := [[Surface.WIND], [Surface.ICE], [Surface.PHASE, Surface.WIND], [Surface.PHASE, Surface.ICE, Surface.WIND]]
	var kinds: Array = choices[world - 1]
	var next := 14
	var count := 0
	for i in range(14, course_steps - 7):
		var row := platforms[i]
		if i < next or not row.has("ledge") or row.moving or row.checkpoint or row.mud or row.sticky or row.durability or row.enemy or row.orb or row.spring: continue
		if row.has("trail_kind") or row.has("power_id") or row.has("box_id") or row.has("assist_id") or row.has("bonus_at") or row.get("star", false): continue
		row.ledge.surface = kinds[(count + level) % kinds.size()]
		count += 1
		next = i + (21 if easy else 14)
		if count >= 3 + level % 3: break

func phase_left(i: int, time: float) -> float:
	return 2.5 - fposmod(time + i * 0.37, 3.6)

func ledge_active(i: int, time: float) -> bool:
	return platforms[i].ledge.get("surface", 0) != Surface.PHASE or phase_left(i, time) > 0

func lift_kind(id: int) -> int:
	if world == 0: return Lift.FEATHER
	if world == 1: return Lift.BUBBLE if id == 1 else Lift.FEATHER
	return (level + id) % 3

func grant_lift(index: int, row: int, kind: int) -> void:
	var p := players[index]
	if kind != Lift.FEATHER:
		var distance := 5 if kind == Lift.ROCKET else 3
		for i in range(row + distance, mini(row + distance + 6, course_steps)):
			var r := platforms[i]
			var side: bool = bool(r.get("branch_safe", false)) and not r.enemy and not r.orb
			if r.has("trail_kind") and r.trail_kind in [Trail.PUFF, Trail.STORM]: continue
			var precision: bool = r.has("ledge") and not r.ledge.has("surface") and not r.enemy and not r.orb
			if kind == Lift.BUBBLE and not side and not precision: continue
			if not side and not precision and (r.durability or r.moving or r.mud or r.sticky or r.orb or r.enemy or r.has("trail_kind")): continue
			p.ride = kind
			p.ride_time = 0.0
			p.ride_start = p.p
			if side: p.ride_end = Vector2(r.branch_x, r.branch_y)
			elif precision: p.ride_end = Vector2(r.ledge.x, r.ledge.y)
			else: p.ride_end = Vector2(r.x, r.y)
			p.launch_target = i
			p.launch_target_x = p.ride_end.x
			p.v = Vector2.ZERO
			return
	p.feather = FEATHER_TIME

func _ride(index: int, dt: float, events: Array[Dictionary]) -> void:
	var p := players[index]
	p.ride_time += dt
	var duration := 1.0 if p.ride == Lift.ROCKET else 0.78
	var t := minf(1.0, p.ride_time / duration)
	var before: Vector2 = p.p
	p.p = p.ride_start.lerp(p.ride_end, smoothstep(0, 1, t)) - Vector2(0, sin(PI * t) * 60)
	p.v = (p.p - before) / dt
	if t >= 1.0:
		p.p = p.ride_end
		p.ride = -1
		var approach: Vector2 = p.p - Vector2(0, 0.5)
		# Ledge heights are doubles, whereas the interpolated transform is float32.
		p.p.y += 0.5
		_land_player(index, approach, dt, events)

func snapshot() -> Dictionary:
	var data := {"version": 12, "course_steps": course_steps, "level": level, "difficulty": difficulty, "elapsed": elapsed, "players": []}
	for p in players:
		data.players.append({
			"x": p.p.x, "y": p.p.y, "vx": p.v.x, "vy": p.v.y,
			"checkpoint": p.checkpoint, "highest": p.highest, "landed": p.landed,
			"stars": p.stars, "collected": p.collected.keys(), "secrets": p.secrets.keys(),
			"camera": p.camera, "rescues": p.rescues, "face": p.face,
			"platform_hits": p.platform_hits.duplicate(), "branch_hits": p.branch_hits.keys(),
			"branch_collected": p.branch_collected.keys(), "powers_taken": p.powers_taken.keys(),
			"boots": p.boots, "crown": p.crown, "extra_stars": p.extra_stars, "trail_taken": p.trail_taken.keys(),
			"shield": p.shield, "magnet": p.magnet, "bubble": p.bubble,
			"assists": p.assists.keys(), "feather": p.feather, "ice": p.ice, "wind": p.wind, "gust": p.gust,
			"ride_target": p.launch_target if p.ride >= 0 else -1, "ride_id": p.ride_id,
			"ride_time": p.ride_time, "ride_x": p.ride_start.x, "ride_y": p.ride_start.y
		})
	return data

static func restore(data: Dictionary):
	var version := int(data.get("version", 0))
	if version < 1 or version > 12 or not data.get("players") is Array or data.players.size() != 1:
		return null
	var chapter := clampi(int(data.get("level", 0)), 0, Worlds.COUNT - 1)
	var challenge := clampi(int(data.get("difficulty", 0)), 0, 2)
	var restored = load("res://scripts/race_model.gd").new(challenge == 0, 1, chapter, challenge)
	restored.elapsed = clampf(float(data.get("elapsed", 0)), 0, 86400)
	var src: Dictionary = data.players[0]
	var p: Dictionary = restored.players[0]
	p.p = Vector2(clampf(float(src.get("x", CENTER)), 24, WIDTH - 24), clampf(float(src.get("y", START_Y)), float(restored.platforms[restored.course_steps].y) - 180, START_Y + 160))
	p.boots = clampf(float(src.get("boots", 0)), 0, BOOT_TIME)
	p.crown = clampf(float(src.get("crown", 0)), 0, CROWN_TIME)
	var speed_limit := BOOT_SPEED if p.boots > 0 else SPEED
	p.v = Vector2(clampf(float(src.get("vx", 0)), -speed_limit, speed_limit), clampf(float(src.get("vy", 0)), -restored.jump_speed * 1.58, 1400))
	for key in ["checkpoint", "highest", "landed"]:
		p[key] = clampi(int(src.get(key, 0)), 0, restored.course_steps)
	p.checkpoint = mini(p.checkpoint, p.highest)
	p.camera = clampf(float(src.get("camera", 0)), float(restored.platforms[restored.course_steps].y) - 500, 0)
	p.rescues = maxi(0, int(src.get("rescues", 0)))
	p.face = -1.0 if float(src.get("face", 1)) < 0 else 1.0
	for id in src.get("collected", []):
		if int(id) > 0 and int(id) < restored.course_steps:
			p.collected[int(id)] = true
	p.stars = p.collected.size()
	for id in src.get("secrets", []):
		if int(id) >= 0 and int(id) < 3:
			p.secrets[int(id)] = true
	var hits = src.get("platform_hits", [])
	if hits is Array:
		for i in range(mini(hits.size(), restored.course_steps + 1)):
			p.platform_hits[i] = clampi(int(hits[i]), 0, int(restored.platforms[i].durability))
	for key in ["branch_hits", "branch_collected", "powers_taken"]:
		for raw in src.get(key, []):
			var id := int(raw)
			if (key == "powers_taken" and id >= 0 and id < 3) or (key != "powers_taken" and id > 0 and id < restored.course_steps and (key == "branch_collected" or restored.platforms[id].has("branch_x"))):
				p[key][id] = true
	p.stars += p.branch_collected.size() * 3
	for raw in src.get("trail_taken", []):
		var id := int(raw)
		if id > 0 and id < restored.course_steps and restored.platforms[id].get("trail_kind") in [Trail.BOOTS, Trail.CROWN]:
			p.trail_taken[id] = true
	p.extra_stars = clampi(int(src.get("extra_stars", 0)), 0, p.stars)
	p.stars += p.extra_stars
	p.shield = clampf(float(src.get("shield", 0)), 0, 12)
	p.magnet = clampf(float(src.get("magnet", 0)), 0, 8)
	p.bubble = bool(src.get("bubble", false))
	for id in src.get("assists", []): p.assists[int(id)] = true
	p.feather = clampf(float(src.get("feather", 0)), 0, FEATHER_TIME)
	p.ice = clampf(float(src.get("ice", 0)), 0, 0.42)
	p.wind = clampf(float(src.get("wind", 0)), 0, 0.52)
	p.gust = clampf(float(src.get("gust", 0)), -185, 185)
	var ride_target := int(src.get("ride_target", -1))
	if ride_target > 0 and ride_target < restored.course_steps:
		var lift_id := int(src.get("ride_id", -1))
		if lift_id >= 0 and lift_id < restored.assist_rows.size():
			var from: int = restored.assist_rows[lift_id]
			p.ride_id = lift_id
			restored.grant_lift(0, from, restored.lift_kind(lift_id))
			p.ride_time = clampf(float(src.get("ride_time", 0)), 0, 1)
			p.ride_start = Vector2(float(src.get("ride_x", p.p.x)), float(src.get("ride_y", p.p.y)))
	if version < 12:
		# Re-anchor old airborne runs to a safe floor. Preserve banked rewards
		# even when a side route is no longer on the same row.
		var previous_steps := maxi(1, int(data.get("course_steps", ADVENTURE_STEPS if version == 11 else STEPS)))
		var ratio := float(restored.course_steps) / previous_steps
		p.highest = mini(restored.course_steps - 1, roundi(p.highest * ratio))
		p.checkpoint = mini(p.highest, (int(p.checkpoint * ratio) / 8) * 8)
		p.platform_hits.fill(0); p.branch_hits.clear()
		for key in ["collected", "branch_collected"]:
			var mapped := {}
			for id in src.get(key, []):
				mapped[clampi(roundi(int(id) * ratio), 1, restored.course_steps - 1)] = true
			p[key] = mapped
		p.stars = p.collected.size() + p.branch_collected.size() * 3 + p.extra_stars
		# The previous 120-row layout can resume at the same height. Never
		# spend a bubble or count a fall just because the layout changed.
		restored._resume_at(p, p.highest if version == 11 or restored.easy or p.bubble else p.checkpoint)
		if version == 11 and restored.platforms[p.landed].get("branch_safe", false):
			var safe: Dictionary = restored.platforms[p.landed]
			p.p = Vector2(safe.branch_x, safe.branch_y - 3)
			p.camera = minf(0, p.p.y - 345)
		if p.landed == 0 and src.get("y") == START_Y and restored.elapsed == 0:
			p.p = Vector2(CENTER, START_Y)
			p.v = Vector2.ZERO
	p.invulnerable = 1.8
	return restored
