extends Button
# Focus is independent of the persisted gold selection. The two white
# pennants remain legible against both the painted sky and the cream panels.
func _draw() -> void:
	if disabled: return
	if has_meta("plaque"):
		if has_focus():
			for side in [-1, 1]:
				var anchor := Vector2(4 if side < 0 else size.x - 4, size.y * 0.5)
				var radius := clampf(size.y * 0.18, 9.0, 17.0)
				var tip := anchor + Vector2(-side * radius * 0.95, 0)
				var top := anchor + Vector2(side * radius * 0.45, -radius)
				var base := anchor + Vector2(side * radius * 0.45, radius)
				draw_colored_polygon(PackedVector2Array([top, tip, base]), Color("fffde2"))
				draw_polyline(PackedVector2Array([top, tip, base, top]), Color("103951"), 2.8, true)
		return
	if not has_focus() or has_node("ActionIcon") or size.x < 150: return
	var center := Vector2(16, size.y * 0.52)
	draw_colored_polygon(PackedVector2Array([center + Vector2(-5,-6),center + Vector2(6,0),center + Vector2(-5,6)]), Color("173f3e"))
