shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Shader angin dedaunan khusus Sprite3D (pohon & semak):
// Batang & akar bawah (UV.y >= trunk_cutoff) 100% diam tertancap di tanah,
// sementara tajuk daun bagian atas bergoyang & berdesir lembut tertiup angin!

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float trunk_cutoff : hint_range(0.1, 1.0) = 0.56;
uniform float sway_amount : hint_range(0.0, 0.08) = 0.018;
uniform float flutter_amount : hint_range(0.0, 0.03) = 0.0055;
uniform float wind_speed : hint_range(0.2, 4.0) = 1.45;
uniform float wind_phase = 0.0;

void fragment() {
	vec2 uv = UV;
	float h = smoothstep(trunk_cutoff, 0.02, uv.y);
	float sway_mask = h * h;

	if (sway_mask > 0.0001) {
		float gust = sin(TIME * wind_speed + wind_phase) * 0.72
			+ sin(TIME * (wind_speed * 1.85) + wind_phase * 1.7 + uv.y * 4.5) * 0.28;
		float flutter = sin(TIME * (wind_speed * 2.8) + uv.x * 13.0 + uv.y * 8.5 + wind_phase) * flutter_amount;
		uv.x -= (gust * sway_amount + flutter) * sway_mask;
		uv.y += abs(gust) * sway_amount * 0.16 * sway_mask;
	}

	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		ALBEDO = vec3(0.0);
		ALPHA = 0.0;
		ALPHA_SCISSOR_THRESHOLD = 0.5;
	} else {
		vec4 tex = texture(albedo_tex, uv);
		ALBEDO = tex.rgb;
		ALPHA = tex.a;
		ALPHA_SCISSOR_THRESHOLD = 0.5;
		ROUGHNESS = 0.92;
		SPECULAR = 0.04;
	}
}
