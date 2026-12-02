shader_type canvas_item;
render_mode unshaded;

// Original Chapter 1 paintSky base-gradient stops from code.html.
// The original's glow, horizon and atmospheric transitions are not yet ported.
uniform vec4 top_color : source_color = vec4(0.20392, 0.28235, 0.61176, 1.0);
uniform vec4 mid_color : source_color = vec4(0.60392, 0.41569, 0.65882, 1.0);
uniform vec4 low_color : source_color = vec4(1.0, 0.69020, 0.43922, 1.0);

void fragment() {
    float y = UV.y;
    COLOR = y < 0.5 ? mix(top_color, mid_color, y * 2.0) : mix(mid_color, low_color, (y - 0.5) * 2.0);
}
