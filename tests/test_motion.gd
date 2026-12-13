extends SceneTree

const Wardrobe = preload("res://scripts/wardrobe.gd")
const Worlds = preload("res://scripts/worlds.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.demo = true
	game.stop_audio()
	game.set_physics_process(false)
	game.set_process(false)
	game.render_budget.enabled = false
	game.tv = false
	game.low_detail = false
	game.show_lobby()
	game._process(0.92)
	check(game.illustration.frame == Wardrobe.jump_frame(Wardrobe.Jump.SPORT, Wardrobe.Step.APEX), "Lobby reaches the apex pose")
	game.low_detail = true
	game.show_lobby()
	game._process(0.92)
	check(game.illustration.frame == Wardrobe.IDLE, "Reduced motion keeps the lobby at rest")
	game.low_detail = false
	for pixels in [Vector2i(375,667), Vector2i(660,1434), Vector2i(1920,1080)]:
		root.size = pixels
		game.tv = pixels.x > pixels.y
		game.player_count = 4 if game.tv else 1
		game.surprise_mode = game.tv
		game.level = 0
		game.endless_mode = false
		game.game_speed = 4 if game.tv else (0 if pixels.x == 375 else 2)
		game.start_race()
		await process_frame
		await process_frame
		var icons := 0
		var pause_button = game.hud.get_node("PauseRace")
		for child in game.hud.get_children():
			if child is TextureRect:
				check(child.size.x <= 48 and child.size.y <= 48, "Counters cannot grow to texture size")
				check(not child.get_rect().intersects(pause_button.get_rect()), "Pause control has a clear hit area")
				icons += 1
		check(icons == (12 if game.tv else 2), "Each pane owns the correct HUD icons")
		var stage = game.stages[0]
		stage.set_process(false)
		stage._process(0)
		check(stage.hero.frame == Wardrobe.IDLE, "Countdown uses the standing pose")
		game.state = "racing"
		game.clear_modal()
		var seen := {}
		var contact := Wardrobe.jump_frame(Wardrobe.Jump.SPORT, Wardrobe.Step.LAND)
		for tick in range(140):
			game._physics_process(1.0 / 60)
			stage._process(1.0 / 60)
			seen[stage.hero.frame] = true
			if stage.hero.frame == contact and game.model.players[0].hold <= 0:
				check(absf(stage.hero.position.y + stage.render_camera - stage.impact_point.y) < 0.01, "Bounce shows actual contact")
		for frame in range(2, 10):
			check(seen.has(frame), "Jump includes pose %d" % frame)
		var pose: int = stage.hero.frame
		var pos: Vector2 = stage.hero.position
		game.pause_race()
		stage._process(1.0 / 60)
		check(pos.is_equal_approx(stage.hero.position) and pose == stage.hero.frame, "Pausing preserves the interpolated pose")
		var p: Dictionary = game.model.players[0]
		var drop: Dictionary = game.model.platforms[12]
		p.p = Vector2(drop.x, drop.y - 12)
		p.v = Vector2(0, 250)
		check(stage.predicted_landing(p).y != drop.y, "A drop-through floor is not a landing target")
		p.platform_hits[12] = 1
		p.p = Vector2(drop.branch_x, drop.branch_y - 12)
		check(is_equal_approx(stage.predicted_landing(p).y, drop.branch_y), "An intact side route survives the main floor")
		game.state = "racing"
		p.squash = 0
		p.p.y = drop.branch_y - 2
		stage.flight_phase = 0
		stage._process(0)
		check(stage.hero.frame == Wardrobe.jump_frame(Wardrobe.Jump.SPORT, Wardrobe.Step.EXTEND), "High side ledge triggers early extension")
		p.p.x = 24
		stage._process(0)
		check(stage.hero.frame == Wardrobe.jump_frame(Wardrobe.Jump.SPORT, Wardrobe.Step.EXTEND), "Steering off a ledge does not repeat the tuck")
		p.face = -1.0
		p.v = Vector2(-130, -1680)
		p.squash = 1.0
		stage.impact(true)
		stage._process(0)
		check(stage.hero.transform.x.x < 0 and is_equal_approx(stage.hero.position.y, stage.impact_point.y - stage.render_camera), "Turn mirrors at the sole pivot")
		game.model.elapsed += 0.2
		p.squash = 0
		p.v.y = -1200
		stage._process(0)
		check(absf(stage.flight_phase - 1.0 / 7.0) < 0.001, "Boosted launch animates from takeoff")
		p.hold = 0.3
		p.v = Vector2.ZERO
		stage._process(0)
		check(stage.hero.frame == contact, "Trap keeps both feet grounded")
		p.p = Vector2(drop.branch_x, drop.branch_y - 12)
		p.v = Vector2(0, 250)
		p.invisible = 1.0
		check(stage.predicted_landing(p) == Vector2.INF, "The marker never gives away an invisible player")
	await check_stage_rotation(game)
	game.queue_free()
	await process_frame
	await process_frame
	print("MOTION_TESTS failures=", failures)
	quit(1 if failures else 0)

func check_stage_rotation(game) -> void:
	# Reuse the same four views and costumes across all world boundaries.
	root.size = Vector2i(1920,1080)
	game.tv = true
	game.player_count = 4
	game.game_speed = 1
	for i in 4:
		game.player_outfits[i] = i
		game.stages[i].set_process(false)
	for level in Worlds.COUNT:
		game.level = level
		game.start_race()
		game.state = "racing"
		game.clear_modal()
		await process_frame
		var expected: int = 5 if level % 2 == 0 else 13
		for i in 4:
			var p: Dictionary = game.model.players[i]
			p.p.y -= 270
			p.v.y = 0
			var stage = game.stages[i]
			stage._process(0)
			check(stage.hero.frame == expected, "Stage %d uses the same apex for player %d" % [level + 1, i + 1])
			check(stage.hero.texture.resource_path == Wardrobe.CHARACTER_PATHS[i], "Jump preserves selected outfit")
	game.tv = false
	game.player_count = 1
	game.endless_mode = true
	game.start_race()
	game.state = "racing"
	game.clear_modal()
	await process_frame
	for data in [[0,15,5], [0,16,13], [0,28,13], [16,12,13], [16,16,5]]:
		game.model.endless_base = data[0]
		game.model.players[0].highest = data[1]
		game.stages[0]._process(0)
		check(game.stages[0].hero.frame == data[2], "Endless animation follows absolute progress through row recycling")
