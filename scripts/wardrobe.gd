extends RefCounted
const OUTFITS := ["الطيّار", "المتسابق", "الكشّاف", "رائد الفضاء"]
const OUTFIT_COST := [0, 0, 45, 120]
const PACKS := ["ذهبية", "مرجانية", "بنفسجية"]
const PACK_COLORS := [Color("ffbf35"), Color("ff7158"), Color("ba83ff")]
const PACK_COST := [0, 60, 150]
const CHARACTER_SHADER = preload("res://scripts/character.gdshader")
const CHARACTER_PATHS := ["res://assets/characters/adam-pilot-v10.png", "res://assets/characters/adam-rally-v10.png", "res://assets/characters/adam-ranger-v10.png", "res://assets/characters/adam-space-v10.png"]
# Measured in the unscaled 3 x 3 source sheets. Sole positions are normalized
# inside each cell. Keep the same visible standing height across all outfits.
const CELL_PX := 418.0
# Nonuniform row gutters. The extended first and last poses share no
# source pixels with their neighbors, even at the fingertips and soles.
const ROW_START := [0, 0, 0, 423, 418, 418, 836, 836, 834]
const ROW_END := [423, 418, 418, 836, 836, 834, 1254, 1254, 1254]
const STANDING_PX := [405, 406, 410, 407]
const FOOT_ANCHORS := [
	[Vector2(0.5203349, 0.9976359), Vector2(0.4354067, 0.992823), Vector2(0.4282297, 0.9712919), Vector2(0.5227273, 0.9733656), Vector2(0.4593301, 0.9545455), Vector2(0.4497608, 0.9807692), Vector2(0.465311, 0.9784689), Vector2(0.4880383, 0.9832536), Vector2(0.5023923, 0.9785714)],
	[Vector2(0.5167464, 0.9881797), Vector2(0.4318182, 0.9808612), Vector2(0.4138756, 0.9736842), Vector2(0.5095694, 0.9927361), Vector2(0.4425837, 0.9736842), Vector2(0.4401914, 0.9951923), Vector2(0.4665072, 0.9808612), Vector2(0.4712919, 0.9808612), Vector2(0.507177, 0.9809524)],
	[Vector2(0.5143541, 0.9952719), Vector2(0.4222488, 0.9904306), Vector2(0.4126794, 0.9641148), Vector2(0.5107656, 0.9927361), Vector2(0.4449761, 0.9569378), Vector2(0.4413876, 0.9903846), Vector2(0.4461722, 0.9904306), Vector2(0.4629187, 0.9904306), Vector2(0.4868421, 0.9904762)],
	[Vector2(0.4904306, 0.9929078), Vector2(0.4258373, 0.9904306), Vector2(0.4330144, 0.9760766), Vector2(0.4916268, 0.9854722), Vector2(0.4413876, 0.9641148), Vector2(0.4473684, 0.9807692), Vector2(0.4389952, 0.9808612), Vector2(0.4712919, 0.9784689), Vector2(0.5011962, 0.9809524)],
]
const VICTORY_FRAME := 8
# Keep the head still relative to the arc as the legs tuck up in flight.
# At contact the anchor returns to the actual soles.
# Y is measured relative to a common sole line at CELL_PX, accounting for
# each frame’s transparent bottom margin and variable row height.
const CROWN := [
	[Vector2(170, 37), Vector2(173, 45), Vector2(173, 26), Vector2(161, 47), Vector2(175, 29), Vector2(168, 28)],
	[Vector2(168, 43), Vector2(171, 47), Vector2(167, 23), Vector2(158, 41), Vector2(171, 27), Vector2(154, 26)],
	[Vector2(165, 36), Vector2(167, 47), Vector2(172, 19), Vector2(158, 46), Vector2(168, 23), Vector2(163, 24)],
	[Vector2(166, 39), Vector2(169, 43), Vector2(155, 24), Vector2(153, 41), Vector2(166, 34), Vector2(149, 26)],
]

static func airborne_offset(outfit: int, frame: int, flip: bool) -> Vector2:
	if frame < 1 or frame >= 6: return Vector2.ZERO
	var head: Vector2 = CROWN[outfit][frame - 1]
	var extension: Vector2 = CROWN[outfit][5]
	var dx: float = extension.x - head.x + CELL_PX * (FOOT_ANCHORS[outfit][frame].x - FOOT_ANCHORS[outfit][6].x)
	return Vector2(-dx if flip else dx, extension.y - head.y)

static func flight_frame(velocity: float, squash: float, hold: float, finish: float) -> int:
	if finish >= 0: return VICTORY_FRAME
	if hold > 0: return 7
	return jump_frame(velocity, squash)

static func jump_frame(velocity_y: float, squash: float) -> int:
	if squash >= 0.89: return 7
	if velocity_y < -800: return 1
	if velocity_y < -440: return 2
	if velocity_y < -120: return 3
	if velocity_y < 120: return 4
	if velocity_y < 360: return 5
	return 6

static func cell_size(sprite: Sprite2D) -> Vector2:
	return sprite.region_rect.size if sprite.region_enabled else sprite.texture.get_size() / 3.0

static func style(sprite: Sprite2D, outfit: int, pack: int) -> void:
	sprite.set_meta("outfit", clampi(outfit, 0, 3))
	sprite.texture = load(CHARACTER_PATHS[clampi(outfit, 0, 3)])
	if pack == 0:
		sprite.material = null
		return
	if sprite.material == null or sprite.material.shader != CHARACTER_SHADER:
		sprite.material = ShaderMaterial.new()
		sprite.material.shader = CHARACTER_SHADER
	sprite.material.set_shader_parameter("pack_palette", pack)

static func pose(sprite: Sprite2D, frame: int) -> void:
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_filter_clip_enabled = true
	var rect := Rect2((frame % 3) * CELL_PX, ROW_START[frame], CELL_PX, ROW_END[frame] - ROW_START[frame])
	sprite.region_rect = rect
	sprite.set_meta("frame", frame)
	align_feet(sprite)

static func face(sprite: Sprite2D, direction: int) -> void:
	if sprite.flip_h == (direction < 0): return
	sprite.flip_h = direction < 0
	align_feet(sprite)

static func align_feet(sprite: Sprite2D) -> void:
	var anchor: Vector2 = FOOT_ANCHORS[int(sprite.get_meta("outfit", 0))][int(sprite.get_meta("frame", 0))]
	if sprite.flip_h: anchor.x = 1.0 - anchor.x
	sprite.offset = -anchor * cell_size(sprite)

static func scale_for(sprite: Sprite2D, height: float) -> float:
	return height / float(STANDING_PX[int(sprite.get_meta("outfit", 0))])
