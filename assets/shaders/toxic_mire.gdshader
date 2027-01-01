shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 mire_deep : source_color = vec4(0.04, 0.14, 0.07, 1.0);
uniform vec4 mire_mid : source_color = vec4(0.12, 0.44, 0.16, 1.0);
uniform vec4 mire_bright : source_color = vec4(0.58, 0.96, 0.24, 1.0);
uniform float uv_scale = 3.2;
uniform float flow_speed = 0.24;
uniform float glow_strength = 1.65;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.05;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV * uv_scale;
	float t = TIME * flow_speed;
	float n1 = fbm(uv + vec2(t * 0.55, -t * 0.35));
	float n2 = fbm(uv * 1.6 - vec2(t * 0.30, t * 0.48) + vec2(n1 * 1.4));
	float bubbles = smoothstep(0.76, 0.93, noise(uv * 5.2 + vec2(0.0, t * 2.2)));
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);

	vec3 col = mix(mire_deep.rgb, mire_mid.rgb, smoothstep(0.24, 0.72, n2));
	col = mix(col, mire_bright.rgb, bubbles * 0.75 + fresnel * 0.35);

	float pulse = 0.85 + 0.15 * sin(TIME * 2.6 + n1 * 5.0);
	ALBEDO = col;
	ROUGHNESS = mix(0.22, 0.08, bubbles);
	METALLIC = 0.08;
	EMISSION = (mire_mid.rgb * 0.32 + mire_bright.rgb * (bubbles * 0.95 + fresnel * 0.35)) * glow_strength * pulse;
}
