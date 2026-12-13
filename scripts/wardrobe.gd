extends Sprite2D
const OUTFITS := ["الطيّار", "المتسابق", "الكشّاف", "رائد الفضاء"]
const OUTFIT_COST := [0, 0, 45, 120]
const PACKS := ["ذهبية", "مرجانية", "بنفسجية"]
const PACK_COLORS := [Color("ffbf35"), Color("ff7158"), Color("ba83ff")]
const PACK_COST := [0, 60, 150]
const CHARACTER_SHADER = preload("res://scripts/character.gdshader")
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
	if pack == 0:
		material = null
		return
	if material == null:
		material = ShaderMaterial.new()
		material.shader = CHARACTER_SHADER
	material.set_shader_parameter("pack_palette", pack)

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
