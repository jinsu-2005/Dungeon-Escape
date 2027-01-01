shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 base_color : source_color = vec4(0.22, 0.88, 1.0, 1.0);
uniform vec4 rim_color : source_color = vec4(0.82, 0.98, 1.0, 1.0);
uniform float pulse_speed = 2.6;
uniform float emission_strength = 2.4;

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float scan = sin(UV.y * 28.0 - TIME * pulse_speed * 2.2) * 0.5 + 0.5;
	float pulse = 0.78 + 0.22 * sin(TIME * pulse_speed);
	vec3 col = mix(base_color.rgb, rim_color.rgb, fresnel * 0.7 + scan * 0.22);

	ALBEDO = col;
	METALLIC = 0.25;
	ROUGHNESS = 0.14;
	EMISSION = col * emission_strength * pulse * (0.75 + fresnel * 0.85);
}
