extends SceneTree
const Wardrobe = preload("res://scripts/wardrobe.gd")
var failures := 0

func _initialize(): call_deferred("run")

func check(ok: bool, message: String):
	if not ok:
		failures += 1
		printerr(message)

func run():
	var hero := Wardrobe.new()
	root.add_child(hero)
	var textures := {}
	for outfit in range(4):
		hero.style(outfit, 0)
		hero.pose(0)
		textures[hero.texture.resource_path] = true
		var image := hero.texture.get_image()
		check(image.get_size() == Vector2i(hero.Pose.ATLAS), "Detailed atlas is bundled")
		check(image.get_pixel(0, 0).a < 0.02, "Transparent background")
		check(hero.material == null, "Gold pack uses default rendering")
		for x in [592,915]:
			var shoe := image.get_region(Rect2i(x,1063,280,187)).get_used_rect()
			check(abs(1063 + shoe.end.y - 1 - hero.Pose.SOLE[outfit]) <= 4, "Both painted soles meet the platform")
		var before := hero.current
		var poses := {}
		for tick in 61:
			var t := tick / 60.0
			hero.flight(t, Wardrobe.jump_frame(2400 * t - 1200, 0))
			var body := hero.current
			poses[hero.pose_id] = true
			check(body.outfit == outfit, "Geometry follows outfit")
			check(absf(body.pelvis.x + 7) < 0.01, "No sideways hip swing")
			check(body.neck.is_equal_approx(body.pelvis + Vector2(5,-111).rotated(body.pitch)), "Head follows collar")
			check(absf(body.gaze) < 0.16, "Head tilt is restrained")
			check(body.front_foot.x > 0 and body.trailing_foot.x < 0 and body.front_foot.x - body.trailing_foot.x < 64, "Feet stay on their own side of the landing line")
			if tick > 0:
				check(body.neck.distance_to(before.neck) < 5, "No head snaps during flight")
				check(body.fist.distance_to(before.fist) < 28, "Arm sweeps continuously")
				var rise := body.front_foot.y - before.front_foot.y
				check(rise <= 0.01 if tick <= 25 else rise >= -0.01, "Only one knee drive")
			if tick == 30:
				check(body.front_foot.y < body.trailing_foot.y - 40 and body.fist.y < body.neck.y - 70, "One knee and one hand lead at the apex")
				check(body.gaze < 0, "Looking up during ascent")
			if tick >= 44:
				check(body.front_foot.y == 0 and body.trailing_foot.y == 0 and body.gaze > 0, "Feet ready for touchdown")
			for uv in body.uv:
				if not Rect2(0,0,1,1).has_point(uv):
					check(false, "Joint texture stays in atlas")
					break
			before = body
		check(poses.size() == 61, "A full second of distinct samples at 60 Hz")
		hero.pose(7)
		var contact := hero.current
		hero.face(-1, 110)
		check(hero.to_global(contact.front_foot + contact.trailing_foot) == Vector2.ZERO, "Reflection preserves contact")
		hero.face(1, 110)
		check(hero.transform.x.x > 0 and is_equal_approx(hero.transform.y.y * Wardrobe.HEIGHT, 110), "Standing height matches in all outfits")
		hero.pose(Wardrobe.VICTORY_FRAME)
		check(hero.current.fist.y < hero.current.neck.y, "Victory pose")
		hero.pose(7)
		check(hero.current == contact, "Repeated contact reuses geometry")
		hero.style(outfit, 2)
		check(hero.material.get_shader_parameter("pack_palette") == 2, "Backpack selection preserved")
	check(textures.size() == 4, "Four distinct outfit atlases")
	hero.queue_free()
	await process_frame
	print("CHARACTER_ART_TESTS: ", "PASS" if failures == 0 else "FAIL")
	quit(1 if failures else 0)
