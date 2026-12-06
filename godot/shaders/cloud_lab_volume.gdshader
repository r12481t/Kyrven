shader_type spatial;
// Experimental close-cloud prototype only. Not yet used by the flight scene.
// Bounded raymarch inside a unit box. Transparency and overdraw are expensive
// on mobile; visual and GPU validation is required before integration.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform sampler2D cloud_noise : filter_linear, repeat_disable;
uniform vec3 sunlight_direction = vec3(0.4, 0.75, 0.5);
varying vec3 local_camera;
varying vec3 local_surface;

void vertex() {
	local_camera = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;
	local_surface = VERTEX;
}

float atlas_slice(vec2 xy, float slice) {
	vec2 tile = vec2(mod(slice, 8.0), floor(slice / 8.0));
	// Half-pixel inset prevents bilinear filtering from leaking across tiles.
	vec2 within = clamp(fract(xy) * 32.0, vec2(0.5), vec2(31.5));
	return texture(cloud_noise, (tile * 32.0 + within) / vec2(256.0, 128.0)).r;
}

float noise3(vec3 p) {
	vec3 q = fract(p) * 32.0;
	float z0 = floor(q.z);
	return mix(atlas_slice(q.xy / 32.0, z0), atlas_slice(q.xy / 32.0, mod(z0 + 1.0, 32.0)), fract(q.z));
}

float lobe(vec3 p, vec3 center, vec3 radius) {
	return 1.0 - length((p - center) / radius);
}

float density_at(vec3 p) {
	// Uneven connected lobes produce broad natural banks rather than a
	// regularly repeated row of spheres. The density field stays world-stable.
	float shape = lobe(p, vec3(-0.18, -0.02, 0.03), vec3(0.32, 0.29, 0.35));
	shape = max(shape, lobe(p, vec3(0.16, 0.00, 0.00), vec3(0.32, 0.32, 0.33)));
	shape = max(shape, lobe(p, vec3(-0.02, 0.14, -0.07), vec3(0.23, 0.30, 0.25)));
	shape = max(shape, lobe(p, vec3(0.31, -0.10, -0.06), vec3(0.18, 0.20, 0.24)));
	float n = noise3(p * 0.95 + vec3(0.5));
	float detail = noise3(p * 2.4 + vec3(0.12, 0.31, 0.73));
	return smoothstep(-0.10, 0.12, shape + (n - 0.5) * 1.4 + (detail - 0.5) * 0.45);
}

void fragment() {
	bool inside = all(lessThan(abs(local_camera), vec3(0.4999)));
	if (FRONT_FACING == inside) { discard; }
	vec3 ray = normalize(local_surface - local_camera + vec3(0.0000001));
	vec3 inv_ray = 1.0 / ray;
	vec3 t1 = (vec3(-0.5) - local_camera) * inv_ray;
	vec3 t2 = (vec3(0.5) - local_camera) * inv_ray;
	vec3 tn = min(t1, t2);
	vec3 tf = max(t1, t2);
	float start = max(max(max(tn.x, tn.y), tn.z), 0.0);
	float end = min(min(tf.x, tf.y), tf.z);
	if (end <= start) { discard; }
	const int STEPS = 16;
	float step_length = (end - start) / float(STEPS);
	float opacity = 0.0;
	vec3 colour = vec3(0.0);
	for (int i = 0; i < STEPS; i++) {
		vec3 p = local_camera + ray * (start + (float(i) + 0.5) * step_length);
		float density = density_at(p);
		float a = 1.0 - exp(-density * step_length * 6.0);
		// A single nearby density sample suggests self-shadowing without a
		// second lighting march. Still expensive and not yet mobile-profiled.
		float shadow_density = density_at(p + normalize(sunlight_direction) * 0.10);
		float lit = clamp(0.26 + 0.50 * (p.y + 0.5) + 0.12 * dot(normalize(sunlight_direction), normalize(p + vec3(0.001))) - shadow_density * 0.28, 0.0, 1.0);
		vec3 sample_colour = mix(vec3(0.47, 0.56, 0.68), vec3(1.0, 0.97, 0.91), lit);
		colour += (1.0 - opacity) * a * sample_colour;
		opacity += (1.0 - opacity) * a;
	}
	if (opacity < 0.003) { discard; }
	ALBEDO = colour / max(opacity, 0.001);
	ALPHA = opacity;
}
