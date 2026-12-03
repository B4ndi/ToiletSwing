shader_type spatial;
uniform int surface = 0;
varying vec3 world;
varying vec3 face_normal;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;face_normal=MODEL_NORMAL_MATRIX*NORMAL;}
float seam(vec2 uv){
	vec2 lines=abs(fract(uv+0.5)-0.5);
	vec2 edge=smoothstep(vec2(0.006),vec2(0.012)+fwidth(uv),lines);
	return 1.0-min(edge.x,edge.y);
}
void fragment(){
	vec3 c;
	if(surface==0){
		c=mix(vec3(.14,.25,.23),vec3(.085,.16,.15),seam(world.xz/7.0));
		vec2 drain=abs(vec2(abs(world.x)-31.0,mod(world.z+38.0,76.0)-38.0));
		if(drain.x<1.4 && drain.y<2.4)c=mix(vec3(.05,.08,.08),vec3(.22,.26,.26),smoothstep(.20,.42,abs(fract(world.z*1.8)-.5)));
	}else if(surface==1){
		vec2 uv=vec2(abs(face_normal.x)>0.5?world.z:world.x,world.y);
		c=mix(vec3(.095,.26,.24),vec3(.065,.19,.18),seam(uv/vec2(14.,10.)));
		if(abs(world.y-17.)<.65)c=vec3(.62,.57,.43);
	}else{
		float bay=abs(mod(world.z+14.,28.)-14.);
		c=mix(vec3(.095,.14,.21),vec3(.056,.09,.15),1.-smoothstep(.45,.65,bay));
		vec2 lamp=abs(vec2(abs(world.x)-17.,bay-8.));
		if(lamp.x<2.6 && lamp.y<2.)c=vec3(.07,.09,.11);
		if(abs(lamp.x-1.15)<.65 && lamp.y<1.65){c=vec3(.96,.86,.62);EMISSION=c*.8;}
	}
	ALBEDO=c;ROUGHNESS=.83;
}
