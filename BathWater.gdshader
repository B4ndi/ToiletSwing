shader_type spatial;
render_mode cull_disabled;

uniform vec4 deep_color : source_color = vec4(0.035, 0.25, 0.30, 1.0);
uniform vec4 bright_color : source_color = vec4(0.18, 0.64, 0.58, 1.0);
uniform vec4 foam_color : source_color = vec4(0.68, 0.95, 0.83, 1.0);
uniform float water_scale : hint_range(0.2, 3.0) = 1.0;
uniform float flow_rate : hint_range(0.25, 3.0) = 0.85;
uniform float surface_opacity : hint_range(0.60, 1.0) = 0.92;
uniform float foam_strength : hint_range(0.0, 1.0) = 0.30;
varying vec2 water_world;

void vertex() {
	water_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = water_world * water_scale;
	float t = TIME * flow_rate;
	float a = dot(p, vec2(0.57, 0.28)) + t * 1.31;
	float b = dot(p, vec2(-0.41, 0.48)) - t * 0.95;
	float c = dot(p, vec2(0.16, 0.36)) + t * 0.67;
	a += 0.48 * sin(c*0.57 + 0.17*b);
	b += 0.31 * sin(c*0.63 + 0.16*a);
	float crest = 0.48 * sin(a + 0.4*sin(c)) + 0.31*sin(b) + 0.21*cos(c);
	// A coarse travelling pattern survives the distant phone view; fade the
	// fine glints with pixel footprint rather than letting the pool shimmer.
	float aa = max(fwidth(a) + fwidth(b), 0.02);
	float small = 1.0 - smoothstep(0.24, 1.10, aa);
	float filaments_a = abs(sin(a*1.34 + 0.86 * cos(c*1.51)));
	float broken_crest = smoothstep(0.16,0.72, sin(b*0.72 + 0.9*sin(c*0.63)));
	float ribbon = (1.0-smoothstep(0.04,0.16+aa,filaments_a)) * broken_crest * small;
	vec3 eye_normal = normalize((VIEW_MATRIX * vec4(normalize(vec3(
		-0.049*cos(a) + 0.031*cos(b), 1.0, -0.023*cos(a) - 0.058*cos(b))), 0.0)).xyz);
	float fresnel = pow(1.0 - clamp(abs(dot(eye_normal, normalize(VIEW))), 0.0, 1.0), 2.6);
	float face = smoothstep(-0.72,0.72,crest);
	vec3 body_color = mix(deep_color.rgb, bright_color.rgb, 0.22 + 0.32*face);
	float bright_crests = smoothstep(0.60,0.94,crest) * foam_strength;
	ALBEDO = clamp(mix(body_color, foam_color.rgb, ribbon*0.049 + bright_crests*0.52 + fresnel*0.15), 0.0, 1.0);
	NORMAL = FRONT_FACING ? eye_normal : -eye_normal;
	ROUGHNESS = 0.29 + 0.25*fresnel;
	SPECULAR = 0.28;
	ALPHA = min(1.0,surface_opacity + 0.08*fresnel);
}
