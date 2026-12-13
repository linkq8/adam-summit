extends "res://scripts/canvas_batch.gd"

# A pose is one textured triangle list. All joints are in unscaled character
# coordinates relative to the midpoint of the grounded soles, positive Y down.
const ATLAS := Vector2(1536, 1280)
const HEM := [551, 554, 532, 548]
const COLLAR := [66, 80, 81, 90]
const SOLE := [1220, 1223, 1226, 1210]
const FAR := Color(0.85, 0.86, 0.92)
var outfit: int
var pelvis: Vector2
var neck: Vector2
var pitch: float
var gaze: float
var trailing_foot: Vector2
var front_foot: Vector2
var fist: Vector2

func _init(suit: int, t: float, compression: float, ready: float, victory: bool) -> void:
	outfit = suit
	# One arm drive and one knee drive per jump. The elbow leads the hand,
	# then the feet unfold before the next platform, even on a short arc.
	var reach := smoothstep(0.00, 0.32, t) * (1.0 - smoothstep(0.48, 0.78, t))
	var hand := smoothstep(0.02, 0.285, t) * (1.0 - smoothstep(0.515, 0.79, t))
	var tuck := smoothstep(0.08, 0.41, t) * (1.0 - smoothstep(0.46, 0.72, t))
	var push := smoothstep(0.00, 0.12, t) * (1.0 - smoothstep(0.15, 0.43, t))
	var descend := smoothstep(0.46, 0.72, t)
	pelvis = Vector2(-7, -155 + compression * 14 - push * 3)
	pitch = ready * 0.03 + 0.078 * compression + 0.10 * tuck
	neck = pelvis + Vector2(5, -111).rotated(pitch)
	# Keep the chin on the collar. Look towards the climb, then towards
	# the approaching surface, without locking the crown in world space.
	gaze = 0.48 * pitch - 0.14 * hand + 0.047 * descend
	if victory:
		reach = 1.0
		hand = 1.0
	var shoulder := pelvis + Vector2(36, -92).rotated(pitch)
	var elbow := shoulder + Vector2.DOWN.rotated(-0.19 - 0.03 * ready - 2.08 * reach) * 60
	var forearm := Vector2.DOWN.rotated(-0.31 - 0.93 * ready - (2.00 if not victory else 2.93) * hand)
	fist = elbow + forearm * 75
	_arm(false, shoulder, elbow, forearm)
	var pack := pelvis + Vector2(-43, -53).rotated(pitch)
	_piece(Rect2(485,75,340,456), Vector2(660,302), pack, Vector2(-0.30,0.29), pitch)
	if outfit == 0:
		_piece(Rect2(825,205,422,224), Vector2(1190,277), neck - Vector2(24,0),
			Vector2.ONE * 0.285, -0.43 - push * 0.31 + 0.46 * descend * (1.0 - smoothstep(0.72, 0.94, t)) + 0.21 * tuck)
	var toe_off := smoothstep(0, 0.12, t) * (1.0 - smoothstep(0.46, 0.72, t))
	front_foot = Vector2(26 + 3 * tuck, -46 * tuck - 9 * toe_off)
	trailing_foot = Vector2(-26 - 6 * tuck, -7 * toe_off - 3 * tuck)
	_leg(false, front_foot, 0.18 * push - 0.12 * tuck)
	_leg(true, trailing_foot, 0.15 * push + 0.23 * tuck)
	var height := float(HEM[outfit] - COLLAR[outfit])
	_piece(Rect2(25,38,450,540), Vector2(255,HEM[outfit]), pelvis + Vector2(0,12).rotated(pitch),
		Vector2(0.29, 137.0 / height), pitch)
	shoulder = pelvis + Vector2(-42, -90).rotated(pitch)
	elbow = shoulder + Vector2.DOWN.rotated(0.21 + ready * 0.16 + 0.64 * reach) * 55
	forearm = Vector2.DOWN.rotated(-0.22 - 0.46 * ready - 0.51 * hand)
	_arm(true, shoulder, elbow, forearm)
	if ready < 0.55:
		_piece(Rect2(1250,32,284,426), Vector2(1378,427), neck, Vector2.ONE * 0.351, gaze)
	else:
		_piece(Rect2(1250,510,284,426), Vector2(1398,903), neck, Vector2.ONE * 0.355, gaze)

func _arm(near: bool, shoulder: Vector2, elbow: Vector2, direction: Vector2) -> void:
	var x := 44 if near else 307
	var root := Vector2(157 if near else 412, 766)
	var hinge := Vector2(138 if near else 417, 940)
	var radius := 62.0 if outfit == 0 or outfit == 3 else 43.0
	var wrist := Vector2(140 if near else 425, 1087)
	var tint := Color.WHITE if near else FAR
	_bone(Rect2(x,675,218,302), root, hinge, shoulder, elbow, 0.306, tint, radius)
	_bone(Rect2(x,907,218,316), hinge, wrist, elbow, elbow + direction * 45, 0.306, tint, -radius)

func _leg(near: bool, foot: Vector2, roll: float) -> void:
	var x := 592 if near else 915
	var root := Vector2(730 if near else 1057,735)
	var hinge := Vector2(709 if near else 1049,923)
	var radius := 72.0
	var boot := Vector2(691 if near else 1043,1086)
	var hip := pelvis + Vector2(-22 if near else 24, 0)
	var ankle := foot - Vector2(12 if near else 7, 39).rotated(roll)
	# Two equal links, solving towards the front of the body. The ankle
	# target stays fixed through the compression instead of sliding out.
	var half := (ankle - hip) * 0.5
	var knee := hip + half + half.orthogonal().normalized() * sqrt(maxf(0, 59.0 * 59.0 - half.length_squared()))
	var tint := Color.WHITE if near else FAR
	_bone(Rect2(x,876,280,232), hinge, boot, knee, ankle, 0.315, tint, -radius)
	_bone(Rect2(x,642,280,325), root, hinge, hip, knee, 0.315, tint, radius)
	_piece(Rect2(x,1063,280,178), boot, ankle, Vector2(0.295, 39.0 / (SOLE[outfit] - 1086)), roll, tint)

func _bone(rect: Rect2, a: Vector2, b: Vector2, start: Vector2, end: Vector2, width: float, tint: Color, cap: float) -> void:
	var direction := end - start
	var axis := b - a
	var size := Vector2(width, direction.length() / axis.length())
	# Round the shared joint in texture space. A rectangular cut would
	# expose the corners of the sleeve or trouser leg as the joint bends.
	var basis := Transform2D((axis * size).angle_to(direction), size, 0, start)
	var joint := b if cap > 0 else a
	var edge := rect.position.y if cap > 0 else rect.end.y
	var path := PackedVector2Array([Vector2(rect.position.x, edge), Vector2(rect.end.x, edge),
		Vector2(rect.end.x, joint.y)])
	for i in 9:
		var arc := Vector2.from_angle(PI * i / 8.0)
		path.append(joint + arc * Vector2(absf(cap), cap))
	path.append(Vector2(rect.position.x, joint.y))
	var center := vertex(basis * (joint - a), tint, joint / ATLAS)
	for pt in path:
		vertex(basis * (pt - a), tint, pt / ATLAS)
	for i in path.size():
		tri(center, center + 1 + i, center + 1 + (i + 1) % path.size())

func _piece(rect: Rect2, pivot: Vector2, at: Vector2, size: Vector2, angle: float, tint := Color.WHITE) -> void:
	var basis := Transform2D(angle, size, 0, at)
	var a := vertex(basis * (rect.position - pivot), tint, rect.position / ATLAS)
	var b := Vector2(rect.end.x, rect.position.y)
	var d := Vector2(rect.position.x, rect.end.y)
	vertex(basis * (b - pivot), tint, b / ATLAS)
	vertex(basis * (rect.end - pivot), tint, rect.end / ATLAS)
	vertex(basis * (d - pivot), tint, d / ATLAS)
	tri(a, a + 1, a + 2)
	tri(a, a + 2, a + 3)
