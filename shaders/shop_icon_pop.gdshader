shader_type canvas_item;

// Makes transparent shop item icons pop against blue card backgrounds
// without needing a boxy PanelContainer border frame.
uniform vec4 glow_color : source_color = vec4(1.0, 0.96, 0.78, 0.42);
uniform float glow_radius : hint_range(0.2, 0.5) = 0.49;
uniform float glow_pulse_speed : hint_range(0.0, 4.0) = 1.8;

uniform vec4 outline_color : source_color = vec4(1.0, 1.0, 1.0, 0.55);
uniform float outline_uv : hint_range(0.0, 0.06) = 0.014;

uniform vec4 shadow_color : source_color = vec4(0.02, 0.12, 0.28, 0.45);
uniform vec2 shadow_offset_uv = vec2(0.0, 0.032);

uniform float shine_strength : hint_range(0.0, 0.6) = 0.18;
uniform float shine_speed : hint_range(0.0, 3.0) = 0.65;

float sample_alpha(sampler2D tex, vec2 uv) {
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		return 0.0;
	}
	return texture(tex, uv).a;
}

vec4 source_over(vec4 dst, vec4 src) {
	float out_a = src.a + dst.a * (1.0 - src.a);
	vec3 out_rgb = (src.rgb * src.a + dst.rgb * dst.a * (1.0 - src.a)) / max(out_a, 0.0001);
	return vec4(out_rgb, out_a);
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);

	// 1. Soft radial backdrop glow (fades cleanly to 0 before quad edge)
	float dist = length(UV - vec2(0.5, 0.5));
	float pulse = 0.88 + 0.12 * sin(TIME * glow_pulse_speed);
	float glow_mask = smoothstep(glow_radius, 0.10, dist);
	glow_mask = glow_mask * glow_mask * pulse;
	vec4 col = vec4(glow_color.rgb, glow_color.a * glow_mask);

	// 2. Drop shadow & 8-tap silhouette rim halo (skip when fully opaque)
	if (base.a <= 0.99) {
		float sh_a = sample_alpha(TEXTURE, UV - shadow_offset_uv);
		col = source_over(col, vec4(shadow_color.rgb, shadow_color.a * sh_a));

		float rim_a = 0.0;
		if (outline_uv > 0.0005) {
			float o = outline_uv;
			float d = o * 0.7071;
			rim_a = max(rim_a, sample_alpha(TEXTURE, UV + vec2( o,  0.0)));
			rim_a = max(rim_a, sample_alpha(TEXTURE, UV + vec2(-o,  0.0)));
			rim_a = max(rim_a, sample_alpha(TEXTURE, UV + vec2( 0.0,  o)));
			rim_a = max(rim_a, sample_alpha(TEXTURE, UV + vec2( 0.0, -o)));
			rim_a = max(rim_a, sample_alpha(TEXTURE, UV + vec2( d,  d)));
			rim_a = max(rim_a, sample_alpha(TEXTURE, UV + vec2(-d,  d)));
			rim_a = max(rim_a, sample_alpha(TEXTURE, UV + vec2( d, -d)));
			rim_a = max(rim_a, sample_alpha(TEXTURE, UV + vec2(-d, -d)));
		}
		col = source_over(col, vec4(outline_color.rgb, outline_color.a * rim_a));
	}

	// 3. Subtle glossy diagonal sheen across opaque icon pixels
	float sheen_pos = fract(TIME * shine_speed) * 2.4 - 0.7;
	float diag = (UV.x * 0.75 + UV.y * 0.45);
	float sheen = smoothstep(0.14, 0.0, abs(diag - sheen_pos)) * shine_strength * base.a;
	vec3 fg_rgb = clamp(base.rgb + vec3(sheen), 0.0, 1.0);

	col = source_over(col, vec4(fg_rgb, base.a));
	COLOR = col * COLOR;
}
