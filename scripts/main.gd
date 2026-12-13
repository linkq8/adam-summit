extends Node2D
const Wardrobe = preload("res://scripts/wardrobe.gd")
const Model = preload("res://scripts/race_model.gd")
const Stage = preload("res://scripts/stage.gd")
const Tilt = preload("res://scripts/tilt_control.gd")
const FONT = preload("res://assets/fonts/Vazirmatn.ttf")
const DISPLAY_FONT = preload("res://assets/fonts/Lalezar.ttf")
const GamePace = preload("res://scripts/game_pace.gd")
const AdventureButton = preload("res://scripts/menu_button.gd")
const MENU_GOLD := Color("ffce56")
const MENU_CREAM := Color("f6fcf8")
const MENU_TEAL := Color("123e48")
const GameArt = preload("res://scripts/game_art.gd")
const ITEM_ART = GameArt.OBJECTS
const WORLD_ART_PATH := "res://assets/ui/world-islands-v1.png"
var world_art: Texture2D
const Summit = preload("res://scripts/summit_menu.gd")
var summit := Summit.new()
const SCENERY := ["res://assets/garden-v2.png", "res://assets/world-backgrounds.png", "res://assets/coast-forest-backgrounds.png"]
const ATMOSPHERE := [Color("98e2f3"), Color("a2bdf2"), Color("98d6f1"), Color("8addea"), Color("94adf3")]
var landscape_material := ShaderMaterial.new()
var scenery: Texture2D
const BLUE := Color("167a95")
const ORANGE := Color("cc6542")
const INK := Color("173f3e")
const Worlds = preload("res://scripts/worlds.gd")
const DIFFICULTIES := ["رحلة هادئة", "مغامرة", "تحدّي"]
var model = Model.new(true, 1)
var state := "lobby"
var resume_state := "racing"
var tv := false
var mobile := false
var player_count := 1
var level := 0
var difficulty := 0
var game_speed := 1
var pace := GamePace.new()
var speed_return := "settings"
var costume := 0
var backpack := 0
var cooperative := false
var surprise_mode := false
var endless_mode := false
var endless_best := 0
var endless_previous_players := 1
var endless_previous_remote := -1
var preview_outfit := 0
var preview_pack := 0
var guide_label: Label
var effect_labels: Array[Label] = []
var guide_panel: Panel
var easy := true
var low_detail := false
var render_budget = preload("res://scripts/render_budget.gd").new()
var tv_native_resolution := false
var tv_balanced_resolution := true
var player_outfits := [0, 1, 2, 3]
var player_packs := [0, 0, 0, 0]
var menu_axis_time := 0.0
var hud_time := 0.0
var perf_time := 0.0
var updater: Node
var sound_on := true
var music_volume := 0.5
var effects_volume := 0.7
var haptics := true
var tilt_enabled := true
var tilt_sensitivity := 1
var drag_sensitivity := 1
var tilt_inverted := false
const CONTROL_GAINS := [0.75, 1.0, 1.3]
const CONTROL_NAMES := ["هادئة", "متوازنة", "سريعة"]
var tilt_neutral := 0.0
var tilt_filtered := 0.0
var tilt_needs_calibration := true
var tutorial_seen := false
var unlocked := 0
var records: Dictionary = {}
var saved_game: Dictionary = {}
var slots := [-1, -1, -1, -1]
var remote_player := -1
var held_keys: Dictionary = {}
var touch_directions := Vector2.ZERO
var touch_ids: Dictionary = {}
var drag_id := -1
var drag_target := Model.CENTER
var countdown := 3.0
var last_count := 4
var ui: Control
var modal: Control
var hud: Control
var views: Array = []
var stages: Array = []
const RACER_COLORS := [Color("1473b8"), Color("bb3637"), Color("137150"), Color("8243af")]
var star_labels: Array[Label] = []
var cup := preload("res://scripts/world_cup.gd").new()
var personal_best := false
var race_seconds := 0.0
var record_seconds := 0.0
var modal_motion: Tween
var drift_step := -1
var height_labels: Array = []
var item_labels: Array = []
var item_icons: Array = []
var touch_item_button: Button
var item_textures: Array[AtlasTexture] = []
var progress_bars: Array = []
var clock_label: Label
var count_label: Label
var perf_label: Label
var sounds: Dictionary = {}
var music: AudioStreamPlayer
var demo := false
var smoke := false
var saved_capture := false
var total_time := 0.0
var save_timer := 0.0
var frame_times: Array[float] = []
var showing_perf := false
var canvas_size := Vector2(540, 960)
var safe_top := 20.0
var safe_bottom := 20.0
var menu_rect := Rect2()
var layout_pending := false
var layout_pixels := Vector2i.ZERO
var settings_return := "lobby"
var setup_active := false
var solo_endless_selected := false
var tutorial_starts_run := false
var illustration: Wardrobe
var help_time := 0.0
var home_stars: Array[TextureRect] = []
var foot_shadow: Panel
var storage_path := "user://journey.json"
var last_back_msec := -1000

func _ready() -> void:
	landscape_material.shader = preload("res://scripts/landscape.gdshader")
	Engine.max_fps = 60
	# Android Back must reach our state machine instead of quitting immediately.
	get_tree().quit_on_go_back = false
	Input.use_accumulated_input = false
	updater = preload("res://scripts/updater.gd").new()
	add_child(updater)
	updater.changed.connect(func(): if state == "updates": show_updates())
	for item in range(5):
		var atlas := AtlasTexture.new()
		atlas.atlas = ITEM_ART
		var cell := item + 1
		atlas.region = GameArt.OBJECT_REGIONS[cell]
		atlas.filter_clip = true
		item_textures.append(atlas)
	var args := OS.get_cmdline_user_args()
	tv = "--tv" in args or "--tv-device" in args
	mobile = OS.get_name() in ["Android", "iOS"]
	demo = "--demo" in args or "--smoke" in args
	smoke = "--smoke" in args
	if OS.has_feature("debug"):
		for marker in ["smoke.flag", "smoke-tv.flag"]:
			if FileAccess.file_exists("user://" + marker):
				DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + marker))
				demo = true
				smoke = true
				tv = marker == "smoke-tv.flag"
	if "--test" in args and DisplayServer.get_name() == "headless":
		# Automated simulations can run thousands of ticks before the audio
		# mixer gets a single buffer. Keep those runs silent from the outset.
		music_volume = 0.0
		effects_volume = 0.0
	if demo or "--test" in args or "--capture-lobby" in args:
		storage_path = "user://test-journey.json"
	else:
		load_options()
	apply_render_quality()
	# Phones use their complete tall display instead of fitting the old 9:16
	# design inside a letterboxed rectangle. TV keeps its exact 16:9 frame.
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP if tv else Window.CONTENT_SCALE_ASPECT_EXPAND
	if mobile:
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE if tv else DisplayServer.SCREEN_PORTRAIT)
	elif tv:
		get_window().size = Vector2i(1280, 720)
	player_count = 2 if tv and demo else 1
	model = Model.new(difficulty == 0, player_count, level, difficulty)
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	var theme := Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 20
	ui.theme = theme
	for i in range(4):
		var container := Control.new()
		container.clip_contents = true
		container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(container)
		var stage := Stage.new()
		stage.game = self
		stage.index = i
		container.add_child(stage)
		views.append(container)
		stages.append(stage)
	hud = Control.new()
	hud.z_index = 10
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)
	modal = Control.new()
	modal.z_index = 20
	modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(modal)
	setup_audio()
	Input.joy_connection_changed.connect(controller_changed)
	get_viewport().size_changed.connect(schedule_layout)
	layout_ui()
	show_lobby()
	if demo:
		cooperative = "--coop" in args
		surprise_mode = "--surprise" in args
		if "--level" in args:
			level = clampi(int(args[args.find("--level") + 1]), 0, Worlds.COUNT - 1)
		start_race()
	if OS.has_feature("debug") and FileAccess.file_exists("user://update-install.flag"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://update-install.flag"))
		updater.install_ready = true
		updater.install.call_deferred()
	if "--capture-lobby" in args:
		capture_lobby.call_deferred()

# Keep gameplay coordinates fixed, but rasterize at the physical display resolution.
func multiplayer_rendering() -> bool:
	return tv and player_count > 1 and state in ["countdown", "racing", "paused", "finish"]

func apply_render_quality() -> void:
	# With a 60 Hz display handling presentation, a second 60 Hz timer can
	# miss the next refresh. Retain the cap for faster or unknown panels.
	var refresh := DisplayServer.screen_get_refresh_rate() if tv and DisplayServer.get_name() != "headless" else -1.0
	var synced := tv and refresh >= 59.0 and refresh <= 60.5 and DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_ENABLED
	# Leave timing headroom on high refresh TV/desktop previews. Simulation
	# continues at the same fixed 60 Hz regardless of presentation rate.
	Engine.max_fps = 0 if synced else (72 if tv and refresh >= 90 and multiplayer_rendering() else 60)
	var multiplayer := multiplayer_rendering()
	var fixed := tv and (multiplayer or not tv_native_resolution)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if fixed else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if multiplayer:
		# Even a saved native-4K preference respects the multiplayer 60 FPS budget.
		render_budget.configure(1.5 if tv_native_resolution or tv_balanced_resolution else 1.0)
		scale = Vector2.ONE * render_budget.render_scale()
	else:
		scale = Vector2.ONE * (1.5 if tv and not tv_native_resolution and tv_balanced_resolution else 1.0)

func update_render_budget(dt: float) -> void:
	if render_budget.sample(dt, multiplayer_rendering() and state == "racing"):
		apply_render_quality()
		# No UI rebuild or allocations during a race; logical bounds stay identical.
		get_window().content_scale_size = Vector2i(canvas_size * scale.x)

func advance_adventure() -> void:
	if state != "finish": return
	if cup_active() and cup.rounds < 3:
		level = model.world * 3 + (level + 1) % 3
	else:
		level = ((model.world + 1) * 3) % Worlds.COUNT if cup_active() else (level + 1) % Worlds.COUNT
	start_race()

func schedule_layout() -> void:
	if not layout_pending:
		layout_pending = true
		layout_ui.call_deferred()

static func canvas_for_pixels(pixels: Vector2, television: bool = false) -> Vector2:
	if television:
		return Vector2(1280, 720)
	var aspect := pixels.x / maxf(pixels.y, 1.0)
	return Vector2(maxf(540.0, 800.0 * aspect), maxf(800.0, 540.0 / aspect))

func layout_ui() -> void:
	drag_id = -1
	layout_pending = false
	apply_render_quality()
	layout_pixels = get_window().size
	var pixels := Vector2(layout_pixels)
	if OS.get_name() in ["Android", "iOS"] and not tv:
		var physical_screen := Vector2(DisplayServer.screen_get_size())
		if physical_screen.x > 0 and physical_screen.y > 0:
			pixels = physical_screen
	canvas_size = canvas_for_pixels(pixels, tv)
	get_window().content_scale_size = Vector2i(canvas_size * scale.x)
	ui.size = canvas_size
	modal.size = canvas_size
	hud.size = canvas_size
	safe_top = 20
	safe_bottom = 20
	if mobile and not tv:
		var safe := DisplayServer.get_display_safe_area()
		var screen := Vector2(DisplayServer.screen_get_size())
		var ratio := canvas_size.y / maxf(screen.y, 1)
		safe_top = maxf(20, safe.position.y * ratio)
		safe_bottom = maxf(20, (screen.y - safe.end.y) * ratio)
	var available := canvas_size.y - safe_top - safe_bottom
	var width := minf(490, canvas_size.x - 36)
	menu_rect = Rect2((canvas_size.x - width) / 2, safe_top + maxf(0, (available - 820) / 2), width, minf(available, 820))
	var field_top := safe_top + (84 if tv else 72)
	# The phone hint floats above the playfield instead of reserving a blank band.
	var field_bottom := safe_bottom + (18 if tv else 12)
	for i in range(4):
		var phone_view := not tv
		var w := canvas_size.x if phone_view else ((canvas_size.x - 12 * (player_count + 1)) / player_count if player_count > 1 else minf(canvas_size.x - 24, (canvas_size.y - field_top - field_bottom) * 1.02))
		var x := 0.0 if phone_view else (12 + i * (w + 12) if player_count > 1 else (canvas_size.x - w) / 2)
		views[i].position = Vector2(x, field_top)
		views[i].size = Vector2(w, maxf(240, canvas_size.y - field_top - field_bottom))
		stages[i].scale = Vector2.ONE * w / Model.WIDTH
		stages[i].position.x = 0.0
		stages[i].view_height = views[i].size.y / stages[i].scale.y
		views[i].visible = state in ["racing", "countdown", "paused", "finish"] and i < player_count
	build_hud()
	if state == "lobby": show_lobby()
	elif state == "setup": show_play_setup()
	elif state == "mode_select": show_play_modes()
	elif state == "speed_select": show_speed_options()
	elif state == "paused": show_pause()
	elif state == "settings": show_settings()
	elif state == "controls": show_control_settings()
	elif state == "tutorial": show_tutorial(tutorial_starts_run)
	elif state == "worlds": show_worlds()
	elif state == "wardrobe": show_wardrobe()
	elif state == "players": show_players()
	elif state == "updates": show_updates()
	elif state == "finish": build_finish()
	elif state == "countdown": build_countdown()
	queue_redraw()
func box(parent: Node, rect: Rect2, fill: Color, border: Color = Color.TRANSPARENT, radius: int = 20) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position; panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(mini(radius, 16))
	if border.a > 0:
		style.set_border_width_all(2); style.border_color = border
	panel.add_theme_stylebox_override("panel", style)

	parent.add_child(panel)
	return panel

func label(parent: Node, text: String, rect: Rect2, font_size: int = 22, color: Color = INK, alignment: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var item := Label.new()
	item.text = text
	item.position = rect.position
	item.size = rect.size
	item.horizontal_alignment = alignment
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.add_theme_font_size_override("font_size", font_size)
	if font_size >= 28: item.add_theme_font_override("font", DISPLAY_FONT)
	item.add_theme_color_override("font_color", color)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)

	return item

func menu_text(parent: Node, text: String, r: Rect2, px: int, color := Summit.PAPER, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var face: Font = DISPLAY_FONT if px >= 26 else FONT
	var fs := px
	while fs > 15 and face.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 3:
		fs -= 1
	var l := label(parent, text, r, fs, color, align)
	l.add_theme_font_override("font", face)
	l.add_theme_constant_override("line_spacing", -2)
	return l

func button(parent: Node, text: String, rect: Rect2, callback: Callable, primary: bool = false, kind := "plain") -> Button:
	var b := AdventureButton.new()
	b.position = rect.position
	b.size = Vector2(rect.size.x, maxf(64 if not tv else 44, rect.size.y))
	b.text = text
	b.accessibility_name = text
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.set_meta("kind", kind)
	var empty := StyleBoxEmpty.new()
	for key in ["normal", "pressed", "hover", "disabled", "focus"]:
		b.add_theme_stylebox_override(key, empty)
	var fs := 32 if tv else 29
	var ink := Summit.PAPER
	var pad := 24
	if parent == hud or kind in ["swatch", "orbit"]:
		if parent == hud: b.remove_meta("kind")
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(100)
		s.bg_color = Summit.GOLD if primary else Color("18396c")
		if not primary:
			s.set_border_width_all(2)
			s.border_color = Color("6c9fd6")
		for key in ["normal","pressed","hover"]:
			b.add_theme_stylebox_override(key, s)
		var closed := s.duplicate() as StyleBoxFlat
		closed.bg_color = Color("10254c")
		closed.border_color = Color("34517c")
		b.add_theme_stylebox_override("disabled", closed)
		if primary: ink = Summit.INK
		pad = 5
	elif primary and kind == "plain":
		summit.launch_button(b)
		ink = Summit.INK
		pad = int(rect.size.x * 0.28)
		fs = clampi(int(b.size.y * 0.36), 24, 44)
	elif primary:
		ink = Summit.GOLD
	if kind == "row":
		b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var gutter := StyleBoxEmpty.new()
		gutter.content_margin_right = 14
		gutter.content_margin_left = 20
		for key in ["normal","pressed","hover","disabled"]: b.add_theme_stylebox_override(key, gutter)
		pad = 36
	while fs > 15 and DISPLAY_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > b.size.x - pad:
		fs -= 1
	b.add_theme_font_override("font", DISPLAY_FONT)
	b.add_theme_font_size_override("font_size", fs)
	for key in ["font_color","font_hover_color","font_focus_color","font_pressed_color","icon_normal_color","icon_focus_color","icon_hover_color","icon_pressed_color"]:
		b.add_theme_color_override(key, ink if primary or "focus" not in key else Summit.MINT)
	b.add_theme_color_override("font_disabled_color", Color("8398bc"))
	b.pressed.connect(callback)
	b.focus_entered.connect(b.queue_redraw)
	b.focus_exited.connect(b.queue_redraw)
	parent.add_child(b)
	return b

func mini_link(text: String, icon: int, r: Rect2, go: Callable) -> Button:
	var b := button(modal, text, r, go)
	b.add_theme_font_size_override("font_size", 29 if tv else 26)
	b.icon = Summit.icon_frame(icon)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.add_theme_constant_override("icon_max_width", 32)
	b.add_theme_constant_override("h_separation", 9)
	return b

func page(next: String) -> void:
	var changing := state != next
	state = next
	clear_modal()
	hud.hide()
	for view in views: view.hide()
	if changing and not low_detail:
		modal.modulate.a = 0.55
		modal_motion = modal.create_tween()
		modal_motion.tween_property(modal, "modulate:a", 1.0, 0.14)

func heading(title: String, go: Callable, r: Rect2) -> Button:
	var back := mini_link("رجوع", 8, Rect2(r.end.x - 117, r.position.y, 117, 64), go)
	back.name = "Back"
	var pad := 128.0 if r.size.x > 650 else 6.0
	var area := Rect2(r.position.x + pad, r.position.y - 2, r.size.x - pad - 128, 70)
	menu_text(modal, title, area, 50 if tv else 41, Summit.PAPER, HORIZONTAL_ALIGNMENT_CENTER if pad > 10 else HORIZONTAL_ALIGNMENT_LEFT)
	return back

func focus_button(id: String) -> void:
	var b := modal.get_node_or_null(id) as Button
	if b and not b.disabled: b.grab_focus()

func choice_row(title: String, value: String, rect: Rect2, go: Callable, id: int, selected := false) -> Button:
	var b := button(modal, "", rect, go, selected, "row")
	b.accessibility_name = title
	b.accessibility_description = value
	var right := rect.size.x - 12
	var mid := b.size.y * 0.5
	if id == -2: right -= 53
	if id >= 0:
		Summit.icon(b, id, Vector2(right - 19, mid), 36, Summit.MINT)
		right -= 50
	var title_w := minf(right * 0.49, DISPLAY_FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 31).x + 9)
	menu_text(b, title, Rect2(right - title_w, 0, title_w, b.size.y), 31, Summit.GOLD if selected else Summit.PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	menu_text(b, value, Rect2(28, 0, right - title_w - 42, b.size.y), 25, Summit.MINT if selected else Summit.MIST, HORIZONTAL_ALIGNMENT_LEFT)
	return b

func page_area() -> Rect2:
	if tv: return Rect2(85, 34, 1110, 652)
	return menu_rect

func clear_modal() -> void:
	if modal_motion and modal_motion.is_valid(): modal_motion.kill()
	modal.modulate.a = 1.0
	queue_redraw()
	if state in ["racing", "countdown", "paused", "finish"]:
		world_art = null
	illustration = null
	home_stars.clear()
	foot_shadow = null
	help_time = 0.0
	for child in modal.get_children():
		modal.remove_child(child)
		child.queue_free()

func portrait(parent: Node, row: int, at: Vector2, height: float, frame: int = 0, pack_override: int = -1) -> Wardrobe:
	var sprite := Wardrobe.new()
	sprite.style(row, pack_override if pack_override >= 0 else backpack)
	sprite.frame = frame
	sprite.position = at + Vector2(0, height / 2)
	sprite.set_meta("rest", sprite.position)
	sprite.face(1, height)
	parent.add_child(sprite)
	return sprite

func home_scene(title_rect: Rect2, feet: Vector2, height: float, width: float) -> void:
	var logo := Summit.picture(modal, Summit.TITLE, title_rect)
	logo.name = "AdventureTitle"
	logo.accessibility_name = "مغامرات آدم"
	Summit.ledge(modal, feet, width)
	var spread := height * 0.31
	foot_shadow = box(modal, Rect2(feet.x - spread / 2, feet.y - 5, spread, 11), Color("09396158"), Color.TRANSPARENT, 6)
	foot_shadow.pivot_offset = foot_shadow.size / 2
	for i in range(3):
		var center := feet + Vector2([-0.48, 0.42, 0.52][i] * height, -height * [0.64, 0.92, 0.75][i])
		var dia: float = [25.0, 42.0, 22.0][i]
		var star := trail_icon(modal, 16, center - Vector2.ONE * dia / 2, dia)
		star.pivot_offset = star.size / 2
		star.rotation = (i - 1) * 0.25
		home_stars.append(star)
	illustration = portrait(modal, costume, feet - Vector2(0, height / 2), height)
	illustration.set_meta("jump_height", minf(55.0, height * 0.12))

func play_link(title: String, rect: Rect2, icon: int, go: Callable, primary := true) -> Button:
	var b := button(modal, "", rect, go, primary)
	if not primary:
		var secondary := StyleBoxFlat.new()
		secondary.set_corner_radius_all(int(rect.size.y / 2))
		secondary.bg_color = Color("113778")
		secondary.set_border_width_all(2)
		secondary.border_color = Color("78b8e2")
		secondary.set_content_margin_all(0)
		for key in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(key, secondary)
		b.set_meta("kind", "launch")
	b.name = "MenuAction%d" % icon
	b.accessibility_name = title
	var ink := Summit.INK if primary else Summit.PAPER
	var offset := -b.size.y * 0.048 if primary else 0.0
	var mid := b.size.y * 0.5 + offset
	var px := clampi(roundi(rect.size.y * 0.365), 29, 47)
	var edge := b.size.x * 0.19
	var span := minf(b.size.x - 2 * edge, DISPLAY_FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 18)
	var t := menu_text(b, title, Rect2((b.size.x - span) * 0.5, mid - px * 0.80, span, px * 1.60), px, ink)
	t.name = "ActionTitle"
	t.clip_text = true
	t.size.y = maxf(t.get_combined_minimum_size().y, px * 1.60)
	t.position.y = mid - t.size.y / 2
	var sym := Summit.icon(b, icon, Vector2((b.size.x + span) / 2 + 36, mid), minf(43, px), ink)
	sym.name = "ActionIcon"
	b.set_meta("sign_content", Rect2(12, offset, b.size.x - 24, b.size.y))
	return b

func home_links(center: Vector2, width: float) -> void:
	var half := (width - 18) * 0.5
	mini_link("الإعدادات", 3, Rect2(center.x - width / 2, center.y, half, 64), func(): settings_return = "lobby"; show_settings())
	mini_link("كيف ألعب؟", 4, Rect2(center.x + 9, center.y, half, 64), show_tutorial)

func home_tool(text: String, icon: int, center: Vector2, go: Callable) -> Button:
	var b := button(modal, "", Rect2(center - Vector2(32,32), Vector2(64,64)), go, false, "orbit")
	b.accessibility_name = text
	Summit.icon(b, icon, Vector2(32,32), 39)
	return b

func show_lobby() -> void:
	setup_active = false
	held_keys.clear()
	drag_id = -1
	if endless_mode:
		endless_mode = false
		player_count = endless_previous_players
		remote_player = endless_previous_remote
	page("lobby")
	if not tv:
		player_count = 1
		phone_home()
		return
	var cx := 929.0
	home_scene(Rect2(cx - 241, 54, 482, 226), Vector2(374, 539), 405, 465)
	var solo := play_link("لاعب واحد", Rect2(cx - 204, 316, 408, 106), 0, func(): enter_play_setup(1))
	var group := play_link("لعب جماعي", Rect2(cx - 204, 437, 408, 92), 6, func(): enter_play_setup(2), false)
	group.accessibility_name = "لعب جماعي"
	group.accessibility_description = "من لاعبين إلى أربعة"
	solo.focus_neighbor_bottom = solo.get_path_to(group)
	group.focus_neighbor_top = group.get_path_to(solo)
	home_links(Vector2(cx, 574), 441)
	solo.grab_focus()

func phone_home() -> void:
	var w := canvas_size.x
	var h := canvas_size.y
	var space := h - safe_top - safe_bottom
	var wide := canvas_size.aspect() >= 1.11
	var cx := w * 0.734 if wide else w / 2
	var width := minf(468, w * (0.43 if wide else 0.88))
	var left := cx - width / 2
	var bottom := h - safe_bottom
	var has_save := not saved_game.is_empty() and not solo_endless_selected
	var same_run := has_save and level == int(saved_game.get("level", -1)) and difficulty == int(saved_game.get("difficulty", -1)) and game_speed == int(saved_game.get("game_speed", 1))
	var dock_y := bottom - 128 if not wide else h * 0.70
	var play_h := clampf(space * 0.111, 87, 116)
	var play_y := dock_y - play_h - (72 if has_save else 19)
	var title_w := minf(w - 182, space * 0.405)
	var title_y := safe_top + space * 0.01
	var title := Rect2(cx - title_w / 2, title_y, title_w, title_w * 0.5)
	var foot_y := minf(h * 0.633, play_y - 76)
	var height := minf(405, minf(space * 0.355, (foot_y - title.end.y - 9) * 0.855))
	var feet := Vector2(cx, foot_y)
	if wide:
		var extent := maxf(w, h * 1672.0 / 941.0)
		feet = Vector2((w - extent) * 0.32 + extent * 0.292, h * 0.729)
		height = h * 0.52
		title = Rect2(left, safe_top + 54, width, play_y - safe_top - 88)
	home_scene(title, feet, height, minf(370, height * 1.16) if not wide else height * 1.19)
	var tool_y := safe_top + 36
	home_tool("الإعدادات", 3, Vector2(55, tool_y), func(): settings_return = "lobby"; show_settings())
	home_tool("كيف ألعب؟", 4, Vector2(w - 55, tool_y), show_tutorial)
	var play := play_link("تابع اللعب" if same_run else "العب", Rect2(left + 24, play_y, width - 48, play_h), 0, continue_from_home if same_run else setup_start)
	if has_save:
		var alt := mini_link("ابدأ من جديد" if same_run else "أكمل المحفوظة", 11, Rect2(cx - 145, play_y + play_h, 290, 64), setup_start if same_run else continue_from_home)
		alt.name = "Restart" if same_run else "Resume"
	session_choices(Rect2(left, dock_y, width, 116))
	play.grab_focus()

func continue_from_home() -> void:
	restore_journey()
	if state == "paused": resume_race()

func choice_art(b: Button, label_text: String, center: Vector2) -> void:
	menu_text(b, label_text, Rect2(1, b.size.y - 45, b.size.x - 2, 40), 27 if tv else 26)
	b.accessibility_description = label_text
	match b.name:
		&"ChooseMode":
			var mode_id := (1 if solo_endless_selected else 0) if player_count == 1 else (4 if surprise_mode else 3 if cooperative else 2)
			Summit.mode_art(b, mode_id, center, 75)
		&"ChooseStage":
			island(b, level / 3, Rect2(center - Vector2(40,37), Vector2(80,74)))
		&"ChooseOutfit":
			if player_count == 1:
				Summit.garment(b, costume, center, 74)
			else:
				for i in range(2):
					Summit.garment(b, player_outfits[i], center + Vector2(i * 49 - 24, i * 7), 58)

# The launch action and three illustrated destinations are shared by touch
# and TV. A generated course has no stage to choose.
func session_choices(r: Rect2) -> void:
	var solo := player_count == 1
	var endless := solo and solo_endless_selected
	var width := r.size.x / (2 if endless else 3)
	var x := r.position.x
	var size := Vector2(width - 6, r.size.y)
	var center := Vector2(size.x / 2, (size.y - 43) / 2)
	var clothes := button(modal, "", Rect2(Vector2(x + 3, r.position.y), size), setup_outfits, false, "shortcut")
	clothes.name = "ChooseOutfit"
	clothes.accessibility_name = "الأزياء" if solo else "اللاعبون"
	choice_art(clothes, "الأزياء" if solo else "اللاعبون", center)
	x += width
	if not endless:
		var stage_choice := button(modal, "", Rect2(Vector2(x + 3, r.position.y), size), show_worlds, false, "shortcut")
		stage_choice.name = "ChooseStage"
		stage_choice.accessibility_name = "المرحلة"
		choice_art(stage_choice, Worlds.NAMES[level], center)
		x += width
	var mode := button(modal, "", Rect2(Vector2(x + 3, r.position.y), size), show_play_modes, false, "shortcut")
	mode.name = "ChooseMode"
	mode.accessibility_name = "طريقة اللعب"
	choice_art(mode, ("لا نهائي" if endless else "المغامرة") if solo else play_mode_name(), center)

func animate_trail(lift: float) -> void:
	foot_shadow.scale = Vector2.ONE * (1.0 - 0.34 * lift)
	foot_shadow.modulate.a = 1.0 - 0.58 * lift
	for i in range(home_stars.size()):
		var pulse := sin(help_time * 4.49 + i * 1.3)
		home_stars[i].scale = Vector2.ONE * (0.94 + 0.08 * pulse + 0.15 * lift)

func trail_icon(parent: Control, cell: int, pos: Vector2, size: float) -> TextureRect:
	var atlas := AtlasTexture.new()
	atlas.atlas = Stage.TRAILS
	atlas.region = Stage.trail_rect(cell)
	atlas.filter_clip = true
	var icon := TextureRect.new()
	icon.texture = atlas
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = pos
	icon.size = Vector2.ONE * size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon

func enter_play_setup(count: int) -> void:
	player_count = clampi(count, 1, 4) if tv else 1
	if remote_player >= player_count: remote_player = -1
	if player_count == 1: level = mini(level, unlocked)
	if tv and player_count == 1:
		var connected := Input.get_connected_joypads()
		remote_player = 0 if connected.is_empty() else -1
		if not connected.is_empty() and not slots[0] in connected: slots[0] = connected[0]
	setup_active = true
	state = "setup"
	layout_ui()

func return_to_play_menu() -> void:
	var previous := state
	if setup_active: show_play_setup()
	else: show_lobby()
	if previous in ["wardrobe", "players"]: focus_button("ChooseOutfit")
	elif previous == "worlds": focus_button("ChooseStage")
	elif previous == "mode_select": focus_button("ChooseMode")

func play_mode_name() -> String:
	if player_count == 1: return "صعود لا نهائي" if solo_endless_selected else "مغامرة المراحل"
	return "سباق المفاجآت" if surprise_mode else ("تعاون" if cooperative else "سباق القمّة")

func setup_start() -> void:
	if player_count == 1 and solo_endless_selected: start_endless()
	else: begin_adventure()

func setup_outfits() -> void:
	if tv and player_count > 1: show_players()
	else: show_wardrobe(true)

func preview_team(center: Vector2, height: float, count: int, outfit: int, pack: int) -> void:
	var gap := height * 0.62
	var width := minf(568, height * (1.23 + 0.58 * (count - 1)))
	Summit.ledge(modal, center, width)
	for i in range(count):
		var at := center + Vector2((i - (count - 1) * 0.5) * gap, -height / 2)
		var sprite := Wardrobe.outfit_preview(player_outfits[i] if count > 1 else outfit, player_packs[i] if count > 1 else pack, height)
		sprite.position = at + Vector2(0, height / 2)
		modal.add_child(sprite)

func show_play_setup() -> void:
	if not tv:
		show_lobby()
		return
	setup_active = true
	page("setup")
	var solo := player_count == 1
	var saved := solo and not solo_endless_selected and not saved_game.is_empty()
	var r := page_area()
	heading("لاعب واحد" if solo else "لعب جماعي", show_lobby, r)
	preview_team(Vector2(346, 487 if solo else 414), [0,345,281,240,212][player_count], player_count, costume, backpack)
	if not solo:
		for i in range(3):
			var n := i + 2
			var slot := button(modal, str(n), Rect2(136 + 78 * i, 563, 62, 62), func():
				enter_play_setup(n)
				focus_button("Team%d" % n), n == player_count, "orbit")
			slot.name = "Team%d" % n
			slot.accessibility_name = "%d لاعبين" % n
		menu_text(modal, "عدد اللاعبين", Rect2(385, 561, 180, 65), 30)
	var x := 633.0
	var width := 537.0
	session_choices(Rect2(x, 190, width, 128))
	var play := play_link("ابدأ اللعب", Rect2(x + 56, 392, width - 112, 110), 0, setup_start)
	if saved:
		mini_link("أكمل المحفوظة", 11, Rect2(x + 90, 517, width - 180, 68), restore_journey).name = "Resume"
	play.grab_focus()

func choose_play_mode(id: int) -> void:
	if player_count == 1:
		solo_endless_selected = id == 1
	else:
		cooperative = id == 1
		surprise_mode = id == 2
		save_options()
	show_play_setup()
	focus_button("ChooseMode")

func show_play_modes() -> void:
	page("mode_select")
	var r := page_area()
	heading("طريقة اللعب", return_to_play_menu, r)
	var names := ["مغامرة المراحل", "صعود لا نهائي"] if player_count == 1 else ["سباق القمّة", "تعاون", "سباق المفاجآت"]
	var descriptions := ["خمسة عوالم، في كلّ منها ثلاث مراحل", "سقوط واحد ينهي المحاولة"] if player_count == 1 else ["بطولة من ثلاث مراحل بالنقاط", "اصعدوا إلى القمّة معًا", "بطولة مع صناديق وأدوات"]
	var selected := (1 if solo_endless_selected else 0) if player_count == 1 else (2 if surprise_mode else 1 if cooperative else 0)
	var x := r.position.x + 5
	var w := 521.0 if tv else r.size.x - 10
	var start := r.position.y + (129 if tv else 117)
	var spacing := 114.0 if tv else 141.0
	var feature: TextureRect
	var summary: Label
	if tv:
		feature = Summit.mode_art(modal, selected + (2 if player_count > 1 else 0), Vector2(911,312), 308)
		feature.name = "ModeArtwork"
		summary = menu_text(modal, descriptions[selected], Rect2(643, 500, 536, 60), 28, Summit.MINT)
	for i in range(names.size()):
		var b := button(modal, "", Rect2(x, start + i * spacing, w, spacing - 6), func(): choose_play_mode(i), i == selected, "row")
		b.name = "Mode%d" % i
		b.accessibility_name = names[i]
		b.accessibility_description = descriptions[i]
		var emblem := Summit.mode_art(b, i + (2 if player_count > 1 else 0), Vector2(w - 57, b.size.y * 0.5), 87 if tv else 104)
		if tv:
			b.focus_entered.connect(func():
				feature.texture = emblem.texture
				summary.text = descriptions[i])
		menu_text(b, names[i], Rect2(58, 5 if tv else 16, w - 179, 54), 35, Summit.GOLD if i == selected else Summit.PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
		menu_text(b, descriptions[i], Rect2(46, 56 if tv else 69, w - 167, 40), 24, Summit.MIST, HORIZONTAL_ALIGNMENT_RIGHT)
		if i == selected:
			Summit.mark(b, false, 30)
			b.get_node("Selected").position = Vector2(22, b.size.y / 2 - 15)
			b.grab_focus()
	var y := r.end.y - 150 if tv else r.position.y + 425
	menu_text(modal, "الصعوبة", Rect2(x, y, w - 12, 48), 26, Summit.MIST, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in range(3):
		var choice := button(modal, DIFFICULTIES[i], Rect2(x + w / 3 * i, y + 53, w / 3 - 5, 64), func():
			difficulty = i
			easy = i == 0
			save_options()
			show_play_modes()
			focus_button("Difficulty%d" % i), difficulty == i, "tab")
		choice.name = "Difficulty%d" % i
	var speed := choice_row("السرعة", "%d٪" % roundi(GamePace.RATES[game_speed] * 100), Rect2(695, y + 31, 435, 75) if tv else Rect2(x, y + 151, w, 75), func(): speed_return = "mode_select"; show_speed_options(), 7)
	speed.name = "SetupSpeed"

func begin_adventure() -> void:
	endless_mode = false
	if remote_player >= player_count: remote_player = 0
	if tv and mobile:
		var connected := Input.get_connected_joypads()
		if player_count == 1 and connected.is_empty(): remote_player = 0
		for i in range(player_count):
			if i == remote_player: continue
			if not slots[i] in connected:
				for id in connected:
					if not slots.has(id): slots[i] = id; break
		for i in range(player_count):
			if i == remote_player: continue
			if not slots[i] in connected:
				clear_modal()

				menu_text(modal, "وصّل يد تحكم لكل لاعب\nثم الزر السفلي للانضمام", Rect2(menu_rect.position + Vector2(20, 120), Vector2(menu_rect.size.x - 40, 160)), 24)
				button(modal, "رجوع", Rect2(menu_rect.position + Vector2(30, 330), Vector2(menu_rect.size.x - 60, 64)), return_to_play_menu).grab_focus()
				return
	if not tutorial_seen and not demo:
		show_tutorial(true)
	else:
		start_race()

func start_endless() -> void:
	if not endless_mode:
		endless_previous_players = player_count
		endless_previous_remote = remote_player
	endless_mode = true
	player_count = 1
	if tv and mobile and remote_player < 0 and not slots[0] in Input.get_connected_joypads():
		remote_player = 0
	if not tutorial_seen and not demo:
		show_tutorial(true)
	else:
		start_race()

func show_tutorial(for_start: bool = false) -> void:
	tutorial_starts_run = for_start
	page("tutorial")
	var r := page_area()
	var x := 618.0 if tv else r.position.x
	var w := 560.0 if tv else r.size.x
	var width := 396.0 if tv else 230.0
	var height := 312.0 if tv else 179.0
	var feet := Vector2(340, 473) if tv else Vector2(canvas_size.x / 2, r.position.y + 289)
	Summit.ledge(modal, feet, width)
	illustration = portrait(modal, costume, feet - Vector2(0, height / 2), height)
	Summit.icon(modal, 8, feet + Vector2(width * 0.55, -height * 0.45), 48, Summit.MINT)
	Summit.icon(modal, 8, feet + Vector2(-width * 0.55, -height * 0.45), 48, Summit.MINT).flip_h = true
	menu_text(modal, "كيف ألعب؟", Rect2(x, r.position.y + (38 if tv else 3), w, 73), 48)
	var line := "حرّك العصا أو أسهم الريموت" if tv else ("أمِل الهاتف أو اسحب بإصبعك" if tilt_enabled else "اسحب بإصبعك يمينًا ويسارًا")
	var hint := "اجمع النجوم وجرّب المسارات الجانبية"
	if tv: hint = "اضغط رجوع للاستراحة"
	if endless_mode: hint = "سقوط واحد ينهي المحاولة"
	elif tv and player_count > 1 and surprise_mode and setup_active: hint = "استخدم زر الأداة الظاهر في مسارك"
	elif tv and cup_active() and setup_active: hint = "ثلاث جولات • ٥، ٣، ٢، ١ نقاط حسب المركز"
	var y := r.position.y + (155 if tv else 348)
	menu_text(modal, "يقفز آدم تلقائيًا", Rect2(x, y, w, 46), 32, Summit.GOLD)
	menu_text(modal, line + "\n" + hint, Rect2(x, y + 47, w, 83), 24, Summit.MIST)
	var tips := ["حركة أسرع", "نجوم مضاعفة", "تجنّب الشوك", "احذر البرق"]
	var cells := [0,1,2,5]
	if endless_mode:
		tips[1] = "انتبه للتحذير"
		cells[1] = 4
	for i in range(4):
		var at := Vector2(x + (1 - i % 2) * w / 2, y + (175 if tv else 139) + (i / 2) * 58)
		trail_icon(modal, cells[i], at + Vector2(w / 2 - 62, 0), 48)
		menu_text(modal, tips[i], Rect2(at, Vector2(w / 2 - 74, 48)), 21, Summit.PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	button(modal, "هيا نلعب!" if for_start else "فهمت", Rect2(x + 40, r.end.y - 104, w - 80, 97), finish_tutorial, true).grab_focus()
	play_sound("help")

func finish_tutorial() -> void:
	tutorial_seen = true
	save_options()
	if tutorial_starts_run: start_race()
	else: return_to_play_menu()

func menu_back() -> void:
	if state == "speed_select": return_from_speed_options()
	elif state == "updates": show_settings("Updates")
	elif state == "controls": show_settings("Controls")
	elif state == "paused": resume_race()
	elif state in ["racing", "countdown"]: pause_race()
	elif state in ["worlds", "wardrobe", "players", "mode_select", "tutorial", "finish"]: return_to_play_menu()
	elif state == "settings" and settings_return == "paused": state = "paused"; layout_ui()
	elif state == "lobby": get_tree().quit()
	else: show_lobby()

func handle_back() -> void:
	# Some Android remotes deliver both Escape and the native go-back callback.
	# Debounce only Back; ordinary focus/navigation keys remain immediate.
	var now := Time.get_ticks_msec()
	if now - last_back_msec < 180: return
	last_back_msec = now
	menu_back()

func score_icon(texture: Texture2D, rect: Rect2) -> TextureRect:
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture = texture
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(icon)
	icon.size = rect.size
	icon.position = rect.position
	return icon

func build_hud() -> void:
	for c in hud.get_children(): hud.remove_child(c); c.queue_free()
	star_labels.clear()
	effect_labels.clear()
	height_labels.clear()
	item_labels.clear()
	item_icons.clear()
	touch_item_button = null
	guide_panel = null
	guide_label = null
	progress_bars.clear()
	hud.visible = state in ["countdown", "racing", "paused", "finish"]
	if not hud.visible:
		perf_label = null
		return
	var split := player_count > 1 and tv
	var pause_size := 46.0 if tv else 64.0
	var pause_rect := Rect2(canvas_size.x - pause_size - 14, safe_top - (6 if split else 0), pause_size, pause_size)
	var star := GameArt.object_texture(GameArt.STAR)
	for i in range(player_count):
		var origin := Vector2(views[i].position.x, safe_top)
		var width: float = views[i].size.x
		var color: Color = RACER_COLORS[player_outfits[i] if split else costume]
		if not split:
			width = minf(366.0, canvas_size.x - pause_size - 38)
			origin.x = (canvas_size.x - width - pause_size - 10) * 0.5
			pause_rect.position.x = origin.x + width + 10
			var panel := box(hud, Rect2(origin, Vector2(width, pause_size)), Color("11314fee"))
			var style := panel.get_theme_stylebox("panel") as StyleBoxFlat
			style.set_corner_radius_all(int(pause_size * 0.5))
		var h := 40.0 if split else pause_size
		var right := width - (pause_size + 5 if split and i == player_count - 1 else 0.0)
		var center_y := h * 0.5
		var score_x := 6.0 if split else 18.0
		if model.endless:
			star_labels.append(label(hud, "ارتفاع %d" % model.endless_score, Rect2(origin, Vector2(width * 0.5, h)), 21, MENU_GOLD))
			height_labels.append(label(hud, "الأفضل %d" % endless_best, Rect2(origin + Vector2(width * 0.5, 0), Vector2(width * 0.5, h)), 18, MENU_CREAM))
		else:
			score_icon(star, Rect2(origin + Vector2(score_x, center_y - 13), Vector2(26, 26)))
			star_labels.append(label(hud, "0", Rect2(origin + Vector2(score_x + 31, 0), Vector2(44, h)), 20, MENU_GOLD, HORIZONTAL_ALIGNMENT_LEFT))
			height_labels.append(label(hud, "0%", Rect2(origin + Vector2(88, 0), Vector2(right - 102, h if split else h - 12)), 18, MENU_CREAM))
			var bar_width := width if split else width - 111.0
			var start := origin + (Vector2(0, 43) if split else Vector2(94, h - 14))
			box(hud, Rect2(start, Vector2(bar_width, 4)), Color("ffffff42"), Color.TRANSPARENT, 2)
			var fill := box(hud, Rect2(start, Vector2(1, 4)), MENU_GOLD, Color.TRANSPARENT, 2)
			fill.hide()
			progress_bars.append({"fill": fill, "width": bar_width})
		if tv:
			var status := label(hud, "", Rect2(origin + Vector2(88 if split else 0, 51), Vector2(width - 213 if split and surprise_mode else width - 88 if split else width, 27)), 15, MENU_GOLD)
			status.add_theme_color_override("font_outline_color", Color("15354b"))
			status.add_theme_constant_override("outline_size", 4)
			effect_labels.append(status)
		if player_count > 1:
			box(hud, Rect2(origin + Vector2(0, 51), Vector2(86, 26)), color, Color.TRANSPARENT, 9)
			label(hud, "اللاعب %d" % (i + 1), Rect2(origin + Vector2(0, 50), Vector2(86, 26)), 16, Color.WHITE)
			var icon := score_icon(null, Rect2(origin + Vector2(width - 123, 50), Vector2(28, 28)))
			icon.hide()
			item_icons.append(icon)
			var item := label(hud, "", Rect2(origin + Vector2(width - 89, 50), Vector2(89, 28)), 15, MENU_CREAM, HORIZONTAL_ALIGNMENT_LEFT)
			item.visible = surprise_mode
			item_labels.append(item)
	var pause_btn := button(hud, "", pause_rect, pause_race, true)
	pause_btn.name = "PauseRace"
	pause_btn.accessibility_name = "إيقاف مؤقت"
	pause_btn.focus_mode = Control.FOCUS_NONE
	for offset in [-6, 6]:
		box(pause_btn, Rect2(pause_size / 2 + offset - 3, (pause_size - 22) / 2, 6, 22), MENU_TEAL, Color.TRANSPARENT, 3)
	clock_label = label(hud, "00:00", Rect2(canvas_size.x / 2 - 40, canvas_size.y - 36, 80, 32), 17, MENU_CREAM)
	clock_label.visible = split
	perf_label = label(hud, "", Rect2(5, canvas_size.y - safe_bottom - 18 if tv else safe_top + 70, canvas_size.x * 0.43 if split else canvas_size.x - 10, 28 if tv else 30), 12, Color("fff8dd") if tv else INK)
	if tv:
		perf_label.add_theme_color_override("font_outline_color", INK)
		perf_label.add_theme_constant_override("outline_size", 2)
	perf_label.visible = showing_perf
	if not tv:
		var has_touch_action := mobile and surprise_mode and player_count > 1
		var guide_width := minf(460.0, canvas_size.x - (136 if has_touch_action else 40))
		var guide_x := (canvas_size.x - guide_width - (104 if has_touch_action else 0)) * 0.5
		var guide_rect := Rect2(guide_x, canvas_size.y - safe_bottom - 38, guide_width, 34)
		guide_panel = box(hud, guide_rect, Color("11314fe0"), Color.TRANSPARENT, 16)
		guide_label = label(hud, "", guide_rect, 16, MENU_CREAM)
		set_race_hint(race_hint())
		if has_touch_action:
			touch_item_button = button(hud, "أداة", Rect2(canvas_size.x - 106, canvas_size.y - safe_bottom - 78, 86, 76), use_touch_item, true)
			touch_item_button.add_theme_font_size_override("font_size", 17)
			touch_item_button.expand_icon = true
			touch_item_button.disabled = true
	hud_time = 0.1

func set_race_hint(text: String) -> void:
	if guide_label.text == text: return
	guide_label.text = text
	# Short instructions need only a small floating caption. Keep the maximum
	# width for multiple active timers without overlapping the touch action.
	var text_width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 16).x
	var width := minf(guide_label.size.x, text_width + 44)
	guide_panel.size.x = width
	guide_panel.position.x = guide_label.position.x + (guide_label.size.x - width) * 0.5

func race_hint() -> String:
	if model.endless: return "اصعد قدر ما تستطيع، فالسقوط ينهي المحاولة"
	if tilt_enabled and mobile: return "أمِل الهاتف أو اسحب للتحرّك"
	return "اسحب يمينًا ويسارًا للتحرّك"

func cup_active() -> bool:
	return player_count > 1 and not cooperative

func start_race() -> void:
	if state != "finish" or cup.last_stage == level or not cup_active() or cup.rounds >= 3 or cup.points.size() != player_count:
		cup.reset(player_count)
	personal_best = false
	drift_step = -1
	summit.release(); world_art = null
	if sounds.has("help"): sounds.help.stop()
	player_count = 1 if endless_mode else (clampi(player_count, 1, 4) if tv else 1)
	easy = difficulty == 0
	model = Model.new(easy, player_count, level, difficulty, endless_mode)
	model.cooperative = tv and player_count > 1 and cooperative
	model.surprise_mode = tv and player_count > 1 and surprise_mode
	pace.reset(model, game_speed)
	model.grace_seconds = 10.0 * pace.rate()
	select_music()
	state = "countdown"
	countdown = 3
	last_count = 4
	touch_directions = Vector2.ZERO
	touch_ids.clear()
	drag_id = -1
	tilt_needs_calibration = true
	tilt_filtered = 0.0
	held_keys.clear()
	for stage in stages: stage.sparkles.clear(); stage.debris.clear()
	layout_ui()
	save_journey()

func build_countdown() -> void:
	clear_modal()
	count_label = label(modal, str(maxi(1, ceili(countdown))), Rect2(canvas_size.x / 2 - 130, canvas_size.y * 0.32, 260, 180), 110, INK)

func _physics_process(dt: float) -> void:
	if state == "countdown":
		countdown -= dt
		var n := ceili(countdown)
		if n != last_count and n > 0: last_count = n; play_sound("count")
		count_label.text = str(maxi(n, 1))
		if countdown <= 0: clear_modal(); state = "racing"; play_sound("go")
	elif state == "racing":
		if pace.course != model: pace.reset(model, game_speed)
		var directions = read_directions()
		if demo:
			directions = []
			for i in range(player_count): directions.append(model.autopilot(i))
		handle_game_events(pace.advance(dt, directions))
		if model.endless and model.ended: show_endless_finish()
		elif model.complete(): show_finish()
		save_timer += dt
		if save_timer > 5: save_timer = 0; save_journey()
	hud_time += dt
	if hud.visible and state in ["countdown", "racing"] and hud_time >= 0.1:
		hud_time = 0.0
		for i in range(player_count):
			star_labels[i].text = "ارتفاع %d" % model.endless_score if model.endless else str(model.players[i].stars)
			if not model.endless:
				var progress: float = model.progress(i)
				height_labels[i].text = "%d%%" % roundi(progress * 100)
				progress_bars[i].fill.visible = progress > 0
				progress_bars[i].fill.size.x = progress_bars[i].width * progress
			if tv and i < effect_labels.size():
				var runner: Dictionary = model.players[i]
				var status := ""
				if runner.finish >= 0 and not model.cooperative: status = "وصلت"
				elif runner.feather > 0: status = "ريشة"
				elif runner.hold_kind == "storm": status = "برق!"
				elif runner.hold_kind == "puff": status = "شوك!"
				elif runner.boots > 0: status = "سرعة %d" % ceili(runner.boots / pace.rate())
				elif runner.crown > 0: status = "×٢ %d" % ceili(runner.crown / pace.rate())
				effect_labels[i].text = status
			if surprise_mode and i < item_labels.size():
				var held_item := int(model.players[i].inventory) if model.players[i].finish < 0 else -1
				item_labels[i].text = (item_prompt(i) + "  " + Model.item_name(held_item)) if held_item >= 0 else ""
				item_icons[i].visible = held_item >= 0
				if held_item >= 0: item_icons[i].texture = item_textures[held_item]
		if is_instance_valid(touch_item_button):
			var touch_item := int(model.players[0].inventory)
			touch_item_button.disabled = touch_item < 0
			touch_item_button.text = Model.item_name(touch_item) if touch_item >= 0 else "أداة"
			touch_item_button.icon = item_textures[touch_item] if touch_item >= 0 else null
		if model.cooperative:
			for i in range(player_count):
				if model.players[i].finish >= 0: height_labels[i].text = "وصلت"
		if not tv and is_instance_valid(guide_label):
			var p: Dictionary = model.players[0]
			var abilities := "ريشة  " if p.feather > 0 else ""
			if p.boots > 0: abilities += "سرعة %dث  " % ceili(p.boots / pace.rate())
			if p.crown > 0: abilities += "نجوم ×٢ %dث  " % ceili(p.crown / pace.rate())
			if p.shield > 0: abilities += "درع %dث  " % ceili(p.shield / pace.rate())
			if p.magnet > 0: abilities += "مغناطيس %dث  " % ceili(p.magnet / pace.rate())
			if p.bubble: abilities += "فقاعة إنقاذ ✓"
			if p.hold_kind == "storm": abilities = "برق! جرّب الأرضية الجانبية"
			elif p.hold_kind == "puff": abilities = "شوك! اهْبِط على الطرف الخالي"
			var hint_window: bool = model.elapsed < 4.0
			guide_label.visible = abilities != "" or hint_window
			if is_instance_valid(guide_panel): guide_panel.visible = guide_label.visible
			if guide_label.visible: set_race_hint(abilities.strip_edges() if abilities != "" else race_hint())
		var seconds := int(model.elapsed / pace.rate())
		if cup_active() and model.first_arrival >= 0:
			clock_label.text = "باقي %d ث" % maxi(0, ceili((model.first_arrival + model.grace_seconds - model.elapsed) / pace.rate()))
		else:
			clock_label.text = "%02d:%02d" % [seconds / 60, seconds % 60]

func interpolating_race() -> bool:
	return pace.selection != 1 and pace.course == model and (state == "racing" or (state == "paused" and resume_state == "racing"))

func visual_position(index: int) -> Vector2:
	return pace.position(index) if interpolating_race() else model.players[index].p

func visual_camera(index: int) -> float:
	return pace.camera(index) if interpolating_race() else model.players[index].camera

func handle_game_events(events: Array[Dictionary]) -> void:
	for event in events:
		match event.kind:
			"star":
				stages[event.player].burst(event.position)
				play_sound("star")
			"crumble": stages[event.player].crumble(event.position, event.width); play_sound("crumble")
			"crack": play_sound("crack")
			"power":
				stages[event.player].burst(event.position)
				play_sound("power")
			"battle_box":
				stages[event.player].burst(event.position)
				stages[event.player].item_effect(event.item)
				play_sound("power")
			"checkpoint": play_sound("checkpoint"); save_journey()
			"rescue": play_sound("rescue")
			"bump", "trap":
				play_sound("crack")
				if haptics and mobile and not tv: Input.vibrate_handheld(30, 0.35)
			"item_hit":
				stages[event.player].item_effect(event.item)
				play_sound("crack")
			"shield_block":
				stages[event.player].item_effect(Model.ITEM_SHIELD)
				play_sound("power")
			"item_used":
				stages[event.player].item_effect(event.item)
				play_sound("power")
			"spring":
				stages[event.player].impact(true)
				play_sound("go")
			"bounce":
				stages[event.player].impact(false)
				if event.player == 0 or event.get("surface", 0) != Model.Surface.PLAIN:
					var key := "bounce" + str(model.world)
					if sounds.has(key):
						var surface: int = event.get("surface", 0)
						sounds[key].pitch_scale = [0.84 if event.get("wood", false) else 1.0, 1.38, 1.13, 1.55][surface]
					play_sound(key)

static func pad_prompt(device_name: String) -> String:
	var pad := device_name.to_lower()
	for name in ["dualshock", "dualsense", "playstation", "ps5", "ps4", "sony"]:
		if pad.contains(name): return "×"
	for name in ["nintendo", "switch", "joy-con"]:
		if pad.contains(name): return "B"
	return "A"

func item_prompt(i: int) -> String:
	if i == remote_player: return "OK"
	return pad_prompt(Input.get_joy_name(slots[i])) if slots[i] >= 0 else "A"

func use_touch_item() -> void:
	if state != "racing" or not model.surprise_mode or player_count <= 1:
		return
	handle_game_events(model.use_item(0))
	if haptics and mobile:
		Input.vibrate_handheld(22, 0.28)

func read_directions():
	var connected := Input.get_connected_joypads()
	var result := [touch_directions.x, touch_directions.y, 0.0, 0.0]
	if mobile and not tv and tilt_enabled and drag_id == -1 and not connected.has(slots[0]):
		result[0] = read_tilt()
	if not tv and drag_id != -1:
		# Brake for the target, including the two physics ticks per input
		# sample at 200%. Do not overshoot and turn back around the finger.
		var p: Dictionary = model.players[0]
		var dx: float = drag_target - p.p.x
		var acceleration := Model.steering_acceleration(p, dx)
		var speed := Model.BOOT_SPEED if p.boots > 0 else Model.SPEED
		var brake := acceleration * GamePace.STEP * pace.rate()
		var stop_speed := sqrt(brake * brake + 2.0 * acceleration * absf(dx)) - brake
		result[0] = signf(dx) * minf(speed, stop_speed) / speed
	result[0] += float(held_keys.get(KEY_D, false)) - float(held_keys.get(KEY_A, false))
	var keyboard_player := remote_player if tv and remote_player >= 0 and remote_player < player_count else (1 if player_count > 1 else 0)
	if not (tv and mobile and player_count > 1 and remote_player < 0):
		result[keyboard_player] += float(held_keys.get(KEY_RIGHT, false)) - float(held_keys.get(KEY_LEFT, false))
	for i in range(player_count):
		if i == remote_player: continue
		if slots[i] in connected:
			var axis := Input.get_joy_axis(slots[i], JOY_AXIS_LEFT_X)
			if absf(axis) > 0.16: result[i] += signf(axis) * (absf(axis) - 0.16) / 0.84
			result[i] += float(Input.is_joy_button_pressed(slots[i], JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(slots[i], JOY_BUTTON_DPAD_LEFT))
	for i in range(4): result[i] = clampf(result[i], -1, 1)
	return Vector2(result[0], result[1]) if player_count <= 2 else result

func read_tilt() -> float:
	var sample: Vector3 = Tilt.sensor_vector(Input.get_gravity(), Input.get_accelerometer())
	if not Tilt.has_sensor(sample):
		tilt_filtered = 0.0
		return 0.0
	var lateral_angle: float = Tilt.lateral(sample)
	if tilt_needs_calibration:
		tilt_neutral = lateral_angle
		tilt_filtered = 0.0
		tilt_needs_calibration = false
	var target: float = Tilt.steering(lateral_angle, tilt_neutral, Input.get_gyroscope().z, CONTROL_GAINS[tilt_sensitivity]) * (-1.0 if tilt_inverted else 1.0)
	tilt_filtered = lerpf(tilt_filtered, target, 0.35)
	return 0.0 if absf(tilt_filtered) < 0.02 else tilt_filtered

func recenter_tilt() -> void:
	tilt_needs_calibration = true
	tilt_filtered = 0.0
	if mobile and not tv:
		read_tilt()

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and tv and state in ["racing", "countdown"] and not slots.has(event.device) and (player_count == 1 or remote_player >= 0):
		if event.button_index == JOY_BUTTON_A and event.pressed and state == "racing" and model.surprise_mode and remote_player >= 0:
			handle_game_events(model.use_item(remote_player))
			get_viewport().set_input_as_handled()
			return
		var remote_keys := {JOY_BUTTON_DPAD_LEFT: KEY_LEFT, JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT, JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN}
		if remote_keys.has(event.button_index):
			held_keys[remote_keys[event.button_index]] = event.pressed
			get_viewport().set_input_as_handled()
			return
	if event is InputEventJoypadMotion and state not in ["racing", "countdown"]:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		handle_back()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var key: int = event.keycode if event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_ESCAPE, KEY_BACK, KEY_ENTER] else (event.physical_keycode if event.physical_keycode != 0 else event.keycode)
		held_keys[key] = event.pressed
		if tv and state in ["racing", "countdown"] and key in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
			get_viewport().set_input_as_handled()
	if not tv and state == "racing":
		if event is InputEventScreenTouch:
			var on_item_button := is_instance_valid(touch_item_button) and touch_item_button.visible and Rect2(touch_item_button.position, touch_item_button.size).has_point(event.position)
			if event.pressed and drag_id == -1 and event.position.y > safe_top + 84 and not on_item_button:
				drag_id = event.index
				drag_target = model.players[0].p.x
				get_viewport().set_input_as_handled()
			elif not event.pressed and event.index == drag_id:
				drag_id = -1
				get_viewport().set_input_as_handled()
		elif event is InputEventScreenDrag and event.index == drag_id:
			move_drag(event.relative.x)
			get_viewport().set_input_as_handled()
		elif not mobile and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and drag_id == -1 and event.position.y > safe_top + 84:
				drag_id = -2
				drag_target = model.players[0].p.x
			elif not event.pressed and drag_id == -2: drag_id = -1
		elif not mobile and event is InputEventMouseMotion and drag_id == -2:
			move_drag(event.relative.x)
	if event is InputEventJoypadButton and event.pressed:
		if state not in ["racing", "countdown"] and not slots.has(event.device) and event.device in Input.get_connected_joypads() and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]:
			if player_count == 1 and remote_player == 0: remote_player = -1
			for i in range(player_count):
				if i == remote_player: continue
				if not slots[i] in Input.get_connected_joypads():
					slots[i] = event.device
					if state == "paused" or state == "players":
						if state == "paused": show_pause()
						else: show_players(i * 3 + 2)
						get_viewport().set_input_as_handled()
						return
					break
		if event.button_index == JOY_BUTTON_A and state == "racing" and model.surprise_mode:
			var item_player := slots.find(event.device)
			if item_player >= 0 and item_player < player_count:
				handle_game_events(model.use_item(item_player))
				get_viewport().set_input_as_handled()
				return
		if event.button_index == JOY_BUTTON_A and state not in ["racing", "countdown"]:
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button and not focused.disabled: focused.pressed.emit()
			get_viewport().set_input_as_handled()
			return
		if event.button_index == JOY_BUTTON_START:
			if state == "paused": resume_race()
			elif state in ["racing", "countdown"]: pause_race()
			elif state == "lobby": modal.get_node("MenuAction0").pressed.emit()
			elif state == "setup": setup_start()
			get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		var pressed_key: int = event.keycode if event.keycode in [KEY_ESCAPE, KEY_BACK, KEY_ENTER] else (event.physical_keycode if event.physical_keycode != 0 else event.keycode)
		if state == "racing" and model.surprise_mode and pressed_key in [KEY_ENTER, KEY_SPACE]:
			var item_player := remote_player if remote_player >= 0 and remote_player < player_count else 0
			handle_game_events(model.use_item(item_player))
			get_viewport().set_input_as_handled()
			return
		if pressed_key in [KEY_ESCAPE, KEY_BACK, KEY_P]:
			if pressed_key == KEY_P: menu_back()
			else: handle_back()
			get_viewport().set_input_as_handled()
		elif pressed_key == KEY_F3:
			toggle_performance()

func controller_changed(device: int, connected: bool) -> void:
	if not connected and slots.slice(0, player_count).has(device) and state in ["racing", "countdown"]:
		if slots.find(device) != remote_player: pause_race()
	if state == "lobby": show_lobby()
	elif state == "paused": show_pause()
	elif state == "setup": show_play_setup()
	elif state == "players":
		var owner := get_viewport().gui_get_focus_owner()
		var index := -1
		if owner and str(owner.name).begins_with("RacerChoice"):
			index = int(str(owner.name).trim_prefix("RacerChoice"))
		show_players(index)

func pause_race() -> void:
	if not state in ["racing", "countdown"]: return
	resume_state = state
	state = "paused"
	touch_directions = Vector2.ZERO
	touch_ids.clear()
	drag_id = -1
	held_keys.clear()
	save_journey()
	show_pause()

func centered_sheet(height: float) -> Rect2:
	var r := menu_rect
	var h := minf(r.size.y, height)
	return Rect2(r.position + Vector2(0, (r.size.y - h) * 0.5), Vector2(r.size.x, h))

func intermission(title: String, description: String, outfit: int, pack: int, victory: bool) -> Rect2:
	clear_modal()
	var r := centered_sheet(666)
	box(modal, Rect2(Vector2.ZERO, canvas_size), Color("020c28da"), Color.TRANSPARENT, 0)
	menu_text(modal, title, Rect2(r.position.x, r.position.y, r.size.x, 78), 47)
	var feet := r.position + Vector2(r.size.x / 2, 309)
	Summit.ledge(modal, feet, 251)
	illustration = portrait(modal, outfit, feet - Vector2(0, 109), 218, Wardrobe.VICTORY_FRAME if victory else 0, pack)
	menu_text(modal, description, Rect2(r.position + Vector2(0, 365), Vector2(r.size.x, 97)), 26, Summit.MINT)
	return r

func show_pause() -> void:
	var missing := false
	for i in range(player_count):
		missing = missing or (i != remote_player and slots[i] >= 0 and not slots[i] in Input.get_connected_joypads())
	var r := intermission("استراحة", "وصّل يد تحكّم واضغط الزر السفلي" if missing else ("صعود لا نهائي" if endless_mode else Worlds.title(level)), player_outfits[0] if player_count > 1 else costume, player_packs[0] if player_count > 1 else backpack, false)
	var resume := button(modal, "أكمل", Rect2(r.position + Vector2(40, 467), Vector2(r.size.x - 80, 100)), resume_race, true)
	resume.disabled = missing
	var settings := mini_link("الإعدادات", 3, Rect2(r.position + Vector2(8, 588), Vector2(225, 64)), func(): settings_return = "paused"; show_settings())
	mini_link("الرئيسية", 8, Rect2(r.position + Vector2(258, 588), Vector2(224, 64)), show_lobby)
	if missing: settings.grab_focus()
	else: resume.grab_focus()

func resume_race() -> void:
	summit.release()
	for i in range(player_count):
		if i != remote_player and slots[i] >= 0 and not slots[i] in Input.get_connected_joypads(): return
	clear_modal()
	state = resume_state
	if tilt_enabled: recenter_tilt()
	if state == "countdown": build_countdown()

func toggle_performance() -> void:
	showing_perf = not showing_perf
	frame_times.clear(); perf_time = 0.0
	if is_instance_valid(perf_label): perf_label.visible = showing_perf
	save_options()

func show_settings(keep := "") -> void:
	page("settings")
	var r := page_area()
	var done := heading("الإعدادات", func():
		if settings_return == "paused":
			state = "paused"
			layout_ui()
		else: show_lobby(), r)
	var w := 474.0 if tv else r.size.x
	var x := r.position.x + (28 if tv else 0)
	var y := r.position.y + (117 if tv else 78)
	var step := 76.0 if tv else 66.0
	menu_text(modal, "الصوت", Rect2(x, y, w - 12, 42), 25, Summit.MINT, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in range(2):
		var id := "MusicVolume" if i == 0 else "EffectsVolume"
		var vol := music_volume if i == 0 else effects_volume
		var b := choice_row("الموسيقى" if i == 0 else "المؤثرات", "%d٪" % roundi(vol * 100), Rect2(x, y + 42 + step * i, w, step), func():
			var next := 0.0 if vol > 0.95 else snappedf(vol + 0.1, 0.1)
			if i == 0: music_volume = next
			else: effects_volume = next
			apply_audio()
			save_options()
			show_settings(id), -1)
		b.name = id
		for k in range(10):
			box(b, Rect2(108 + k * 17, b.size.y / 2 - 9, 12, 18), Summit.GOLD if k < roundi(vol * 10) else Color("234270"), Color.TRANSPARENT, 3)
	if tv:
		Summit.mode_art(modal, 5, Vector2(x + 68, y + 257), 102)
		menu_text(modal, "بالريموت", Rect2(x, y + 250, w - 12, 54), 33, Summit.MINT, HORIZONTAL_ALIGNMENT_RIGHT)
		menu_text(modal, "تحرّك بالأسهم واضغط رجوع للاستراحة", Rect2(x, y + 312, w - 12, 46), 24, Summit.MIST, HORIZONTAL_ALIGNMENT_RIGHT)
		x = r.end.x - w - 28
	else: y += 193
	menu_text(modal, "اللعب والتحكّم", Rect2(x, y, w - 12, 42), 25, Summit.MINT, HORIZONTAL_ALIGNMENT_RIGHT)
	y += 42
	choice_row("الحركة والمؤثرات", "خفيفة" if low_detail else "كاملة", Rect2(x, y, w, step), func():
		low_detail = not low_detail
		save_options()
		show_settings("Effects"), -1).name = "Effects"
	if tv:
		var size_text := "تلقائية حتى " + ("1080p" if tv_native_resolution or tv_balanced_resolution else "720p") if player_count > 1 else ("دقة الشاشة" if tv_native_resolution else "1080p" if tv_balanced_resolution else "720p")
		choice_row("دقة التلفاز", size_text, Rect2(x, y + step, w, step), func():
			if player_count > 1:
				var balanced := tv_native_resolution or tv_balanced_resolution
				tv_native_resolution = false
				tv_balanced_resolution = not balanced
			elif tv_native_resolution:
				tv_native_resolution = false
				tv_balanced_resolution = false
			elif tv_balanced_resolution: tv_native_resolution = true
			else: tv_balanced_resolution = true
			save_options()
			layout_ui()
			focus_button("Quality"), -1).name = "Quality"
		choice_row("عرض FPS", "مفعّل" if showing_perf else "مغلق", Rect2(x, y + step * 2, w, step), func():
			toggle_performance()
			show_settings("PerformanceToggle"), -1).name = "PerformanceToggle"
	else:
		button(modal, "التحكم: " + ("ميلان وسحب" if tilt_enabled else "سحب فقط"), Rect2(x, y + step, w, step), show_control_settings, false, "row").name = "Controls"
		choice_row("الاهتزاز", "مفعّل" if haptics else "مغلق", Rect2(x, y + step * 2, w, step), func():
			haptics = not haptics
			save_options()
			show_settings("Haptics"), -1).name = "Haptics"
	choice_row("سرعة اللعب", GamePace.NAMES[game_speed], Rect2(x, y + step * 3, w, step), func(): speed_return = "settings"; show_speed_options(), -1).name = "SettingsSpeed"
	mini_link("تحديث اللعبة عبر GitHub", 8, Rect2(r.position.x + (47 if tv else 5), r.end.y - 97, w - 10, 64), show_updates).name = "Updates"
	if keep.is_empty(): done.grab_focus()
	else: focus_button(keep)

func show_speed_options() -> void:
	page("speed_select")
	var r := page_area()
	heading("سرعة اللعب", return_from_speed_options, r)
	var x := 685.0 if tv else r.position.x
	var w := 465.0 if tv else r.size.x
	var step := 81 if tv else 79
	var y := r.position.y + (94 if tv else 139)
	var descriptions := ["وقت أطول لاختيار الأرضية", "إيقاع المغامرة المعتاد", "حركة وقفز أسرع", "أسرع بمقدار النصف", "ضعف السرعة العادية"]
	for i in range(GamePace.RATES.size()):
		var rate := "%d٪" % roundi(GamePace.RATES[i] * 100)
		var choice := choice_row(GamePace.NAMES[i], rate, Rect2(x, y + i * step, w, step - 3), func():
			game_speed = i
			save_options()
			show_speed_options(), 7 if game_speed == i else -1, game_speed == i)
		choice.name = "GameSpeed%d" % i
		choice.accessibility_description = rate + "، " + descriptions[i]
		if i == game_speed: choice.grab_focus()
	if tv:
		preview_team(Vector2(355,393), 242, 1, costume, backpack)
		menu_text(modal, descriptions[game_speed], Rect2(98, 477, 510, 68), 30, Summit.MINT)
	else:
		menu_text(modal, descriptions[game_speed], Rect2(x, r.position.y + 85, w, 45), 23, Summit.MINT)
	menu_text(modal, "تبدأ السرعة الجديدة في الجولة القادمة\nيبقى ارتفاع القفزة ثابتًا", Rect2(x, r.end.y - 111, w, 82), 21, Summit.MIST)

func return_from_speed_options() -> void:
	if speed_return == "mode_select":
		show_play_modes()
		focus_button("SetupSpeed")
	else: show_settings("SettingsSpeed")

func reset_control_defaults() -> void:
	tilt_enabled = true
	tilt_sensitivity = 1
	drag_sensitivity = 1
	tilt_inverted = false
	recenter_tilt()
	save_options()

func show_control_settings(keep := "") -> void:
	page("controls")
	var r := menu_rect
	var back := heading("التحكّم", func(): show_settings("Controls"), r)
	var x := r.position.x
	var w := r.size.x
	var y := r.position.y + 180
	menu_text(modal, "عند لمس الشاشة تتحكّم بالسحب.\nيتوسّط الميلان عند البدء والاستئناف.", Rect2(x, y - 88, w, 74), 22, Summit.MIST)
	var items := ["طريقة التحكم", "حساسية الميلان", "حساسية السحب", "عكس الميلان"]
	var values := ["ميلان وسحب" if tilt_enabled else "سحب فقط", CONTROL_NAMES[tilt_sensitivity], CONTROL_NAMES[drag_sensitivity], "نعم" if tilt_inverted else "لا"]
	for i in range(items.size()):
		var entry := choice_row(items[i], values[i], Rect2(x, y + i * 79, w, 78), func():
			match i:
				0:
					tilt_enabled = not tilt_enabled
					recenter_tilt()
				1: tilt_sensitivity = (tilt_sensitivity + 1) % 3
				2: drag_sensitivity = (drag_sensitivity + 1) % 3
				3: tilt_inverted = not tilt_inverted
			save_options()
			show_control_settings("Sensor%d" % i), -1)
		entry.name = "Sensor%d" % i
		entry.disabled = not tilt_enabled and i in [1,3]
		if entry.disabled: entry.modulate = Color("7f8eac")
	button(modal, "استعادة التحكم الافتراضي", Rect2(x, r.end.y - 111, w, 74), func(): reset_control_defaults(); show_control_settings())
	if keep.is_empty(): back.grab_focus()
	else: focus_button(keep)

func show_finish() -> void:
	if state == "finish": return
	state = "finish"
	play_sound("win")
	if cup_active(): cup.record(model)
	if player_count == 1:
		var previous: Dictionary = records.get(str(level), {})
		var times: Dictionary = previous.get("times", {})
		var key := "%d-%d" % [model.difficulty, pace.selection]
		race_seconds = maxf(0.0, model.players[0].finish / pace.rate())
		record_seconds = float(times.get(key, INF))
		personal_best = race_seconds > 0 and race_seconds < record_seconds
		if personal_best:
			record_seconds = race_seconds
			times[key] = record_seconds
		previous.times = times
		previous.stars = maxi(int(previous.get("stars", 0)), model.players[0].stars)
		records[str(level)] = previous
	if not demo:
		if player_count == 1:
			unlocked = maxi(unlocked, mini(Worlds.COUNT - 1, level + 1))
			saved_game.clear()
		save_options()
	build_finish()
	print("RACE_FINISHED players=%d level=%d time=%.3f" % [player_count, level, model.elapsed])

func show_endless_finish() -> void:
	state = "finish"
	personal_best = model.endless_score > endless_best
	endless_best = maxi(endless_best, model.endless_score)
	if not demo: save_options()
	play_sound("rescue")
	build_finish()

func finish_buttons(r: Rect2, title: String, go: Callable) -> void:
	button(modal, title, Rect2(r.position + Vector2(28, 466), Vector2(r.size.x - 56, 106)), go, true).grab_focus()
	var w := r.size.x * 0.5
	button(modal, "الرئيسية", Rect2(r.position + Vector2(w if not model.endless else w * 0.5, 586), Vector2(w - 12, 64)), show_lobby)
	if not model.endless:
		button(modal, "إعادة المرحلة", Rect2(r.position + Vector2(12, 586), Vector2(w - 12, 64)), start_race).name = "RetryStage"

func build_endless_finish() -> void:
	var r := intermission("رقم قياسي جديد!" if personal_best else "انتهت المحاولة", "ارتفاعك %d\nأفضل ارتفاع %d" % [model.endless_score, endless_best], costume, backpack, false)
	finish_buttons(r, "حاول مجددًا", start_race)

func build_finish() -> void:
	if model.endless:
		build_endless_finish()
		return
	if cup_active():
		build_podium()
		return
	var title := "نجحنا معًا!" if model.cooperative else ("عالم مكتمل!" if level % 3 == 2 else "وصلنا إلى القمّة!")
	if personal_best: title = "رقم قياسي جديد!"
	var detail := "النجوم %d    •    %.2f ثانية" % [model.players[0].stars, race_seconds]
	if not personal_best: detail += "\nأفضل وقت %.2f ثانية" % record_seconds
	if model.cooperative: detail = "تعاون رائع!\n%.2f ثانية" % (model.elapsed / pace.rate())
	var r := intermission(title, detail, player_outfits[0] if model.cooperative else costume, player_packs[0] if model.cooperative else backpack, true)
	var next := "العالم التالي" if level % 3 == 2 else "المرحلة التالية"
	finish_buttons(r, "رحلة جديدة" if level == Worlds.COUNT - 1 else next, advance_adventure)
	if not low_detail: celebrate()

func replay_world() -> void:
	if state != "finish": return
	level = model.world * 3
	cup.reset(player_count)
	start_race()

func build_podium() -> void:
	clear_modal()
	var final := cup.rounds == 3
	hud.hide()
	for view in views: view.hide()
	var sky := Summit.picture(modal, Summit.MAP, Rect2(Vector2.ZERO, canvas_size))
	sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	menu_text(modal, "بطولة " + Worlds.WORLDS[model.world], Rect2(130, 25, 1020, 74), 56, Summit.GOLD)
	var subtitle := "الترتيب بعد الجولة %d من ٣" % cup.rounds
	if final: subtitle = "أبطال العالم" if cup.places.count(1) > 1 else "بطل العالم • اللاعب %d" % (cup.order[0] + 1)
	menu_text(modal, subtitle, Rect2(190, 101, 900, 48), 31, Summit.MINT)
	var layout: Array = [0,1] if player_count == 2 else ([1,0,2] if player_count == 3 else [1,0,2,3])
	for col in player_count:
		var id: int = cup.order[layout[col]]
		var place: int = cup.places[id]
		var x := 640.0 + (col - (player_count - 1) * 0.5) * 265.0
		var feet := Vector2(x, 333 + 25 * (place - 1))
		var column := Control.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		modal.add_child(column)
		var color: Color = [Summit.GOLD, Color("ccedff"), Color("ffae79"), Summit.MINT][place - 1]
		var h := 172 if place == 1 else 147
		show_outfit(column, feet, h, 229, player_outfits[id], player_packs[id])
		var medallion := box(column, Rect2(x + 48, feet.y - h + 4, 42, 42), color, Color("fffbda"), 16)
		menu_text(medallion, str(place), Rect2(0, -2, 42, 42), 29, Summit.INK)
		menu_text(column, "اللاعب %d" % (id + 1), Rect2(x - 123, feet.y + 45, 246, 50), 31, color)
		menu_text(column, "%d نقطة   (\u200e+%d\u200e)" % [cup.points[id], cup.earned[id]], Rect2(x - 123, feet.y + 92, 246, 41), 26)
		var racer: Dictionary = model.players[id]
		var result := "%.2f ث" % (racer.finish / pace.rate()) if racer.finish >= 0 else "%d%%" % roundi(model.progress(id) * 100)
		menu_text(column, result, Rect2(x - 112, feet.y + 132, 224, 32), 21, Summit.MIST)
		if not low_detail:
			column.position.y = 38
			column.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(column, "position:y", 0.0, 0.46).set_delay(0.075 * place)
	var next := "الجولة التالية" if not final else ("رحلة جديدة" if model.world == 4 else "العالم التالي")
	button(modal, next, Rect2(422, 580, 436, 97), advance_adventure, true).grab_focus()
	button(modal, "الرئيسية", Rect2(910, 602, 236, 60), show_lobby)
	button(modal, "إعادة البطولة", Rect2(137, 602, 241, 60), replay_world).name = "ReplayCup"
	if not low_detail: celebrate()

func celebrate() -> void:
	for n in 16:
		var x := canvas_size.x * (0.055 + 0.89 * n / 15)
		var star := trail_icon(modal, 16, Vector2(x, -36), 16 + n % 4 * 5)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tween := star.create_tween().set_parallel()
		tween.tween_property(star, "position", Vector2(x + sin(n * 4) * 45, canvas_size.y * 0.74), 1.25).set_delay((n * 7 % 16) * 0.04)
		tween.tween_property(star, "rotation", 4.0, 1.85)
		tween.tween_property(star, "modulate:a", 0.0, 0.65).set_delay(0.74)
		tween.chain().tween_callback(star.queue_free)

func save_journey() -> void:
	if player_count == 1 and not endless_mode and state in ["racing", "paused", "countdown"] and not demo:
		saved_game = model.snapshot()
		saved_game["game_speed"] = pace.selection
		save_options()

func restore_journey() -> void:
	endless_mode = false
	var restored = Model.restore(saved_game)
	if restored == null: saved_game.clear(); show_lobby(); return
	player_count = 1
	model = restored
	pace.reset(model, GamePace.valid_selection(int(saved_game.get("game_speed", 1))))
	level = model.level
	difficulty = model.difficulty
	select_music()
	easy = difficulty == 0
	state = "paused"
	resume_state = "racing"
	layout_ui()

func load_options() -> void:
	if not FileAccess.file_exists(storage_path): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(storage_path))
	if not data is Dictionary: return
	difficulty = clampi(int(data.get("difficulty", 0)), 0, 2)
	game_speed = GamePace.valid_selection(int(data.get("game_speed", 1)))
	costume = clampi(int(data.get("costume", 0)), 0, 3)
	backpack = clampi(int(data.get("backpack", 0)), 0, 2)
	cooperative = bool(data.get("cooperative", false))
	surprise_mode = bool(data.get("surprise_mode", false))
	if surprise_mode: cooperative = false
	unlocked = clampi(int(data.get("unlocked", 0)), 0, Worlds.COUNT - 1)
	showing_perf = bool(data.get("showing_perf", false))
	low_detail = bool(data.get("low_detail", false))
	tv_native_resolution = bool(data.get("tv_native_resolution", false))
	tv_balanced_resolution = bool(data.get("tv_balanced_resolution", true))
	remote_player = clampi(int(data.get("remote_player", -1)), -1, 3)
	for key in ["player_outfits", "player_packs"]:
		var values = data.get(key, [])
		if values is Array and values.size() in [2, 4]:
			for i in range(values.size()): get(key)[i] = clampi(int(values[i]), 0, 3 if key == "player_outfits" else 2)
	music_volume = clampf(float(data.get("music", 0.5)), 0, 1)
	effects_volume = clampf(float(data.get("effects", 0.7)), 0, 1)
	haptics = bool(data.get("haptics", true))
	tilt_enabled = bool(data.get("tilt_enabled", true))
	tilt_sensitivity = clampi(int(data.get("tilt_sensitivity", 1)), 0, 2)
	drag_sensitivity = clampi(int(data.get("drag_sensitivity", 1)), 0, 2)
	tilt_inverted = bool(data.get("tilt_inverted", false))
	tilt_needs_calibration = true
	tutorial_seen = bool(data.get("tutorial", false)) and int(data.get("controls_version", 0)) == 1
	if data.get("saved") is Dictionary:
		saved_game = data.saved
		if not tv: level = clampi(int(saved_game.get("level", 0)), 0, unlocked)
	if data.get("records") is Dictionary: records = data.records
	endless_best = maxi(0, int(data.get("endless_best", 0)))

func save_options() -> void:
	if demo: return
	var data := {"version": 3, "controls_version": 1, "game_speed": game_speed, "difficulty": difficulty, "costume": costume, "backpack": backpack, "cooperative": cooperative, "surprise_mode": surprise_mode, "endless_best": endless_best, "unlocked": unlocked, "showing_perf": showing_perf, "low_detail": low_detail, "tv_native_resolution": tv_native_resolution, "tv_balanced_resolution": tv_balanced_resolution, "player_outfits": player_outfits, "player_packs": player_packs, "remote_player": remote_player, "music": music_volume, "effects": effects_volume, "haptics": haptics, "tilt_enabled": tilt_enabled, "tilt_sensitivity": tilt_sensitivity, "drag_sensitivity": drag_sensitivity, "tilt_inverted": tilt_inverted, "tutorial": tutorial_seen, "saved": saved_game, "records": records}
	var file := FileAccess.open(storage_path + ".tmp", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		file.close()
		DirAccess.rename_absolute(ProjectSettings.globalize_path(storage_path + ".tmp"), ProjectSettings.globalize_path(storage_path))

func setup_audio() -> void:
	for key in ["bounce", "bounce0", "bounce1", "bounce2", "bounce3", "bounce4", "crack", "crumble", "power", "star", "count", "go", "checkpoint", "rescue", "win", "help"]:
		var player := AudioStreamPlayer.new()
		player.stream = load("res://assets/audio/" + key + ".wav")
		add_child(player)
		sounds[key] = player
	music = AudioStreamPlayer.new()
	music.stream = load("res://assets/audio/garden.wav")
	add_child(music)
	music.finished.connect(func(): if music_volume > 0: music.play())
	apply_audio()

func apply_audio() -> void:
	music.volume_db = linear_to_db(maxf(0.001, music_volume)) - 18
	if music_volume == 0: music.stop()
	elif not music.playing: music.play()
	for key in sounds:
		sounds[key].volume_db = linear_to_db(maxf(0.001, effects_volume)) + (-14 if key.begins_with("bounce") else (-1 if key == "help" else -6))

func play_sound(key: String) -> void:
	if sound_on and effects_volume > 0 and sounds.has(key): sounds[key].play()

func stop_audio() -> void:
	if is_instance_valid(music): music.stop()
	for player in sounds.values(): player.stop()

func _exit_tree() -> void:
	stop_audio()

func _notification(what: int) -> void:
	if demo or not is_instance_valid(ui): return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		held_keys.clear()
		touch_directions = Vector2.ZERO
		touch_ids.clear()
		drag_id = -1
		if state in ["racing", "countdown"]: pause_race()
		stop_audio()
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_instance_valid(music): apply_audio()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST: handle_back()

func _process(dt: float) -> void:
	update_render_budget(dt)
	menu_axis_time = maxf(0, menu_axis_time - dt)
	if state not in ["racing", "countdown"] and menu_axis_time <= 0:
		for device in Input.get_connected_joypads():
			var axis := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
			if axis.length() > 0.55:
				var action := ("ui_right" if axis.x > 0 else "ui_left") if absf(axis.x) > absf(axis.y) else ("ui_down" if axis.y > 0 else "ui_up")
				var nav := InputEventAction.new(); nav.action = action; nav.pressed = true
				Input.parse_input_event(nav)
				var release := InputEventAction.new(); release.action = action; release.pressed = false
				Input.parse_input_event(release)
				menu_axis_time = 0.22
				break
	# Fixed-resolution TV viewports do not always signal a physical rotation.
	if get_window().size != layout_pixels: schedule_layout()
	total_time += dt
	if state == "racing" and not low_detail:
		var altitude: float = -model.players[0].camera
		if player_count > 1:
			for i in range(1, player_count): altitude = maxf(altitude, -model.players[i].camera)
		var step := clampi(int(altitude / 115.0), 0, 70)
		if drift_step != step:
			drift_step = step
			landscape_material.set_shader_parameter("drift", step / 70.0)
	if is_instance_valid(illustration) and not low_detail:
		help_time += dt
		if state in ["lobby", "tutorial"]:
			var phase := fmod(help_time, 3.6 if state == "lobby" else 2.0)
			var jump := Wardrobe.jump_for_stage(level, 0 if endless_mode or (player_count == 1 and solo_endless_selected) else -1)
			var lift := illustration.demonstrate(jump, phase)
			var rest: Vector2 = illustration.get_meta("rest")
			var arc := lift * float(illustration.get_meta("jump_height", 27.0))
			if foot_shadow != null: animate_trail(lift)
			illustration.position = rest - Vector2(0, arc)
	if showing_perf or smoke:
		frame_times.append(dt * 1000)
		if frame_times.size() > 180: frame_times.pop_front()
	perf_time += dt
	if (showing_perf or smoke) and perf_time >= 0.5 and is_instance_valid(perf_label):
		perf_time = 0.0
		var sorted := frame_times.duplicate()
		sorted.sort()
		perf_label.text = "%d FPS • p95 %.1f ms • %.0f MB%s" % [Engine.get_frames_per_second(), sorted[int((sorted.size() - 1) * 0.95)], OS.get_static_memory_usage() / 1048576.0, " • %dp" % roundi(720 * scale.x) if multiplayer_rendering() else ""]
	if smoke and not saved_capture and model.elapsed > 7:
		saved_capture = true
		capture("gameplay-tv.png" if tv else "gameplay-phone.png")
	if smoke and state == "finish":
		smoke = false
		await capture("finish-tv.png" if tv else "finish-phone.png")
		print("SMOKE_OK " + perf_label.text)
		stop_audio()
		await get_tree().create_timer(0.2).timeout
		get_tree().quit()
	if smoke and total_time > 100: push_error("Smoke timeout"); get_tree().quit(1)

func capture(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var path := ("res://builds/" if OS.has_feature("editor") else "user://") + filename
	get_viewport().get_texture().get_image().save_png(path)

func capture_lobby() -> void:
	await get_tree().create_timer(1).timeout
	await capture("lobby-tv.png" if tv else "lobby-phone.png")
	stop_audio()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()

func _draw() -> void:
	if state in ["lobby", "setup", "players", "worlds", "wardrobe", "mode_select", "speed_select", "settings", "controls", "updates", "tutorial"]:
		material = null
		scenery = null
		summit.background(self, canvas_size, state)
		return
	summit.release()
	# Paint once, in the cached parent canvas. Lanes share a single texture
	# and each crops its own view without a second full-screen image below it.
	var world: int = model.world
	var split := multiplayer_rendering()
	landscape_material.set_shader_parameter("drift", maxf(drift_step, 0) / 70.0 if not low_detail else 0.0)
	landscape_material.set_shader_parameter("haze", 0.34 if split else 0.14)
	landscape_material.set_shader_parameter("detail_lod", 1.6 if split else 1.35)
	material = landscape_material
	scenery = load(SCENERY[(world + 1) / 2])
	var source := Rect2(Vector2.ZERO, scenery.get_size())
	if world > 0:
		source.size.x *= 0.5
		if world % 2 == 0: source.position.x = source.size.x
	# Inset the atlas at the coarsest sampled mip to avoid the next world bleeding in.
	source = source.grow(-6.0)
	if split:
		# Draw just the rails and header/footer around the opaque lane art.
		var rail := Color("112f4b")
		var lane: Rect2 = views[0].get_rect()
		draw_rect(Rect2(0, 0, canvas_size.x, lane.position.y), rail)
		draw_rect(Rect2(0, lane.end.y, canvas_size.x, canvas_size.y - lane.end.y), rail)
		draw_rect(Rect2(0, lane.position.y, lane.position.x, lane.size.y), rail)
		# Crop adjacent windows from one panorama, instead of repeating the same
		# tree or castle across every racer's lane. The separators stay opaque.
		var panorama := landscape_crop(Vector2(canvas_size.x, lane.size.y), source, world)
		for i in range(player_count):
			lane = views[i].get_rect()
			draw_rect(Rect2(lane.end.x, lane.position.y, 12, lane.size.y), rail)
			var slice := panorama
			slice.position.x += panorama.size.x * lane.position.x / canvas_size.x
			slice.size.x *= lane.size.x / canvas_size.x
			draw_texture_rect_region(scenery, lane, slice, ATMOSPHERE[world])
	else:
		var crop := landscape_crop(canvas_size, source, world)
		draw_texture_rect_region(scenery, Rect2(Vector2.ZERO, canvas_size), crop, ATMOSPHERE[world])

func landscape_crop(area: Vector2, source: Rect2, world: int) -> Rect2:
	var extent := area / maxf(area.x / source.size.x, area.y / source.size.y)
	if area.x > area.y:
		var align_y: float = [0.57, 0.44, 0.51, 0.57, 0.49][world]
		return Rect2(source.position + (source.size - extent) * Vector2(0.5, align_y), extent)
	var align_x: float = [0.48, 0.18, 0.84, 0.22, 0.5][world]
	extent *= 0.93
	var origin := source.position + (source.size - extent) * Vector2(align_x, 0.15)
	return Rect2(origin, extent)

func move_drag(dx: float) -> void:
	drag_target = clampf(drag_target + dx * CONTROL_GAINS[drag_sensitivity] / maxf(0.01, stages[0].scale.x), 24, Model.WIDTH - 24)

func show_worlds() -> void:
	page("worlds")
	var r := page_area()
	if not tv:
		var span := minf(canvas_size.y - safe_top - safe_bottom, 943)
		r.position.y -= (span - r.size.y) / 2
		r.size.y = span
	var back := heading("عوالم آدم", return_to_play_menu, r)
	var content: Control = modal
	var step := 155.0
	var width := r.size.x - 20
	var top := 0.0
	if tv:
		step = 224.0
		top = 188
		for i in range(4):
			var a := Vector2(192 + i * step, top + (93 if i % 2 == 0 else 0))
			Summit.course_line(modal, a, a + Vector2(step, -93 if i % 2 == 0 else 93), 35)
	else:
		var scroll := ScrollContainer.new()
		scroll.name = "WorldScroll"
		scroll.position = r.position + Vector2(3, 95)
		scroll.size = Vector2(r.size.x - 6, r.size.y - 162)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		scroll.follow_focus = true
		modal.add_child(scroll)
		content = Control.new()
		content.custom_minimum_size = Vector2(width, step * 5 + 2)
		scroll.add_child(content)
		for i in range(4):
			var a := Vector2(95 if i % 2 == 0 else width - 95, step * i + 77)
			Summit.course_line(content, a, Vector2(width - a.x, a.y + step), 0)
		scroll.set_deferred("scroll_vertical", maxi(0, (level / 3) * int(step) - 82))
	var controls: Array[Button] = []
	for i in range(5):
		var y := top + (93 if i % 2 == 0 else 0) if tv else i * step
		var center: float = 192.0 + i * step if tv else (width - 134 if i % 2 == 0 else 134)
		var pos := Vector2(center - 106, y - 80) if tv else Vector2(8 if i % 2 == 0 else width - 166, y + 2)
		var hub := island(content, i, Rect2(pos, Vector2(212, 241) if tv else Vector2(158, 151)))
		hub.name = "World%d" % i
		if i * 3 > unlocked and (not tv or player_count == 1): hub.modulate = Color("b0bbd7")
		menu_text(content, Worlds.WORLDS[i], Rect2(center - 110, y + (163 if tv else 3), 220, 47), 32, Summit.GOLD if level / 3 == i else Summit.PAPER)
		var d := 59.0 if tv else 66.0
		for j in range(3):
			var at := Vector2(center + (j - 1) * (d + 11) - d / 2, y + (223 if tv else 55))
			controls.append(chapter_button(content, i * 3 + j, Rect2(at, Vector2.ONE * d)))
	# A continuous D-pad path across staggered TV islands, vertical hops on touch.
	for i in range(controls.size()):
		var b := controls[i]
		if i > 0: b.focus_neighbor_left = b.get_path_to(controls[i - 1])
		if i < 14: b.focus_neighbor_right = b.get_path_to(controls[i + 1])
		if not tv:
			if i >= 3: b.focus_neighbor_top = b.get_path_to(controls[i - 3])
			if i < 12: b.focus_neighbor_bottom = b.get_path_to(controls[i + 3])
	var line := Rect2(r.position.x, r.end.y - 58, r.size.x, 54)
	var caption := menu_text(modal, Worlds.title(level), line, 28, Summit.MINT)
	for i in range(15):
		controls[i].focus_entered.connect(func(): caption.text = Worlds.title(i))
	if controls[level].disabled: back.grab_focus()
	else: controls[level].grab_focus()

func chapter_button(parent: Control, id: int, rect: Rect2) -> Button:
	var choice := button(parent, str(id % 3 + 1), rect, func(): level = id; return_to_play_menu(), id == level, "orbit")
	choice.name = "Stage%d" % id
	choice.disabled = (not tv or player_count == 1) and id > unlocked
	choice.accessibility_name = Worlds.NAMES[id]
	choice.accessibility_description = "مقفلة" if choice.disabled else ("المرحلة المختارة" if id == level else "متاحة")
	if choice.disabled or id == level:
		Summit.mark(choice, choice.disabled, 24)
	return choice

func select_music() -> void:
	if not is_instance_valid(music): return
	music.stop()
	music.stream = load("res://assets/audio/world%d.wav" % model.world)
	apply_audio()

func show_outfit(parent: Control, feet: Vector2, height: float, width: float, outfit: int, pack: int) -> void:
	Summit.ledge(parent, feet, width)
	var sprite := Wardrobe.outfit_preview(outfit, pack, height)
	sprite.position = feet
	parent.add_child(sprite)
	if not low_detail:
		var breath := sprite.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		var rest := sprite.scale.y
		breath.tween_property(sprite, "scale:y", rest * 1.009, 1.42)
		breath.tween_property(sprite, "scale:y", rest, 1.42)

func show_wardrobe(reset: bool = false) -> void:
	if reset:
		preview_outfit = costume
		preview_pack = backpack
	page("wardrobe")
	var r := page_area()
	if not tv:
		r.size.y = minf(1040, canvas_size.y - safe_top - safe_bottom)
		r.position.y = safe_top + (canvas_size.y - safe_top - safe_bottom - r.size.y) / 2
	var back := heading("أزياء آدم", return_to_play_menu, r)
	var x := 611.0 if tv else r.position.x
	var w := 546.0 if tv else r.size.x
	var y := r.end.y - (514 if tv else 399)
	var height := 385.0 if tv else minf(389, (y - r.position.y - 76) * 0.78)
	var feet := Vector2(337, 542) if tv else Vector2(canvas_size.x / 2, y - height * 0.263)
	show_outfit(modal, feet, height, height * 1.23, preview_outfit, preview_pack)
	menu_text(modal, Wardrobe.OUTFITS[preview_outfit], Rect2(x, y, w, 52), 39, Summit.GOLD)
	var gap := w / 4
	var swatches: Array[Button] = []
	var d := minf(119.0 if tv else 107.0, gap - 10.0)
	for id in range(4):
		var at := Vector2(x + (id + 0.5) * gap - d / 2, y + (82 if tv else 64))
		var b := button(modal, "", Rect2(at, Vector2.ONE * d), func(): preview_outfit = id; show_wardrobe(), id == preview_outfit, "swatch")
		b.name = "Outfit%d" % id
		if id > 0:
			b.focus_neighbor_left = b.get_path_to(swatches[id - 1])
			swatches[id - 1].focus_neighbor_right = swatches[id - 1].get_path_to(b)
		swatches.append(b)
		b.focus_neighbor_top = b.get_path_to(back)
		b.accessibility_name = Wardrobe.OUTFITS[id]
		b.accessibility_description = "الزي المختار" if id == preview_outfit else "متاح"
		var skin := b.get_theme_stylebox("normal") as StyleBoxFlat
		skin.bg_color = Summit.OUTFITS[id].darkened(0.62)
		skin.border_color = Summit.GOLD if id == preview_outfit else Summit.OUTFITS[id].darkened(0.25)
		skin.set_border_width_all(4 if id == preview_outfit else 2)
		Summit.garment(b, id, b.size / 2, d * 0.79)
		if id == preview_outfit:
			Summit.mark(b, false, 31)
			b.grab_focus()
	back.focus_neighbor_bottom = back.get_path_to(swatches[preview_outfit])
	var bag_y := y + (241 if tv else 187)
	menu_text(modal, "الحقيبة", Rect2(x + w - 178, bag_y, 155, 70), 31, Summit.PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	var bags: Array[Button] = []
	for id in range(Wardrobe.PACKS.size()):
		var bag := button(modal, "", Rect2(x + 20 + (102 if tv else 93) * id, bag_y, 70, 70), func():
			preview_pack = id
			show_wardrobe()
			focus_button("Bag%d" % id), false, "swatch")
		bag.name = "Bag%d" % id
		bag.accessibility_name = "حقيبة " + Wardrobe.PACKS[id]
		bag.accessibility_description = "الحقيبة المختارة" if id == preview_pack else "متاحة"
		var skin := bag.get_theme_stylebox("normal") as StyleBoxFlat
		skin.border_color = Summit.GOLD if preview_pack == id else Color("406594")
		skin.set_border_width_all(3 if preview_pack == id else 1)
		Summit.icon(bag, 9, Vector2(35,35), 43, Wardrobe.PACK_COLORS[id])
		if preview_pack == id: Summit.mark(bag, false, 24)
		bag.focus_neighbor_top = bag.get_path_to(swatches[preview_outfit])
		bags.append(bag)
	for b in swatches: b.focus_neighbor_bottom = b.get_path_to(bags[preview_pack])
	var wear := button(modal, "ارتدِ الزي", Rect2(x + 59, r.end.y - (126 if tv else 87), w - 118, 105 if tv else 87), func():
		costume = preview_outfit
		backpack = preview_pack
		save_options()
		return_to_play_menu(), true)
	wear.name = "WearOutfit"
	wear.focus_neighbor_top = wear.get_path_to(bags[preview_pack])

func show_players(focus_index: int = -1) -> void:
	page("players")
	heading("اللاعبون", return_to_play_menu, page_area())
	var controls: Array[Button] = []
	var gap := minf(369, 1136.0 / player_count)
	for i in range(player_count):
		var width := gap - 22
		var x := 640 + (i - player_count * 0.5) * gap + 11
		var center := x + width / 2
		var group := Control.new()
		group.name = "Racer%d" % i
		group.position = Vector2(x, 111)
		group.size = Vector2(width, 451)
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		modal.add_child(group)
		menu_text(group, "اللاعب %d" % (i + 1), Rect2(0, -7, width, 45), 28, Summit.OUTFITS[player_outfits[i]])
		show_outfit(group, Vector2(width / 2, 248), 210, 219, player_outfits[i], player_packs[i])
		for category in range(3):
			var names := [Wardrobe.OUTFITS[player_outfits[i]], Wardrobe.PACKS[player_packs[i]], "ريموت" if remote_player == i else ("يد متصلة" if slots[i] in Input.get_connected_joypads() else "انضمّ باليد")]
			var index := i * 3 + category
			var b := button(modal, names[category], Rect2(center - width / 2, 391 + category * 58, width, 53), func(): cycle_player_setting(i, category), false, "row")
			b.name = "RacerChoice%d" % index
			b.accessibility_name = "اللاعب %d، %s" % [i + 1, names[category]]
			b.add_theme_font_size_override("font_size", 25)
			if category == 0:
				Summit.garment(b, player_outfits[i], Vector2(35,26), 47)
			elif category == 2 and remote_player != i and not slots[i] in Input.get_connected_joypads():
				Summit.icon(b, 12, Vector2(39,27), 43, Summit.MINT)
				b.accessibility_description = "اضغط الزر السفلي في يد التحكم للانضمام"
			else:
				Summit.icon(b, 9 if category == 1 else 10, Vector2(30,27), 31, Wardrobe.PACK_COLORS[player_packs[i]] if category == 1 else Summit.OUTFITS[player_outfits[i]])
			controls.append(b)
	var done := button(modal, "تم", Rect2(466, 582, 348, 98), return_to_play_menu, true)
	done.name = "ConfirmRacers"
	if focus_index >= 0 and focus_index < controls.size(): controls[focus_index].grab_focus()
	else: done.grab_focus()

func cycle_player_setting(i: int, category: int) -> void:
	if category == 0:
		player_outfits[i] = (player_outfits[i] + 1) % Wardrobe.OUTFITS.size()
	elif category == 1:
		player_packs[i] = (player_packs[i] + 1) % Wardrobe.PACKS.size()
	else:
		remote_player = -1 if remote_player == i else i
	save_options()
	show_players(i * 3 + category)

func island(parent: Node, world: int, rect: Rect2) -> TextureRect:
	var preview := TextureRect.new()
	preview.position = rect.position; preview.size = rect.size
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if world_art == null: world_art = load(WORLD_ART_PATH)
	var atlas := AtlasTexture.new(); atlas.atlas = world_art
	var lefts := [0.0, 462.0, 890.0, 1303.0, 1738.0]
	var widths := [457.0, 421.0, 411.0, 434.0, 434.0]
	var factor := world_art.get_width() / 2172.0
	atlas.region = Rect2(lefts[world] * factor, 0, widths[world] * factor, world_art.get_height())
	preview.texture = atlas; parent.add_child(preview)
	return preview

func show_updates() -> void:
	page("updates")
	var r := centered_sheet(673)
	var back := heading("تحديث اللعبة", func(): show_settings("Updates"), r)
	menu_text(modal, "الإصدار الحالي " + updater.VERSION, Rect2(r.position + Vector2(10,135),Vector2(r.size.x - 20,70)), 33, Summit.MINT)
	var message := menu_text(modal, updater.status, Rect2(r.position + Vector2(20,220), Vector2(r.size.x - 40,118)), 23)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var action := button(modal, "جارٍ العمل…" if updater.busy else ("تثبيت التحديث" if updater.install_ready else ("تنزيل التحديث" if not updater.asset.is_empty() else "تحقق من التحديثات")), Rect2(r.position + Vector2(20, 357), Vector2(r.size.x - 40, 107)), func():
		if updater.install_ready: updater.install()
		elif not updater.asset.is_empty():
			if OS.get_name() == "Android": updater.download()
			else: OS.shell_open(updater.RELEASES)
		else: updater.check_update(), true)
	action.disabled = updater.busy
	var note := "يحتاج التثبيت إلى موافقة النظام" if OS.get_name() == "Android" else "التنزيل من GitHub لأندرويد. يحتاج الآيفون إلى نسخة موقّعة من Apple."
	var info := label(modal, note, Rect2(r.position + Vector2(30,498), Vector2(r.size.x - 60,122)), 20, Summit.MIST)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if updater.busy: back.grab_focus()
	else: action.grab_focus()
