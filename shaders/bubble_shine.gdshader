shader_type canvas_item;

uniform float pulse_speed = 1.6;
uniform float glow_amount = 0.14;
uniform float shimmer_phase = 0.0;
uniform float hit_flash = 0.0;

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// Diagonal subtle glossy specular sheen passing over the bubble (spatial phase allows shared material batching)
	float diag = UV.x * 0.7 + UV.y * 0.7;
	float spatial_phase = SCREEN_UV.x * 8.5 + SCREEN_UV.y * 6.5;
	float s = max(0.0, sin(TIME * pulse_speed + shimmer_phase + spatial_phase + diag * 3.2));
	float s2 = s * s;
	float sweep = s2 * s2 * s2;
	vec3 col = tex.rgb + vec3(glow_amount * sweep) * tex.a;
	col = mix(col, vec3(1.0, 0.98, 0.92), clamp(hit_flash, 0.0, 1.0));
	COLOR = vec4(col, tex.a) * v_modulate;
}
