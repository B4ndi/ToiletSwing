extends RefCounted
## Art profile for an actual liquid surface; no collision or wave displacement.
static func surface(course: String) -> ShaderMaterial:
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://BathWater.gdshader")
	match course:
		"level2":
			tint(shader,"#145060","#328e99","#b6d8ca",0.88,1.04,0.91,0.24)
		"level4":
			tint(shader,"#21455f","#3d829b","#c3e5e5",0.46,0.79,0.98,0.33)
		"sewer":
			tint(shader,"#27574f","#5b9180","#b4ceb0",1.38,1.38,0.95,0.40)
		_:
			tint(shader,"#206270","#5bb4ad","#a5e7d3",1.17,0.79,0.90,0.24)
	return shader

static func tint(shader: ShaderMaterial, deep: String, bright: String, foam: String, scale: float, rate: float, opacity: float, strength: float):
	shader.set_shader_parameter("deep_color",Color(deep))
	shader.set_shader_parameter("bright_color",Color(bright))
	shader.set_shader_parameter("foam_color",Color(foam))
	shader.set_shader_parameter("water_scale",scale)
	shader.set_shader_parameter("flow_rate",rate)
	shader.set_shader_parameter("surface_opacity",opacity)
	shader.set_shader_parameter("foam_strength",strength)
