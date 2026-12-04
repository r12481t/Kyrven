shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform float stream_fade : hint_range(0.0, 1.0) = 1.0;

// Fixed geographic detail gives the terrain scale cues while retaining the
// provisional biome colors. This is not authored terrain or an elevation map.
float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash2(cell);
	float b = hash2(cell + vec2(1.0, 0.0));
	float c = hash2(cell + vec2(0.0, 1.0));
	float d = hash2(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
void fragment() {
	float land = smoothstep(0.0, 0.08, COLOR.r - COLOR.b);
	// Fade subpixel detail to avoid shimmering at a distance.
	vec2 patch_uv = UV * vec2(300000.0, 150000.0);
	vec2 fine_uv = UV * vec2(1800000.0, 900000.0);
	float detail_visible = 1.0 - smoothstep(0.35, 1.3, max(fwidth(fine_uv.x), fwidth(fine_uv.y)));
	float patch = noise2(patch_uv);
	float fine = noise2(fine_uv);
	float modulation = mix(0.83, 1.14, patch) * mix(1.0, mix(0.87, 1.12, fine), detail_visible);
	ALBEDO = COLOR.rgb * mix(1.0, modulation, land);
	ROUGHNESS = 1.0;
	ALPHA = stream_fade;
}
