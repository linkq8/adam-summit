shader_type canvas_item;
render_mode unshaded;

// Static stars and branch bonuses are cached in world space. Fade at the
// vertices so a camera pan never requires rebuilding their draw commands.
uniform float focus_y;
void vertex() {
	float above = focus_y - VERTEX.y;
	COLOR.a *= smoothstep(-290.0, -160.0, above) * (1.0 - smoothstep(275.0, 455.0, above));
}
