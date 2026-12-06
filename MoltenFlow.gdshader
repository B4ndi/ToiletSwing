shader_type spatial;
render_mode cull_disabled;
varying vec2 plan;

void vertex() {
	plan = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = plan * 0.18;
	float a = p.x + p.y*0.51 + TIME*0.48;
	float b = p.y - p.x*0.63 + TIME*0.27;
	float fold = 0.45*sin(a + 1.10*sin(b)) + 0.33*cos(b*1.23) + 0.22*cos(a*0.64 - b*0.92);
	float skim = smoothstep(0.12,0.82,fold);
	vec3 color = mix(COLOR.rgb*0.62,COLOR.rgb*0.96+vec3(0.15,0.07,0.015),skim);
	float flow = smoothstep(0.52,.88,skim);
	ALBEDO = color;
	ROUGHNESS = 0.67;
	EMISSION = color * (0.10 + 0.13*flow);
}
