shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
void vertex(){ p=VERTEX; }
void fragment(){
	// Evaporation bands and a branching amber seam are mineral in the
	// physical crust, not extra triangles stuck in the player's catch path.
	float band=.5+.5*cos(8.7*(p.y+.07*p.x-.08*p.z)+.28*sin(p.x*1.52));
	float layer=smoothstep(.73,.98,band)*(1.-smoothstep(.55,.9,p.y));
	float origin=p.x+6.9+.55*p.z+sin(1.2*p.z)*.55;
	float scar=1.-smoothstep(.09,.21+fwidth(origin),abs(origin));
	float split=abs(p.x+10.+p.z*1.09-.38*sin(p.x));
	float split_ink=(1.-smoothstep(.08,.20+fwidth(split),split))*smoothstep(-.2,.3,p.z);
	vec3 mineral=mix(COLOR.rgb,vec3(.89,.72,.52),layer*.40);
	ALBEDO=mix(mineral,vec3(.45,.24,.11),max(scar,split_ink)*.83);
	ROUGHNESS=.84;
}
