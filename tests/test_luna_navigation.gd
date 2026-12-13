extends SceneTree

var game
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func inspect_focus() -> void:
	var first := root.gui_get_focus_owner() as Button
	check(first != null, "Missing initial focus in " + game.state)
	if not first: return
	var visited := [first]
	var index := 0
	while index < visited.size():
		var node: Control = visited[index]
		for side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
			var other := node.find_valid_focus_neighbor(side) as Button
			if other != null and not other.disabled and not visited.has(other): visited.append(other)
		index += 1
	for b in game.modal.find_children("*", "Button", true, false):
		if not b.disabled:
			check(visited.has(b), "D-pad cannot reach " + game.state + "/" + b.name)
			check(not b.accessibility_name.is_empty(), "Unnamed control " + b.name)

func check_garment(button: Button, id: int) -> void:
	var art := button.get_node_or_null("Garment%d" % id) as TextureRect
	check(art != null and not button.has_node("Portrait"), "Clothing choices use garments")
	if not art: return
	var frame := art.texture as AtlasTexture
	check(frame != null and frame.atlas.resource_path == game.Summit.GARMENTS, "Garment has its own illustrated atlas")
	if not frame: return
	var bounds := Rect2(Vector2.ZERO, frame.atlas.get_size())
	var cell := bounds.size * 0.5
	var center := cell * Vector2(id % 2 + 0.5, id / 2 + 0.5)
	check(bounds.encloses(frame.region) and frame.region.has_point(center), "Correct jacket for " + str(id))
	check(frame.filter_clip and art.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Garment art leaves presses to the button")
	check(Rect2(Vector2.ZERO, button.size).grow(1).encloses(art.get_rect()), "Jacket fits inside the button")

func check_preview(parent: Node, id: int) -> void:
	var sprite := parent.get_node_or_null("OutfitPreview") as Sprite2D
	check(sprite != null and sprite.texture.resource_path == game.Wardrobe.PREVIEW_PATH and sprite.frame == id, "Correct standing pose for outfit %d" % id)

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.demo = true
	game.tv = true
	game.mobile = false
	game.stop_audio()
	game.set_physics_process(false)
	game.unlocked = 14
	game.records = {}
	game.layout_ui()
	game.show_lobby()
	inspect_focus()
	for count in range(1, 5):
		game.enter_play_setup(count)
		inspect_focus()
		game.show_worlds()
		await process_frame
		inspect_focus()
		game.show_play_modes()
		inspect_focus()
		var preview: TextureRect = game.modal.get_node("ModeArtwork")
		var previous := preview.texture
		game.focus_button("Mode1")
		check(previous != preview.texture, "Preview changes on focus")
		check(game.modal.get_node("Mode0").has_node("Selected") and not game.cooperative and not game.solo_endless_selected, "Preview cannot commit a mode")
		game.setup_outfits()
		inspect_focus()
		if count == 1:
			for id in range(4):
				check_garment(game.modal.get_node("Outfit%d" % id), id)
			var first := game.modal.get_node("Outfit0") as Button
			var selected := first
			for i in range(1, 4):
				selected = selected.find_valid_focus_neighbor(SIDE_RIGHT) as Button
				check(selected == game.modal.get_node("Outfit%d" % i), "Outfit order on D-pad")
			for id in range(3):
				game.modal.get_node("Bag%d" % id).pressed.emit()
				check(game.preview_pack == id and game.backpack == 0, "Preview does not overwrite saved gear")
				check(root.gui_get_focus_owner().name == "Bag%d" % id, "Bag keeps controller focus")
			game.modal.get_node("Outfit3").pressed.emit()
			check_preview(game.modal, 3)
			var wear: Button = game.modal.get_node("WearOutfit")
			check(not wear.disabled and wear.get_meta("kind") == "launch", "Wear action available with no stars")
			check(game.modal.find_child("Locked", true, false) == null, "No wardrobe padlocks on TV")
			inspect_focus()
		else:
			for i in range(count):
				check_preview(game.modal.get_node("Racer%d" % i), game.player_outfits[i])
				check_garment(game.modal.get_node("RacerChoice%d" % (i * 3)), game.player_outfits[i])
		game.menu_back()
		check(root.gui_get_focus_owner().name == "ChooseOutfit", "Clothing returns to its own setup row")
	game.solo_endless_selected = true
	game.enter_play_setup(1)
	inspect_focus()
	game.solo_endless_selected = false
	game.show_settings()
	inspect_focus()
	game.show_speed_options()
	inspect_focus()
	game.tv = false
	root.size = Vector2i(390,844)
	game.layout_ui()
	game.show_lobby()
	inspect_focus()
	check_garment(game.modal.get_node("ChooseOutfit"), game.costume)
	game.setup_outfits()
	for id in range(4):
		var button: Button = game.modal.get_node("Outfit%d" % id)
		check_garment(button, id)
		check(not button.has_node("Locked"), "Phone outfits have no padlocks")
		button.pressed.emit()
		check_preview(game.modal, id)
		check(game.preview_outfit == id, "Selected outfit updates full preview")
		check(game.modal.get_node("Outfit%d" % id).has_node("Selected"), "Selected icon stays marked")
	game.menu_back()
	game.solo_endless_selected = true
	game.show_lobby()
	inspect_focus()
	game.stop_audio()
	game.queue_free()
	await process_frame
	await process_frame
	print("LUNA_NAVIGATION: ", "PASS" if not failures else "FAIL")
	quit(1 if failures else 0)
