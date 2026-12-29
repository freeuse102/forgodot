class_name TextureFactory
extends RefCounted

## Caches PBR StandardMaterial3D instances built from generated seamless PNG textures.

static var _cache: Dictionary = {}


static func get_pbr(
	tex_name: String,
	uv_scale: Vector3 = Vector3(1, 1, 1),
	roughness: float = 0.85,
	metallic: float = 0.0,
	tint: Color = Color.WHITE,
	normal_strength: float = 1.15
) -> StandardMaterial3D:
	var key := "%s_%s_%0.2f_%0.2f_%s_%0.2f" % [tex_name, str(uv_scale), roughness, metallic, tint.to_html(), normal_strength]
	if _cache.has(key):
		return _cache[key]

	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = roughness
	mat.metallic = metallic
	mat.uv1_scale = uv_scale
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var albedo_path := "res://assets/textures/%s.png" % tex_name
	if ResourceLoader.exists(albedo_path):
		mat.albedo_texture = load(albedo_path)

	var normal_path := "res://assets/textures/%s_normal.png" % tex_name
	if ResourceLoader.exists(normal_path):
		mat.normal_enabled = true
		mat.normal_texture = load(normal_path)
		mat.normal_scale = normal_strength

	_cache[key] = mat
	return mat


static func get_solid(
	color: Color,
	roughness: float = 0.78,
	metallic: float = 0.0,
	emission: Color = Color.BLACK,
	emission_energy: float = 0.0
) -> StandardMaterial3D:
	var key := "solid_%s_%0.2f_%0.2f_%s_%0.2f" % [color.to_html(), roughness, metallic, emission.to_html(), emission_energy]
	if _cache.has(key):
		return _cache[key]

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	_cache[key] = mat
	return mat
