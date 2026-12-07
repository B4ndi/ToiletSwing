shader_type spatial;
render_mode cull_disabled;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	// Interlocking salt polygons with uneven edges. Fade fine seams into a
	// flat ivory bank at distance so the pattern never shimmers on a phone.
	vec2 p=wp.xz*.145;
	p+=.125*vec2(sin(.77*p.y+.8*sin(.63*p.x)),cos(.74*p.x+.61*sin(.42*p.y)));
	vec2 m=vec2(1.,1.73205);
	vec2 a=mod(p,m)-.5*m;
	vec2 b=mod(p-.5*m,m)-.5*m;
	vec2 h=abs(dot(a,a)<dot(b,b)?a:b);
	float d=.5-max(h.x,dot(h,vec2(.5,.866025)));
	float aa=max(.007,fwidth(d));
	float close=1.-smoothstep(.035,.15,max(length(dFdx(p)),length(dFdy(p))));
	float crack=(1.-smoothstep(.008,.018+aa,d))*close;
	float salt=smoothstep(-17.0,-8.7,wp.y)*(1.-smoothstep(20.,43.,wp.y));
	ALBEDO=mix(COLOR.rgb, COLOR.rgb*vec3(.61,.61,.65),crack*salt*.48);
	ROUGHNESS=.94;
}
