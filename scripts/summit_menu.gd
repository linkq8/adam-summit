extends RefCounted
# All large illustrations are loaded on demand and released on leaving the menu.
const SKY := "res://assets/ui/summit-sky-v3.png"
const PHONE := "res://assets/ui/summit-phone-v3.png"
const TITLE := "res://assets/ui/summit-logo-v3.png"
const LEDGE := "res://assets/ui/summit-ledge-v3.png"
const KEYS := "res://assets/ui/summit-keys-v3.png"
const INK := Color("103951")
const PAPER := Color("fff9e9")
const MINT := Color("a7efe0")
const HONEY := Color("ffcb46")
const RIBBON := Color("11495f")
const FOCUS := Color("fffde2")
const WORLDS := [Color("e0f6da"), Color("fff2d8"), Color("ddf6ff"), Color("ffe7cb"), Color("e5e0fc")]
const PLAQUES := [Rect2(6, 457, 1762, 381), Rect2(6, 45, 1762, 381)]
const OUTFITS := [Color("d6edff"), Color("ffe3be"), Color("cef4da"), Color("e7dbff")]

var sky: Texture2D
var portrait_sky := false
var keys: Texture2D
var styles: Dictionary = {}

func release() -> void:
	if sky == null and keys == null: return
	sky = null
	keys = null
	styles.clear()

func background(canvas: Node2D, area: Vector2, section: String) -> void:
	var tall := area.x / area.y < 0.89
	if sky == null or portrait_sky != tall:
		portrait_sky = tall
		sky = load(PHONE if tall else SKY)
	var extent := sky.get_size() * maxf(area.x / sky.get_width(), area.y / sky.get_height())
	canvas.draw_texture_rect(sky, Rect2((area - extent) * 0.5, extent), false)
	if section not in ["lobby", "setup"]:
		canvas.draw_rect(Rect2(Vector2.ZERO, area), Color("06395966") if section in ["players", "worlds", "wardrobe"] else Color("0639598a"))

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

static func ledge(parent: Control, feet: Vector2, width: float) -> void:
	# The artist's top lawn crosses the middle at y=292 of 724 texels.
	var art := picture(parent, LEDGE, Rect2(feet - Vector2(width * 0.5, width * 292.0 / 2172.0), Vector2(width, width / 3.0)))
	art.name = "SummitLedge"

static func paper(panel: Panel) -> void:
	var surface := panel.get_theme_stylebox("panel") as StyleBoxFlat
	surface.set_corner_radius_all(30)
	surface.set_border_width_all(4)
	surface.border_color = RIBBON
	surface.shadow_color = Color("092d4a55")
	surface.shadow_size = 9
	surface.shadow_offset = Vector2(0, 5)

# A single shared atlas, two measured slabs, and live Arabic labels. Reuse
# resources across all the buttons inside the same menu session.
func plaque(button: Button, gold: bool) -> void:
	if keys == null: keys = load(KEYS)
	var id := int(gold)
	if not styles.has(id):
		var states := {}
		for kind in ["normal", "hover", "pressed", "disabled"]:
			var skin := StyleBoxTexture.new()
			skin.texture = keys
			skin.region_rect = PLAQUES[id]
			skin.set_content_margin_all(3)
			skin.content_margin_left = 21
			skin.content_margin_right = 21
			match kind:
				"hover": skin.modulate_color = Color(1.09, 1.06, 1.02)
				"pressed": skin.modulate_color = Color("e4d7bb")
				"disabled": skin.modulate_color = Color("b6c6cb")
			states[kind] = skin
		styles[id] = states
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for kind in styles[id]:
		button.add_theme_stylebox_override(kind, styles[id][kind])
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.set_meta("plaque", true)

static func mark(choice: Button, locked: bool, diameter: float, inside: bool = false) -> void:
	var icon := TextureRect.new()
	var sprite := AtlasTexture.new()
	sprite.atlas = preload("res://assets/ui/summit-status.svg")
	sprite.region = Rect2(64 if locked else 0, 0, 64, 64)
	sprite.filter_clip = true
	icon.name = "Locked" if locked else "Selected"
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture = sprite
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size = Vector2.ONE * diameter
	icon.position = Vector2(choice.size.x - diameter - 12, 12) if inside else Vector2(choice.size.x - diameter, -7)
	choice.add_child(icon)

static func on_sky(caption: Label, gold: bool = false) -> void:
	caption.add_theme_color_override("font_color", HONEY if gold else PAPER)
	caption.add_theme_color_override("font_outline_color", INK)
	caption.add_theme_constant_override("outline_size", 8 if caption.get_theme_font_size("font_size") > 35 else 5)
	caption.add_theme_color_override("font_shadow_color", INK)
	caption.add_theme_constant_override("shadow_offset_y", 2)
