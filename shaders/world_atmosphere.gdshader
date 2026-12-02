shader_type canvas_item;
render_mode unshaded;

// =============================================================================
// WORLD ATMOSPHERE — Stylized Painterly Cozy Post-Process (Where the Signal Ends)
// Terinspirasi gaya lukisan hutan storybook yang tenang & betah dilihat:
// - Bayangan awan & kanopi bergaya cel-shaded lembut yang melayang di tanah dunia
// - Hijau neon dijinakkan menjadi moss/sage/olive hangat yang ramah mata
// - Sapuan tekstur gouache/watercolor tipis yang terkunci di koordinat tanah dunia
// - Highlight krem yang tidak pernah silau di siang hari + bayangan teal sejuk
// - Kabut atmosfer jarak jauh, bloom hangat, vignette nyaman, dan serat kertas
// =============================================================================

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

// --- Kamera (diisi tiap frame oleh WorldAtmosphere agar bayangan menempel di tanah dunia)
uniform vec3 cam_pos = vec3(0.0, 5.4, 11.2);
uniform vec3 cam_right = vec3(1.0, 0.0, 0.0);
uniform vec3 cam_up = vec3(0.0, 0.906, -0.423);
uniform vec3 cam_forward = vec3(0.0, -0.423, -0.906);
uniform float cam_tan_half_fov = 0.3057;
uniform float cam_aspect = 1.7778;

// --- Exposure & kurva nada (siang tetap teduh, tidak silau & tidak plain)
uniform float exposure : hint_range(0.5, 1.5) = 0.84;
uniform float highlight_knee : hint_range(0.3, 1.0) = 0.58;
uniform float highlight_rolloff : hint_range(0.0, 4.0) = 2.0;
uniform float black_lift : hint_range(0.0, 0.15) = 0.038;
uniform float contrast : hint_range(0.7, 1.4) = 1.10;
uniform float saturation : hint_range(0.3, 1.5) = 0.86;

// --- Split toning (bayangan forest-teal sejuk, highlight krem hangat)
uniform vec3 shadow_tint : source_color = vec3(0.24, 0.33, 0.38);
uniform vec3 highlight_tint : source_color = vec3(1.0, 0.93, 0.78);
uniform float split_strength : hint_range(0.0, 1.0) = 0.44;
uniform vec3 grade_tint : source_color = vec3(1.0, 0.97, 0.90);
uniform float grade_strength : hint_range(0.0, 1.0) = 0.28;

// --- Penjinak hijau neon -> moss/olive lukisan
uniform vec3 foliage_target : source_color = vec3(0.39, 0.49, 0.28);
uniform float foliage_shift : hint_range(0.0, 1.0) = 0.64;

// --- Bayangan awan & kanopi cel-shaded yang melayang + kolam cahaya hangat
uniform float cloud_amount : hint_range(0.0, 1.0) = 0.56;
uniform float cloud_strength : hint_range(0.0, 1.0) = 0.68;
uniform float cloud_softness : hint_range(0.008, 0.2) = 0.026;
uniform float cloud_scale = 0.095;
uniform vec2 cloud_wind = vec2(0.42, 0.18);
uniform vec3 cloud_shadow_color : source_color = vec3(0.46, 0.54, 0.64);
uniform float sunlit_boost : hint_range(0.0, 0.35) = 0.12;
uniform float dapple_strength : hint_range(0.0, 0.5) = 0.12;
uniform float ground_brush_strength : hint_range(0.0, 0.25) = 0.09;

// --- Gradasi hangat dari arah matahari
uniform vec2 sun_screen_dir = vec2(-0.7, -0.7);
uniform vec3 sun_warm_color : source_color = vec3(1.0, 0.88, 0.64);
uniform float sun_warm_strength : hint_range(0.0, 0.6) = 0.18;

// --- Kabut jarak jauh (aerial perspective lembut)
uniform vec3 haze_color : source_color = vec3(0.76, 0.82, 0.78);
uniform float haze_strength : hint_range(0.0, 0.7) = 0.18;
uniform float haze_start = 11.5;
uniform float haze_end = 27.0;

// --- Bloom lembut, sinar matahari, vignette, sapuan kuas & kertas
uniform float bloom_strength : hint_range(0.0, 1.2) = 0.28;
uniform float bloom_threshold : hint_range(0.3, 0.95) = 0.62;
uniform vec3 sunbeam_color : source_color = vec3(1.0, 0.92, 0.70);
uniform float sunbeam_strength : hint_range(0.0, 0.4) = 0.08;
uniform float sunbeam_angle : hint_range(-1.5, 1.5) = 0.65;
uniform vec3 vignette_color : source_color = vec3(0.08, 0.12, 0.10);
uniform float vignette_strength : hint_range(0.0, 0.9) = 0.36;
uniform float painterly : hint_range(0.0, 1.0) = 0.58;
uniform float painterly_radius : hint_range(0.5, 4.0) = 1.9;
uniform float paper_strength : hint_range(0.0, 0.12) = 0.042;
uniform float grain_strength : hint_range(0.0, 0.08) = 0.015;

// --- Mood sumpek (aktif saat stres tinggi > 65%) & pusing (khusus Hari ke-2 saat van mogok)
uniform float stress_mood : hint_range(0.0, 1.0) = 0.0;
uniform float dizzy_amount : hint_range(0.0, 1.0) = 0.0;


float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm4(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 4; i++) {
		v += amp * vnoise(p);
		p = rot * p * 2.03 + vec2(17.1, 9.2);
		amp *= 0.5;
	}
	return v;
}

float fbm3(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 3; i++) {
		v += amp * vnoise(p);
		p = rot * p * 2.07 + vec2(5.3, 13.7);
		amp *= 0.5;
	}
	return v;
}

// Rekonstruksi titik tanah dunia (y = 0) dari piksel layar. w = jarak kamera (-1 jika langit)
vec4 ground_hit(vec2 uv) {
	vec2 ndc = vec2(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
	vec3 dir = normalize(
		cam_forward
		+ cam_right * (ndc.x * cam_tan_half_fov * cam_aspect)
		+ cam_up * (ndc.y * cam_tan_half_fov)
	);
	if (dir.y > -0.02) {
		return vec4(0.0, 0.0, 0.0, -1.0);
	}
	float t = -cam_pos.y / dir.y;
	vec3 p = cam_pos + dir * t;
	return vec4(p, t);
}


void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	float t = TIME;

	// ---------------------------------------------------------------------
	// 0. Goyangan pusing (KHUSUS saat dizzy_amount > 0 di awal Hari ke-2)
	// ---------------------------------------------------------------------
	vec2 suv = uv;
	if (dizzy_amount > 0.001) {
		float sway_x = sin(t * 1.9 + uv.y * 5.0) * 0.0032 * dizzy_amount;
		float sway_y = cos(t * 1.4 + uv.x * 4.0) * 0.0022 * dizzy_amount;
		suv = clamp(uv + vec2(sway_x, sway_y), vec2(0.001), vec2(0.999));
	}

	vec3 base = texture(screen_texture, suv).rgb;
	vec3 col = base;

	// ---------------------------------------------------------------------
	// 1. Penghalus painterly (bilateral 8-tap): tepi piksel kasar jadi sapuan lembut
	// ---------------------------------------------------------------------
	if (painterly > 0.001) {
		vec3 acc = base;
		float wsum = 1.0;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.7853982 + 0.39;
			vec2 o = vec2(cos(a), sin(a)) * px * painterly_radius;
			vec3 s = texture(screen_texture, suv + o).rgb;
			vec3 d = s - base;
			float w = exp(-dot(d, d) * 20.0);
			acc += s * w;
			wsum += w;
		}
		col = mix(base, acc / wsum, painterly);
	}

	// Bayangan ganda pusing (khusus Hari ke-2 saat van mogok)
	if (dizzy_amount > 0.001) {
		vec2 ca_off = vec2(0.0028 * dizzy_amount, 0.0012 * dizzy_amount);
		vec3 ghost_l = texture(screen_texture, clamp(suv - ca_off, vec2(0.001), vec2(0.999))).rgb;
		vec3 ghost_r = texture(screen_texture, clamp(suv + ca_off, vec2(0.001), vec2(0.999))).rgb;
		col.r = mix(col.r, ghost_r.r, 0.38 * dizzy_amount);
		col.b = mix(col.b, ghost_l.b, 0.38 * dizzy_amount);
		col = mix(col, (col + ghost_l + ghost_r) / 3.0, 0.24 * dizzy_amount);
	}

	// ---------------------------------------------------------------------
	// 2. Kumpulkan cahaya terang untuk bloom lembut
	// ---------------------------------------------------------------------
	vec3 glow = vec3(0.0);
	if (bloom_strength > 0.001) {
		for (int j = 0; j < 8; j++) {
			float a2 = float(j) * 0.7853982;
			vec2 o2 = vec2(cos(a2), sin(a2)) * px * 7.5;
			vec3 s2 = texture(screen_texture, suv + o2).rgb;
			glow += max(s2 - vec3(bloom_threshold), vec3(0.0));
		}
		glow *= 0.125;
	}

	// ---------------------------------------------------------------------
	// 3. Jinakkan hijau neon -> moss/olive hangat (gaya hutan lukisan referensi)
	// ---------------------------------------------------------------------
	float greenness = clamp((col.g - max(col.r, col.b)) * 3.0, 0.0, 1.0);
	if (greenness > 0.001 && foliage_shift > 0.001) {
		float l0 = luma(col);
		vec3 tgt = foliage_target * (l0 / max(luma(foliage_target), 0.001));
		col = mix(col, tgt, greenness * foliage_shift);
	}

	// ---------------------------------------------------------------------
	// 4. Tekstur sapuan kuas tanah + bayangan awan/kanopi cel-shaded melayang
	// ---------------------------------------------------------------------
	vec4 gh = ground_hit(uv);
	float dist = 40.0;
	if (gh.w > 0.0) {
		dist = gh.w;

		// Sapuan gouache/lumut halus terkunci di tanah dunia agar rumput/jalan tidak terasa flat
		if (ground_brush_strength > 0.001) {
			float brush_big = fbm3(gh.xz * 0.42 + vec2(4.2, -2.7));
			float brush_fine = vnoise(gh.xz * 2.1 + vec2(-1.3, 6.4));
			float b_val = (brush_big * 0.65 + brush_fine * 0.35) - 0.5;
			vec3 brush_tint = mix(vec3(0.92, 0.96, 1.02), vec3(1.06, 1.03, 0.90), brush_big);
			col *= (1.0 + b_val * ground_brush_strength) * mix(vec3(1.0), brush_tint, ground_brush_strength * 2.4);
		}

		// Bayangan awan & kanopi bergaya cel-shaded lembut + kolam cahaya matahari hangat
		if (cloud_strength > 0.001) {
			vec2 wp = gh.xz * cloud_scale + cloud_wind * t * 0.015;
			vec2 warp = vec2(fbm3(wp * 0.75 + vec2(3.1, 7.7)), fbm3(wp * 0.75 + vec2(11.3, 1.9)));
			float n = fbm4(wp + (warp - 0.5) * 0.85);
			float thr = mix(0.64, 0.36, cloud_amount);
			// Tepi cel-shaded sedikit tegas + transisi halus tipis (mirip bayangan hutan di referensi)
			float shade = smoothstep(thr - cloud_softness, thr + cloud_softness, n);
			vec3 shadow_mul = mix(vec3(1.0), cloud_shadow_color, shade * cloud_strength);
			vec3 sunlit_mul = mix(vec3(1.0), sun_warm_color * (1.0 + sunlit_boost), (1.0 - shade) * sunlit_boost * 2.2);
			col *= shadow_mul * sunlit_mul;

			// Bintik cahaya celah dedaunan di area yang terkena sinar matahari
			if (dapple_strength > 0.001) {
				float dn = vnoise(gh.xz * 0.62 + vec2(t * 0.09, -t * 0.06));
				float dapple = smoothstep(0.56, 0.78, dn) * (1.0 - shade);
				col += col * sun_warm_color * dapple * dapple_strength;
			}
		}
	}

	// ---------------------------------------------------------------------
	// 5. Gradasi hangat dari arah matahari (sisi seberang sedikit lebih sejuk)
	// ---------------------------------------------------------------------
	vec2 sdir = normalize(sun_screen_dir + vec2(0.0001));
	float sun_g = clamp(dot(uv - vec2(0.5), sdir) + 0.5, 0.0, 1.0);
	col = mix(col, col * sun_warm_color * 1.12, sun_g * sun_g * sun_warm_strength);
	col = mix(col, col * vec3(0.88, 0.94, 1.04), (1.0 - sun_g) * (1.0 - sun_g) * sun_warm_strength * 0.65);

	// ---------------------------------------------------------------------
	// 6. Kabut jarak jauh (aerial perspective untuk rasa kedalaman ruang)
	// ---------------------------------------------------------------------
	float haze_f = smoothstep(haze_start, haze_end, dist) * haze_strength;
	col = mix(col, haze_color * (0.82 + 0.18 * luma(col)), haze_f);

	// ---------------------------------------------------------------------
	// 7. Exposure teduh + kompresi highlight (siang tidak pernah silau / plain)
	// ---------------------------------------------------------------------
	float eff_exposure = exposure * (1.0 - stress_mood * 0.07);
	col *= eff_exposure;
	vec3 over = max(col - vec3(highlight_knee), vec3(0.0));
	col = min(col, vec3(highlight_knee)) + over / (1.0 + over * highlight_rolloff);

	// Angkat hitam dengan warna bayangan hutan (lembut di mata, tidak pekat kasar)
	col = col * (1.0 - black_lift) + shadow_tint * black_lift * 1.5;

	// ---------------------------------------------------------------------
	// 8. Split toning + color grade (pucat-kelabu sumpek saat stress_mood > 0)
	// ---------------------------------------------------------------------
	float L = luma(col);
	float sh_w = 1.0 - smoothstep(0.05, 0.56, L);
	float hi_w = smoothstep(0.38, 0.95, L);
	vec3 sh_mul = shadow_tint / max(luma(shadow_tint), 0.001);
	vec3 hi_mul = highlight_tint / max(luma(highlight_tint), 0.001);
	col *= mix(vec3(1.0), sh_mul, sh_w * split_strength);
	col *= mix(vec3(1.0), hi_mul, hi_w * split_strength);

	vec3 stress_tint = vec3(0.84, 0.79, 0.70);
	vec3 eff_tint = mix(grade_tint, stress_tint, stress_mood * 0.85);
	float eff_grade = mix(grade_strength, 0.65, stress_mood);
	col = mix(col, col * eff_tint, eff_grade);

	float eff_sat = mix(saturation, 0.52, stress_mood);
	float eff_con = mix(contrast, 0.96, stress_mood);
	float L2 = luma(col);
	col = mix(vec3(L2), col, eff_sat);
	col = (col - 0.44) * eff_con + 0.44;

	// ---------------------------------------------------------------------
	// 9. Bloom lembut + sinar matahari diagonal tipis
	// ---------------------------------------------------------------------
	col += glow * highlight_tint * bloom_strength * (1.0 - stress_mood * 0.75) * 1.7;

	float active_beam = sunbeam_strength * (1.0 - stress_mood * 0.85);
	if (active_beam > 0.001) {
		float diag = uv.x * cos(sunbeam_angle) + uv.y * sin(sunbeam_angle);
		float wave1 = sin(diag * 16.0 - t * 0.35) * 0.5 + 0.5;
		float wave2 = sin(diag * 27.0 + t * 0.22) * 0.5 + 0.5;
		float rays = pow(wave1 * 0.65 + wave2 * 0.35, 2.4);
		float top_fade = smoothstep(0.95, 0.0, uv.y);
		col += sunbeam_color * rays * top_fade * active_beam;
	}

	// ---------------------------------------------------------------------
	// 10. Vignette cozy membingkai layar (menyempit saat pusing)
	// ---------------------------------------------------------------------
	vec2 centered = uv - vec2(0.5);
	float vd = length(centered * vec2(1.16, 1.0));
	float pulse = sin(t * 2.4) * 0.045 * stress_mood;
	float vig_inner = mix(0.34, 0.22, stress_mood);
	float vig = smoothstep(vig_inner, 0.90, vd);
	float eff_vig_str = clamp(mix(vignette_strength, 0.64, stress_mood) + pulse, 0.0, 0.85);
	vec3 eff_vig_col = mix(vignette_color, vec3(0.14, 0.11, 0.09), stress_mood);
	col = mix(col, col * 0.40 + eff_vig_col * 0.60, vig * eff_vig_str);

	// ---------------------------------------------------------------------
	// 11. Tekstur kertas lukisan + grain halus
	// ---------------------------------------------------------------------
	float paper = vnoise(uv * vec2(420.0, 240.0)) * 0.5 + vnoise(uv * vec2(96.0, 56.0)) * 0.5;
	float blotch = fbm3(uv * 3.2 + vec2(5.0, 2.0));
	col *= 1.0 + (paper - 0.5) * paper_strength + (blotch - 0.5) * paper_strength * 1.4;

	float eff_grain = grain_strength + 0.022 * stress_mood;
	float g = (hash21(floor(uv * 540.0) + fract(floor(t * 12.0) * 0.137)) - 0.5) * eff_grain;
	col = clamp(col + vec3(g), vec3(0.0), vec3(1.0));

	COLOR = vec4(col, 1.0);
}
