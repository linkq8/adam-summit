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

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.demo = true
	game.tv = true
	game.mobile = false
	game.stop_audio()
	game.set_physics_process(false)
	game.unlocked = 14
	game.records = {"0": {"stars": 300}}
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
			var first := game.modal.get_node("Outfit0") as Button
			var selected := first
			for i in range(1, 4):
				selected = selected.find_valid_focus_neighbor(SIDE_RIGHT) as Button
				check(selected == game.modal.get_node("Outfit%d" % i), "Outfit order on D-pad")
			for id in range(3):
				game.modal.get_node("Bag%d" % id).pressed.emit()
				check(game.preview_pack == id and game.backpack == 0, "Preview does not overwrite saved gear")
				check(root.gui_get_focus_owner().name == "Bag%d" % id, "Bag keeps controller focus")
			selected = game.modal.get_node("Outfit3")
			game.records = {}
			selected.pressed.emit()
			var locked: Button = game.modal.get_node("WearOutfit")
			check(locked.disabled and locked.has_node("Locked") and locked.get_meta("kind") != "launch", "Disabled clothing must look locked")
			game.records = {"0": {"stars": 300}}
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
	game.solo_endless_selected = true
	game.show_lobby()
	inspect_focus()
	game.stop_audio()
	game.queue_free()
	await process_frame
	await process_frame
	print("LUNA_NAVIGATION: ", "PASS" if not failures else "FAIL")
	quit(1 if failures else 0)
