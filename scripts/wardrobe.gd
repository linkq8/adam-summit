extends Node2D
const OUTFITS := ["الطيّار", "المتسابق", "الكشّاف", "رائد الفضاء"]
const OUTFIT_COST := [0, 0, 45, 120]
const PACKS := ["ذهبية", "مرجانية", "بنفسجية"]
const PACK_COLORS := [Color("ffbf35"), Color("ff7158"), Color("ba83ff")]
const PACK_COST := [0, 60, 150]
const CHARACTER_SHADER = preload("res://scripts/character.gdshader")
const CHARACTER_PATHS := ["res://assets/characters/adam-pilot-v12.png", "res://assets/characters/adam-rally-v12.png", "res://assets/characters/adam-ranger-v12.png", "res://assets/characters/adam-space-v12.png"]
const Pose = preload("res://scripts/jump_pose.gd")
const HEIGHT := 404.0
const VICTORY_FRAME := 8
const SAMPLES := 120
const CONTACT_STEPS := 12
# Only geometry is shared. Texture, palette and facing belong to each player.
static var poses := {}
var texture: Texture2D
var outfit := 0
var current: Pose
var pose_id := -1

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

func style(row: int, pack: int) -> void:
	outfit = clampi(row, 0, 3)
	texture = load(CHARACTER_PATHS[outfit])
	if pack == 0:
		material = null
		return
	if material == null:
		material = ShaderMaterial.new()
		material.shader = CHARACTER_SHADER
	material.set_shader_parameter("pack_palette", pack)

func face(direction: float, height: float) -> void:
	# Setting negative X scale alone can decompose into a 180-degree
	# rotation plus negative Y when Godot updates the transform.
	var size := height / HEIGHT
	transform = Transform2D(Vector2(-size if direction < 0 else size, 0), Vector2(0, size), position)

func pose(frame: int) -> void:
	if frame > 0 and frame < 7:
		flight([0.0, 0.09, 0.23, 0.38, 0.5, 0.61, 0.77][frame], frame)
	else:
		ground(1.0 if frame == 7 else 0.0, frame == VICTORY_FRAME)

func ground(bend: float, victory := false) -> void:
	var step := roundi(clampf(bend, 0, 1) * CONTACT_STEPS)
	var frame := VICTORY_FRAME if victory else (7 if step else 0)
	var id := SAMPLES + 1 + (CONTACT_STEPS + 1 if victory else step)
	_show_pose(id, frame, 0.0, float(step) / CONTACT_STEPS)

func flight(phase: float, frame: int) -> void:
	var id := roundi(clampf(phase, 0, 1) * SAMPLES)
	var t := float(id) / SAMPLES
	_show_pose(id, frame, t, 1.0 - smoothstep(0, 0.10, t))

func _show_pose(id: int, frame: int, t: float, bend: float) -> void:
	var key := outfit * (SAMPLES + CONTACT_STEPS + 3) + id
	if pose_id == key: return
	set_meta("frame", frame)
	pose_id = key
	if not poses.has(key):
		var ready := bend if id > SAMPLES else 1.0
		poses[key] = Pose.new(outfit, t, bend, ready, frame == VICTORY_FRAME)
	current = poses[key]
	queue_redraw()

func _draw() -> void:
	if current != null: current.submit(self, texture)
