extends Sprite2D
const OUTFITS := ["الطيّار", "المتسابق", "الكشّاف", "رائد الفضاء"]
const PACKS := ["ذهبية", "مرجانية", "بنفسجية"]
const PACK_COLORS := [Color("ffbf35"), Color("ff7158"), Color("ba83ff")]
const CHARACTER_SHADER = preload("res://scripts/character.gdshader")
const PREVIEW_PATH := "res://assets/characters/adam-wardrobe.png"
const PREVIEW_SCALE := 2
const CHARACTER_PATHS := ["res://assets/characters/adam-pilot-v13.png", "res://assets/characters/adam-rally-v13.png", "res://assets/characters/adam-ranger-v13.png", "res://assets/characters/adam-space-v13.png"]

# The first two cells are shared by both sequences. Every drawing has the
# same sole pivot, including the two contact poses at either end of a jump.
enum Jump { SPORT, REACH }
enum Step { LOAD, PUSH, RISE, APEX, TUCK, FALL, EXTEND, LAND }
const IDLE := 0
const VICTORY_FRAME := 1
const STRIDE := 8
const CELL := Vector2i(256, 464)
const SOLES := Vector2(128, 442)
const HEIGHT := 404.0
const ENDLESS_SECTION := 16

func _init() -> void:
	hframes = 6
	vframes = 3
	centered = false
	offset = -SOLES
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

static func jump_for_stage(level: int, endless_floor: int = -1) -> Jump:
	# Use the absolute floor in endless mode. Recycling old rows must not
	# switch the drawing while the player is in the air.
	var section := level if endless_floor < 0 else floori(float(endless_floor) / ENDLESS_SECTION)
	return Jump.SPORT if section % 2 == 0 else Jump.REACH

static func jump_frame(jump: Jump, step: Step) -> int:
	return 2 + jump * STRIDE + step

static func airborne_step(t: float) -> Step:
	# Phase comes from vertical velocity, with the apex at 0.5. Leave time
	# to read the silhouette at the apex and flatten both feet on descent.
	if t < 0.045: return Step.LOAD
	if t < 0.12: return Step.PUSH
	if t < 0.27: return Step.RISE
	if t < 0.53: return Step.APEX
	if t < 0.64: return Step.TUCK
	if t < 0.74: return Step.FALL
	return Step.EXTEND

func style(row: int, pack: int) -> void:
	texture = load(CHARACTER_PATHS[clampi(row, 0, CHARACTER_PATHS.size() - 1)])
	_set_pack(self, pack, false)

# The standing poses share one higher-resolution strip. Only outfit selection
# needs it. Keep the jumping sprites and their landing pivots independent.
static func outfit_preview(row: int, pack: int, height: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = "OutfitPreview"
	sprite.texture = load(PREVIEW_PATH)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.hframes = OUTFITS.size()
	sprite.frame = clampi(row, 0, sprite.hframes - 1)
	sprite.centered = false
	sprite.offset = -SOLES * PREVIEW_SCALE
	sprite.scale = Vector2.ONE * (height / (HEIGHT * PREVIEW_SCALE))
	_set_pack(sprite, pack, true)
	return sprite

static func _set_pack(sprite: Sprite2D, pack: int, preview: bool) -> void:
	if pack == 0:
		sprite.material = null
		return
	if sprite.material == null:
		sprite.material = ShaderMaterial.new()
		sprite.material.shader = CHARACTER_SHADER
		sprite.material.set_shader_parameter("wardrobe_preview", preview)
	sprite.material.set_shader_parameter("pack_palette", pack)

# A small, velocity-driven secondary motion is confined to the back of
# the jacket and shoulder straps. Leave the face and boot pivot untouched.
func pack_motion(velocity: Vector2, impact: float, reduced: bool) -> void:
	if material == null:
		if reduced: return
		material = ShaderMaterial.new()
		material.shader = CHARACTER_SHADER
	var lag := clampf(velocity.y / 1200.0, -1.0, 1.0) - 0.6 * impact
	material.set_shader_parameter("fabric_lag", 0.0 if reduced else lag)

func face(direction: float, height: float) -> void:
	# Reflect around the collision point instead of the texture midpoint.
	var size := height / HEIGHT
	transform = Transform2D(Vector2(-size if direction < 0 else size, 0), Vector2(0, size), position)

func flight(jump: Jump, phase: float) -> void:
	frame = jump_frame(jump, airborne_step(phase))

func demonstrate(jump: Jump, seconds: float) -> float:
	# Keep the preview on the same drawings and timing as a normal jump.
	var t := seconds - 0.42
	if t < 0.0:
		frame = IDLE if t < -0.12 else jump_frame(jump, Step.LOAD)
	elif t < 1.0:
		flight(jump, t)
		return 4.0 * t * (1.0 - t)
	else:
		frame = jump_frame(jump, Step.LAND) if t < 1.12 else IDLE
	return 0.0
