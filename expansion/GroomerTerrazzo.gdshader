shader_type spatial;
render_mode cull_disabled;
varying vec2 plan;
void vertex() {plan=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
float dot_ink(vec2 p,vec2 center,vec2 r,float aa){
	float d=length((p-center)/r);
	return 1.-smoothstep(1.-aa,1.+aa,d);
}
void fragment(){
	vec2 grid=plan/11.2;vec2 cell=floor(grid);vec2 local=fract(grid)-.5;
	float blur=max(fwidth(grid.x)+fwidth(grid.y),.002);
	vec2 grout=abs(local);
	float seam=smoothstep(.485-blur,.497+blur,max(grout.x,grout.y));
	float alt=mod(cell.x+cell.y,2.);
	vec3 base=mix(vec3(.39,.61,.51),vec3(.49,.68,.56),alt);
	float aa=blur*11.;
	float paw=dot_ink(local,vec2(0.,.052),vec2(.11,.08),aa);
	paw=max(paw,dot_ink(local,vec2(-.11,-.028),vec2(.036,.054),aa));
	paw=max(paw,dot_ink(local,vec2(-.043,-.09),vec2(.036,.055),aa));
	paw=max(paw,dot_ink(local,vec2(.043,-.09),vec2(.036,.055),aa));
	paw=max(paw,dot_ink(local,vec2(.11,-.028),vec2(.036,.054),aa));
	float place=step(4.5,mod(cell.x+2.*cell.y,6.))*step(1.0,cell.y+2.0-floor((cell.y+2.)/3.)*3.);
	ALBEDO=mix(mix(base,vec3(.22,.43,.39),paw*place*.36),vec3(.21,.39,.34),.36*seam);
	ROUGHNESS=.91;
}
