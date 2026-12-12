extends SceneTree

const Wardrobe = preload("res://scripts/wardrobe.gd")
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
	check(game.illustration.get_meta("frame") == 4, "Lobby reaches the apex pose")
	game.low_detail = true
	game.show_lobby()
	game._process(0.92)
	check(game.illustration.get_meta("frame") == 0, "Reduced motion keeps the lobby at rest")
	game.low_detail = false
	for outfit in range(4):
		for frame in range(1, 7):
			var offset := Wardrobe.airborne_offset(outfit, frame, false)
			var reflected := Wardrobe.airborne_offset(outfit, frame, true)
			check(offset == Vector2(-reflected.x, reflected.y), "Airborne pivot mirrors with the sprite")
			check(absf(Wardrobe.CROWN[outfit][frame - 1].y + offset.y - Wardrobe.CROWN[outfit][5].y) < 0.1, "Apex pose preserves head height")
		check(Wardrobe.airborne_offset(outfit, 7, false) == Vector2.ZERO, "Landing is anchored at the soles")
	for pixels in [Vector2i(375,667), Vector2i(660,1434), Vector2i(1920,1080)]:
		root.size = pixels
		game.tv = pixels.x > pixels.y
		game.player_count = 4 if game.tv else 1
		game.surprise_mode = game.tv
		game.level = 0
		game.endless_mode = false
		game.game_speed = 2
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
		check(stage.old_frame == 0, "Countdown uses the standing pose")
		game.state = "racing"
		game.clear_modal()
		var seen := {}
		for tick in range(140):
			game._physics_process(1.0 / 60)
			stage._process(1.0 / 60)
			seen[stage.old_frame] = true
			if stage.old_frame == 7 and game.model.players[0].hold <= 0:
				check(absf(stage.hero.position.y + stage.render_camera - stage.impact_point.y) < 0.01, "Bounce shows actual contact")
		for frame in range(1,8):
			check(seen.has(frame), "Jump includes pose %d" % frame)
		var pos: Vector2 = stage.hero.position
		game.pause_race()
		stage._process(1.0 / 60)
		check(pos.is_equal_approx(stage.hero.position), "Pausing preserves the interpolated pose")
		var p: Dictionary = game.model.players[0]
		var drop: Dictionary = game.model.platforms[12]
		p.p = Vector2(drop.x, drop.y - 12)
		p.v = Vector2(0, 250)
		check(stage.predicted_landing(p).y != drop.y, "A drop-through floor is not a landing target")
		p.platform_hits[12] = 1
		p.p = Vector2(drop.branch_x, drop.branch_y - 12)
		check(is_equal_approx(stage.predicted_landing(p).y, drop.branch_y), "An intact side route survives the main floor")
		p.invisible = 1.0
		check(stage.predicted_landing(p) == Vector2.INF, "The marker never gives away an invisible player")
	game.queue_free()
	await process_frame
	await process_frame
	print("MOTION_TESTS failures=", failures)
	quit(1 if failures else 0)
