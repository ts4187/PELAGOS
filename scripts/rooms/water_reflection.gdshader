shader_type canvas_item;

// Phase 4-1.7 WebGL2-safe Gothic Water Surface Shader (pure UV-only, zero screen buffer sampling).
// Renders calm dark gothic water depth gradient, subtle UV horizontal ripples, and a single
// non-neon surface edge line aligned to UV.y == 0 (the top of the water ColorRect at floor_y).

uniform float reflection_alpha_top = 0.38;
uniform float reflection_alpha_bottom = 0.88;
uniform float wave_speed = 1.4;
uniform float wave_freq_y = 26.0;
uniform float wave_amp_x = 0.0035;
uniform vec4 tint_color : source_color = vec4(0.086, 0.141, 0.157, 1.0);
uniform float tint_strength = 0.62;
uniform vec4 surface_line_color : source_color = vec4(0.549, 0.643, 0.620, 1.0);
uniform float surface_line_px = 2.0;

void fragment() {
	float depth = clamp(UV.y, 0.0, 1.0);
	float ripple_a = sin(UV.y * wave_freq_y + TIME * wave_speed + UV.x * 14.0);
	float ripple_b = sin(UV.y * (wave_freq_y * 1.7) - TIME * (wave_speed * 0.8) + UV.x * 23.0);
	float shimmer = (ripple_a * 0.5 + ripple_b * 0.5) * clamp(wave_amp_x * 16.0, 0.02, 0.28) * (1.0 - depth * 0.75);

	vec3 deep_col = tint_color.rgb * mix(1.05, 0.42, depth * depth);
	vec3 sheen_col = mix(deep_col, surface_line_color.rgb, clamp((1.0 - tint_strength) * 0.35 + max(0.0, shimmer), 0.0, 0.45));
	float alpha = mix(reflection_alpha_top, reflection_alpha_bottom, pow(depth, 0.65));

	// Single crisp surface line at top edge (UV.y == 0) — never causes double-line bug on zoom
	float edge_h = clamp(surface_line_px / 135.0, 0.005, 0.03);
	if (UV.y <= edge_h) {
		float line_a = mix(0.72, 0.25, UV.y / edge_h);
		COLOR = vec4(surface_line_color.rgb, line_a);
	} else {
		COLOR = vec4(sheen_col, clamp(alpha, 0.0, 0.96));
	}
}
