shader_type canvas_item;

// GL Compatibility-safe scrolling P-Q-R-S-T ECG pulse shader for the minimal HUD energy bar.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float speed = 1.25;
uniform float amp = 0.34;
uniform vec4 line_color : source_color = vec4(0.620, 0.961, 0.973, 0.95);
uniform vec4 bg_color : source_color = vec4(0.031, 0.055, 0.078, 0.36);
uniform float pulse_glow : hint_range(0.0, 1.0) = 0.0;

float ecg_wave(float x) {
	float t = fract(x);
	float p = 0.14 * exp(-pow((t - 0.16) * 20.0, 2.0));
	float q = -0.22 * exp(-pow((t - 0.31) * 44.0, 2.0));
	float r = 1.00 * exp(-pow((t - 0.36) * 52.0, 2.0));
	float s = -0.36 * exp(-pow((t - 0.41) * 44.0, 2.0));
	float tw = 0.24 * exp(-pow((t - 0.62) * 14.0, 2.0));
	return p + q + r + s + tw;
}

void fragment() {
	vec2 uv = UV;
	float base_y = 0.56;
	float w = ecg_wave(uv.x * 2.2 - TIME * speed) * amp;
	float wave_y = clamp(base_y - w, 0.08, 0.92);

	float dist_wave = abs(uv.y - wave_y);
	float dist_track = abs(uv.y - base_y);

	float filled = step(uv.x, progress);
	float line_alpha = smoothstep(0.14, 0.02, dist_wave);
	float glow_alpha = smoothstep(0.38, 0.04, dist_wave) * (0.28 + 0.35 * pulse_glow);
	float track_alpha = smoothstep(0.18, 0.04, dist_track) * (1.0 - filled);

	vec4 col = vec4(0.0);
	col = mix(col, bg_color, track_alpha);

	vec4 active_col = line_color;
	active_col.rgb += vec3(0.18 * pulse_glow);
	float active_strength = clamp(line_alpha + glow_alpha, 0.0, 1.0) * filled;
	col = mix(col, active_col, active_strength);

	// Soft luminous tip at the current fill head
	float head = smoothstep(0.035, 0.0, abs(uv.x - progress)) * smoothstep(0.26, 0.02, dist_wave) * step(0.01, progress);
	col.rgb += vec3(0.45) * head;
	col.a = clamp(max(col.a, head * 0.9), 0.0, 1.0);

	COLOR = col;
}
