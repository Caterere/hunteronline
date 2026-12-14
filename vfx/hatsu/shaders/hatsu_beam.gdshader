shader_type canvas_item;

// Feixe de energia com ruído ondulado nas bordas (UV.x = comprimento).
uniform vec4 primary_color : source_color = vec4(0.35, 0.75, 1.0, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.95, 1.0, 1.0, 0.9);
uniform float intensity : hint_range(0.2, 3.0) = 1.2;
uniform float wave_speed : hint_range(0.0, 20.0) = 8.0;
uniform float wave_amp : hint_range(0.0, 0.35) = 0.12;
uniform float core_width : hint_range(0.02, 0.45) = 0.12;
uniform float fade_head : hint_range(0.0, 0.5) = 0.08;
uniform float fade_tail : hint_range(0.0, 0.5) = 0.18;
uniform float life : hint_range(0.0, 1.0) = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(87.1, 53.7));
	p += dot(p, p + 31.7);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	float n = hash21(vec2(uv.x * 18.0, floor(TIME * wave_speed)));
	float wave = sin(uv.x * 28.0 - TIME * wave_speed) * wave_amp
		+ sin(uv.x * 11.0 + TIME * wave_speed * 0.7) * wave_amp * 0.45
		+ (n - 0.5) * 0.04;
	float y = abs((uv.y - 0.5) * 2.0 + wave);
	float core = 1.0 - smoothstep(core_width * 0.35, core_width, y);
	float glow = 1.0 - smoothstep(core_width, core_width * 2.4, y);
	float along = smoothstep(0.0, fade_head, uv.x) * (1.0 - smoothstep(1.0 - fade_tail, 1.0, uv.x));
	float alpha = clamp(core * 1.0 + glow * 0.55, 0.0, 1.0) * along * life * intensity;
	vec3 rgb = mix(primary_color.rgb, secondary_color.rgb, core);
	COLOR = vec4(rgb, alpha * primary_color.a);
}
