shader_type spatial;
render_mode cull_back;

uniform vec4 base_color : source_color = vec4(0.75, 0.72, 0.68, 1.0);
uniform vec4 edge_color : source_color = vec4(1.0, 0.42, 0.10, 1.0);
uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
uniform float edge_width = 0.09;
uniform float noise_scale = 7.5;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i);
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

void fragment() {
	float n = vnoise(VERTEX * noise_scale);
	if (n < dissolve_amount) {
		discard;
	}
	float edge = 1.0 - smoothstep(dissolve_amount, dissolve_amount + edge_width, n);
	ALBEDO = mix(base_color.rgb, edge_color.rgb, edge);
	EMISSION = edge_color.rgb * edge * 5.0;
	ROUGHNESS = 0.6;
}
