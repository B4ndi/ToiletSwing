shader_type spatial;
render_mode cull_disabled, unshaded;
uniform vec4 base : source_color = vec4(.51,.62,.58,1.);
uniform vec4 transition : source_color = vec4(.73,.69,.58,1.);
uniform vec4 coping : source_color = vec4(.26,.51,.48,1.);
uniform vec4 light : source_color = vec4(.90,.83,.68,1.);
uniform vec4 dark : source_color = vec4(.25,.31,.34,1.);
varying vec3 skate_pos;
varying vec3 concrete_n;
void vertex() {skate_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; concrete_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
	vec3 p=skate_pos;
	// Paint follows height along the actual curved surface. Crossing a mesh
	// triangle does not zigzag the transition stripe.
	vec3 concrete=mix(base.rgb,transition.rgb,smoothstep(-14.,-2.5,p.y));
	float aa=max(.08,fwidth(p.y));
	float band=smoothstep(-4.4-aa,-4.4+aa,p.y)*(1.-smoothstep(-2.8-aa,-2.8+aa,p.y));
	concrete=mix(concrete,coping.rgb,.74*band);
	float doubleline=smoothstep(-5.18-aa,-5.18+aa,p.y)*(1.-smoothstep(-4.93-aa,-4.93+aa,p.y));
	concrete=mix(concrete,coping.rgb,.60*doubleline);
	float rim=smoothstep(-1.82-aa,-1.82+aa,p.y)*(1.-smoothstep(-.82-aa,-.82+aa,p.y));
	float along=atan(p.z+87.,p.x-85.)*15.;
	float square=smoothstep(-.10,.10,sin(along));
	concrete=mix(concrete,mix(light.rgb,dark.rgb,square),rim*.78);
	float grain=(sin(.17*p.x+.11*p.z)+sin(.24*p.x-.07*p.z))*.011;
	float shade=.77+.23*clamp(dot(normalize(concrete_n),normalize(vec3(-.45,.81,.38))),0.,1.);
	ALBEDO=concrete*(shade+grain);
	ROUGHNESS=.89;
}
