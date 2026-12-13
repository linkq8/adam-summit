extends Node2D
const Atlas = preload("res://scripts/atlas_batch.gd")
const Batch = preload("res://scripts/canvas_batch.gd")
const Wardrobe = preload("res://scripts/wardrobe.gd")
const Art = preload("res://scripts/game_art.gd")
const ITEMS = Art.OBJECTS
const Model = preload("res://scripts/race_model.gd")
const TRAILS = preload("res://assets/art-v3/trails.svg")
const PLATFORM = Art.PLATFORMS
# Logical atlas records only. A four-way race previously kept 968 hidden
# Sprite2D nodes alive in addition to drawing the exact same terrain in a batch.
class Tile:
	var visible := false
	var region_rect: Rect2
	var position: Vector2
	var scale: Vector2
	var offset: Vector2
	func register(width: float, art_id: int) -> void:
		region_rect = Art.PLATFORM_REGIONS[art_id]
		# Keep a readable crack on narrow branches and cap wide start/finish slabs.
		var thickness := clampf(width * 0.115, 10.0, 24.0)
		scale = Vector2(width, thickness) / region_rect.size
		offset = Vector2(-width * 0.5, -float(Art.LANDING_LIPS[art_id]) * scale.y)

const CHIPS := [Color("97ca48"), Color("eafaff"), Color("71d5ff"), Color("eeb55a"), Color("3fcc9d")]
const DUST := [Color("fff3b0"), Color("ffffff"), Color("cefcff"), Color("ffecb8"), Color("96ffdc")]
var terrain_batch := Batch.new()
var terrain_canvas: Node2D
var geometry := Batch.new(true)
var item_batch := Atlas.new()
var trail_batch := Atlas.new()
var reward_canvas: Node2D
var reward_material := ShaderMaterial.new()
var reward_focus := INF
var reward_count := -1
var animated := PackedInt32Array()
var mark_batch := Batch.new(true)
var ink_batch := Batch.new()
var ink_canvas: Node2D
var fx_batch := Batch.new(true)
var fx_items := Atlas.new()
var fx_seed := -2
var fx_height := -1.0
var fx_effect := -1.0
var render_camera := 0.0
var marks_signature := -1
var branches_signature := -1
var had_debris := false
var view_height := 600.0
var game: Node
var index := 0
var hero: Wardrobe
var launch_speed := Model.JUMP
var facing := 1.0
var flight_phase := 0.0
var sparkles: Array[Dictionary] = []
var debris: Array[Dictionary] = []
var marks: Node2D
var screen_fx: Node2D
var terrain: Array[Tile] = []
var branches: Array[Tile] = []
var ledges: Array[Tile] = []
var configured_model: RefCounted
var configured_base := -1
var row_margin := 0.0
var last_view_height := -1.0
var last_state := ""
var last_detail := false
var moving_in_view := false
var visible_first := 0
var visible_end := 0
var branch_min := -INF
var branch_max := INF
var impact_point := Vector2.ZERO
var impact_at := -100.0
var impact_spring := false
var impact_row := -1
var row_first := 0
var row_end := 0
var old_row := -1
var old_pack := -1
var effect_kind := -1
var effect_time := 0.0
var ink_cache_seed := -1
var ink_cache_height := -1
var ink_shapes: Array[Dictionary] = []

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	reward_canvas = Node2D.new()
	# An enemy crossing a pickup must remain legible, including in split screen.
	reward_canvas.show_behind_parent = true
	reward_material.shader = preload("res://scripts/reward_focus.gdshader")
	reward_canvas.material = reward_material
	reward_canvas.draw.connect(draw_rewards)
	add_child(reward_canvas)
	terrain_canvas = Node2D.new()
	terrain_canvas.draw.connect(draw_terrain)
	add_child(terrain_canvas)
	marks = Node2D.new()
	marks.z_index = 1
	marks.draw.connect(draw_platform_marks)
	add_child(marks)
	hero = Wardrobe.new()
	hero.z_index = 2
	add_child(hero)
	ink_canvas = Node2D.new()
	var ink_material := ShaderMaterial.new()
	ink_material.shader = preload("res://scripts/ink_paint.gdshader")
	ink_canvas.material = ink_material
	ink_canvas.z_index = 4
	ink_canvas.draw.connect(draw_ink_effects)
	add_child(ink_canvas)
	screen_fx = Node2D.new()
	screen_fx.z_index = 4
	screen_fx.draw.connect(draw_screen_effects)
	add_child(screen_fx)

func _process(dt: float) -> void:
	if not is_visible_in_tree() or game == null or game.model == null or index >= game.model.players.size():
		return
	var p: Dictionary = game.model.players[index]
	var model = game.model
	var reconfigure: bool = configured_model != model or configured_base != model.endless_base
	var invalidate: bool = reconfigure or last_view_height != view_height or last_detail != game.low_detail
	var still: bool = game.state in ["paused", "countdown"] or (game.state == "finish" and (model.endless or game.low_detail))
	if not invalidate and still and (last_state == game.state or game.state == "paused"):
		return
	last_state = game.state
	last_view_height = view_height
	last_detail = game.low_detail
	if reconfigure: configure_terrain()
	var shown: Vector2 = game.visual_position(index)
	var tracked: float = game.visual_camera(index)
	var camera := camera_for(p, shown, tracked)
	if not invalidate and not game.low_detail and dt > 0 and absf(camera - render_camera) < 80:
		var lower := shown.y + minf(280.0 if model.endless else 400.0, view_height - 135.0) - view_height
		camera = clampf(lerpf(render_camera, camera, 1.0 - exp(-dt * 33.0)), lower, shown.y - 135.0)
	render_camera = camera
	terrain_canvas.position.y = -camera
	marks.position.y = -camera
	var damage_signature: int = hash(p.platform_hits)
	var branch_signature: int = hash(p.branch_hits)
	var damage_changed := marks_signature != damage_signature or branches_signature != branch_signature
	marks_signature = damage_signature
	branches_signature = branch_signature
	reward_canvas.position.y = -camera
	# Follow the steady climb instead of pulsing stars on every bounce.
	# Follow a fall too, so every collectible in magnet range stays clear.
	var focus := clampf(tracked + 345.0, shown.y - 48.0, shown.y + 70.0)
	if not model.endless and focus != reward_focus:
		reward_focus = focus
		reward_material.set_shader_parameter("focus_y", focus)
	var prior_first := row_first
	var prior_end := row_end
	var terrain_dirty := update_tiles(camera, invalidate or damage_changed)
	var taken: int = p.collected.size() + p.branch_collected.size()
	if invalidate or damage_changed or prior_first != row_first or prior_end != row_end or taken != reward_count:
		reward_canvas.queue_redraw()
		reward_count = taken
	var touch: bool = p.squash >= 0.89 and model.elapsed - impact_at < 0.016
	var row: int = game.player_outfits[index] if game.player_count > 1 else game.costume
	var pack: int = game.player_packs[index] if game.player_count > 1 else game.backpack
	if row != old_row or pack != old_pack:
		hero.style(row, pack)
		old_pack = pack
		old_row = row
	# Do not interpolate across the bounce or show a crouched pose hovering
	# one fixed tick above its ledge at high speed.
	if touch and p.hold <= 0 and p.finish < 0:
		shown = impact_point
	hero.position = Vector2(shown.x, shown.y - camera)
	hero.visible = p.invisible <= 0 or p.landing_flash > 0
	if reconfigure or game.state != "paused":
		var floor_id: int = model.endless_base + p.highest if model.endless else -1
		var jump := Wardrobe.jump_for_stage(model.level, floor_id)
		if game.state == "countdown" or reconfigure:
			facing = p.face
		elif absf(p.v.x) >= 42.0 and signf(p.v.x) == p.face:
			facing = p.face
		hero.face(facing, model.actor_height)
		if game.state == "countdown":
			flight_phase = 0.0
			hero.frame = Wardrobe.IDLE
		elif p.finish >= 0:
			hero.frame = Wardrobe.VICTORY_FRAME
		elif touch or p.hold > 0:
			flight_phase = 0.0
			hero.frame = Wardrobe.jump_frame(jump, Wardrobe.Step.LAND)
		else:
			var speed: float = maxf(launch_speed, -p.v.y) if p.v.y < 0 else model.jump_speed
			var phase: float = 0.5 + 0.5 * p.v.y / speed
			# Early contact on a high ledge must also show extended legs.
			if phase > 0.52 and phase < 0.76:
				var contact := predicted_landing(p)
				if contact.is_finite():
					phase = lerpf(0.76, phase, smoothstep(0, 54, contact.y - p.p.y))
			# Moving out of range of a ledge should never tuck the legs again.
			flight_phase = maxf(phase, flight_phase) if p.v.y > 0 else phase
			hero.flight(jump, flight_phase)
	if not game.low_detail and game.state == "racing" and p.finish < 0:
		# Keep the soles fixed while knees absorb the impact. A slight
		# shoulder lag follows steering without rotating the landing point.
		var compression := 0.036 * float(p.squash)
		var pose := hero.transform
		pose.y.y *= 1.0 - compression
		pose.y.x = pose.y.y * clampf(-p.v.x / 9800.0, -0.04, 0.04)
		hero.transform = pose
	if game.state != "paused":
		hero.pack_motion(p.v, p.squash, game.low_detail or game.state != "racing")
	hero.modulate.a = 0.7 if p.invulnerable > 0 else 1.0
	if game.state == "racing":
		if not sparkles.is_empty(): step_particles(sparkles, dt, 140.0)
		if not debris.is_empty(): step_particles(debris, dt, 420.0)
		effect_time = maxf(0.0, effect_time - dt)
	if terrain_dirty: terrain_canvas.queue_redraw()
	if damage_changed or not debris.is_empty() or had_debris:
		marks.queue_redraw()
	had_debris = not debris.is_empty()
	var ink_alpha := minf(1.0, p.ink / 0.24)
	var seed: int = p.ink_seed if p.ink > 0 else -1
	ink_canvas.modulate.a = ink_alpha
	if seed != fx_seed or view_height != fx_height or invalidate:
		ink_canvas.queue_redraw()
		fx_seed = seed; fx_height = view_height
	if effect_time > 0 or fx_effect > 0: screen_fx.queue_redraw()
	fx_effect = effect_time
	queue_redraw()

func step_particles(particles: Array[Dictionary], dt: float, gravity: float) -> void:
	for n in range(particles.size() - 1, -1, -1):
		var piece := particles[n]
		piece.life -= dt
		if piece.life <= 0:
			particles.remove_at(n)
		else:
			piece.pos += piece.vel * dt
			piece.vel.y += gravity * dt

func impact(spring: bool) -> void:
	var p: Dictionary = game.model.players[index]
	# One additional simulation tick may have elapsed at 200% speed.
	launch_speed = maxf(game.model.jump_speed, -p.v.y + game.model.gravity * (1.0 - p.squash) / 6.0)
	if p.invisible > 0: return
	impact_point = p.p
	impact_row = p.landed
	# At 200% the second tick may already be rising. Anchor the burst to
	# the surface actually crossed, not to the airborne end-of-frame pose.
	var plat: Dictionary = game.model.platforms[impact_row]
	var main_y: float = plat.y
	var side_y: float = plat.get("branch_y", main_y)
	var contact_y: float = p.p.y - minf(0.0, p.v.y) / 60.0 if p.squash < 0.99 else p.p.y
	impact_point.y = side_y if absf(contact_y - side_y) < absf(contact_y - main_y) else main_y
	if plat.has("ledge") and absf(contact_y - plat.ledge.y) < absf(contact_y - impact_point.y):
		impact_point.y = plat.ledge.y
	impact_at = game.model.elapsed
	impact_spring = spring

func draw_impact(age: float, camera: float) -> void:
	if age < 0.0 or age >= 0.24: return
	var phase := age / 0.24
	var out := 1.0 - (1.0 - phase) * (1.0 - phase)
	var at := impact_point - Vector2(0, camera + 3)
	var tint: Color = Color("ffce49") if impact_spring else DUST[game.model.world]
	for side in [-1.0, 1.0]:
		var shift := Vector2(side * (10.0 + out * 28.0), -sin(phase * PI) * 9.0)
		geometry.ellipse(at + shift, 10 - phase * 6, 6 - phase * 4, Color(tint, 0.84 * (1 - phase)))
		geometry.circle(at + shift * 1.4 + Vector2(0, -6), 4 - phase * 2, Color(tint, 0.72 * (1 - phase)))
		if impact_spring:
			geometry.line(at + shift, at + shift + Vector2(10 * side, -38 * out), Color("fff4a2", 1 - phase), 3, true)

func burst(pos: Vector2) -> void:
	if game.low_detail:
		return
	for n in range(3):
		var a := TAU * n / 3
		sparkles.append({"pos": pos, "vel": Vector2(cos(a) * 86, sin(a) * 86 - 54), "life": 0.28})

func item_effect(kind: int) -> void:
	effect_kind = kind
	effect_time = 0.48 if not game.low_detail else 0.26

func atlas_item(canvas: CanvasItem, cell: int, at: Vector2, size: float, alpha: float = 1.0) -> void:
	var target = fx_items if canvas == screen_fx else item_batch
	var dimensions := Art.object_size(cell, size)
	target.rect_region(Rect2(at - dimensions * 0.5, dimensions), Art.OBJECT_REGIONS[cell], ITEMS, Color(1, 1, 1, alpha))

func object_on_surface(kind: int, at: Vector2, size: float) -> void:
	var dimensions := Art.object_size(kind, size)
	item_batch.rect_region(Rect2(at - Vector2(dimensions.x * 0.5, dimensions.y), dimensions), Art.OBJECT_REGIONS[kind], ITEMS, Color.WHITE)

static func mud_rect(x: float, y: float, radius: float) -> Rect2:
	# Raise the crest above the grass lip. Neither dry end should look unsafe.
	return Rect2(x - radius, y - 13.0, radius * 2.0, 14.0)

func draws_panel_background() -> bool:
	return game != null and game.tv and game.player_count > 1

func predicted_landing(player: Dictionary) -> Vector2:
	if player.v.y < 70.0 or player.invisible > 0: return Vector2.INF
	var model = game.model
	var depths: PackedFloat64Array = model.row_depths
	var first := depths.bsearch(-player.p.y - 330.0 - model.branch_margin)
	var end := depths.bsearch(-player.p.y + model.branch_margin, false)
	var best := Vector2.INF
	for i in range(end - 1, first - 1, -1):
		if model.endless and i < player.highest: break
		var plat: Dictionary = model.platforms[i]
		if model.platform_exists(index, i) and not plat.get("drop_on_contact", false):
			best = project_surface(player, best, plat.x, plat.y, plat.w, i if plat.moving else -1)
		if model.branch_exists(index, i):
			best = project_surface(player, best, plat.branch_x, plat.get("branch_y", plat.y), plat.branch_w, -1)
		if plat.has("ledge") and model.ledge_active(i, model.elapsed):
			best = project_surface(player, best, plat.ledge.x, plat.ledge.y, plat.ledge.w, -1, 0.0)
	return best

func project_surface(player: Dictionary, best: Vector2, x: float, y: float, width: float, moving: int, padding: float = -1.0) -> Vector2:
	var fall: float = y - player.p.y
	if y >= best.y or fall < 0.0 or fall > 330.0: return best
	var gravity: float = game.model.gravity
	# Semi-implicit fixed step, assuming the current horizontal speed holds.
	var vy: float = player.v.y + gravity / 120.0
	var flight := 2.0 * fall / (sqrt(vy * vy + 2.0 * gravity * fall) + vy)
	var projected := clampf(player.p.x + player.v.x * flight, 24.0, Model.WIDTH - 24.0)
	if moving >= 0: x = game.model.platform_x(moving, game.model.elapsed + flight)
	if absf(projected - x) > width * 0.5 + (game.model.landing_half_width if padding < 0 else padding): return best
	return Vector2(projected, y)

func star(at: Vector2, radius: float, tint: Color = Color("ffce4c")) -> void:
	atlas_item(self, Art.STAR, at, radius * 2.0, tint.a)

func cloud(at: Vector2, s: float, alpha: float) -> void:
	var c := Color(1, 1, 1, alpha)
	geometry.circle(at, 17 * s, c)
	geometry.circle(at + Vector2(20, -11) * s, 25 * s, c)
	geometry.circle(at + Vector2(45, -3) * s, 18 * s, c)

static func trail_rect(cell: int) -> Rect2:
	return Rect2((cell % 4) * 128, (cell / 4) * 128, 128, 128)

func badge(cell: int, at: Vector2, size: float, tint: Color = Color.WHITE) -> void:
	trail_batch.rect_region(Rect2(at - Vector2.ONE * size / 2, Vector2.ONE * size), trail_rect(cell), TRAILS, tint)

func draw_rewards() -> void:
	if game == null or configured_model != game.model or index >= game.model.players.size(): return
	var model = configured_model
	if model.endless: return
	var p: Dictionary = model.players[index]
	# The cached reward batch stays in world space. Its material fades stars
	# independently of pickups and hazards in the live layer.
	for i in range(maxi(1, row_first), mini(row_end, model.course_steps)):
		var row: Dictionary = model.platforms[i]
		if row.has("bonus_at") and not p.branch_collected.has(i):
			badge(6, row.bonus_at, 30)
		if row.get("star", false) and model.platform_exists(index, i) and not p.collected.has(i):
			badge(16, model.star_position(i), 23)
	trail_batch.submit(reward_canvas, TRAILS)
	trail_batch.clear()

func draw_trail(i: int, row: Dictionary, player: Dictionary, y: float, time: float) -> void:
	var model = game.model
	var x: float = row.x
	var wave := 0.0 if game.low_detail else sin(time * 4 + i)
	match row.trail_kind:
		Model.Trail.BOOTS, Model.Trail.CROWN:
			if player.trail_taken.has(i): return
			var point := Vector2(x, y - 36 + wave * 3)
			badge(row.trail_kind - 1, point, 52)
		Model.Trail.PUFF:
			var px: float = model.puff_x(i, time)
			badge(2, Vector2(px, y - 25 - absf(wave * 4)), 54)
		Model.Trail.STORM:
			var state: int = model.weather(i, time)
			var tint := Color("4b4986") if state == Model.Weather.REST else Color("ffce40") if state == Model.Weather.WARNING else Color("ff4554")
			geometry.line(Vector2(x - row.w * 0.5, y - 3), Vector2(x + row.w * 0.5, y - 3), tint, 6)
			if state == Model.Weather.FLASH:
				for side in [-1, 1]:
					var offset := Vector2(x + side * row.w * 0.33, y - 5)
					geometry.polyline(PackedVector2Array([offset, offset + Vector2(side * 5, -11), offset + Vector2(-side * 2, -14), offset + Vector2(side * 4, -25)]), Color("fff89e"), 4, true)
			badge(3 + state, Vector2(x, y - 32 + wave * 2), 65)

func _draw() -> void:
	if not is_visible_in_tree() or game == null or game.model == null or index >= game.model.players.size():
		return
	# A course can change after this node's process callback (including a save
	# restore or paused transition). Synchronize the visibility cache before draw.
	if configured_model != game.model or configured_base != game.model.endless_base: _process(0.0)
	geometry.clear(); item_batch.clear()
	var model = game.model
	var player: Dictionary = model.players[index]
	var camera := render_camera
	var time: float = model.elapsed
	if not game.low_detail:
		draw_impact(time - impact_at, camera)
	for i in animated:
		if i < row_first: continue
		if i >= row_end: break
		var plat: Dictionary = model.platforms[i]
		var y: float = plat.y - camera
		if y < -140 or y > view_height + 90: continue
		if plat.has("assist_id") and not player.assists.has(plat.assist_id):
			var pos: Vector2 = model._pickup_position(i) - Vector2(0, camera)
			draw_lift(pos, model.lift_kind(plat.assist_id))
		if plat.has("ledge") and plat.ledge.has("surface"):
			draw_surface(i, plat.ledge, camera, time)
		if plat.has("trail_kind"):
			draw_trail(i, plat, player, y, time)
		if not model.platform_exists(index, i): continue
		var x: float = model.platform_x(i)
		var w: float = plat.w
		if plat.spring:
			var age := time - impact_at
			var h := 50.0
			if not game.low_detail and impact_spring and i == impact_row and age >= 0 and age < 0.26:
				h -= 27.0 * exp(-age * 14.0) * cos(age * 31.0)
			item_batch.rect_region(Rect2(x - 19, y + 1 - h, 38, h), Art.OBJECT_REGIONS[Art.SPRING], ITEMS, Color.WHITE)
			draw_spring_guide(Vector2(x, y - 65), float(plat.spring_target_x) - x)
		if plat.mud:
			# Match the visible patch exactly to the existing collision footprint;
			# the untouched dry ends and independent safe branch remain visible.
			var mud_radius: float = float(plat.get("mud_half_width", 88.0))
			item_batch.rect_region(mud_rect(x, y, mud_radius), Art.OBJECT_REGIONS[Art.MUD], ITEMS, Color.WHITE)
		if plat.sticky:
			object_on_surface(Art.STICKY_PUDDLE, Vector2(x, y - 1), 50)
		if plat.moving:
			geometry.line(Vector2(x - 13, y + 18), Vector2(x + 13, y + 18), Color("ffdf90"), 2)
			geometry.line(Vector2(x - 13, y + 18), Vector2(x - 8, y + 14), Color("ffdf90"), 2)
			geometry.line(Vector2(x + 13, y + 18), Vector2(x + 8, y + 14), Color("ffdf90"), 2)
		if plat.checkpoint and i > 0 and i < model.course_steps:
			object_on_surface(Art.CHECKPOINT, Vector2(x - w * 0.32, y), 38)
		if plat.enemy:
			var crab: bool = model.world in [3, 4]
			var flip := not crab and cos(time * 1.6 + i) < 0
			var hop := 0.0 if game.low_detail else absf(sin(time * (8.0 if crab else 4.0) + i)) * (3.0 if crab else 1.5)
			var cell := Art.CRAB if crab else Art.SNAIL
			var size := Art.object_size(cell, 61.0 if crab else 49.0)
			var at := Vector2(model.enemy_x(i), y)
			geometry.ellipse(at - Vector2(0, 6), size.x * 0.46, 5.0, Color("1a36454f"))
			var rect := Rect2(at - Vector2(size.x / 2, size.y + hop), size)
			if flip: rect.size.x = -rect.size.x
			item_batch.rect_region(rect, Art.OBJECT_REGIONS[cell], ITEMS, Color.WHITE)
		if plat.orb:
			var orb: Vector2 = model.orb_position(i) - Vector2(0, camera)
			badge(13, orb, 49)
		if i == model.course_steps and not model.endless:
			draw_finish(Vector2(x, y))
	if model.surprise_mode:
		for box_id in range(Model.BOX_STEPS.size()):
			if player.boxes_taken.has(box_id): continue
			var at: Vector2 = model.box_position(box_id) - Vector2(0, camera) + Vector2(0, sin(time * 2.1 + box_id) * 4)
			if at.y < -45 or at.y > view_height + 45: continue
			atlas_item(self, Art.BOX, at, 60)
	for power in range(0 if model.endless else 3):
		if player.powers_taken.has(power): continue
		var at: Vector2 = model.power_position(power) - Vector2(0, camera)
		if at.y < -40 or at.y > view_height + 40: continue
		draw_power(at, power)
	var center := hero.position - Vector2(0, 50)
	if player.invisible <= 0:
		if player.ride == Model.Lift.BUBBLE:
			geometry.circle(center, 68, Color("5aeaff40"))
			geometry.arc(center, 68, 0, TAU, 32, Color("c5fcff"), 4)
		elif player.ride == Model.Lift.ROCKET:
			draw_lift(hero.position + Vector2(0, 17), Model.Lift.ROCKET)
		if player.shield > 0:
			badge(7, center, 126)
		if player.bubble: draw_power(center + Vector2(48, 15), 2, 0.55)
		if player.magnet > 0: draw_power(center + Vector2(-48, 15), 1, 0.55)
		if player.boost_jumps > 0:
			atlas_item(self, 4, center + Vector2(-44, -24), 36)
		if player.pending_kind == "sticky" or player.hold_kind == "sticky":
			atlas_item(self, 3, center + Vector2(0, 48), 45, 0.88)
		elif player.hold_kind == "mud":
			geometry.ellipse(center + Vector2(0, 48), 18, 8, Color(0.25, 0.16, 0.12, 0.72), true)
		elif player.hold_kind == "hit":
			geometry.arc(center + Vector2(0, 5), 69, -PI * 0.85, PI * 0.15, 24, Color("ef8a67"), 5, true)
		if player.crown > 0:
			badge(1, center + Vector2(0, -67), 42, Color(1, 1, 1, minf(player.crown * 2, 1)))
		if player.boots > 0:
			badge(0, center + Vector2(-40 * player.face, 31), 33, Color(1, 1, 1, minf(player.boots * 2, 1)))
		if player.hold_kind == "puff" or player.hold_kind == "storm":
			badge(2 if player.hold_kind == "puff" else 5, center - Vector2(0, 70), 46)
		if not game.low_detail and player.hold <= 0 and (player.boots > 0 or player.v.y < -model.jump_speed):
			var direction: Vector2 = -player.v.normalized()
			var color := Color("55ffdb") if player.boots > 0 else Color("fff9ce")
			for k in range(3):
				var phase := fposmod(time * 3.1 + k / 3.0, 1.0)
				var trail_at := center + Vector2((k - 1) * 13, 34) + direction * (6 + phase * 52)
				badge(12, trail_at, 32.0 - phase * 19.0, Color(color, 1.0 - phase))
	if player.invulnerable > 0 and player.invisible <= 0:
		var pos := hero.position
		cloud(pos + Vector2(-27, 5), 0.85, 0.88)
	for s in sparkles:
		star(s.pos - Vector2(0, camera), maxf(2, s.life * 19), Color(1, 0.82, 0.3, s.life / 0.28))

	flush_decoration()

func flush_decoration() -> void:
	geometry.submit(self); item_batch.submit(self, ITEMS)
	trail_batch.submit(self, TRAILS)
	trail_batch.clear()
	geometry.clear(); item_batch.clear()

func draw_lift(at: Vector2, kind: int) -> void:
	var white := Color("fffbe0")
	if kind == Model.Lift.BUBBLE:
		geometry.circle(at, 21, Color("2ab4db9a"))
		geometry.arc(at, 21, 0, TAU, 24, Color("985ee4"), 3)
		geometry.arc(at, 17, -2.7, -1.2, 9, white, 4, true)
		geometry.circle(at + Vector2(10, 9), 3, white)
	elif kind == Model.Lift.FEATHER:
		var outline := PackedVector2Array([at + Vector2(-12,12), at + Vector2(-10,-7), at + Vector2(0,-17), at + Vector2(16,-22), at + Vector2(14,-6), at + Vector2(5,-2), at + Vector2(12,-2), at + Vector2(4,8), at + Vector2(-12,12)])
		geometry.polygon(outline.slice(0,8), Color("59ffdf"))
		geometry.polyline(outline, Color("116584"), 3, true)
		geometry.line(at + Vector2(-18,20), at + Vector2(8,-12), white, 3, true)
	else:
		geometry.polygon(PackedVector2Array([at+Vector2(-6,10),at+Vector2(0,25),at+Vector2(6,10)]), Color("ffae22"))
		geometry.polygon(PackedVector2Array([at+Vector2(-16,15), at+Vector2(0,-20), at+Vector2(16,15),at+Vector2(0,10)]), Color("dd3742"))
		geometry.ellipse(at, 9, 15, white, true)
		geometry.arc(at, 7, 0, TAU, 14, Color("143a72"), 3)
		geometry.circle(at, 5, Color("37ceff"))
		geometry.polygon(PackedVector2Array([at+Vector2(-8,-8),at+Vector2(0,-24),at+Vector2(8,-8)]), Color("f1473d"))

func draw_surface(i: int, ledge: Dictionary, camera: float, time: float) -> void:
	var at := Vector2(ledge.x, ledge.y - camera - 3)
	var edge := Vector2(ledge.w * 0.45, 0)
	match ledge.surface:
		Model.Surface.ICE:
			geometry.line(at-edge, at+edge, Color("33ceff"), 6)
			for x in [-13, 5, 14]:
				geometry.line(at+Vector2(x,-4), at+Vector2(x-6,3), Color.WHITE, 3)
		Model.Surface.WIND:
			var sign_x := 1 if at.x < Model.CENTER else -1
			for k in 3:
				var tip := at + Vector2(sign_x * (15 - 3 * k + 5 * sin(time * 6)), -23 + 7 * k)
				geometry.line(tip - Vector2(32 * sign_x, 0), tip, Color("277dbe"), 5, true)
				geometry.line(tip - Vector2(31 * sign_x, 1), tip, Color.WHITE, 2)
				geometry.circle(tip, 3, Color("6ef7ff"))
		Model.Surface.PHASE:
			var left: float = game.model.phase_left(i, time)
			if left > 0:
				geometry.line(at-edge, at+edge, Color("6f28bd"), 6)
				geometry.line(at-edge, at-edge+2*edge*minf(left, 1.0), Color("ffafff"), 4)
			else:
				for k in 6:
					geometry.circle(at + edge * (k * 0.4 - 1), 2.3, Color("974baa88"))

func draw_spring_guide(at: Vector2, horizontal_delta: float) -> void:
	var lean := clampf(horizontal_delta / 220.0, -1.0, 1.0)
	var side := Vector2(10, lean * 4)
	geometry.polyline(PackedVector2Array([at - side + Vector2(0, 6), at, at + side + Vector2(0, 6)]), Color("ffcc39"), 4, true)

static var shard := PackedVector2Array([Vector2(-7, -4), Vector2(5, -6), Vector2(8, 3), Vector2(-2, 7)])
func crumble(at: Vector2, width: float) -> void:
	if game.low_detail: return
	for n in range(8):
		debris.append({"pos": at + Vector2((n / 7.0 - 0.5) * width, 9), "vel": Vector2((n - 3.5) * 22, -35 - (n % 3) * 18), "life": 0.55})

func draw_terrain() -> void:
	if game == null or configured_model != game.model: return
	terrain_batch.clear()
	for i in range(row_first, row_end):
		if terrain[i].visible: submit_tile(terrain[i])
		if branches[i].visible: submit_tile(branches[i])
		if ledges[i].visible: submit_tile(ledges[i])
	terrain_batch.submit(terrain_canvas, PLATFORM)
	# Draw fissures in the cached floor itself, never a marker above it.
	for i in range(row_first, row_end):
		var row: Dictionary = game.model.platforms[i]
		if terrain[i].visible and row.durability > 0:
			var x: float = row.x
			var crack := PackedVector2Array([Vector2(x-5,row.y), Vector2(x+1,row.y+3), Vector2(x-2,row.y+5), Vector2(x+3,row.y+8)])
			terrain_canvas.draw_polyline(crack, Color("472839"), 3.2 if row.get("drop_on_contact",false) else 1.6)

func submit_tile(tile: Tile) -> void:
	terrain_batch.rect_region(Rect2(tile.position, tile.region_rect.size * tile.scale), tile.region_rect, PLATFORM, Color.WHITE)

func draw_platform_marks() -> void:
	if game == null or configured_model != game.model: return
	if not is_visible_in_tree() or game == null or game.model == null or index >= game.model.players.size(): return
	mark_batch.clear()
	var model = game.model
	for piece in debris:
		var tint: Color = CHIPS[model.world]
		var shape := Transform2D(piece.vel.x * (0.55 - piece.life) * 0.12, piece.pos)
		mark_batch.polygon(shape * shard, Color(tint, piece.life / 0.55))

	mark_batch.submit(marks)

func draw_ink_effects() -> void:
	if not is_visible_in_tree() or game == null or game.model == null or index >= game.model.players.size(): return
	ink_batch.clear()
	var player: Dictionary = game.model.players[index]
	if player.ink > 0:
		if ink_cache_seed != int(player.ink_seed) or ink_cache_height != int(view_height):
			build_ink_shapes(int(player.ink_seed))
		var alpha := 0.94 # Fade the canvas, never retessellate a fading splat.
		for shape in ink_shapes:
			painted_ink(shape.points, alpha)
			ink_batch.polyline(shape.outline, Color(0.02, 0.16, 0.21, alpha * 0.55), 2.0, true)
			ink_batch.circle(shape.highlight, shape.highlight_radius, Color(0.10, 0.27, 0.32, alpha * 0.32))
			for satellite in shape.satellites:
				ink_batch.circle(satellite.position, satellite.radius, Color(0.018, 0.035, 0.052, alpha))
			if shape.drip > 0:
				ink_batch.line(shape.drip_from, shape.drip_to, Color(0.018, 0.035, 0.052, alpha), shape.drip_width, true)
				ink_batch.circle(shape.drip_to, shape.drip_width * 0.7, Color(0.018, 0.035, 0.052, alpha))
	ink_batch.submit(ink_canvas, ITEMS)

func painted_ink(points: PackedVector2Array, alpha: float) -> void:
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points: bounds = bounds.expand(point)
	var region: Rect2 = Art.OBJECT_REGIONS[Art.INK]
	var base := ink_batch.points.size()
	for point in points:
		var uv := (region.position + (point - bounds.position) / bounds.size * region.size) / ITEMS.get_size()
		ink_batch.vertex(point, Color(1, 1, 1, alpha), uv)
	for corner in Geometry2D.triangulate_polygon(points): ink_batch.indices.append(base + corner)

func draw_screen_effects() -> void:
	if not is_visible_in_tree() or game == null or game.model == null or index >= game.model.players.size(): return
	fx_batch.clear(); fx_items.clear()
	if effect_time > 0 and effect_kind >= 0:
		var at := hero.position - Vector2(0, 45)
		var phase := 1.0 - effect_time / (0.26 if game.low_detail else 0.48)
		var size := lerpf(62, 102, phase)
		var alpha := sin(phase * PI) * 0.88
		fx_batch.circle(at, size * 0.43, Color(1, 0.89, 0.52, alpha * 0.18))
		atlas_item(screen_fx, effect_kind + 1, at, size, alpha)

	fx_batch.submit(screen_fx)
	fx_items.submit(screen_fx, ITEMS)

func build_ink_shapes(seed: int) -> void:
	ink_cache_seed = seed
	ink_cache_height = int(view_height)
	ink_shapes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = maxi(1, seed)
	var base_radius := sqrt(Model.WIDTH * view_height * 0.36 / (9.0 * PI))
	for cell in range(9):
		var column := cell % 3
		var row := cell / 3
		var center := Vector2((column + rng.randf_range(0.23, 0.77)) * Model.WIDTH / 3.0, (row + rng.randf_range(0.22, 0.78)) * view_height / 3.0)
		var radius := base_radius * rng.randf_range(0.84, 1.13)
		var points := PackedVector2Array()
		var segments := 26 if not game.low_detail else 14
		var phase_a := rng.randf_range(0, TAU)
		var phase_b := rng.randf_range(0, TAU)
		for point in range(segments):
			var angle := TAU * point / float(segments)
			var edge := radius * (0.94 + sin(angle * 3.0 + phase_a) * 0.11 + sin(angle * 5.0 + phase_b) * 0.07 + rng.randf_range(-0.025, 0.025))
			points.append(center + Vector2.from_angle(angle) * edge)
		var outline := points.duplicate()
		outline.append(points[0])
		var satellites := []
		for dot in range(3 if not game.low_detail else 2):
			var angle := rng.randf_range(0, TAU)
			satellites.append({"position": center + Vector2.from_angle(angle) * radius * rng.randf_range(1.02, 1.34), "radius": radius * rng.randf_range(0.10, 0.20)})
		var drip := rng.randf_range(0.0, 1.0)
		ink_shapes.append({"points": points, "outline": outline, "satellites": satellites, "drip": drip,
			"highlight": center - Vector2(radius * 0.23, radius * 0.28), "highlight_radius": radius * 0.075,
			"drip_from": center + Vector2(radius * rng.randf_range(-0.45, 0.45), radius * 0.55),
			"drip_to": center + Vector2(radius * rng.randf_range(-0.45, 0.45), radius * rng.randf_range(1.15, 1.65)),
			"drip_width": rng.randf_range(5.0, 11.0)})

func draw_power(at: Vector2, kind: int, scale_factor: float = 1.0) -> void:
	atlas_item(self, [Art.SHIELD, Art.MAGNET, Art.RESCUE][kind], at, 54 * scale_factor)

func draw_finish(at: Vector2) -> void:
	object_on_surface(Art.FINISH, at, 152)
	if game.state == "finish" and not game.low_detail:
		for i in range(12):
			var phase: float = fposmod(game.total_time * 0.4 + i / 12.0, 1)
			star(at + Vector2((i - 5.5) * 25, -200 + phase * 160), 5, Color("ffda86"))

func camera_for(p: Dictionary, shown_position: Vector2 = Vector2.INF, shown_camera: float = INF) -> float:
	# Following the simulation camera directly can clip
	# a still-reachable landing during descent, before the rescue threshold.
	# Reserve room below the feet for a reachable landing and its artwork.
	# The taller first-stage jump needs additional space. This presentation
	# bound follows descent continuously without changing fall rules.
	var position: Vector2 = p.p if shown_position == Vector2.INF else shown_position
	var climb_camera: float = (p.camera if shown_camera == INF else shown_camera) - maxf(0, view_height - 600) * 0.65
	var reserve := 280.0
	if game != null and game.model != null and not game.model.endless:
		reserve = 400.0
	# Leave headroom even on an unfolded phone in landscape.
	reserve = minf(reserve, view_height - 135.0)
	return maxf(climb_camera, position.y + reserve - view_height)

func configure_terrain() -> void:
	var model = game.model
	if configured_model != model:
		flight_phase = 0.0
		launch_speed = model.jump_speed
		effect_time = 0.0
		impact_at = -100.0
		sparkles.clear()
		debris.clear()
	configured_model = model
	configured_base = model.endless_base
	animated.clear()
	for i in range(model.platforms.size()):
		var row: Dictionary = model.platforms[i]
		if row.spring or row.mud or row.sticky or row.moving or row.checkpoint or row.enemy or row.orb or row.has("trail_kind") or row.has("assist_id") or (row.has("ledge") and row.ledge.has("surface")) or i == model.course_steps:
			animated.append(i)
	ink_cache_seed = -1
	fx_seed = -2
	for i in range(row_first, row_end):
		terrain[i].visible = false
		branches[i].visible = false
		ledges[i].visible = false
	row_margin = model.branch_margin + 150.0
	row_first = 0
	row_end = 0
	while terrain.size() < model.platforms.size():
		terrain.append(Tile.new())
		branches.append(Tile.new())
		ledges.append(Tile.new())

func update_tiles(camera: float, refresh: bool) -> bool:
	var model = game.model
	var depths: PackedFloat64Array = model.row_depths
	var first := depths.bsearch(-camera - view_height - row_margin)
	var end := depths.bsearch(-camera + row_margin)
	# Placement in world space means a camera pan is a pair of translations.
	# Only revisit a static row when a boundary crosses it or its state changes.
	var clip_first := depths.bsearch(-camera - view_height - 90.0, false)
	var clip_end := depths.bsearch(-camera + 90.0)
	var dirty := refresh or clip_first != visible_first or clip_end != visible_end
	if not dirty and not moving_in_view and first == row_first and end == row_end:
		if model.branch_margin <= 0.0 or (camera > branch_min and camera < branch_max): return false
	visible_first = clip_first
	visible_end = clip_end
	for i in range(row_first, row_end):
		if i < first or i >= end:
			dirty = dirty or terrain[i].visible or branches[i].visible or ledges[i].visible
			ledges[i].visible = false
			terrain[i].visible = false
			branches[i].visible = false
	row_first = first
	row_end = end
	branch_min = -INF
	branch_max = INF
	moving_in_view = false
	for i in range(first, end):
		var plat: Dictionary = model.platforms[i]
		var tile := terrain[i]
		var remaining: int = model.remaining_jumps(index, i)
		var show_main := i >= clip_first and i < clip_end and remaining != 0
		if show_main:
			if refresh or not tile.visible:
				tile.register(plat.w, Art.platform_id(model.world, Art.platform_kind(plat, remaining)))
			if plat.moving: moving_in_view = true
			var pos := Vector2(model.platform_x(i), plat.y) + tile.offset
			dirty = dirty or tile.position != pos
			tile.position = pos
		dirty = dirty or tile.visible != show_main
		tile.visible = show_main
		var ledge := ledges[i]
		var show_ledge := false
		if plat.has("ledge") and in_view(plat.ledge.y, camera):
			if plat.ledge.get("surface") == Model.Surface.PHASE: moving_in_view = true
			show_ledge = model.ledge_active(i, model.elapsed)
			if refresh or not ledge.visible:
				ledge.register(plat.ledge.w, Art.platform_id(model.world, 1))
				ledge.position = Vector2(plat.ledge.x, plat.ledge.y) + ledge.offset
		dirty = dirty or ledge.visible != show_ledge
		ledge.visible = show_ledge
		var branch := branches[i]
		var show_branch := false
		if model.branch_exists(index, i):
			var y: float = plat.get("branch_y", plat.y)
			if in_view(y, camera):
				show_branch = true
				if refresh or not branch.visible:
					branch.register(plat.branch_w, Art.platform_id(model.world, 2 if plat.get("branch_fragile", false) else 1))
					branch.position = Vector2(plat.branch_x, y) + branch.offset
		dirty = dirty or branch.visible != show_branch
		branch.visible = show_branch
	return dirty

# Reuse the terrain batch until a side surface crosses a culling boundary.
func in_view(y: float, camera: float) -> bool:
	var enter := y - view_height - 90.0
	var leave := y + 90.0
	if camera <= enter:
		branch_max = minf(branch_max, enter)
		return false
	if camera >= leave:
		branch_min = maxf(branch_min, leave)
		return false
	branch_min = maxf(branch_min, enter)
	branch_max = minf(branch_max, leave)
	return true
