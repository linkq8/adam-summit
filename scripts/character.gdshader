shader_type canvas_item;
render_mode unshaded;
uniform int pack_palette = 0;
uniform bool wardrobe_preview = false;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float y = wardrobe_preview ? UV.y : fract(UV.y * 3.0);
	// The pack is yellow in all four sheets. Feather its edges, retaining
	// the original highlights and keeping face, scarf and shoes untouched.
	float yellow = (1.0 - smoothstep(0.42, 0.59, c.b / max(c.g, 0.01))) * smoothstep(0.16, 0.34, c.g - c.b)
		* smoothstep(0.49, 0.68, c.g / max(c.r, 0.01))
		* smoothstep(0.02, 0.09, c.r - c.g);
	float collar = wardrobe_preview ? smoothstep(0.33, 0.35, y) : smoothstep(0.285, 0.32, y);
	float band = collar * (1.0 - smoothstep(0.61, 0.67, y));
	vec3 palette = pack_palette == 1 ? vec3(1.0, 0.44, 0.345) : vec3(0.73, 0.51, 1.0);
	vec3 fabric = palette * (c.r * 0.6 + c.g * 0.45) + vec3(c.b * 0.27);
	c.rgb = mix(c.rgb, fabric, yellow * band);
	COLOR = c * tint;
}
