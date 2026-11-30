shader_type spatial;
varying vec2 ground;
void vertex(){ ground = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz; }
void fragment(){
	vec2 cell = floor(ground*2.0);
	vec2 f = abs(fract(ground*2.0)-0.5);
	float grain = fract(sin(dot(cell,vec2(41.3,17.7)))*4375.7);
	float d = abs(abs(ground.x)-10.0);
	float motif = abs(mod(ground.y+1.5,3.0)-1.5)+d;
	vec3 tile = mix(vec3(0.27,0.37,0.31),vec3(0.38,0.45,0.36),grain*0.65);
	if(d<1.34 || abs(abs(ground.x)-17.0)<0.20) tile=vec3(0.067,0.17,0.16);
	if(motif<1.02 || abs(d-1.42)<0.11) tile=vec3(0.65,0.39,0.18);
	if(motif<0.48) tile=vec3(0.83,0.70,0.46);
	float edge=max(f.x,f.y);
	float line=(1.0-smoothstep(0.035,0.25,max(fwidth(ground.x),fwidth(ground.y))))*smoothstep(0.455,0.495,edge);
	ALBEDO=mix(tile,tile*0.59,line);
	ROUGHNESS=0.67;
}
