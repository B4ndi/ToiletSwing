shader_type spatial;
varying vec2 pos;
void vertex() { pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; }
void fragment() {
	float a = pos.x*1.15+pos.y*0.37+TIME*0.8;
	float b = pos.y*0.91-pos.x*0.24-TIME*0.64;
	float crest = sin(a)+sin(b+0.23*sin(a));
	float glint = smoothstep(1.83,1.99,crest);
	float edge = pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),2.8);
	ALBEDO = mix(vec3(0.025,0.16,0.18),vec3(0.14,0.32,0.34),edge) + glint*0.07;
	NORMAL = normalize(NORMAL + TANGENT*cos(a)*0.045 + BINORMAL*cos(b)*0.055);
	ROUGHNESS = 0.20+0.10*edge;
	SPECULAR = 0.65;
	ALPHA = 0.83+0.13*edge;
}
