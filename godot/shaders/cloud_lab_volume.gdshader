shader_type spatial;
// Experimental close-cloud prototype only. Not yet used by the flight scene.
// Bounded raymarch inside a unit box. Transparency and overdraw are expensive
// on mobile; visual and GPU validation is required before integration.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform sampler2D cloud_noise : repeat_enable, filter_linear;
uniform vec3 sunlight_direction = vec3(0.4, 0.75, 0.5);
varying vec3 local_camera;
varying vec3 local_surface;

void vertex() {
	local_camera = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;
	local_surface = VERTEX;
}

float density_at(vec3 p) {
	// Two inexpensive 2D slices approximate 3D structure; stable in object
	// space and not animated, so sampling does not flicker frame to frame.
	vec2 uv = p.xz * 1.8 + p.y * vec2(0.43, -0.58);
	float coarse = texture(cloud_noise, uv * 0.16 + vec2(0.37)).r;
	float detail = texture(cloud_noise, uv * 0.49 + vec2(0.21, 0.73)).r;
	float shape = 0.62 - length(p.xz * vec2(1.25, 1.15)) - abs(p.y) * 0.95;
	return smoothstep(0.05, 0.28, shape + (coarse - 0.5) * 0.38 + (detail - 0.5) * 0.12);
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
	const int STEPS = 12;
	float step_length = (end - start) / float(STEPS);
	float opacity = 0.0;
	vec3 colour = vec3(0.0);
	for (int i = 0; i < STEPS; i++) {
		vec3 p = local_camera + ray * (start + (float(i) + 0.5) * step_length);
		float density = density_at(p);
		float a = 1.0 - exp(-density * step_length * 6.0);
		float lit = clamp(0.36 + 0.48 * (p.y + 0.5) + 0.12 * dot(normalize(sunlight_direction), normalize(p + vec3(0.001))), 0.0, 1.0);
		vec3 sample_colour = mix(vec3(0.47, 0.56, 0.68), vec3(1.0, 0.97, 0.91), lit);
		colour += (1.0 - opacity) * a * sample_colour;
		opacity += (1.0 - opacity) * a;
	}
	if (opacity < 0.003) { discard; }
	ALBEDO = colour / max(opacity, 0.001);
	ALPHA = opacity;
}
