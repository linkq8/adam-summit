shader_type canvas_item;
render_mode unshaded;

// One sample from the scenery's existing mip chain. Keep foliage and terrain
// in the distance without blurring any gameplay artwork or touching menus.
uniform float detail_lod;
uniform float haze;
varying vec3 sky;
void vertex() {
	sky = COLOR.rgb;
}
void fragment() {
	// The solid split-screen dividers use Godot's white fallback texture.
	if (TEXTURE_PIXEL_SIZE.x > 0.1) {
		COLOR = vec4(sky, 1.0);
	} else {
		vec3 scene = textureLod(TEXTURE, UV, detail_lod).rgb;
		float mist = haze + 0.39 * smoothstep(0.38, 0.90, SCREEN_UV.y);
		COLOR = vec4(mix(scene, sky, mist), 1.0);
	}
}
