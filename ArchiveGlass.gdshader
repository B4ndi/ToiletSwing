shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment() {
	vec2 p = local.xy - vec2(2.15,-1.7);
	float r = length(p);
	float a = atan(p.y,p.x);
	float branch = abs(sin(3.5*a+0.09*sin(r*4.0)+0.12*r));
	float crack = (1.0-smoothstep(0.009,0.03+fwidth(branch),branch*r))*(1.0-smoothstep(0.4,2.6,r));
	float smear = exp(-2.4*length((local.xy-vec2(-1.6,-2.1))*vec2(0.9,2.7)));
	float fresnel = pow(1.0-abs(dot(normalize(VIEW),normalize(NORMAL))),2.5);
	ALBEDO = mix(vec3(0.38,0.58,0.59),vec3(0.87,0.93,0.91),crack);
	ROUGHNESS = 0.12 + smear*0.35;
	METALLIC = 0.13;
	ALPHA = 0.20 + crack*0.66 + fresnel*0.3 + smear*0.08;
}
