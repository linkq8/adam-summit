extends SceneTree
const Wardrobe = preload("res://scripts/wardrobe.gd")
var failures := 0
func _initialize(): call_deferred("run")
func check(ok: bool, message: String):
	if not ok: failures += 1; printerr(message)
func run():
	var holder := Node2D.new(); root.add_child(holder)
	var textures := {}
	for outfit in range(4):
		var sprite := Sprite2D.new(); holder.add_child(sprite)
		Wardrobe.style(sprite, outfit, 0)
		textures[sprite.texture.resource_path] = true
		check(Wardrobe.cell_size(sprite).y >= 400, "Detailed atlas is bundled")
		var atlas: Image = sprite.texture.get_image()
		var regions: Array[Rect2] = []
		for frame in range(9):
			Wardrobe.pose(sprite, frame)
			var r := sprite.region_rect
			check(Rect2(Vector2.ZERO, sprite.texture.get_size()).encloses(r), "Pose stays inside texture")
			for other in regions:
				check(not other.intersects(r), "Each cell owns its pixels")
			regions.append(r)
			var image := atlas.get_region(Rect2i(r))
			var shoe_found := false
			var sole := roundi(-sprite.offset.y)
			for y in range(sole - 2, mini(sole + 2, image.get_height())):
				for x in range(image.get_width()):
					if image.get_pixel(x, y).a > 0.5:
						shoe_found = true
						check(y <= sole, "Sole stays on the contact line")
						break
			check(shoe_found, "Landed feet coincide with the painted soles")
			if frame == 0:
				var crown := roundi(sole - Wardrobe.STANDING_PX[outfit])
				check(absf(Wardrobe.scale_for(sprite, 100) * (sole - crown) - 100) < 0.01, "Standing height matches in all outfits")
				check(image.get_pixel(0, 0).a < 0.02, "Transparent background")
			check((sprite.offset + Wardrobe.FOOT_ANCHORS[outfit][frame] * Wardrobe.cell_size(sprite)).length() < 0.01, "Sole midpoint registered in both axes")
			Wardrobe.face(sprite, -1)
			var anchor: Vector2 = Wardrobe.FOOT_ANCHORS[outfit][frame]
			anchor.x = 1.0 - anchor.x
			check((sprite.offset + anchor * Wardrobe.cell_size(sprite)).length() < 0.01, "Turning left preserves sole midpoint")
			Wardrobe.face(sprite, 1)
			check(sprite.region_filter_clip_enabled, "No neighboring-frame texture bleed")
		Wardrobe.style(sprite, outfit, 2)
		check(sprite.material.get_shader_parameter("pack_palette") == 2, "Backpack selection preserved")
	check(textures.size() == 4, "Four genuinely distinct outfit atlases")
	var sequence := []
	for speed in [-1000.0, -650.0, -280.0, 0.0, 280.0, 650.0]: sequence.append(Wardrobe.jump_frame(speed, 0))
	sequence.append(Wardrobe.jump_frame(-1200, 1))
	check(sequence == [1, 2, 3, 4, 5, 6, 7], "Seven distinct ordered jump phases including contact")
	holder.queue_free(); await process_frame
	print("CHARACTER_ART_TESTS: ", "PASS" if failures == 0 else "FAIL")
	quit(1 if failures else 0)
