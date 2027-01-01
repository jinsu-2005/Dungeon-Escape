shader_type spatial;
render_mode cull_back;

uniform vec4 slag_dark : source_color = vec4(0.09, 0.07, 0.08, 1.0);
uniform vec4 slag_glow : source_color = vec4(1.0, 0.34, 0.04, 1.0);
uniform vec4 slag_white : source_color = vec4(1.0, 0.86, 0.34, 1.0);
uniform float scroll_speed = 0.45;
uniform float grate_freq = 10.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 flow_uv = UV * vec2(3.0, 5.0) + vec2(0.0, TIME * scroll_speed);
	vec2 i = floor(flow_uv);
	vec2 f = fract(flow_uv);
	f = f * f * (3.0 - 2.0 * f);
	float n = mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);

	float bars = smoothstep(0.18, 0.26, abs(sin(UV.x * grate_freq * 3.14159)));
	float heat = smoothstep(0.25, 0.82, n) * bars;
	vec3 molten = mix(slag_glow.rgb, slag_white.rgb, smoothstep(0.62, 0.92, n));
	vec3 col = mix(slag_dark.rgb, molten, heat);

	ALBEDO = col;
	METALLIC = mix(0.85, 0.08, heat);
	ROUGHNESS = mix(0.32, 0.22, heat);
	EMISSION = molten * heat * 3.4;
}
