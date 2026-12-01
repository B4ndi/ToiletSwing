extends RefCounted

# Shared finishes. The color stays with the architecture, the highlight describes the surface.
const PROFILES := {
	"ceramic": [0.19, 0.06], "grout": [0.94, 0.0], "wet_concrete": [0.33, 0.03],
	"brushed_steel": [0.31, 0.74], "rust": [0.8, 0.32], "painted_metal": [0.41, 0.23],
	"glass": [0.12, 0.12], "frosted_glass": [0.53, 0.09], "rubber": [0.88, 0.0],
	"wet_plastic": [0.23, 0.0], "paper": [0.97, 0.0], "foam": [0.71, 0.0],
	"scale": [0.94, 0.03], "linen": [0.91, 0.0]
}
var cache := {}

func finish(kind: String, color: Color) -> StandardMaterial3D:
	var key := kind + color.to_html()
	if cache.has(key): return cache[key]
	var values: Array = PROFILES[kind]
	var surface := StandardMaterial3D.new()
	surface.albedo_color = color
	surface.roughness = values[0]
	surface.metallic = values[1]
	if kind == "brushed_steel":
		surface.anisotropy_enabled = true
		surface.anisotropy = 0.55
	if kind in ["ceramic", "wet_concrete", "wet_plastic"]:
		surface.clearcoat_enabled = true
		surface.clearcoat = 0.35
		surface.clearcoat_roughness = 0.22
	if kind in ["glass", "frosted_glass"]:
		surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		surface.cull_mode = BaseMaterial3D.CULL_DISABLED
		surface.albedo_color.a = 0.21 if kind == "glass" else 0.66
	cache[key] = surface
	return surface
