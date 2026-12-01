shader_type spatial;
varying vec2 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;}
void fragment(){
	float wave=sin(pos.x*1.3+pos.y*.42+TIME*.8)+sin(pos.y*1.05-pos.x*.2-TIME*.58);
	float glint=smoothstep(1.75,1.97,wave);
	float stripe=1.0-smoothstep(.06,.19,abs(mod(pos.x+2.0,4.0)-2.0));
	ALBEDO=mix(vec3(.08,.56,.58),vec3(.04,.40,.46),stripe)+glint*vec3(.18,.20,.17);
	ROUGHNESS=.48;
	ALPHA=.83;
}
