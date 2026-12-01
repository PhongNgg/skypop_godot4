shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 center = vec2(0.5, 0.5);
uniform float radius = 0.0;
uniform float thickness = 0.08;
uniform float strength = 0.035;

void fragment() {
	vec2 dir = SCREEN_UV - center;
	float dist = length(dir);
	float ring = smoothstep(radius - thickness, radius, dist) * (1.0 - smoothstep(radius, radius + thickness, dist));
	vec2 offset = normalize(dir + vec2(0.0001)) * ring * strength;
	vec4 col = texture(screen_tex, SCREEN_UV - offset);
	col.rgb += vec3(1.0, 0.72, 0.35) * ring * 0.22;
	COLOR = col;
}
