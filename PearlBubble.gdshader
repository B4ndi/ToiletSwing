shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;

void fragment() {
	vec3 n = normalize(NORMAL);
	float ring = pow(1.0 - max(dot(n, normalize(VIEW)), 0.0), 1.8);
	float gleam = pow(max(dot(n, normalize(vec3(-0.44, 0.48, 0.76))), 0.0), 18.0);
	float rainbow = clamp(n.y * 0.5 + 0.5, 0.0, 1.0);
	ALBEDO = mix(vec3(0.45, 0.88, 0.91), vec3(1.0, 0.81, 0.94), rainbow);
	ALBEDO = mix(ALBEDO, vec3(1.0, 0.99, 0.92), gleam);
	ALPHA = clamp(0.09 + ring * 0.56 + gleam * 0.61, 0.0, 0.93);
}
