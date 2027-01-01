shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

uniform vec4 status_color : source_color = vec4(1.0, 0.42, 0.12, 0.85);
uniform float pulse_rate = 5.0;

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.8);
	float pulse = 0.65 + 0.35 * sin(TIME * pulse_rate + UV.y * 12.0);
	ALBEDO = status_color.rgb * (1.4 + pulse);
	ALPHA = clamp(fresnel * status_color.a * pulse, 0.0, 0.9);
}
