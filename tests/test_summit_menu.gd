extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + reason)

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.demo = true
	game.stop_audio()
	game.set_physics_process(false)
	game.set_process(false)
	game.mobile = false
	for size in [Vector2i(375, 667), Vector2i(660, 1434), Vector2i(1024, 768), Vector2i(1920, 1080)]:
		root.size = size
		game.tv = size.x == 1920
		game.state = "lobby"
		game.layout_ui()
		game.low_detail = false
		game.level = 0
		game.unlocked = 0
		for preview_level in [0, 1]:
			game.level = preview_level
			for suit in range(4):
				game.costume = suit
				game.show_lobby()
				var title: TextureRect = game.modal.get_node("AdventureTitle")
				var play: Button = game.modal.get_node("MenuAction0")
				var ledge: TextureRect = game.modal.get_node("SummitLedge")
				check(title.texture != null and title.accessibility_name == "مغامرات آدم", "Title art keeps an Arabic name")
				check(not ledge.get_rect().intersects(play.get_rect()), "Ledge clears the start button")
				check(game.summit.keys != null and game.summit.styles.size() == 2, "Only two shared button styles")
				check(game.home_stars.size() == 3, "A single trail survives a refresh")
				var rest: Vector2 = game.illustration.position
				game._process(0.92)
				check(game.illustration.position.y < rest.y and game.foot_shadow.scale.x < 1, "Shadow follows the apex")
				var sprite = game.illustration
				check(sprite.frame == (5 if preview_level == 0 else 13), "Lobby previews the selected stage jump")
				var cell: Rect2i = Rect2i(sprite.frame_coords * game.Wardrobe.CELL, game.Wardrobe.CELL)
				var used: Rect2i = sprite.texture.get_image().get_region(cell).get_used_rect()
				var visible: Rect2 = sprite.transform * Rect2(sprite.offset + Vector2(used.position), Vector2(used.size))
				check(not title.get_rect().intersects(visible), "Raised fist clears title")
				game._process(0.8)
				check(game.illustration.position.is_equal_approx(rest), "Feet return to the ledge")
				game.low_detail = true
				game._process(1.97)
				check(game.illustration.position == rest, "Reduced effects stop the demo")
				game.low_detail = false
		game.level = 0
		game.enter_play_setup(1)
		game.show_worlds()
		var selected: Button = game.modal.find_child("Stage0", true, false)
		var locked: Button = game.modal.find_child("Stage14", true, false)
		check(selected.has_node("Selected") and not selected.disabled, "Open stage has a selection marker")
		check(locked.has_node("Locked") and locked.disabled and locked.accessibility_description == "مقفلة", "Locks match stage access")
		if game.tv:
			for count in range(2, 5):
				game.enter_play_setup(count)
				game.show_players()
				var confirm: Button = game.modal.get_node("ConfirmRacers")
				for index in range(count):
					var card: Control = game.modal.get_node("Racer%d" % index)
					check(card.get_rect().end.y < confirm.position.y, "Confirmation never covers a player")
				game.show_worlds()
				var last: Button = game.modal.find_child("Stage14", true, false)
				check(not last.disabled and not last.has_node("Locked"), "Multiplayer can access all worlds")
		game.start_race()
		check(game.summit.keys == null and game.summit.sky == null and game.summit.styles.is_empty(), "Race drops the menu's texture cache")
		check(game.home_stars.is_empty() and game.foot_shadow == null and game.world_art == null, "No trail or island atlas retained")
		await process_frame
	game.queue_free()
	await process_frame
	await process_frame
	print("SUMMIT_MENU_TESTS: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
