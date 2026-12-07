shader_type spatial;
render_mode cull_disabled;

uniform sampler2D plan : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec2 sheet_uv;
varying float topside;
varying vec3 edge_pigment;

void vertex() {
	sheet_uv = (VERTEX.xz - vec2(-90.0,-162.5)) / vec2(344.0,263.0);
	topside = step(0.9,NORMAL.y);
	edge_pigment = COLOR.rgb;
}

void fragment() {
	// Ink is part of the paper's finish, not a nearly coplanar second mesh.
	ALBEDO = mix(edge_pigment,texture(plan,sheet_uv).rgb,topside);
	ROUGHNESS = 0.93;
}
