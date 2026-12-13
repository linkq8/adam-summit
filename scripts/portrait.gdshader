shader_type canvas_item;
render_mode unshaded;

// Local coordinates stay independent of the selected atlas region.
uniform float diameter = 100.0;
varying vec2 local;
void vertex() {
	local = VERTEX / diameter - vec2(0.5);
}
void fragment() {
	float r = length(local);
	float edge = max(fwidth(r), 0.001);
	COLOR.a *= 1.0 - smoothstep(0.5 - edge, 0.5, r);
}
