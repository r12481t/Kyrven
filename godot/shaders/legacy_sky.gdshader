shader_type sky;

// A direction-based version of the original sunset palette. One inexpensive
// analytic pass: no textures, ray marching, animated noise or CPU updates.
// Cloud geometry remains the original faceted, separately streamed field.
uniform vec4 zenith_color : source_color = vec4(0.20392, 0.28235, 0.61176, 1.0);
uniform vec4 upper_color : source_color = vec4(0.60392, 0.41569, 0.65882, 1.0);
uniform vec4 horizon_color : source_color = vec4(1.0, 0.69020, 0.43922, 1.0);
uniform vec4 below_color : source_color = vec4(0.43, 0.43, 0.54, 1.0);
uniform vec3 sun_direction = vec3(0.3, 0.7, 0.6);

void sky() {
    float elevation = clamp(EYEDIR.y, -1.0, 1.0);
    float above = max(elevation, 0.0);
    vec3 sky_color = mix(horizon_color.rgb, upper_color.rgb, smoothstep(0.0, 0.48, above));
    sky_color = mix(sky_color, zenith_color.rgb, smoothstep(0.28, 0.95, above));
    sky_color = mix(below_color.rgb, sky_color, smoothstep(-0.18, 0.02, elevation));

    // Broad, subtle halo and a soft disk, aligned with the directional light.
    float toward_sun = max(dot(EYEDIR, normalize(sun_direction)), 0.0);
    float halo = pow(toward_sun, 24.0) * 0.22;
    float disk = smoothstep(0.9994, 0.9998, toward_sun);
    sky_color += vec3(1.0, 0.57, 0.31) * halo;
    sky_color = mix(sky_color, vec3(1.0, 0.91, 0.75), disk * 0.85);
    COLOR = sky_color;
}
