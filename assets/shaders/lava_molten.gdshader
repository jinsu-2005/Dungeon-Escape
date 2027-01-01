shader_type spatial;
render_mode cull_back;

uniform vec4 crust_color : source_color = vec4(0.11, 0.06, 0.05, 1.0);
uniform vec4 lava_mid : source_color = vec4(0.95, 0.24, 0.04, 1.0);
uniform vec4 lava_hot : source_color = vec4(1.0, 0.78, 0.18, 1.0);
uniform float flow_speed = 0.28;
uniform float uv_scale = 2.6;
uniform float glow_strength = 3.2;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * noise(p);
		p *= 2.04;
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV * uv_scale;
	float t = TIME * flow_speed;
	float n1 = fbm(uv + vec2(t * 0.65, t * 0.32));
	float n2 = fbm(uv * 1.45 - vec2(t * 0.42, -t * 0.58) + vec2(n1 * 1.6));
	float veins = smoothstep(0.28, 0.68, n2);
	float hot = smoothstep(0.58, 0.85, n2);

	vec3 col = mix(crust_color.rgb, lava_mid.rgb, veins);
	col = mix(col, lava_hot.rgb, hot);

	float pulse = 0.88 + 0.12 * sin(TIME * 2.4 + n1 * 6.0);
	ALBEDO = col;
	ROUGHNESS = mix(0.88, 0.25, veins);
	METALLIC = 0.05;
	EMISSION = mix(vec3(0.0), lava_mid.rgb * 1.4 + lava_hot.rgb * hot * 1.8, veins) * glow_strength * pulse;
}
