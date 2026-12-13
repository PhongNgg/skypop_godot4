shader_type canvas_item;

uniform vec4 core_color : source_color = vec4(0.88, 0.98, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.22, 0.74, 0.97, 1.0);

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	float flicker = 0.8 + 0.2 * sin(TIME * 48.0 + UV.x * 20.0);
	float dist = abs(UV.y - 0.5) * 2.0;
	vec4 col = mix(core_color, edge_color, smoothstep(0.15, 0.85, dist));
	col.a *= (1.0 - smoothstep(0.65, 1.0, dist)) * flicker;
	COLOR = col * v_modulate;
}
