shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform bool pool = false;
void vertex(){
	if(!pool){MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz,0.),vec4(0.,1.,0.,0.),vec4(INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);}
}
void fragment(){
	vec2 p=UV*2.-1.;
	float a;
	if(pool){
		float r=length(p);a=(1.-smoothstep(.04,1.,r))*.88;
		ALBEDO=mix(vec3(.015,.12,1.),vec3(.03,.85,1.),1.-smoothstep(.08,.47,r));
	}else{
		float h=1.-UV.y;
		a=.46*exp(-5.*p.x*p.x)*(1.-smoothstep(.05,1.,h))*smoothstep(0.,.09,h);
		float row=fract(h*3.-TIME*.22);
		float dx=p.x-.58*sin(floor(h*3.-TIME*.22)*4.1+1.);
		float spark=1.-smoothstep(.015,.055,abs(dx)+abs(row-.5)*1.4);
		a+=spark*.8*(1.-smoothstep(.75,1.,h));
		ALBEDO=vec3(.04,.36,1.);
	}
	ALPHA=a;
}
