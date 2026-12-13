extends RefCounted
const GARMENTS := "res://assets/ui/outfit-icons.png"
const SKY := "res://assets/ui/luna-night.png"
const PHONE := "res://assets/ui/luna-portrait.png"
const MAP := "res://assets/ui/luna-atlas.png"
const TITLE := "res://assets/ui/luna-title.png"
const LEDGE := "res://assets/ui/luna-cloud.png"
const MODES := "res://assets/ui/luna-modes.png"
const KEYS := "res://assets/ui/launch.svg"
const ICONS := preload("res://assets/ui/luna-icons.svg")
const INK := Color("071941")
const PAPER := Color("fff5d9")
const MINT := Color("85f4e1")
const GOLD := Color("ffcf57")
const MIST := Color("c2daf8")
const OUTFITS := [Color("62bcff"), Color("ff8f7a"), Color("56e0b2"), Color("bf9aff")]
var sky: Texture2D
var keys: Texture2D
var styles: Dictionary = {}

func release() -> void:
	sky = null
	keys = null
	styles.clear()

func background(canvas: Node2D, area: Vector2, section: String) -> void:
	var wide := area.aspect() >= 1.11
	var path := (SKY if wide else PHONE) if section == "lobby" else MAP
	if sky == null or sky.resource_path != path:
		sky = load(path)
	var extent := sky.get_size() * maxf(area.x / sky.get_width(), area.y / sky.get_height())
	var origin := (area - extent) * 0.5
	if section == "lobby":
		# Keep the moon behind the hero, including on square, unfolded displays.
		if wide:
			origin.x = (area.x - extent.x) * 0.32
		else:
			origin.y = area.y * 0.44 - extent.y * 0.434
			origin.y = clampf(origin.y, area.y - extent.y, 0)
	canvas.draw_texture_rect(sky, Rect2(origin, extent), false)

static func picture(parent: Control, path: String, rect: Rect2) -> TextureRect:
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.texture = load(path)
	art.position = rect.position
	art.size = rect.size
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(art)
	return art

static func ledge(parent: Control, feet: Vector2, width: float) -> TextureRect:
	var art := picture(parent, LEDGE, Rect2(feet - Vector2(width * 0.5, width * 0.115), Vector2(width, width / 3.0)))
	art.name = "SummitLedge"
	return art

static func icon_frame(id: int) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = ICONS
	a.region = Rect2(id * 128, 0, 128, 128)
	a.filter_clip = true
	return a

static func icon(parent: Control, id: int, center: Vector2, diameter: float, color := PAPER) -> TextureRect:
	var art := TextureRect.new()
	art.texture = icon_frame(id)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.size = Vector2.ONE * diameter
	art.position = center - art.size / 2
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.modulate = color
	parent.add_child(art)
	return art

func launch_button(b: Button) -> void:
	if keys == null:
		keys = load(KEYS)
		for pressed in [false, true]:
			var style := StyleBoxTexture.new()
			style.texture = keys
			style.region_rect = Rect2(Vector2.ZERO, keys.get_size())
			style.modulate_color = Color("ffbe81") if pressed else Color.WHITE
			style.set_content_margin_all(0)
			styles[pressed] = style
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.set_meta("kind", "launch")
	for kind in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(kind, styles[kind == "pressed" or kind == "disabled"])

# Each icon shows the garment and its identifying accessory, without the
# character. Keep the atlas out of gameplay when the menu is closed.
static func garment(parent: Control, id: int, center: Vector2, diameter: float) -> TextureRect:
	var frame := AtlasTexture.new()
	frame.atlas = load(GARMENTS)
	var cell := frame.atlas.get_size() / 2.0
	# The astronaut's left cuff extends across the centre seam.
	var rect := Rect2(Vector2(id % 2, id / 2) * cell, cell)
	if id == 2: rect = rect.grow_individual(-0.015 * cell.x, 0, -0.034 * cell.x, 0)
	if id == 3: rect = rect.grow_individual(0.007 * cell.x, 0, -0.014 * cell.x, 0)
	frame.region = rect
	frame.filter_clip = true
	var art := TextureRect.new()
	art.name = "Garment%d" % id
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.texture = frame
	art.size = Vector2.ONE * diameter
	art.position = center - art.size * 0.5
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(art)
	return art

static func mark(choice: Button, locked: bool, diameter: float) -> void:
	var art := TextureRect.new()
	var sprite := AtlasTexture.new()
	sprite.atlas = preload("res://assets/ui/summit-status.svg")
	sprite.region = Rect2(64 if locked else 0, 0, 64, 64)
	sprite.filter_clip = true
	art.name = "Locked" if locked else "Selected"
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture = sprite
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.size = Vector2.ONE * diameter
	art.position = Vector2(choice.size.x - diameter + 3, -4)
	choice.add_child(art)

static func mode_art(parent: Control, id: int, center: Vector2, diameter: float) -> TextureRect:
	var frame := AtlasTexture.new()
	frame.atlas = load(MODES)
	var cell := frame.atlas.get_width() / 3.0
	frame.region = Rect2((id % 3) * cell, (id / 3) * cell, cell, cell)
	frame.filter_clip = true
	var illustration := TextureRect.new()
	illustration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	illustration.texture = frame
	illustration.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	illustration.mouse_filter = Control.MOUSE_FILTER_IGNORE
	illustration.size = Vector2.ONE * diameter
	illustration.position = center - illustration.size / 2
	parent.add_child(illustration)
	return illustration

static func course_line(parent: Control, start: Vector2, end: Vector2, rise: float) -> void:
	var dash := Line2D.new()
	dash.width = 3
	dash.default_color = Color("9cdfff9c")
	dash.antialiased = true
	for i in range(25):
		var t := i / 24.0
		dash.add_point(start.lerp(end, t) - Vector2(0, sin(t * PI) * rise))
	parent.add_child(dash)
	for step in [0.25, 0.5, 0.75]:
		var dot := Polygon2D.new()
		dot.color = GOLD
		dot.polygon = PackedVector2Array([Vector2(0,-6),Vector2(4,0),Vector2(0,6),Vector2(-4,0)])
		dot.position = start.lerp(end, step) - Vector2(0, sin(step * PI) * rise)
		dash.add_child(dot)
