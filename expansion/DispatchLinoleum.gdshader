shader_type spatial;
render_mode diffuse_burley, specular_disabled;
varying vec2 floor_xy;
void vertex(){floor_xy=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;}
float segment(vec2 p,vec2 a,vec2 b){vec2 d=b-a;return length(p-a-clamp(dot(p-a,d)/dot(d,d),0.,1.)*d);}
float stripe(float d,float w){return 1.-smoothstep(w-.08,w+.08,d);}
void fragment(){
	vec2 p=floor_xy;
	vec2 cell=mod(p+8.,16.);
	float border=min(min(cell.x,cell.y),min(16.-cell.x,16.-cell.y));
	float tile=mod(floor((p.x+8.)/16.)+floor((p.y+8.)/16.),2.);
	vec3 base=mix(vec3(.73,.65,.46),vec3(.65,.62,.47),tile*.46);
	base=mix(vec3(.47,.46,.34),base,smoothstep(.03,.17,border));
	float r=min(segment(p,vec2(-56.,-110.),vec2(-53.,-139.)),segment(p,vec2(-53.,-139.),vec2(-43.,-162.)));
	r=min(r,segment(p,vec2(-43.,-162.),vec2(-43.,-189.)));r=min(r,segment(p,vec2(-43.,-189.),vec2(-28.,-209.)));
	float g=min(segment(p,vec2(-60.,-110.),vec2(-69.,-140.)),segment(p,vec2(-69.,-140.),vec2(-87.,-158.)));
	g=min(g,segment(p,vec2(-87.,-158.),vec2(-82.,-176.)));g=min(g,segment(p,vec2(-82.,-176.),vec2(-106.,-215.)));
	g=min(g,segment(p,vec2(-106.,-215.),vec2(-91.,-236.)));g=min(g,segment(p,vec2(-91.,-236.),vec2(-65.,-239.)));
	g=min(g,segment(p,vec2(-65.,-239.),vec2(-28.,-209.)));
	base=mix(base,vec3(.67,.19,.12),.78*stripe(r,1.33));base=mix(base,vec3(.08,.36,.30),.77*stripe(g,1.33));
	float terminal=abs(length(p-vec2(-61.,-172.))-13.3);
	base=mix(base,vec3(.75,.53,.19),.85*stripe(terminal,.62));
	ALBEDO=base;ROUGHNESS=.94;
}
