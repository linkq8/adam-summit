extends Button

const Art = preload("res://scripts/summit_menu.gd")

# Keyboard and remote focus move independently of the saved value.
func _draw() -> void:
	if not has_meta("kind"): return
	var kind: String = get_meta("kind")
	var active := has_focus() or is_hovered() or button_pressed
	var line := Art.MINT if active and not disabled else Color("5885b66b")
	if kind == "row":
		draw_line(Vector2(8, size.y - 1), size - Vector2(8, 1), line, 3 if active else 1)
	if disabled: return
	if kind == "orbit" or kind == "swatch":
		var radius := minf(size.x, size.y) * 0.5
		if active: draw_arc(size / 2, radius + 2, 0, TAU, 64, Art.PAPER, 3, true)
		return
	if kind == "shortcut":
		if active:
			draw_line(Vector2(size.x * 0.19, size.y - 2), Vector2(size.x * 0.81, size.y - 2), Art.MINT, 3, true)
			draw_star(Vector2(size.x * 0.15, size.y * 0.22), 9, Art.MINT)
		return
	if not active: return
	if kind == "launch":
		draw_star(Vector2(5, size.y * 0.45), 12, Art.PAPER)
		draw_star(Vector2(size.x - 5, size.y * 0.45), 12, Art.PAPER)
	elif kind != "row":
		draw_line(Vector2(size.x * 0.18, size.y - 3), Vector2(size.x * 0.82, size.y - 3), Art.MINT, 3, true)
		draw_star(Vector2(size.x * 0.5, size.y - 3), 6, Art.MINT)
	else:
		draw_star(Vector2(8, size.y * 0.5), 8, Art.MINT)

func draw_star(at: Vector2, radius: float, tint: Color) -> void:
	var points := PackedVector2Array()
	for i in range(8):
		points.append(at + Vector2.UP.rotated(i * PI / 4) * radius * (0.39 if i % 2 else 1.0))
	draw_colored_polygon(points, tint)
