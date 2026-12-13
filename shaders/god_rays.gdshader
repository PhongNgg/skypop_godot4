shader_type canvas_item;

uniform vec4 ray_color : source_color = vec4(1.0, 0.94, 0.76, 0.22);
uniform float angle = 0.52;
uniform float speed = 0.22;
uniform float ray_density = 6.5;

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec2 uv = UV;
	// Diagonal volumetric shafts streaming softly from upper-right
	vec2 origin = vec2(1.08, -0.15);
	vec2 d = uv - origin;
	float ang = atan(d.y, d.x);
	float dist = length(d);

	float wave1 = sin(ang * ray_density * 6.28318 + TIME * speed) * 0.5 + 0.5;
	float wave2 = sin(ang * (ray_density * 1.7) * 6.28318 - TIME * speed * 0.7) * 0.5 + 0.5;
	float beam = pow(max(0.0001, wave1 * 0.62 + wave2 * 0.38), 2.4);

	// Soft radial distance fade and top-to-bottom atmospheric haze
	float dist_fade = smoothstep(1.45, 0.12, dist);
	float v_fade = smoothstep(0.95, 0.0, uv.y);
	float shimmer = 0.88 + 0.12 * sin(TIME * 0.9 + uv.x * 3.0);

	COLOR = vec4(ray_color.rgb, ray_color.a * beam * dist_fade * v_fade * shimmer) * v_modulate;
}
