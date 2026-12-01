shader_type canvas_item;

// Efek layar "kecapean / burnout" Hari 1: warna pudar sepia, grain film, scanline,
// vignette berat yang bernapas, dan kelopak mata turun (eyelid) saat ngantuk.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float intensity : hint_range(0.0, 1.0) = 1.0;
uniform float eyelid : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tired_tint : source_color = vec3(0.93, 0.84, 0.70);
uniform float desaturation : hint_range(0.0, 1.0) = 0.42;
uniform float fade_amount : hint_range(0.0, 1.0) = 0.55;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.6;
uniform float grain_amount : hint_range(0.0, 0.3) = 0.06;
uniform float scanline_amount : hint_range(0.0, 0.3) = 0.07;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen_texture, uv).rgb;
	float k = intensity;

	// 1. Warna pudar & lesu (desaturasi + tint sepia hangat)
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(luma), desaturation * k);
	col = mix(col, col * tired_tint, 0.85 * k);

	// 2. Kontras turun, hitam terangkat (kesan film tua / mata capek)
	vec3 faded = col * 0.86 + vec3(0.07, 0.06, 0.05);
	col = mix(col, faded, fade_amount * k);

	// 3. Scanline halus horizontal (seperti referensi)
	float scan = 0.5 + 0.5 * sin(FRAGCOORD.y * 1.7);
	col *= 1.0 - scan * scanline_amount * k;

	// 4. Grain film bergerak
	float n = hash(floor(FRAGCOORD.xy) + vec2(fract(TIME * 7.0) * 311.0, fract(TIME * 3.0) * 173.0)) - 0.5;
	col += n * grain_amount * k;

	// 5. Vignette berat yang bernapas pelan
	vec2 d = uv - vec2(0.5);
	d.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float breathe = 0.5 + 0.5 * sin(TIME * 0.8);
	float vig = smoothstep(0.32 - 0.05 * breathe, 0.92, length(d));
	col *= 1.0 - vig * vignette_strength * k;

	// 6. Kelopak mata turun saat ngantuk (atas & bawah menggelap)
	float lid = clamp(eyelid, 0.0, 1.0) * 0.42;
	if (lid > 0.001) {
		float top = 1.0 - smoothstep(lid - 0.10, lid + 0.02, uv.y);
		float bottom = 1.0 - smoothstep(lid - 0.10, lid + 0.02, 1.0 - uv.y);
		float lid_dark = max(top, bottom);
		col = mix(col, vec3(0.04, 0.035, 0.03), lid_dark * 0.92);
	}

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
