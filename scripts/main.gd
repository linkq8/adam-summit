extends Node2D
const Wardrobe = preload("res://scripts/wardrobe.gd")
const Model = preload("res://scripts/race_model.gd")
const Stage = preload("res://scripts/stage.gd")
const Tilt = preload("res://scripts/tilt_control.gd")
const FONT = preload("res://assets/fonts/Vazirmatn.ttf")
const DISPLAY_FONT = preload("res://assets/fonts/Lalezar.ttf")
const GamePace = preload("res://scripts/game_pace.gd")
const AdventureButton = preload("res://scripts/menu_button.gd")
const MENU_ICONS = preload("res://assets/ui/menu-actions.svg")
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
const SKY := [Color("317c93"), Color("485a96"), Color("25688c"), Color("16798a"), Color("242d60")]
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
const RACER_COLORS := [Color("1473b8"), Color("b84d1c"), Color("137150"), Color("8243af")]
var star_labels: Array[Label] = []
var secret_labels: Array[Label] = []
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
var illustration: Sprite2D
var help_time := 0.0
var home_stars: Array[TextureRect] = []
var foot_shadow: Panel
var storage_path := "user://journey.json"
var last_back_msec := -1000

func _ready() -> void:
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
	level = (level + 1) % Worlds.COUNT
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

const WORLD_ZOOM := 0.90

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
		stages[i].scale = Vector2.ONE * w / Model.WIDTH * WORLD_ZOOM
		stages[i].position.x = (w - Model.WIDTH * stages[i].scale.x) * 0.5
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
	if parent == modal and radius >= 20 and rect.size.y > 300:
		Summit.paper(panel)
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
	if parent == modal and (state in ["mode_select", "settings", "setup"] or (tv and state in ["players", "worlds"])) and color != Color.WHITE:
		Summit.on_sky(item)
	return item

# The label extends equally far on either side of the illustrated center.
func sign_content(size: Vector2, _compact: bool = false) -> Rect2:
	return Rect2(Vector2(46, 8), size - Vector2(92, 16))

func button(parent: Node, text: String, rect: Rect2, callback: Callable, primary: bool = false) -> Button:
	var b := AdventureButton.new()
	b.text = text; b.position = rect.position; b.size = Vector2(rect.size.x, maxf(64 if not tv else 44, rect.size.y))
	b.add_theme_font_override("font", DISPLAY_FONT)
	var painted := parent == modal and rect.size.x >= 196 and b.size.y <= 119 and b.size.x / b.size.y < 9.5 and state not in ["controls", "updates"] and (state != "players" or primary)
	var font_size := 27 if tv else 25
	while font_size > 16 and DISPLAY_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > rect.size.x - (64 if painted else 42):
		font_size -= 1
	b.add_theme_font_size_override("font_size", font_size)
	for key in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(key, MENU_TEAL)
	b.add_theme_color_override("font_disabled_color", Color("374e55"))
	if painted:
		summit.plaque(b, primary)
	else:
		for kind in ["normal", "hover", "pressed", "disabled", "focus"]:
			var skin := StyleBoxFlat.new()
			skin.bg_color = MENU_GOLD if primary else MENU_CREAM
			if kind == "hover": skin.bg_color = Color("e0f3ec") if not primary else Color("ffdb7e")
			if kind == "pressed": skin.bg_color = Color("b6dfd2") if not primary else Color("edb737")
			if kind == "disabled": skin.bg_color = Color("cbdeda")
			skin.set_corner_radius_all(mini(30, int(rect.size.y * 0.42)))
			skin.set_border_width_all(2)
			skin.border_width_bottom = 3 if kind == "pressed" else 6
			skin.border_color = Color("dd7e25") if primary else Color("83c7c9")
			skin.shadow_size = 3 if kind == "pressed" else 5
			skin.shadow_offset = Vector2(0, 3)
			skin.shadow_color = Color("13395659")
			skin.content_margin_left = 20; skin.content_margin_right = 20
			skin.content_margin_top = 6; skin.content_margin_bottom = 6
			if kind == "focus":
				skin.bg_color = Color.TRANSPARENT
				skin.draw_center = false
				skin.set_border_width_all(4); skin.border_color = Summit.INK
				skin.shadow_color = Summit.FOCUS
				skin.shadow_size = 3
				skin.shadow_offset = Vector2.ZERO
				skin.expand_margin_left = 3; skin.expand_margin_right = 3
				skin.expand_margin_top = 3; skin.expand_margin_bottom = 3
			b.add_theme_stylebox_override(kind, skin)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.accessibility_name = text
	b.pressed.connect(callback)
	b.focus_entered.connect(b.queue_redraw); b.focus_exited.connect(b.queue_redraw)
	parent.add_child(b)
	return b

func clear_modal() -> void:
	queue_redraw()
	illustration = null
	home_stars.clear()
	foot_shadow = null
	help_time = 0.0
	for child in modal.get_children():
		modal.remove_child(child)
		child.queue_free()

func portrait(parent: Node, row: int, at: Vector2, height: float, frame: int = 0, pack_override: int = -1) -> Sprite2D:
	var sprite := Sprite2D.new()
	Wardrobe.style(sprite, row, pack_override if pack_override >= 0 else (preview_pack if state == "wardrobe" else backpack))
	Wardrobe.pose(sprite, frame)
	sprite.position = at + Vector2(0, height / 2)
	sprite.set_meta("rest", sprite.position)
	sprite.scale = Vector2.ONE * Wardrobe.scale_for(sprite, height)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(sprite)
	return sprite

func menu_icon(parent: Node, index: int, rect: Rect2) -> void:
	var icon := TextureRect.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = MENU_ICONS
	atlas.region = Rect2(index * 64, 0, 64, 64)
	icon.texture = atlas
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = rect.position; icon.size = rect.size
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)

func menu_action(text: String, detail: String, rect: Rect2, callback: Callable, icon: int, primary: bool = false) -> Button:
	var b := button(modal, "", rect, callback, primary)
	b.name = "MenuAction" + str(icon)
	b.accessibility_name = text; b.accessibility_description = detail
	var content := sign_content(rect.size)
	var icon_size := 42.0 if state == "lobby" else 34.0
	var icon_x := rect.size.x - icon_size - 39
	menu_icon(b, icon, Rect2(icon_x, (rect.size.y - icon_size) * 0.5, icon_size, icon_size))
	b.get_child(0).name = "ActionIcon"
	var text_width := 2.0 * (icon_x - 12.0) - rect.size.x
	var title_font := (40 if tv else 37) if state == "lobby" else (32 if detail.is_empty() else 28)
	var detail_font := 16 if rect.size.y <= 95 else 19
	while detail_font > 14 and FONT.get_string_size(detail, HORIZONTAL_ALIGNMENT_LEFT, -1, detail_font).x > text_width:
		detail_font -= 1
	# Center the Arabic ink between the two bevels, keeping live text.
	var heading := FontVariation.new()
	heading.base_font = DISPLAY_FONT
	heading.spacing_top = -3
	heading.spacing_bottom = -12 if state == "lobby" else -9
	var small := FontVariation.new()
	small.base_font = FONT
	small.spacing_top = -4
	small.spacing_bottom = -2
	var gap := 1.0 if not detail.is_empty() else 0.0
	var detail_height := maxf(24.0, ceilf(small.get_height(detail_font))) if not detail.is_empty() else 0.0
	while title_font > 20 and heading.get_height(title_font) + detail_height + gap > content.size.y - 4:
		title_font -= 1
	var title_height := heading.get_height(title_font)
	var group_height := title_height + detail_height + gap
	var y := (rect.size.y - group_height) / 2
	var title := label(b, text, Rect2((rect.size.x - text_width) / 2, y, text_width, title_height), title_font, MENU_TEAL)
	title.add_theme_font_override("font", heading)
	title.name = "ActionTitle"; title.clip_text = true
	if not detail.is_empty():
		var description := label(b, detail, Rect2((rect.size.x - text_width) / 2, y + title_height + gap, text_width, detail_height), detail_font, Color("193c46"))
		description.add_theme_font_override("font", small); description.size.y = detail_height
		description.name = "ActionDetail"; description.clip_text = true
		description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.set_meta("sign_content", content)
	return b

func disable_stage_choice(choice: Button, disabled: bool) -> void:
	choice.disabled = disabled
	if disabled:
		choice.modulate = Color(0.9, 0.94, 0.9)
		choice.tooltip_text = "الصعود اللا نهائي يستخدم مسارًا متجددًا بدل المراحل"

func menu_title(text: String, rect: Rect2, font_size: int = 62) -> void:
	var title := label(modal, text, rect, font_size, MENU_TEAL)
	Summit.on_sky(title)

func home_scene(title_rect: Rect2, feet: Vector2, height: float, width: float) -> void:
	var logo := Summit.picture(modal, Summit.TITLE, title_rect)
	logo.name = "AdventureTitle"
	logo.accessibility_name = "مغامرات آدم"
	Summit.ledge(modal, feet, width)
	var spread := height * 0.30
	foot_shadow = box(modal, Rect2(feet.x - spread / 2, feet.y - 6, spread, 13), Color("09394172"), Color.TRANSPARENT, 7)
	foot_shadow.pivot_offset = foot_shadow.size / 2
	# The trail rises just outside Adam's raised fist, below the title.
	for i in range(3):
		var diameter: float = [29.0, 49.0, 34.0][i]
		var center := feet + Vector2(146.0 + i * 18.0, -height * (0.88 - i * 0.19))
		var star := trail_icon(modal, 16, center - Vector2.ONE * diameter / 2, diameter)
		star.pivot_offset = star.size / 2
		star.rotation = (i - 1) * 0.27
		home_stars.append(star)
	illustration = portrait(modal, costume, feet - Vector2(0, height / 2), height)
	illustration.set_meta("jump_height", clampf((feet.y - height - title_rect.end.y) * 0.42, 22.0, 58.0))

func animate_trail(lift: float) -> void:
	foot_shadow.scale = Vector2.ONE * (1.0 - 0.34 * lift)
	foot_shadow.modulate.a = 1.0 - 0.58 * lift
	for i in range(home_stars.size()):
		var pulse := sin(help_time * 4.49 + i * 1.3)
		home_stars[i].scale = Vector2.ONE * (0.94 + 0.08 * pulse + 0.15 * lift)

func home_links(x: float, y: float, width: float) -> void:
	var half := (width - 14.0) * 0.5
	var settings := button(modal, "الإعدادات", Rect2(x, y, half, 70), func(): settings_return = "lobby"; show_settings())
	var help := button(modal, "كيف ألعب؟", Rect2(x + half + 14, y, half, 70), show_tutorial)
	for b in [settings, help]:
		b.add_theme_font_size_override("font_size", 23 if not tv else 25)
		b.add_theme_constant_override("h_separation", 6)
		var icon := AtlasTexture.new()
		icon.atlas = MENU_ICONS
		icon.region = Rect2((3 if b == settings else 4) * 64, 0, 64, 64)
		b.add_theme_constant_override("icon_max_width", 27)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.icon = icon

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

func show_lobby() -> void:
	setup_active = false
	held_keys.clear(); drag_id = -1
	if endless_mode:
		endless_mode = false; player_count = endless_previous_players; remote_player = endless_previous_remote
	if tv: show_tv_lobby(); return
	state = "lobby"; clear_modal(); hud.hide()
	for view in views: view.hide()
	var w := minf(476.0, canvas_size.x - 52.0)
	var x := (canvas_size.x - w) / 2
	var available := canvas_size.y - safe_top - safe_bottom
	var span := minf(available, 1040.0)
	var top := safe_top + (available - span) / 2
	var actions_y := top + span - 224
	var logo_h := minf(w / 3, span * 0.196)
	var feet := Vector2(canvas_size.x / 2, actions_y - 78)
	var height := minf(414, (feet.y - top - logo_h - 36) * 0.86)
	home_scene(Rect2(x, top + 4, w, logo_h), feet, height, 372)
	menu_action("لاعب واحد", "مراحل أو صعود لا نهائي", Rect2(x, actions_y, w, 114), func(): enter_play_setup(1), 0, true).grab_focus()
	home_links(x, actions_y + 126, w)
	queue_redraw()

func enter_play_setup(count: int) -> void:
	player_count = clampi(count, 1, 4) if tv else 1
	if remote_player >= player_count: remote_player = -1
	if tv and player_count == 1:
		var connected := Input.get_connected_joypads()
		remote_player = 0 if connected.is_empty() else -1
		if not connected.is_empty() and not slots[0] in connected: slots[0] = connected[0]
	setup_active = true
	state = "setup"
	layout_ui()

func return_to_play_menu() -> void:
	if setup_active: show_play_setup()
	else: show_lobby()

func play_mode_name() -> String:
	if player_count == 1: return "صعود لا نهائي" if solo_endless_selected else "مغامرة المراحل"
	return "سباق المفاجآت" if surprise_mode else ("تعاون" if cooperative else "سباق القمّة")

func setup_start() -> void:
	if player_count == 1 and solo_endless_selected: start_endless()
	else: begin_adventure()

func setup_outfits() -> void:
	if tv and player_count > 1: show_players()
	else: show_wardrobe(true)

func show_play_setup() -> void:
	setup_active = true; state = "setup"; clear_modal(); hud.hide()
	for view in views: view.hide()
	var heading := "جهّز مغامرتك" if player_count == 1 else "جهّزوا السباق"
	var w_phone := minf(470, canvas_size.x - 48)
	var r := Rect2(696, 96, 508, 490) if tv else Rect2((canvas_size.x - w_phone) / 2, safe_top + 84, w_phone, canvas_size.y - safe_top - safe_bottom - 84)
	menu_title(heading, Rect2(64, 26, 1148, 80) if tv else Rect2(r.position.x, safe_top + 6, r.size.x, 80), 56 if tv else 44)
	if tv:
		Summit.ledge(modal, Vector2(358, 486), 564)
		var spacing := 106.0 if player_count > 2 else 182.0
		var height := 214.0 if player_count > 2 else 293.0
		for i in range(player_count):
			var feet := Vector2(358 - (player_count - 1) * spacing / 2 + i * spacing, 486)
			portrait(modal, player_outfits[i] if player_count > 1 else costume, feet - Vector2(0, height / 2), height, 0, player_packs[i] if player_count > 1 else backpack)
		if player_count > 1:
			sky_hint("عدد اللاعبين", Rect2(120, 606, 185, 45), 24)
			for count in range(2, 5): button(modal, str(count), Rect2(320 + (count - 2) * 80, 602, 66, 54), func(): enter_play_setup(count), player_count == count)
	var x := r.position.x; var w := r.size.x; var y := r.position.y
	var names := ["المراحل", "لا نهائي"] if player_count == 1 else ["سباق", "تعاون", "مفاجآت"]
	var selected := (1 if solo_endless_selected else 0) if player_count == 1 else (2 if surprise_mode else 1 if cooperative else 0)
	label(modal, "اختر الطور", Rect2(x, y, w, 34), 24, MENU_TEAL)
	var mode_w := (w - (names.size() - 1) * 10) / names.size()
	for id in range(names.size()):
		var mode := button(modal, names[id], Rect2(x + id * (mode_w + 10), y + 42, mode_w, 58), func(): choose_play_mode(id), selected == id)
		mode.name = "QuickMode%d" % id
	var endless := player_count == 1 and solo_endless_selected
	var mode_hint: String = ("سقوط واحد ينهي المحاولة • النقاط حسب الارتفاع" if endless else "خمسة عوالم • ثلاث مراحل في كل عالم") if player_count == 1 else ["أوّل من يصل إلى القمّة يفوز", "اصعدوا إلى القمّة معًا", "افتحوا الصناديق واستخدموا الأدوات"][selected]
	sky_hint(mode_hint, Rect2(x, y + 109, w, 32), 18)
	var outfit_detail: String = Wardrobe.OUTFITS[costume] if player_count == 1 else "الملابس وأداة التحكم لكل لاعب"
	var outfit := menu_action("اللبس", outfit_detail, Rect2(x, y + 148, w, 88), setup_outfits, 2)
	if player_count == 1:
		outfit.get_node("ActionIcon").hide()
		portrait(outfit, costume, Vector2(w - 59, 44), 59)
	var stage_detail: String = "مسار متجدد" if endless else Worlds.NAMES[level] + " • %d–%d" % [level / 3 + 1, level % 3 + 1]
	var stage_choice := menu_action("المرحلة", stage_detail, Rect2(x, y + 246, w, 88), show_worlds, 5)
	disable_stage_choice(stage_choice, endless)
	if not endless:
		stage_choice.get_node("ActionIcon").hide()
		island(stage_choice, level / 3, Rect2(w - 84, 11, 51, 66))
	var half := (w - 12) / 2
	button(modal, "طريقة اللعب", Rect2(x, y + 344, half, 56), show_play_modes)
	button(modal, "سرعة %d٪" % roundi(GamePace.RATES[game_speed] * 100), Rect2(x + half + 12, y + 344, half, 56), func(): speed_return = "setup"; show_speed_options()).name = "SetupSpeed"
	var start_y := 536.0 if tv else canvas_size.y - safe_bottom - 158
	if not tv:
		var space := start_y - (y + 412)
		if space > 118:
			var width := minf(270, space * 0.93)
			var feet := Vector2(canvas_size.x / 2, start_y - width * 0.20 - 6)
			var height := minf(268, space - width * 0.20 - 22)
			Summit.ledge(modal, feet, width)
			illustration = portrait(modal, costume, feet - Vector2(0, height * 0.5), height)
	menu_action("ابدأ اللعب", "", Rect2(x, start_y, w, 76), setup_start, 0, true).grab_focus()
	if player_count == 1 and not solo_endless_selected and not saved_game.is_empty():
		button(modal, "أكمل المحفوظة", Rect2(x, start_y + 90, half, 50), restore_journey)
		button(modal, "رجوع", Rect2(x + half + 12, start_y + 90, half, 50), show_lobby)
	else: button(modal, "رجوع", Rect2(x, start_y + 90, w, 60 if tv else 50), show_lobby)
	queue_redraw()

func choose_play_mode(id: int) -> void:
	if player_count == 1:
		solo_endless_selected = id == 1
	else:
		cooperative = id == 1
		surprise_mode = id == 2
		save_options()
	show_play_setup()
	var choice := modal.get_node_or_null("QuickMode%d" % id)
	if choice is Button: choice.grab_focus()

func show_play_modes() -> void:
	state = "mode_select"; clear_modal(); hud.hide()
	for view in views: view.hide()
	var r := Rect2(90, 142, 1100, 486) if tv else menu_rect
	menu_title("طريقة اللعب", Rect2(r.position.x, r.position.y - (104 if tv else 0), r.size.x, 72), 52 if tv else 40)
	var names := ["مغامرة المراحل", "صعود لا نهائي"] if player_count == 1 else ["سباق القمّة", "تعاون", "سباق المفاجآت"]
	var descriptions := ["اصعد إلى نهاية المرحلة", "سقوط واحد ينهي المحاولة"] if player_count == 1 else ["الفائز أول من يصل إلى القمة", "تصلون إلى القمة معًا", "صناديق وأدوات بين المتسابقين"]
	var selected := (1 if solo_endless_selected else 0) if player_count == 1 else (2 if surprise_mode else 1 if cooperative else 0)
	var column_w := (r.size.x - (names.size() - 1) * 20) / names.size() if tv else r.size.x
	for id in range(names.size()):
		var at := r.position + Vector2(id * (column_w + 20), 0) if tv else r.position + Vector2(0, 92 + id * 96)
		var choice := button(modal, names[id], Rect2(at, Vector2(column_w, 92 if tv else 54)), func(): choose_play_mode(id), selected == id)
		label(modal, descriptions[id], Rect2(at + Vector2(0, 98 if tv else 68), Vector2(column_w, 30)), 20 if tv else 17)
		if id == selected: choice.grab_focus()
	var y := r.position.y + (192 if tv else 112 + names.size() * 96)
	label(modal, "الصعوبة", Rect2(r.position.x, y, r.size.x, 40), 27)
	var width := (r.size.x - 24) / 3
	for id in range(3):
		button(modal, DIFFICULTIES[id], Rect2(r.position.x + id * (width + 12), y + 48, width, 58), func(): difficulty = id; easy = id == 0; save_options(); show_play_modes(), difficulty == id)
	button(modal, "سرعة اللعب: " + GamePace.NAMES[game_speed], Rect2(r.position.x, y + 126, r.size.x, 58), func(): speed_return = "mode_select"; show_speed_options())
	button(modal, "رجوع إلى تجهيز اللعب", Rect2(r.position.x, r.end.y - 64, r.size.x, 64), show_play_setup)

func controller_text(i: int) -> String:
	return "يد %d متّصلة ✓" % (i + 1) if slots[i] in Input.get_connected_joypads() else "الزر السفلي للانضمام"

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
				box(modal, menu_rect, Color("fff9e9"))
				label(modal, "وصّل يد تحكم لكل لاعب\nثم الزر السفلي للانضمام", Rect2(menu_rect.position + Vector2(20, 120), Vector2(menu_rect.size.x - 40, 160)), 24)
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
	state = "tutorial"
	clear_modal()
	hud.hide()
	for v in views: v.hide()
	var r := centered_sheet(696)
	box(modal, r, Color("fff9e9"), Color("f3d080"), 30)
	label(modal, "نقفز إلى القمّة!", Rect2(r.position + Vector2(20, 30), Vector2(r.size.x - 40, 60)), 32)
	Summit.ledge(modal, r.position + Vector2(r.size.x / 2, 307), 146)
	illustration = portrait(modal, costume, r.position + Vector2(r.size.x / 2, 226), 163)
	label(modal, "←                    →", Rect2(r.position + Vector2(20, 199), Vector2(r.size.x - 40, 65)), 43, BLUE)
	var tv_help := "القفز تلقائي\nحرّك العصا أو أسهم الريموت يمينًا ويسارًا\nالزر الأيمن للاستراحة\nاجمع النجوم وتابع إلى القمّة"
	if setup_active and player_count > 1 and surprise_mode:
		tv_help = "القفز تلقائي\nحرّك العصا يمينًا ويسارًا\nافتح الصناديق واستعمل الأداة بالزر السفلي A\nالحبر يظهر كلطخات عشوائية على شاشة المنافس"
	label(modal, ("صعود لا نهائي للاعب واحد\nتحرّك لتختار الأرضية التالية\nكلما ارتفعت، صغرت الأرضيات\nسقوط واحد ينهي المحاولة" if endless_mode else (tv_help if tv else ("القفز تلقائي\nأمِل الهاتف أو اسحب بإصبعك\nاجمع النجوم… وابحث عن الزهور!\nتجنّب الأرضيات ذات السهم الأحمر" if tilt_enabled else "القفز تلقائي\nاسحب بإصبعك يمينًا ويسارًا\nاجمع النجوم… وابحث عن الزهور!\nتجنّب الأرضيات ذات السهم الأحمر"))), Rect2(r.position + Vector2(15, 330), Vector2(r.size.x - 30, 130)), 21)
	var tips := ["الحذاء يسرّع حركتك", "تجنّب الشوك", "انتبه للتحذير", "تجنّب البرق"] if endless_mode else ["الحذاء يسرّع حركتك", "التاج يضاعف النجوم", "تجنّب الشوك", "تجنّب البرق"]
	var cells := [0, 2, 4, 5] if endless_mode else [0, 1, 2, 5]
	var half := (r.size.x - 32) / 2
	box(modal, Rect2(r.position + Vector2(10, 473), Vector2(r.size.x - 20, 101)), Color("dcf4e9"))
	for i in range(4):
		var at := r.position + Vector2(16 + (1 - i % 2) * half, 482 + (i / 2) * 45)
		trail_icon(modal, cells[i], at + Vector2(half - 43, 0), 39)
		label(modal, tips[i], Rect2(at, Vector2(half - 45, 39)), 16)
	button(modal, "هيا نلعب!" if tutorial_starts_run else "فهمت • رجوع", Rect2(r.position + Vector2(25, r.size.y - 90), Vector2(r.size.x - 50, 64)), finish_tutorial, true).grab_focus()
	help_time = 0
	play_sound("help")

func finish_tutorial() -> void:
	tutorial_seen = true
	save_options()
	if tutorial_starts_run: start_race()
	else: return_to_play_menu()

func menu_back() -> void:
	if state == "speed_select": return_from_speed_options()
	elif state in ["updates", "controls"]: show_settings()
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
	secret_labels.clear()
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
	var pause_rect := Rect2(canvas_size.x - pause_size - 14, safe_top, pause_size, pause_size)
	var flower := AtlasTexture.new()
	flower.atlas = Stage.TRAILS
	flower.region = Stage.trail_rect(15)
	flower.filter_clip = true
	var star := GameArt.object_texture(GameArt.STAR)
	for i in range(player_count):
		var origin := Vector2(views[i].position.x, safe_top)
		var width: float = views[i].size.x
		var color: Color = RACER_COLORS[i]
		if not split:
			width = minf(560.0, canvas_size.x - pause_size - 38)
			origin.x = (canvas_size.x - width - pause_size - 10) * 0.5
			pause_rect.position.x = origin.x + width + 10
			var panel := box(hud, Rect2(origin, Vector2(width, pause_size)), Color("113655ed"), Color("b8f7f9"), 16)
			var style := panel.get_theme_stylebox("panel") as StyleBoxFlat
			style.set_corner_radius_all(24)
			style.shadow_color = Color("11365544")
			style.shadow_size = 4
			style.shadow_offset = Vector2(0, 3)
		var h := 44.0 if split else pause_size - 8
		var right := width - (pause_size + 5 if split and i == player_count - 1 else 0.0)
		var center_y := h * 0.5
		var score_x := 6.0 if split else 12.0
		if model.endless:
			star_labels.append(label(hud, "ارتفاع %d" % model.endless_score, Rect2(origin, Vector2(width * 0.5, h)), 21, MENU_GOLD))
			height_labels.append(label(hud, "الأفضل %d" % endless_best, Rect2(origin + Vector2(width * 0.5, 0), Vector2(width * 0.5, h)), 18, MENU_CREAM))
		else:
			score_icon(star, Rect2(origin + Vector2(score_x, center_y - 13), Vector2(26, 26)))
			star_labels.append(label(hud, "0", Rect2(origin + Vector2(score_x + 31, 0), Vector2(44, h)), 20, MENU_GOLD, HORIZONTAL_ALIGNMENT_LEFT))
			height_labels.append(label(hud, "0%", Rect2(origin + Vector2(score_x + 75, 0), Vector2(right - score_x - 153, h)), 18, MENU_CREAM))
			score_icon(flower, Rect2(origin + Vector2(right - 82, center_y - 14), Vector2(29, 29)))
			secret_labels.append(label(hud, "0/3", Rect2(origin + Vector2(right - 48, 0), Vector2(43, h)), 17, MENU_CREAM, HORIZONTAL_ALIGNMENT_LEFT))
		var inset := 0.0 if split else 18.0
		var bar_width := width - 2.0 * inset
		var start := origin + Vector2(inset, 47 if split else h - 2)
		box(hud, Rect2(start, Vector2(bar_width, 5)), Color("ffffff42"), Color.TRANSPARENT, 3)
		var fill := box(hud, Rect2(start, Vector2(1, 5)), MENU_GOLD, Color.TRANSPARENT, 3)
		progress_bars.append({"fill": fill, "width": bar_width})
		if tv:
			var status := label(hud, "", Rect2(origin + Vector2(100 if split else 0, 55), Vector2(width - 248 if split and surprise_mode else width - 100 if split else width, 27)), 15, MENU_GOLD)
			status.add_theme_color_override("font_outline_color", Color("15354b"))
			status.add_theme_constant_override("outline_size", 4)
			effect_labels.append(status)
		if player_count > 1:
			box(hud, Rect2(origin + Vector2(0, 56), Vector2(100, 26)), color, Color.TRANSPARENT, 9)
			label(hud, "اللاعب %d" % (i + 1), Rect2(origin + Vector2(0, 55), Vector2(100, 26)), 16, Color.WHITE)
			var icon := score_icon(null, Rect2(origin + Vector2(width - 148, 54), Vector2(28, 28)))
			icon.hide()
			item_icons.append(icon)
			var item := label(hud, "", Rect2(origin + Vector2(width - 114, 54), Vector2(114, 28)), 15, MENU_CREAM, HORIZONTAL_ALIGNMENT_LEFT)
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
		var guide_width := canvas_size.x - (136 if has_touch_action else 40)
		guide_panel = box(hud, Rect2(20, canvas_size.y - safe_bottom - 40, guide_width, 34), Color("103b4aea"), Color.TRANSPARENT, 14)
		guide_label = label(hud, ("أمِل الهاتف أو اسحب • الأسهم الذهبية: طريق أسرع" if tilt_enabled and mobile else "اسحب للتحرّك • الأسهم الذهبية: طريق أسرع"), Rect2(25, canvas_size.y - safe_bottom - 40, guide_width - 10, 34), 15, MENU_CREAM)
		if has_touch_action:
			touch_item_button = button(hud, "أداة", Rect2(canvas_size.x - 106, canvas_size.y - safe_bottom - 78, 86, 76), use_touch_item, true)
			touch_item_button.add_theme_font_size_override("font_size", 17)
			touch_item_button.expand_icon = true
			touch_item_button.disabled = true
	hud_time = 0.1

func start_race() -> void:
	summit.release(); world_art = null
	if sounds.has("help"): sounds.help.stop()
	player_count = 1 if endless_mode else (clampi(player_count, 1, 4) if tv else 1)
	easy = difficulty == 0
	model = Model.new(easy, player_count, level, difficulty, endless_mode)
	model.cooperative = tv and player_count > 1 and cooperative
	model.surprise_mode = tv and player_count > 1 and surprise_mode
	pace.reset(model, game_speed)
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
				height_labels[i].text = "%d%%" % roundi(model.progress(i) * 100)
				secret_labels[i].text = "%d/3" % model.players[i].secrets.size()
			progress_bars[i].fill.size.x = maxf(1.0, progress_bars[i].width * (fmod(float(model.endless_score), 2000.0) / 2000.0 if model.endless else model.progress(i)))
			if tv and i < effect_labels.size():
				var runner: Dictionary = model.players[i]
				var status := ""
				if runner.hold_kind == "storm": status = "برق!"
				elif runner.hold_kind == "puff": status = "شوك!"
				elif runner.boots > 0: status = "سرعة %d" % ceili(runner.boots / pace.rate())
				elif runner.crown > 0: status = "×٢ %d" % ceili(runner.crown / pace.rate())
				effect_labels[i].text = status
			if surprise_mode and i < item_labels.size():
				var held_item := int(model.players[i].inventory)
				item_labels[i].text = ("A  " + Model.item_name(held_item)) if held_item >= 0 else "A  —"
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
			var abilities := ""
			if p.boots > 0: abilities += "سرعة %dث  " % ceili(p.boots / pace.rate())
			if p.crown > 0: abilities += "نجوم ×٢ %dث  " % ceili(p.crown / pace.rate())
			if p.shield > 0: abilities += "درع %dث  " % ceili(p.shield / pace.rate())
			if p.magnet > 0: abilities += "مغناطيس %dث  " % ceili(p.magnet / pace.rate())
			if p.bubble: abilities += "فقاعة إنقاذ ✓"
			if p.hold_kind == "storm": abilities = "برق! جرّب الأرضية الجانبية"
			elif p.hold_kind == "puff": abilities = "شوك! اهْبِط على الطرف الخالي"
			var hint_window: bool = model.elapsed < 8.0 or fmod(model.elapsed, 18.0) < 4.0
			guide_label.visible = abilities != "" or hint_window
			if is_instance_valid(guide_panel): guide_panel.visible = guide_label.visible
			guide_label.text = abilities if abilities != "" else ("سقوط واحد ينهي المحاولة • ارتفاعك هو نقاطك" if model.endless else ("السهم الأحمر يدلّ على أرضية تنهار فورًا" if not model.endless and int(model.elapsed / 18.0) % 2 == 1 else ("أمِل الهاتف أو اسحب • الأسهم الذهبية: طريق أسرع" if tilt_enabled and mobile else "اسحب للتحرّك • الأسهم الذهبية: طريق أسرع")))
		var seconds := int(model.elapsed / pace.rate())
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
			"star", "secret":
				stages[event.player].burst(event.position)
				play_sound("star" if event.kind == "star" else "checkpoint")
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
				if event.player == 0: play_sound("bounce" + str(model.world))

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
		var acceleration := 3100.0 if p.boots > 0 else 2100.0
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
			elif state == "lobby": enter_play_setup(1)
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
	if not connected and slots.slice(0, player_count).has(device) and state in ["racing", "countdown"]: pause_race()
	if state == "lobby": show_lobby()
	elif state == "paused": show_pause()
	elif state == "setup": show_play_setup()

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

func show_pause() -> void:
	clear_modal()
	var r := centered_sheet(636)
	box(modal, r, Summit.PAPER, Summit.INK, 30)
	Summit.ledge(modal, r.position + Vector2(r.size.x / 2, 288), 158)
	label(modal, "استراحة صغيرة", Rect2(r.position + Vector2(15, 40), Vector2(r.size.x - 30, 65)), 33)
	portrait(modal, costume, r.position + Vector2(r.size.x / 2, 205), 166)
	var missing := false
	for i in range(player_count): missing = missing or (i != remote_player and slots[i] >= 0 and not slots[i] in Input.get_connected_joypads())
	label(modal, "وصّل اليد أو اضغط الزر السفلي بيد بديلة" if missing else "رحلتك في انتظارك", Rect2(r.position + Vector2(10, 313), Vector2(r.size.x - 20, 45)), 19)
	var resume := button(modal, "أكمل  ▶", Rect2(r.position + Vector2(25, 380), Vector2(r.size.x - 50, 64)), resume_race, true)
	resume.disabled = missing
	button(modal, "الإعدادات", Rect2(r.position + Vector2(25, 462), Vector2(r.size.x - 50, 54)), func(): settings_return = "paused"; show_settings())
	button(modal, "الرئيسية", Rect2(r.position + Vector2(25, 534), Vector2(r.size.x - 50, 54)), show_lobby)
	resume.grab_focus()

func resume_race() -> void:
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

func show_settings() -> void:
	state = "settings"; clear_modal(); hud.hide()
	for view in views: view.hide()
	var r := Rect2(100, 145, 1080, 492) if tv else menu_rect
	menu_title("الإعدادات", Rect2(r.position.x, r.position.y - (106 if tv else 0), r.size.x, 74), 52 if tv else 42)
	var w := (r.size.x - 36) / 2 if tv else r.size.x
	var x := r.position.x; var y := r.position.y if tv else r.position.y + 98
	label(modal, "الصوت", Rect2(x, y, w, 38), 27)
	button(modal, "الموسيقى %d٪" % roundi(music_volume * 100), Rect2(x, y + 50, w, 58), func(): music_volume = 0.0 if music_volume > 0.95 else snappedf(music_volume + 0.1, 0.1); apply_audio(); save_options(); show_settings()).name = "MusicVolume"
	button(modal, "المؤثرات %d٪" % roundi(effects_volume * 100), Rect2(x, y + 122, w, 58), func(): effects_volume = 0.0 if effects_volume > 0.95 else snappedf(effects_volume + 0.1, 0.1); apply_audio(); save_options(); show_settings()).name = "EffectsVolume"
	if tv:
		sky_hint("الريموت جاهز للّعب\nالأسهم للتحرّك • رجوع للاستراحة", Rect2(x, y + 208, w, 90), 22)
		x += w + 36
	else: y += 190
	label(modal, "اللعب والتحكم", Rect2(x, y, w, 38), 27)
	button(modal, "المؤثرات: " + ("خفيفة" if low_detail else "كاملة"), Rect2(x, y + 40, w, 58), func(): low_detail = not low_detail; save_options(); show_settings())
	if tv:
		var quality_text := "الجودة: تلقائية حتى " + ("1080p" if tv_native_resolution or tv_balanced_resolution else "720p") if player_count > 1 else "دقة التلفاز: " + ("دقة الشاشة" if tv_native_resolution else "1080p" if tv_balanced_resolution else "720p")
		button(modal, quality_text, Rect2(x, y + 122, w, 58), func():
			if player_count > 1:
				var balanced := tv_native_resolution or tv_balanced_resolution
				tv_native_resolution = false; tv_balanced_resolution = not balanced
			elif tv_native_resolution: tv_native_resolution = false; tv_balanced_resolution = false
			elif tv_balanced_resolution: tv_native_resolution = true
			else: tv_balanced_resolution = true
			apply_render_quality(); save_options(); layout_ui())
		button(modal, "عرض FPS: " + ("مفعّل" if showing_perf else "مغلق"), Rect2(x, y + 194, w, 58), func(): toggle_performance(); show_settings()).name = "PerformanceToggle"
	else:
		button(modal, "التحكم: " + ("ميلان وسحب" if tilt_enabled else "سحب فقط"), Rect2(x, y + 112, w, 58), show_control_settings)
		button(modal, "الاهتزاز: " + ("مفعّل" if haptics else "مغلق"), Rect2(x, y + 184, w, 58), func(): haptics = not haptics; save_options(); show_settings())
	button(modal, "سرعة اللعب: " + GamePace.NAMES[game_speed], Rect2(x, y + (266 if tv else 256), w, 58), func(): speed_return = "settings"; show_speed_options())
	var update_rect := Rect2(r.position.x, r.end.y - 136, r.size.x, 56)
	var done_rect := Rect2(r.position.x, r.end.y - 64, r.size.x, 64)
	if tv:
		update_rect = Rect2(r.position.x, r.end.y - 108, w, 84)
		done_rect = Rect2(x, r.end.y - 108, w, 84)
	button(modal, "تحديث اللعبة عبر GitHub", update_rect, show_updates)
	button(modal, "تم", done_rect, func():
		if settings_return == "paused": state = "paused"; layout_ui()
		else: show_lobby(), true).grab_focus()

func show_speed_options() -> void:
	state = "speed_select"
	clear_modal(); hud.hide()
	for view in views: view.hide()
	var r := centered_sheet(696)
	box(modal, r, MENU_CREAM)
	label(modal, "سرعة اللعب", Rect2(r.position + Vector2(20, 24), Vector2(r.size.x - 40, 64)), 36)
	label(modal, "اختر إيقاع الحركة والقفز والعقبات", Rect2(r.position + Vector2(24, 94), Vector2(r.size.x - 48, 36)), 18)
	var descriptions := ["وقت أكبر لاختيار الأرضية التالية", "الإيقاع المعتاد للمغامرة", "قفز وتنقّل أسرع لتحدٍّ أكبر", "أسرع بنسبة ٥٠٪ من الإيقاع المعتاد", "ضعف السرعة • يحتاج تركيزًا أعلى"]
	for chosen in range(GamePace.RATES.size()):
		var text: String = GamePace.NAMES[chosen] + " • %d٪" % roundi(GamePace.RATES[chosen] * 100) + (" ✓" if game_speed == chosen else "")
		var choice := button(modal, text, Rect2(r.position + Vector2(24, 138 + chosen * 74), Vector2(r.size.x - 48, 50)), func():
			game_speed = chosen; save_options(); show_speed_options(), game_speed == chosen)
		choice.name = "GameSpeed%d" % chosen
		choice.accessibility_name = text
		choice.accessibility_description = descriptions[chosen]
		choice.tooltip_text = descriptions[chosen]
		if game_speed == chosen: choice.grab_focus()
	label(modal, "تُطبّق عند بدء المرحلة • نفس السرعة للجميع\nارتفاع القفزة ثابت، والعدّ التنازلي لا يتغيّر", Rect2(r.position + Vector2(24, 514), Vector2(r.size.x - 48, 64)), 17)
	button(modal, "رجوع", Rect2(r.position + Vector2(24, r.size.y - 84), Vector2(r.size.x - 48, 56)), return_from_speed_options)

func return_from_speed_options() -> void:
	if speed_return == "setup": show_play_setup()
	elif speed_return == "mode_select": show_play_modes()
	else: show_settings()

func reset_control_defaults() -> void:
	tilt_enabled = true
	tilt_sensitivity = 1
	drag_sensitivity = 1
	tilt_inverted = false
	recenter_tilt()
	save_options()

func show_control_settings() -> void:
	state = "controls"
	clear_modal(); hud.hide()
	for v in views: v.hide()
	var r := menu_rect
	box(modal, r, MENU_CREAM, Color("f3d080"), 30)
	label(modal, "تحرّك على راحتك", Rect2(r.position + Vector2(20, 24), Vector2(r.size.x - 40, 64)), 36)
	label(modal, "كل شيء جاهز من أول تشغيل
يتوسّط الميلان تلقائيًا عند البدء والاستئناف", Rect2(r.position + Vector2(20, 100), Vector2(r.size.x - 40, 68)), 18)
	button(modal, "طريقة التحكم: " + ("ميلان وسحب" if tilt_enabled else "سحب فقط"), Rect2(r.position + Vector2(20, 188), Vector2(r.size.x - 40, 64)), func(): tilt_enabled = not tilt_enabled; recenter_tilt(); save_options(); show_control_settings())
	var sensitivity := button(modal, "حساسية الميلان: " + CONTROL_NAMES[tilt_sensitivity], Rect2(r.position + Vector2(20, 262), Vector2(r.size.x - 40, 64)), func(): tilt_sensitivity = (tilt_sensitivity + 1) % 3; save_options(); show_control_settings())
	sensitivity.disabled = not tilt_enabled
	button(modal, "حساسية السحب: " + CONTROL_NAMES[drag_sensitivity], Rect2(r.position + Vector2(20, 336), Vector2(r.size.x - 40, 64)), func(): drag_sensitivity = (drag_sensitivity + 1) % 3; save_options(); show_control_settings())
	var invert := button(modal, "عكس اتجاه الميلان: " + ("نعم" if tilt_inverted else "لا"), Rect2(r.position + Vector2(20, 410), Vector2(r.size.x - 40, 64)), func(): tilt_inverted = not tilt_inverted; save_options(); show_control_settings())
	invert.disabled = not tilt_enabled
	label(modal, "السحب يأخذ الأولوية أثناء لمس الشاشة", Rect2(r.position + Vector2(20, 481), Vector2(r.size.x - 40, 36)), 18)
	button(modal, "استعادة التحكم الافتراضي", Rect2(r.position + Vector2(25, r.size.y - 150), Vector2(r.size.x - 50, 64)), func(): reset_control_defaults(); show_control_settings())
	button(modal, "تم", Rect2(r.position + Vector2(25, r.size.y - 82), Vector2(r.size.x - 50, 64)), show_settings, true).grab_focus()

func show_finish() -> void:
	state = "finish"
	play_sound("win")
	if not demo:
		unlocked = maxi(unlocked, mini(Worlds.COUNT - 1, level + 1))
		var previous: Dictionary = records.get(str(level), {})
		records[str(level)] = {"stars": maxi(int(previous.get("stars", 0)), model.players[0].stars), "secrets": maxi(int(previous.get("secrets", 0)), model.players[0].secrets.size())}
		saved_game.clear()
		save_options()
	build_finish()
	print("RACE_FINISHED players=%d level=%d time=%.3f" % [player_count, level, model.elapsed])

func show_endless_finish() -> void:
	state = "finish"
	endless_best = maxi(endless_best, model.endless_score)
	if not demo: save_options()
	play_sound("rescue")
	build_finish()

func build_endless_finish() -> void:
	clear_modal()
	var r := centered_sheet(654)
	box(modal, r, Color("fff9e9"), Color("f3d080"), 30)
	label(modal, "انتهت المحاولة", Rect2(r.position + Vector2(10, 35), Vector2(r.size.x - 20, 65)), 35)
	Summit.ledge(modal, r.position + Vector2(r.size.x / 2, 340 if model.endless else 350), 202)
	illustration = portrait(modal, costume, r.position + Vector2(r.size.x / 2, 230), 220)
	label(modal, "ارتفاعك %d\nأفضل ارتفاع %d" % [model.endless_score, endless_best], Rect2(r.position + Vector2(10, 375), Vector2(r.size.x - 20, 110)), 28)
	button(modal, "حاول مجددًا", Rect2(r.position + Vector2(25, r.size.y - 162), Vector2(r.size.x - 50, 64)), start_race, true).grab_focus()
	button(modal, "الرئيسية", Rect2(r.position + Vector2(25, r.size.y - 82), Vector2(r.size.x - 50, 54)), show_lobby)

func build_finish() -> void:
	if model.endless:
		build_endless_finish()
		return
	clear_modal()
	var r := centered_sheet(654)
	box(modal, r, Color("fff9e9"), Color("f3d080"), 30)
	var winner := 0
	var tie := false
	if player_count > 1:
		var best := INF
		for i in range(player_count):
			var t: float = model.players[i].finish
			if t < 0: continue
			if t < best - 0.001: best = t; winner = i; tie = false
			elif absf(t - best) < 0.001: tie = true

	label(modal, "نجحنا معًا!" if model.cooperative else ("عالم مكتمل!" if level % 3 == 2 else ("وصلتما معًا!" if tie else "وصلنا إلى القمّة!")), Rect2(r.position + Vector2(10, 30), Vector2(r.size.x - 20, 65)), 34)
	Summit.ledge(modal, r.position + Vector2(r.size.x / 2, 340 if model.endless else 350), 202)
	illustration = portrait(modal, player_outfits[winner] if player_count > 1 else costume, r.position + Vector2(r.size.x / 2, 233), 235, Wardrobe.VICTORY_FRAME, player_packs[winner] if player_count > 1 else backpack)
	var detail := "النجوم %d    •    الزهور %d من ٣" % [model.players[winner].stars, model.players[winner].secrets.size()]
	if player_count > 1: detail = ("تعاون رائع!" if model.cooperative else ("تعادل جميل" if tie else "فاز اللاعب %d" % (winner + 1))) + "\n%.2f ثانية" % (model.elapsed / pace.rate())
	label(modal, detail, Rect2(r.position + Vector2(10, 389), Vector2(r.size.x - 20, 89)), 28)
	var title := "المرحلة التالية  ▶"
	if level % 3 == 2: title = "العالم التالي  ▶"
	if level == Worlds.COUNT - 1: title = "رحلة جديدة  ▶"
	button(modal, title, Rect2(r.position + Vector2(25, r.size.y - 162), Vector2(r.size.x - 50, 64)), advance_adventure, true).grab_focus()
	button(modal, "الرئيسية", Rect2(r.position + Vector2(25, r.size.y - 82), Vector2(r.size.x - 50, 54)), show_lobby)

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
	if data.get("saved") is Dictionary: saved_game = data.saved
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
	if is_instance_valid(illustration) and not low_detail:
		help_time += dt
		if state in ["lobby", "tutorial"]:
			# A short demonstration uses the same poses as a real jump.
			var phase := fmod(help_time, 2.8 if state == "lobby" else 1.65)
			var t := clampf((phase - 0.45) / 0.94, 0, 1)
			var frame := 0
			if t > 0 and t < 1: frame = Wardrobe.jump_frame((t * 2 - 1) * Model.JUMP, 0)
			elif phase >= 0.34 and phase < 1.51: frame = 7
			if illustration.get_meta("frame") != frame: Wardrobe.pose(illustration, frame)
			var rest: Vector2 = illustration.get_meta("rest")
			var lift := 4.0 * t * (1.0 - t)
			var arc := lift * float(illustration.get_meta("jump_height", 27.0))
			if foot_shadow != null: animate_trail(lift)
			illustration.position = rest - Vector2(0, arc) + Wardrobe.airborne_offset(costume, frame, false) * illustration.scale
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
		scenery = null
		summit.background(self, canvas_size, state)
		return
	summit.release()
	# Paint once, in the cached parent canvas. Lanes share a single texture
	# and each crops its own view without a second full-screen image below it.
	var world: int = model.world
	scenery = load(SCENERY[(world + 1) / 2])
	var source := Rect2(Vector2.ZERO, scenery.get_size())
	if world > 0:
		source.size.x *= 0.5
		if world % 2 == 0: source.position.x = source.size.x
	source = source.grow(-2.0)
	if multiplayer_rendering():
		# Draw just the rails and header/footer around the opaque lane art.
		var rail: Color = SKY[world].darkened(0.54)
		var lane: Rect2 = views[0].get_rect()
		draw_rect(Rect2(0, 0, canvas_size.x, lane.position.y), rail)
		draw_rect(Rect2(0, lane.end.y, canvas_size.x, canvas_size.y - lane.end.y), rail)
		draw_rect(Rect2(0, lane.position.y, lane.position.x, lane.size.y), rail)
		for i in range(player_count):
			lane = views[i].get_rect()
			draw_rect(Rect2(lane.end.x, lane.position.y, 12, lane.size.y), rail)
			draw_landscape(lane, source, world)
	else:
		draw_landscape(Rect2(Vector2.ZERO, canvas_size), source, world)

func draw_landscape(area: Rect2, source: Rect2, world: int) -> void:
	var extent := area.size / maxf(area.size.x / source.size.x, area.size.y / source.size.y)
	# Keep each world's focal point (balloon/castle/lantern) near the margins.
	var align_x: float = [0.48, 0.18, 0.84, 0.22, 0.5][world]
	var origin := source.position + (source.size - extent) * Vector2(align_x, 0.51)
	draw_texture_rect_region(scenery, area, Rect2(origin, extent))

func move_drag(dx: float) -> void:
	drag_target = clampf(drag_target + dx * CONTROL_GAINS[drag_sensitivity] / maxf(0.01, stages[0].scale.x), 24, Model.WIDTH - 24)

func show_worlds() -> void:
	if tv:
		show_tv_worlds()
		return
	hud.hide()
	for view in views: view.hide()
	state = "worlds"
	clear_modal()
	var r := menu_rect
	box(modal, r, Color("fff9e9"), Color("f3d080"), 30)
	label(modal, "عوالم آدم", Rect2(r.position + Vector2(10, 8), Vector2(r.size.x - 20, 52)), 36)
	label(modal, Worlds.NAMES[level], Rect2(r.position + Vector2(10, 56), Vector2(r.size.x - 20, 30)), 19, Summit.RIBBON)
	var scroll := ScrollContainer.new()
	scroll.name = "WorldScroll"
	scroll.position = r.position + Vector2(12, 94)
	scroll.size = Vector2(r.size.x - 24, r.size.y - 192)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	modal.add_child(scroll)
	var content := Control.new()
	content.custom_minimum_size = Vector2(r.size.x - 42, Worlds.WORLDS.size() * 150)
	scroll.add_child(content)
	for world in range(Worlds.WORLDS.size()):
		var y := world * 150.0
		var row_w := content.custom_minimum_size.x
		var band := box(content, Rect2(3, y + 3, row_w - 7, 139), Summit.WORLDS[world], Summit.MINT if world == level / 3 else Color.TRANSPARENT, 16)
		band.name = "World%d" % world
		island(content, world, Rect2(6, y + 6, 108, 132))
		label(content, Worlds.WORLDS[world], Rect2(114, y + 7, row_w - 130, 43), 28)
		for chapter in range(3):
			var width := (row_w - 130) / 3
			chapter_button(content, world * 3 + chapter, Rect2(114 + chapter * width, y + 60, width - 11, 64))
	scroll.set_deferred("scroll_vertical", (level / 3) * 150)
	var back := button(modal, "رجوع", Rect2(r.position + Vector2(25, r.size.y - 85), Vector2(r.size.x - 50, 58)), return_to_play_menu)
	var current := content.get_node("Stage%d" % level) as Button
	if current.disabled: back.grab_focus()
	else: current.grab_focus()

func chapter_button(parent: Control, id: int, rect: Rect2) -> Button:
	var choice := button(parent, str(id % 3 + 1), rect, func(): level = id; return_to_play_menu(), id == level)
	choice.name = "Stage%d" % id
	choice.disabled = (not tv or player_count == 1) and id > unlocked
	choice.accessibility_name = Worlds.NAMES[id]
	choice.accessibility_description = "مقفلة" if choice.disabled else ("المرحلة المختارة" if id == level else "متاحة")
	choice.tooltip_text = choice.accessibility_name
	if choice.disabled or id == level:
		Summit.mark(choice, choice.disabled, 22 if tv else 26)
	return choice

func select_music() -> void:
	if not is_instance_valid(music): return
	music.stop()
	music.stream = load("res://assets/audio/world%d.wav" % model.world)
	apply_audio()

func reward_stars() -> int:
	var total := 0
	for result in records.values(): total += maxi(0, int(result.get("stars", 0)))
	return total

func show_wardrobe(reset: bool = false) -> void:
	if reset: preview_outfit = costume; preview_pack = backpack
	state = "wardrobe"; hud.hide()
	for view in views: view.hide()
	clear_modal()
	var r := Rect2(72, 126, 1136, 532) if tv else menu_rect
	menu_title("اختر لبس آدم", Rect2(r.position.x, r.position.y - (84 if tv else 0), r.size.x, 72), 48)
	var height := 240.0 if tv else minf(215, (r.size.y - 292) / 2)
	var columns := 4 if tv else 2
	var width := (r.size.x - 18 * (columns - 1)) / columns
	for id in range(4):
		var x := r.position.x + (id % columns) * (width + 18)
		var y := r.position.y + (0 if tv else 82) + (id / columns) * (height + 18)
		var open: bool = reward_stars() >= Wardrobe.OUTFIT_COST[id]
		var choice := button(modal, "", Rect2(x, y, width, height), func(): preview_outfit = id; show_wardrobe(), id == preview_outfit)
		choice.name = "Outfit%d" % id; choice.accessibility_name = Wardrobe.OUTFITS[id]
		for kind in ["normal", "hover", "pressed"]:
			var skin := choice.get_theme_stylebox(kind) as StyleBoxFlat
			skin.bg_color = Summit.OUTFITS[id].lightened(0.14 if kind == "hover" else 0)
			skin.border_color = Summit.HONEY if id == preview_outfit else Summit.INK
			skin.set_border_width_all(6 if id == preview_outfit else 3)
		if not open or id == preview_outfit: Summit.mark(choice, not open, 36, true)
		var art_h := height - 64
		Summit.ledge(choice, Vector2(width / 2, art_h + 5), 105)
		portrait(choice, id, Vector2(width / 2, art_h / 2 + 5), art_h, 0, preview_pack)
		var caption: String = Wardrobe.OUTFITS[id] if open else "تحتاج %d نجمة" % Wardrobe.OUTFIT_COST[id]
		choice.accessibility_description = caption
		label(choice, caption, Rect2(8, height - 42, width - 16, 33), 23 if tv else 19)
		if id == preview_outfit: choice.grab_focus()
	var bottom := r.end.y
	var controls_w := 494.0 if tv else r.size.x
	var controls_x := (canvas_size.x - controls_w) / 2
	button(modal, Wardrobe.PACKS[preview_pack], Rect2(controls_x, bottom - 218, controls_w, 64), func(): preview_pack = (preview_pack + 1) % 3; show_wardrobe())
	var allowed: bool = reward_stars() >= Wardrobe.OUTFIT_COST[preview_outfit] and reward_stars() >= Wardrobe.PACK_COST[preview_pack]
	var wear := button(modal, "اعتمد اللبس" if allowed else "تحتاج نجومًا أكثر", Rect2(controls_x, bottom - 144, controls_w, 70), func():
		if reward_stars() < Wardrobe.OUTFIT_COST[preview_outfit] or reward_stars() < Wardrobe.PACK_COST[preview_pack]: return
		costume = preview_outfit; backpack = preview_pack; save_options(); return_to_play_menu(), true)
	wear.name = "WearOutfit"
	wear.disabled = not allowed
	button(modal, "رجوع", Rect2(controls_x, bottom - 64, controls_w, 64), return_to_play_menu)

func sky_hint(text: String, rect: Rect2, font_size: int) -> void:
	var width := minf(rect.size.x, ceilf(FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x) + 40)
	var surface := box(modal, Rect2(rect.get_center().x - width * 0.5, rect.position.y, width, rect.size.y), Color("103951eb"), Color.TRANSPARENT, 16)
	label(surface, text, Rect2(Vector2.ZERO, surface.size), font_size, Summit.PAPER)

func selection_surface(title: String, subtitle: String, next_state: String) -> void:
	state = next_state
	clear_modal(); hud.hide()
	for view in views: view.hide()
	menu_title(title, Rect2(72, 22, 1136, 74), 52)
	label(modal, subtitle, Rect2(90, 98, 1100, 38), 23)
	sky_hint("تنقّل بالأسهم واضغط زر الاختيار للتأكيد", Rect2(90, 654, 1100, 41), 21)
	queue_redraw()

func show_tv_lobby() -> void:
	state = "lobby"; clear_modal(); hud.hide()
	for view in views: view.hide()
	home_scene(Rect2(241, 29, 438, 146), Vector2(416, 588), 312, 496)
	menu_action("لاعب واحد", "مراحل أو صعود لا نهائي", Rect2(697, 148, 498, 119), func(): enter_play_setup(1), 0, true).grab_focus()
	menu_action("لاعبان", "٢ إلى ٤ لاعبين • سباق أو تعاون", Rect2(697, 282, 498, 119), func(): enter_play_setup(2), 6)
	home_links(697, 423, 498)
	sky_hint("تنقّل بالأسهم واضغط زر الاختيار للبدء", Rect2(688, 515, 516, 43), 22)
	queue_redraw()

func cycle_multiplayer_mode() -> void:
	if surprise_mode:
		surprise_mode = false
		cooperative = false
	elif cooperative:
		cooperative = false
		surprise_mode = true
	else:
		cooperative = true
		surprise_mode = false
	save_options()
	show_play_setup()

func show_players(focus_index: int = -1) -> void:
	selection_surface("رفاق المغامرة", "اختاروا اللبس والحقيبة وأداة التحكّم لكل لاعب", "players")
	var controls: Array[Button] = []
	for i in range(player_count):
		var width := minf(400, 1120.0 / player_count - 16)
		var x := (1280 - (width + 16) * player_count + 16) / 2 + i * (width + 16)
		var card := box(modal, Rect2(x, 153, width, 408), Summit.OUTFITS[player_outfits[i]], Summit.INK, 24)
		card.name = "Racer%d" % i
		label(card, "اللاعب %d" % (i + 1), Rect2(0, 10, width, 36), 24)
		Summit.ledge(card, Vector2(width / 2, 194), 139)
		var avatar := portrait(card, player_outfits[i], Vector2(width / 2, 122), 144)
		Wardrobe.style(avatar, player_outfits[i], player_packs[i])
		for category in range(2):
			var names := [Wardrobe.OUTFITS, Wardrobe.PACKS]
			var values := [player_outfits, player_packs]
			var idx := i * 3 + category
			controls.append(button(modal, names[category][values[category][i]], Rect2(x + 12, 386 + category * 56, width - 24, 43), func():
				values[category][i] = (values[category][i] + 1) % names[category].size()
				if i == 0: costume = player_outfits[0]; backpack = player_packs[0]
				save_options(); show_players(idx)))
		controls.append(button(modal, "ريموت" if remote_player == i else ("يد متصلة" if slots[i] in Input.get_connected_joypads() else "يد تحكم"), Rect2(x + 12, 500, width - 24, 46), func():
			remote_player = -1 if remote_player == i else i
			save_options()
			show_players(i * 3 + 2)))
	var done := button(modal, "تم اختيار الملابس", Rect2(452, 579, 376, 65), return_to_play_menu, true)
	done.name = "ConfirmRacers"
	if focus_index >= 0 and focus_index < controls.size(): controls[focus_index].grab_focus()
	else: done.grab_focus()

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

func show_tv_worlds() -> void:
	selection_surface("عوالم آدم", Worlds.NAMES[level], "worlds")
	var current: Button
	for world in range(5):
		var x := 68.0 + world * 231
		var card := box(modal, Rect2(x, 155, 218, 401), Summit.WORLDS[world], Summit.INK, 24)
		card.name = "World%d" % world
		var style := card.get_theme_stylebox("panel") as StyleBoxFlat
		if level / 3 == world: style.border_color = Summit.HONEY
		label(card, Worlds.WORLDS[world], Rect2(3, 9, 212, 48), 29)
		island(card, world, Rect2(8, 61, 202, 241))
		for chapter in range(3):
			var id := world * 3 + chapter
			var choice := chapter_button(modal, id, Rect2(x + 13 + chapter * 67, 473, 57, 57))
			if level == id: current = choice
	var back := button(modal, "رجوع", Rect2(478, 576, 324, 65), return_to_play_menu)
	if current.disabled: back.grab_focus()
	else: current.grab_focus()

func show_updates() -> void:
	state = "updates"; clear_modal(); hud.hide()
	for view in views: view.hide()
	var r := centered_sheet(696)
	box(modal, r, Color("fff9e9"), Color.TRANSPARENT, 24)
	label(modal, "تحديث اللعبة", Rect2(r.position + Vector2(20, 30), Vector2(r.size.x - 40, 65)), 34)
	label(modal, "الإصدار الحالي " + updater.VERSION, Rect2(r.position + Vector2(20, 110), Vector2(r.size.x - 40, 45)), 22)
	var message := label(modal, updater.status, Rect2(r.position + Vector2(30, 180), Vector2(r.size.x - 60, 140)), 23)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var action := button(modal, "جارٍ العمل…" if updater.busy else ("تثبيت التحديث" if updater.install_ready else ("تنزيل التحديث" if not updater.asset.is_empty() else "تحقق من التحديثات")), Rect2(r.position + Vector2(25, 350), Vector2(r.size.x - 50, 64)), func():
		if updater.install_ready: updater.install()
		elif not updater.asset.is_empty():
			if OS.get_name() == "Android": updater.download()
			else: OS.shell_open(updater.RELEASES)
		else: updater.check_update(), true)
	action.disabled = updater.busy
	var note := label(modal, "يتطلب الإنترنت. تثبيت Android يحتاج تأكيد النظام." if OS.get_name() == "Android" else "على هذا الجهاز تفتح التنزيلات في GitHub؛ iPhone يحتاج توزيع Apple.", Rect2(r.position + Vector2(30, 435), Vector2(r.size.x - 60, 88)), 18)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var back := button(modal, "رجوع", Rect2(r.position + Vector2(25, r.size.y - 90), Vector2(r.size.x - 50, 58)), show_settings)
	if updater.busy: back.grab_focus()
	else: action.grab_focus()
