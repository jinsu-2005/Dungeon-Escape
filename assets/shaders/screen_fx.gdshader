shader_type canvas_item;

uniform float damage_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float overdrive_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float low_hp_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float flash_intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.92, 0.72, 1.0);

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered) * 1.4142;
	float edge = smoothstep(0.46, 1.04, dist);

	float heartbeat = 0.5 + 0.5 * sin(TIME * 5.6);
	float dmg_mask = clamp(damage_intensity * 0.82 + low_hp_pulse * (0.35 + 0.35 * heartbeat), 0.0, 0.92);
	float od_wave = 0.75 + 0.25 * sin(TIME * 7.0 + atan(centered.y, centered.x) * 6.0);
	float od_mask = overdrive_intensity * od_wave * 0.68;

	vec3 dmg_col = vec3(0.86, 0.08, 0.06);
	vec3 od_col = vec3(1.0, 0.78, 0.24);

	vec3 out_col = vec3(0.0);
	float out_alpha = 0.0;

	if (dmg_mask > 0.001) {
		float a = edge * dmg_mask * 0.62;
		out_col += dmg_col * a;
		out_alpha = max(out_alpha, a);
	}
	if (od_mask > 0.001) {
		float a = edge * od_mask * 0.52;
		out_col += od_col * a;
		out_alpha = max(out_alpha, a);
	}
	if (flash_intensity > 0.001) {
		float a = flash_intensity * 0.28;
		out_col += flash_color.rgb * a;
		out_alpha = max(out_alpha, a);
	}

	if (out_alpha > 0.001) {
		out_col /= max(out_alpha, 0.001);
	}
	COLOR = vec4(clamp(out_col, 0.0, 1.0), clamp(out_alpha, 0.0, 0.72));
}
