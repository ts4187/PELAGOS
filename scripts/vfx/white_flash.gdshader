shader_type canvas_item;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec4 tinted = tex * COLOR;
	COLOR = vec4(mix(tinted.rgb, vec3(1.0), flash_amount), tinted.a);
}
