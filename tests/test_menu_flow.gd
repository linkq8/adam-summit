extends SceneTree
var failures := 0
var game
func check(ok: bool, message: String) -> void:
	if not ok: failures += 1; printerr("FAIL: " + message)
func _initialize() -> void: call_deferred("run")
func action(name: String) -> Button:
	for node in game.modal.get_children():
		if node is Button and (node.accessibility_name == name or node.text.begins_with(name)): return node
	return null
func back() -> void:
	var e := InputEventJoypadButton.new(); e.button_index = JOY_BUTTON_B; e.pressed = true
	game.last_back_msec = -1000
	game._input(e)
func run() -> void:
	game = load("res://main.tscn").instantiate(); root.add_child(game)
	game.storage_path = "user://test-menu-flow.json"
	game.demo = true; game.set_physics_process(false); game.stop_audio()
	game.tv = true; game.mobile = false; game.slots = [0,1,2,3]; game.layout_ui(); game.show_lobby()
	check(game.modal.get_children().filter(func(n): return n is Button).size() == 4, "TV home has only four entry choices")
	check(action("لاعب واحد") != null and action("لعب جماعي") != null and action("الإعدادات") != null and action("كيف ألعب؟") != null, "TV home exposes player count, settings and help")
	action("لعب جماعي").pressed.emit()
	check(game.state == "setup" and game.player_count == 2 and game.model.elapsed == 0, "Two-player choice opens setup without starting a race")
	check(action("اللاعبون") != null and action("المرحلة") != null and action("طريقة اللعب") != null and action("ابدأ اللعب") != null, "Setup groups outfit, stage and mode before start")
	action("اللاعبون").pressed.emit()
	check(game.state == "players", "Multiplayer outfits open selected players")
	game.player_outfits[1] = 3
	back(); check(game.state == "setup" and game.player_outfits[1] == 3, "Back preserves outfits and returns to setup")
	game.unlocked = 14
	action("المرحلة").pressed.emit()
	var stage: Button = game.modal.find_child("Stage4", true, false)
	stage.pressed.emit()
	check(game.state == "setup" and game.level == 4 and game.player_count == 2, "Stage selection stays in the chosen session")
	action("طريقة اللعب").pressed.emit()
	action("سباق المفاجآت").pressed.emit()
	check(game.state == "setup" and game.surprise_mode and not game.cooperative, "Mode selection returns to setup with weapons mode selected")
	game.tutorial_seen = true
	action("ابدأ اللعب").pressed.emit()
	check(game.state == "countdown" and game.model.players.size() == 2 and game.model.surprise_mode and game.model.level == 4, "Start uses all selected settings")
	game.show_lobby(); action("كيف ألعب؟").pressed.emit(); game.finish_tutorial()
	check(game.state == "lobby", "Help returns home without starting gameplay")
	action("لاعب واحد").pressed.emit(); action("طريقة اللعب").pressed.emit(); action("صعود لا نهائي").pressed.emit()
	check(game.state == "setup" and action("المرحلة") == null, "Endless is selected inside setup and has no stage selection")
	action("ابدأ اللعب").pressed.emit()
	check(game.model.endless and game.model.players.size() == 1, "Configured endless start is solo")
	game.show_lobby(); game.mobile = true; game.tv = false; game.layout_ui(); game.show_lobby()
	check(action("لعب جماعي") == null and action("لاعب واحد") == null, "Phone skips the count prompt")
	game.enter_play_setup(4)
	check(game.player_count == 1 and game.state == "lobby", "Phone setup keeps the single integrated home")
	action("طريقة اللعب").pressed.emit()
	action("مغامرة المراحل").pressed.emit()
	check(game.state == "lobby" and action("المرحلة") != null and action("الأزياء") != null, "Adventure restores stage and wardrobe shortcuts")
	game.demo = false
	game.tutorial_seen = false
	action("العب").pressed.emit()
	check(game.state == "tutorial" and game.tutorial_starts_run, "First start retains onboarding")
	game.finish_tutorial()
	check(game.state == "countdown", "Start onboarding continues the prepared session")
	game.show_lobby()
	check(action("تابع اللعب") != null and action("ابدأ من جديد") != null, "Saved adventure prioritizes resume")
	action("تابع اللعب").pressed.emit()
	check(game.state == "racing", "One tap continues without a second pause prompt")
	game.show_lobby()
	action("المرحلة").pressed.emit()
	game.last_back_msec = -1000
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.state == "lobby" and root.gui_get_focus_owner().name == "ChooseStage", "Android Back restores the stage shortcut")
	action("طريقة اللعب").pressed.emit()
	game.modal.get_node("SetupSpeed").pressed.emit()
	back()
	check(game.state == "mode_select" and root.gui_get_focus_owner().name == "SetupSpeed", "Speed returns to mode")
	action("صعود لا نهائي").pressed.emit()
	check(game.state == "lobby" and action("المرحلة") == null and action("تابع اللعب") == null, "Endless has no stage or saved run")
	action("العب").pressed.emit()
	check(game.state == "countdown" and game.model.endless and not game.saved_game.is_empty(), "One tap starts endless without discarding adventure")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.storage_path))
	game.stop_audio(); game.queue_free(); await process_frame; await process_frame
	print("MENU_FLOW_TESTS: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
