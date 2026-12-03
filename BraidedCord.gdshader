shader_type spatial;
varying float along;
void vertex(){along=UV.y*length(MODEL_MATRIX[1].xyz);}
void fragment(){
	float twist=UV.x*3.+along*2.4;
	float braid=.5+.5*cos(twist*6.28318);
	float detail=1.-smoothstep(.15,.55,fwidth(twist));
	ALBEDO=mix(vec3(.34,.18,.08),vec3(.82,.58,.29),mix(.58,braid,detail));
	ROUGHNESS=.91;
}
