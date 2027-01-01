shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 trail_color : source_color = vec4(1.0, 0.84, 0.42, 0.9);
uniform float intensity = 2.2;

void fragment() {
	float arc = sin(UV.x * 3.14159);
	float core = 1.0 - abs(UV.y * 2.0 - 1.0);
	float alpha = pow(max(arc, 0.0), 1.4) * pow(max(core, 0.0), 1.6) * trail_color.a;
	vec3 col = mix(trail_color.rgb, vec3(1.0, 0.98, 0.92), pow(max(core, 0.0), 4.0) * 0.65);
	ALBEDO = col * intensity;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
