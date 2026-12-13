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
		hero.frame = Wardrobe.IDLE
		textures[hero.texture.resource_path] = true
		var atlas := hero.texture.get_image()
		check(atlas.get_size() == Wardrobe.CELL * Vector2i(hero.hframes, hero.vframes), "Atlas matches the sprite grid")
		check(hero.material == null, "Gold pack uses default rendering")
		var drawings := {}
		for cell in range(hero.hframes * hero.vframes):
			hero.frame = cell
			var image := atlas.get_region(Rect2i(hero.frame_coords * Wardrobe.CELL, Wardrobe.CELL))
			var bounds := image.get_used_rect()
			var label := "Outfit %d drawing %d " % [outfit, cell]
			check(Rect2i(Vector2i.ZERO, Wardrobe.CELL).grow(-3).encloses(bounds), label + "has a clear gutter")
			check(bounds.size.y >= 310 and bounds.size.y <= 424, label + "keeps the character in scale")
			drawings[hash(image.get_data())] = true
			var step := (cell - 2) % Wardrobe.STRIDE
			if cell < 2 or step in [Wardrobe.Step.LOAD, Wardrobe.Step.EXTEND, Wardrobe.Step.LAND]:
				check(absf(bounds.end.y - Wardrobe.SOLES.y) <= 3, label + "soles meet the platform")
				var boots := image.get_region(Rect2i(0, bounds.end.y - 20, Wardrobe.CELL.x, 20)).get_used_rect()
				check(absf(boots.get_center().x - Wardrobe.SOLES.x) < 12, label + "shoes straddle the landing point")
		check(drawings.size() == 18, "Two distinct eight-pose sequences plus idle and victory")
		for jump in [Wardrobe.Jump.SPORT, Wardrobe.Jump.REACH]:
			var sequence := []
			for tick in 61:
				var phase := tick / 60.0
				hero.flight(jump, phase)
				if sequence.is_empty() or sequence.back() != hero.frame: sequence.append(hero.frame)
				if tick == 30:
					check(hero.frame == Wardrobe.jump_frame(jump, Wardrobe.Step.APEX), "Apex at zero vertical velocity")
				if phase >= 0.75:
					check(hero.frame == Wardrobe.jump_frame(jump, Wardrobe.Step.EXTEND), "Extend before landing")
			hero.demonstrate(jump, 1.43)
			sequence.append(hero.frame)
			check(sequence == range(2 + jump * 8, 10 + jump * 8), "Each pose appears once and in order")
		for sign_x in [-1, 1]:
			hero.face(sign_x, 110)
			check(hero.to_global(hero.offset + Wardrobe.SOLES) == Vector2.ZERO, "Turning preserves contact")
			check(signf(hero.transform.x.x) == sign_x and is_equal_approx(hero.transform.y.y * Wardrobe.HEIGHT, 110), "Standing height and facing are stable")
		hero.style(outfit, 2)
		check(hero.material.get_shader_parameter("pack_palette") == 2, "Backpack selection preserved")
	check(textures.size() == 4, "Four distinct outfit atlases")
	hero.queue_free()
	await process_frame
	print("CHARACTER_ART_TESTS: ", "PASS" if failures == 0 else "FAIL")
	quit(1 if failures else 0)
