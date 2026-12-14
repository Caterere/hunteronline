shader_type canvas_item;

// Zona circular no chão: disco suave + anéis pulsantes.
uniform vec4 primary_color : source_color = vec4(0.55, 0.35, 0.95, 0.85);
uniform vec4 secondary_color : source_color = vec4(0.9, 0.75, 1.0, 0.7);
uniform float pulse_speed : hint_range(0.0, 12.0) = 3.2;
uniform float ring_count : hint_range(1.0, 6.0) = 3.0;
uniform float ring_width : hint_range(0.01, 0.2) = 0.04;
uniform float fill_alpha : hint_range(0.0, 0.6) = 0.18;
uniform float life : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float dist = length(uv);
	float mask = 1.0 - smoothstep(0.92, 1.0, dist);
	float pulse = 0.5 + 0.5 * sin(TIME * pulse_speed);
	float rings = 0.0;
	for (int i = 0; i < 6; i++) {
		if (float(i) >= ring_count) {
			break;
		}
		float t = (float(i) + 1.0) / (ring_count + 1.0);
		float r = mix(0.2, 0.88, t) + (pulse - 0.5) * 0.04 * float(i + 1);
		float band = 1.0 - smoothstep(0.0, ring_width, abs(dist - r));
		rings += band;
	}
	rings = clamp(rings, 0.0, 1.0);
	float fill = (1.0 - smoothstep(0.0, 0.95, dist)) * fill_alpha * (0.75 + pulse * 0.35);
	float alpha = (rings * 0.85 + fill) * mask * life;
	vec3 rgb = mix(primary_color.rgb, secondary_color.rgb, rings * 0.7 + pulse * 0.15);
	COLOR = vec4(rgb, alpha * primary_color.a);
}
