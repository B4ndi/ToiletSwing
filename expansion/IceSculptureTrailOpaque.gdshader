shader_type spatial;
render_mode cull_disabled;
varying vec3 f_position;
void vertex(){
	f_position=VERTEX;
}
void fragment(){
	// Thick carved ice: opaque silhouette, milky seams, matte on broad faces.
	float slope=abs(normalize(NORMAL).y);
	float edge=pow(1.0-max(0.,dot(normalize(NORMAL),normalize(VIEW))),2.4);
	float layers=abs(sin(.37*f_position.y+.12*f_position.z+.37*sin(.17*f_position.x)));
	float polish=smoothstep(.978,.998,layers)*.15;
	ALBEDO=mix(COLOR.rgb,vec3(.69,.82,.90), edge*.40+polish+slope*.045);
	EMISSION=ALBEDO*edge*.10;
	ROUGHNESS=.43;
	SPECULAR=.51;
}
