shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform vec4 color_inner : source_color = vec4(0.35, 0.96, 1.0, 1.0);
uniform vec4 color_mid : source_color = vec4(0.18, 0.52, 1.0, 1.0);
uniform vec4 color_rim : source_color = vec4(1.0, 0.82, 0.32, 1.0);
uniform float swirl_speed = 1.6;
uniform float energy = 2.6;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float angle = atan(p.y, p.x);

	float spiral_a = sin(angle * 4.0 + r * 11.0 - TIME * swirl_speed * 2.4);
	float spiral_b = cos(angle * 3.0 - r * 8.0 + TIME * swirl_speed * 1.7);
	float rings = sin(r * 18.0 - TIME * swirl_speed * 3.2) * 0.5 + 0.5;
	float swirl = clamp((spiral_a * 0.5 + spiral_b * 0.5) * 0.5 + 0.5, 0.0, 1.0);

	vec3 col = mix(color_mid.rgb, color_inner.rgb, swirl * 0.75 + rings * 0.25);
	float core_flash = exp(-r * 3.2);
	col = mix(col, vec3(1.0, 1.0, 1.0), core_flash * 0.55);

	float rim_band = smoothstep(0.68, 0.95, r) * (1.0 - smoothstep(0.95, 1.05, r));
	col = mix(col, color_rim.rgb, rim_band * 0.85);

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	col += color_inner.rgb * fresnel * 0.45;

	float edge_fade = 1.0 - smoothstep(0.84, 1.02, r);
	ALBEDO = col * energy;
	ALPHA = clamp(edge_fade * (0.76 + 0.24 * swirl), 0.0, 0.96);
}
