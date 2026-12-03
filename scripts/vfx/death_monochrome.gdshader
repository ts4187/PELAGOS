shader_type canvas_item;

// GL Compatibility (WebGL2 / GLSL ES 3.00) post-process shader for:
// 1. Player death desaturation (saturation 1.0 -> 0.08) + monochrome vignette.
// 2. Ch3 Boss Phase 2 subtle magenta chromatic aberration (forced to 0.0 when shake_scale == 0%).

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float saturation : hint_range(0.0, 1.0) = 1.0;
uniform float chroma_offset : hint_range(0.0, 0.02) = 0.0;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col;
	if (chroma_offset > 0.0001) {
		float r = texture(screen_texture, clamp(uv + vec2(chroma_offset, 0.0), vec2(0.0), vec2(1.0))).r;
		float g = texture(screen_texture, uv).g;
		float b = texture(screen_texture, clamp(uv - vec2(chroma_offset, 0.0), vec2(0.0), vec2(1.0))).b;
		col = vec3(r, g, b);
		// Subtle magenta fringe tint during Ch3 Boss Phase 2
		col += vec3(0.06, 0.0, 0.04) * clamp(chroma_offset * 120.0, 0.0, 1.0);
	} else {
		col = texture(screen_texture, uv).rgb;
	}

	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(lum), col, saturation);

	if (vignette_strength > 0.001) {
		float dist = distance(uv, vec2(0.5));
		float vig = smoothstep(0.30, 0.82, dist) * vignette_strength;
		col *= (1.0 - vig);
	}

	COLOR = vec4(col, 1.0);
}
