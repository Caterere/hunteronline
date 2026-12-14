shader_type canvas_item;

// Onda de choque circular procedural: anel expandindo + fade.
uniform vec4 primary_color : source_color = vec4(0.45, 0.85, 1.0, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.9, 0.98, 1.0, 0.85);
uniform float progress : hint_range(0.0, 1.0) = 0.0; // 0 = nascendo, 1 = sumiu
uniform float ring_width : hint_range(0.01, 0.35) = 0.08;
uniform float soft_edge : hint_range(0.0, 0.2) = 0.045;
uniform float noise_amp : hint_range(0.0, 0.15) = 0.035;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float dist = length(uv);
	float n = value_noise(uv * 6.0 + vec2(progress * 3.0, TIME * 0.4));
	float radius = mix(0.08, 1.05, progress) + (n - 0.5) * noise_amp;
	float ring = abs(dist - radius);
	float band = 1.0 - smoothstep(ring_width * (1.0 - progress * 0.35), ring_width + soft_edge, ring);
	float fill = (1.0 - smoothstep(0.0, radius, dist)) * (1.0 - progress) * 0.22;
	float alpha = clamp(band + fill, 0.0, 1.0) * (1.0 - progress);
	vec3 rgb = mix(primary_color.rgb, secondary_color.rgb, band * 0.65 + n * 0.2);
	COLOR = vec4(rgb, alpha * max(primary_color.a, secondary_color.a));
}
