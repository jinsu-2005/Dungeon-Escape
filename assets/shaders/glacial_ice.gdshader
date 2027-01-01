shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 ice_deep : source_color = vec4(0.12, 0.46, 0.78, 1.0);
uniform vec4 ice_surface : source_color = vec4(0.62, 0.92, 1.0, 1.0);
uniform vec4 frost_rim : source_color = vec4(0.88, 0.98, 1.0, 1.0);
uniform float uv_scale = 3.5;
uniform float shimmer_speed = 1.2;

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
	float cracks = noise(uv * 2.4) * 0.6 + noise(uv * 6.2) * 0.4;
	float sparkle = smoothstep(0.82, 0.96, noise(uv * 14.0 + vec2(TIME * shimmer_speed * 0.15)));
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);

	vec3 col = mix(ice_deep.rgb, ice_surface.rgb, smoothstep(0.28, 0.78, cracks));
	col = mix(col, frost_rim.rgb, fresnel * 0.65 + sparkle * 0.5);

	ALBEDO = col;
	ROUGHNESS = mix(0.06, 0.24, cracks);
	METALLIC = 0.18;
	EMISSION = (ice_surface.rgb * 0.25 + frost_rim.rgb * (fresnel * 0.55 + sparkle * 0.8));
}
