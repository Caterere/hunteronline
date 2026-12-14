shader_type canvas_item;

// ============================================================
// HUNTER ONLINE — NEN AURA OUTLINE (HxH-style)
// Contorno externo pulsante + ondulação vertical (energia subindo).
// Pixels opacos do sprite permanecem intactos; o glow só nasce
// nas bordas transparentes ao redor da silhueta.
// ============================================================

uniform vec4 aura_color : source_color = vec4(1.0, 0.85, 0.25, 1.0); // Ten dourado
uniform float glow_intensity : hint_range(0.0, 4.0) = 1.35;
uniform float aura_thickness : hint_range(0.5, 8.0) = 2.25; // em pixels (aprox.)
uniform float wave_speed : hint_range(0.0, 12.0) = 3.5;
uniform float pulse_speed : hint_range(0.0, 10.0) = 2.8;
uniform float pulse_amount : hint_range(0.0, 1.0) = 0.35;
uniform float noise_strength : hint_range(0.0, 2.0) = 0.85;
uniform float vertical_flow : hint_range(0.0, 4.0) = 1.4; // fluxo de energia subindo

float _hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float _value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = _hash21(i);
	float b = _hash21(i + vec2(1.0, 0.0));
	float c = _hash21(i + vec2(0.0, 1.0));
	float d = _hash21(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}

float _sample_alpha(sampler2D tex, vec2 uv) {
	return texture(tex, uv).a;
}

float _neighbor_max_alpha(sampler2D tex, vec2 uv, vec2 px, float radius_px) {
	float m = 0.0;
	for (int i = 0; i < 12; i++) {
		float ang = float(i) * 0.523598775598; // ~30°
		vec2 dir = vec2(cos(ang), sin(ang));
		vec2 off = dir * px * radius_px;
		m = max(m, _sample_alpha(tex, uv + off));
	}
	return m;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;

	// Interior opaco: preserva nitidez 1:1
	bool is_solid = base.a >= 0.15;

	float flow = UV.y * 18.0 - TIME * wave_speed * vertical_flow;
	float sine_wave = sin(flow + UV.x * 28.0) * 0.55
		+ sin(flow * 1.7 + UV.x * 11.0) * 0.35;
	float n = _value_noise(vec2(UV.x * 24.0, UV.y * 16.0 - TIME * wave_speed));
	float wobble = sine_wave * 0.65 + (n * 2.0 - 1.0) * noise_strength * 0.55;
	float thickness = max(0.5, aura_thickness + wobble);

	float edge = _neighbor_max_alpha(TEXTURE, UV, px, thickness);
	float inner = _neighbor_max_alpha(TEXTURE, UV, px, max(0.35, thickness * 0.35));
	float rim = clamp(edge - inner, 0.0, 1.0);
	float soft = smoothstep(0.0, 0.85, edge) * (0.35 + rim);

	float pulse = 1.0 + sin(TIME * pulse_speed) * pulse_amount;
	float bands = 0.55 + 0.45 * sin(UV.y * 40.0 - TIME * wave_speed * 2.2 + n * 6.28);

	float aura_a = soft * aura_color.a * glow_intensity * pulse * bands;
	aura_a = clamp(aura_a, 0.0, 1.0);
	vec3 aura_rgb = aura_color.rgb * (0.75 + 0.45 * bands);

	bool draw_aura = (!is_solid) && (edge >= 0.05);

	if (is_solid) {
		COLOR = base;
	} else if (draw_aura) {
		COLOR = vec4(aura_rgb, aura_a);
	} else {
		COLOR = base;
	}
}
