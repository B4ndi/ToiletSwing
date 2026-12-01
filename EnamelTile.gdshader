shader_type spatial;
uniform vec4 enamel : source_color = vec4(0.74,0.78,0.73,1);
uniform vec2 module = vec2(0.6,0.35);
varying vec3 world;
varying vec3 face;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = abs(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec2 plane = face.y > 0.65 ? world.xz : (face.x > face.z ? world.zy : world.xy);
	vec2 uv = plane/module;
	uv.x += 0.5 * mod(floor(uv.y), 2.0);
	vec2 cell = floor(uv);
	vec2 bevel = min(fract(uv), 1.0-fract(uv));
	vec2 aa = fwidth(uv);
	vec2 joint = smoothstep(vec2(0.007), vec2(0.023)+aa, bevel);
	float glaze = mix(1.0, min(joint.x,joint.y), 1.0-smoothstep(0.09,0.38,max(aa.x,aa.y)));
	float batch = fract(sin(dot(cell,vec2(12.9898,78.233)))*4375.42);
	ALBEDO = enamel.rgb * mix(0.62, 0.94+0.07*batch, glaze);
	ROUGHNESS = mix(0.9, 0.22+0.06*batch, glaze);
	SPECULAR = 0.56;
}
