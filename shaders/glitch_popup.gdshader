shader_type canvas_item;

uniform float glitch_strength : hint_range(0.0, 1.0) = 0.0;
uniform float shake_strength : hint_range(0.0, 0.05) = 0.0;
uniform float dizzy_strength : hint_range(0.0, 1.0) = 0.0;
uniform float tint_strength : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

void fragment() {
	vec2 uv = SCREEN_UV;

	// 1. Efek Screen Shake saat notifikasi pop-up muncul
	if (shake_strength > 0.0001) {
		float sx = sin(TIME * 75.0) * shake_strength;
		float sy = cos(TIME * 92.0) * shake_strength * 0.7;
		uv += vec2(sx, sy);
	}

	// 2. Efek Dizzy (pusing bergoyang + sedikit berputar + gelombang) setelah spam selesai
	if (dizzy_strength > 0.001) {
		vec2 centered = uv - vec2(0.5);
		float angle = sin(TIME * 3.8) * 0.055 * dizzy_strength;
		float c = cos(angle);
		float s = sin(angle);
		centered = vec2(centered.x * c - centered.y * s, centered.x * s + centered.y * c);
		// Sedikit zoom agar pinggir layar tidak kelihatan putus saat berputar
		centered *= (1.0 - 0.06 * dizzy_strength);
		uv = centered + vec2(0.5);
		uv.x += sin(uv.y * 14.0 + TIME * 5.2) * 0.012 * dizzy_strength;
		uv.y += cos(uv.x * 12.0 + TIME * 4.4) * 0.009 * dizzy_strength;
	}

	vec2 clamped_uv = clamp(uv, vec2(0.001), vec2(0.999));

	// 3. Sampling utama + RGB Chromatic Aberration (Glitch)
	vec3 col;
	if (glitch_strength > 0.001) {
		float ab = 0.0045 * glitch_strength;
		float wave = sin(TIME * 45.0 + clamped_uv.y * 55.0) * ab;
		float r = texture(screen_texture, clamp(clamped_uv + vec2(wave + ab, 0.0), vec2(0.001), vec2(0.999))).r;
		float g = texture(screen_texture, clamped_uv).g;
		float b = texture(screen_texture, clamp(clamped_uv - vec2(wave + ab, 0.0), vec2(0.001), vec2(0.999))).b;
		col = vec3(r, g, b);
		// Scanline halus saat panic glitch
		float scan = sin(clamped_uv.y * 480.0 + TIME * 15.0) * 0.025 * glitch_strength;
		col -= scan;
	} else {
		col = texture(screen_texture, clamped_uv).rgb;
	}

	// 4. Double Vision (pandangan berbayang ganda saat pusing / dizzy)
	if (dizzy_strength > 0.001) {
		vec2 ghost_off = vec2(sin(TIME * 4.5), cos(TIME * 3.6)) * 0.016 * dizzy_strength;
		vec3 ghost_a = texture(screen_texture, clamp(clamped_uv + ghost_off, vec2(0.001), vec2(0.999))).rgb;
		vec3 ghost_b = texture(screen_texture, clamp(clamped_uv - ghost_off * 0.7, vec2(0.001), vec2(0.999))).rgb;
		col = mix(col, (col + ghost_a + ghost_b) / 3.0, 0.65 * dizzy_strength);

		// Vignette gelap lembut di pinggir saat pusing
		float dist = distance(SCREEN_UV, vec2(0.5));
		float vig = smoothstep(0.32, 0.85, dist) * 0.48 * dizzy_strength;
		col *= (1.0 - vig);
	}

	// 5. Tint ungu gelap selama serangan pop-up
	if (tint_strength > 0.001) {
		vec3 panic_tint = vec3(0.20, 0.09, 0.28);
		col = mix(col, panic_tint, tint_strength);
	}

	COLOR = vec4(col, 1.0);
}
