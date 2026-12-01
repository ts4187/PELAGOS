shader_type canvas_item;

// Chapter 1 floor water reflection shader (y = 585..720, Godot 4.3+ GL Compatibility)
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float water_line_uv_y = 0.8125;
uniform float reflection_alpha_top = 0.42;
uniform float reflection_alpha_bottom = 0.04;
uniform float wave_speed = 1.6;
uniform float wave_freq_y = 28.0;
uniform float wave_amp_x = 0.0035;
uniform vec4 tint_color : source_color = vec4(0.102, 0.224, 0.243, 1.0);
uniform float tint_strength = 0.55;
uniform vec4 surface_line_color : source_color = vec4(0.620, 0.961, 0.973, 1.0);
uniform float surface_line_px = 2.0;

void fragment() {
	float depth = clamp((SCREEN_UV.y - water_line_uv_y) / max(0.0001, 1.0 - water_line_uv_y), 0.0, 1.0);
	float wave = sin(SCREEN_UV.y * wave_freq_y + TIME * wave_speed) * wave_amp_x * (1.0 + depth * 0.8);
	vec2 mirrored_uv = vec2(clamp(SCREEN_UV.x + wave, 0.0, 1.0), clamp(water_line_uv_y - (SCREEN_UV.y - water_line_uv_y), 0.0, 1.0));
	vec4 reflected = texture(screen_texture, mirrored_uv);
	vec3 mixed_rgb = mix(reflected.rgb, tint_color.rgb, tint_strength);
	float alpha = mix(reflection_alpha_top, reflection_alpha_bottom, depth * depth);

	float line_uv_h = surface_line_px * SCREEN_PIXEL_SIZE.y;
	if (abs(SCREEN_UV.y - water_line_uv_y) <= line_uv_h) {
		COLOR = surface_line_color;
	} else {
		COLOR = vec4(mixed_rgb, alpha);
	}
}
