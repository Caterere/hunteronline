shader_type canvas_item;

// ============================================================
// HUNTER ONLINE - SMART PIXEL ART COLOR CUSTOMIZER SHADER
// Style Lock B: hair + clothes + optional skin tint + pants
// ============================================================

uniform vec4 hair_custom_color : source_color = vec4(0.15, 0.15, 0.15, 1.0);
uniform vec4 clothes_custom_color : source_color = vec4(0.2, 0.6, 0.3, 1.0);
uniform vec4 pants_custom_color : source_color = vec4(0.15, 0.45, 0.2, 1.0);
uniform vec4 skin_custom_color : source_color = vec4(1.0, 0.88, 0.76, 1.0);
uniform bool use_pants_color = false;
uniform bool use_skin_tint = false;

void fragment() {
	vec4 tex_color = texture(TEXTURE, UV);

	if (tex_color.a < 0.05) {
		COLOR = tex_color;
	} else {
		float brightness = (tex_color.r + tex_color.g + tex_color.b) / 3.0;
		bool is_outline = brightness < 0.08;
		bool is_skin = (tex_color.r > 0.55 && tex_color.g > 0.35 && tex_color.r > tex_color.b && (tex_color.r - tex_color.b) > 0.12);
		bool is_hair = (brightness < 0.30 && !is_skin);
		bool is_lower = UV.y > 0.62;

		if (is_outline) {
			COLOR = tex_color;
		} else if (is_hair) {
			// Remapeia cabelo escuro da sheet para qualquer cor-alvo (inclui cabelo claro/Killua).
			float shade = clamp(brightness / 0.28, 0.0, 1.0);
			float factor = mix(0.55, 1.2, shade);
			COLOR = vec4(hair_custom_color.rgb * factor, tex_color.a);
		} else if (is_skin) {
			if (use_skin_tint) {
				float shade = clamp(brightness / 0.85, 0.0, 1.0);
				float factor = mix(0.7, 1.15, shade);
				COLOR = vec4(skin_custom_color.rgb * factor, tex_color.a);
			} else {
				COLOR = tex_color;
			}
		} else if (use_pants_color && is_lower) {
			float intensity = mix(0.55, 1.35, clamp(brightness, 0.0, 1.0));
			COLOR = vec4(pants_custom_color.rgb * intensity, tex_color.a);
		} else {
			float intensity = mix(0.55, 1.4, clamp(brightness, 0.0, 1.0));
			COLOR = vec4(clothes_custom_color.rgb * intensity, tex_color.a);
		}
	}
}
