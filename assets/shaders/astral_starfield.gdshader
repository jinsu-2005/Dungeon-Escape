shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 void_deep : source_color = vec4(0.03, 0.03, 0.10, 1.0);
uniform vec4 nebula_mid : source_color = vec4(0.18, 0.12, 0.44, 1.0);
uniform vec4 star_gold : source_color = vec4(1.0, 0.86, 0.46, 1.0);
uniform vec4 star_cyan : source_color = vec4(0.46, 0.88, 1.0, 1.0);
uniform float uv_scale = 4.0;
uniform float drift_speed = 0.12;
uniform float glow_strength = 1.9;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	vec2 uv = UV * uv_scale;
	float t = TIME * drift_speed;
	float neb = noise(uv * 1.4 + vec2(t, t * 0.6)) * 0.6 + noise(uv * 3.1 - vec2(t * 0.8, -t * 0.5)) * 0.4;
	float star_a = smoothstep(0.91, 0.99, noise(uv * 12.0 + vec2(t * 0.35, 0.0)));
	float star_b = smoothstep(0.93, 0.995, noise(uv * 19.0 - vec2(0.0, t * 0.45)));
	float twinkle = 0.65 + 0.35 * sin(TIME * 4.2 + hash21(floor(uv * 12.0)) * 24.0);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);

	vec3 col = mix(void_deep.rgb, nebula_mid.rgb, smoothstep(0.28, 0.78, neb));
	col += star_cyan.rgb * star_a * twinkle * 1.25;
	col += star_gold.rgb * star_b * 1.35;
	col = mix(col, star_gold.rgb, fresnel * 0.42);

	ALBEDO = col;
	ROUGHNESS = 0.14;
	METALLIC = 0.32;
	EMISSION = (nebula_mid.rgb * smoothstep(0.45, 0.85, neb) * 0.55 + star_cyan.rgb * star_a * twinkle + star_gold.rgb * (star_b + fresnel * 0.45)) * glow_strength;
}
