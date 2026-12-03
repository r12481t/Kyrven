shader_type spatial;
render_mode diffuse_burley, specular_disabled;

// Very subtle fixed geographic grain, to avoid a featureless solid-color
// surface in the sandbox. This is not an authored terrain material or biome.
void fragment() {
	vec2 cell = floor(UV * vec2(131072.0, 65536.0));
	cell.x = mod(cell.x, 131072.0);
	float grain = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float land = smoothstep(0.0, 0.08, COLOR.r - COLOR.b);
	ALBEDO = COLOR.rgb * mix(1.0, mix(0.94, 1.06, grain), land);
	ROUGHNESS = 1.0;
}
