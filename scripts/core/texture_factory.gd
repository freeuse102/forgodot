class_name TextureFactory
extends RefCounted

## Caches PBR StandardMaterial3D instances preferring scanned CC0 Poly Haven 1k textures
## (diffuse + normal_gl + roughness) and falling back cleanly to generated seamless PNGs.

static var _cache: Dictionary = {}

const PH_MAP := {
	"wood_floor_dark": "ph_wood_floor",
	"wood_floor_warm": "ph_wood_floor",
	"wood_wall_old": "ph_wood_dark",
	"wood_door": "ph_wood_dark",
	"wallpaper_dining": "ph_plaster_damaged",
	"wallpaper_guest": "ph_plaster_blue",
	"wallpaper_master": "ph_plaster_damaged",
	"wallpaper_kitchen": "ph_plaster_damaged",
	"stone_basement": "ph_stone_wall",
	"concrete_floor": "ph_concrete",
	"carpet_royal": "ph_carpet",
	"yard_ground": "ph_yard_mud",
	"rusted_metal": "ph_metal_rust",
	"plaster_old": "ph_plaster_damaged",
}


static func get_pbr(
	tex_name: String,
	uv_scale: Vector3 = Vector3(1, 1, 1),
	roughness: float = 0.85,
	metallic: float = 0.0,
	tint: Color = Color.WHITE,
	normal_strength: float = 1.25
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

	var loaded_ph := false
	if PH_MAP.has(tex_name):
		var ph_id: String = PH_MAP[tex_name]
		var diff_path := "res://assets/textures/ph/%s_diff.jpg" % ph_id
		if ResourceLoader.exists(diff_path):
			mat.albedo_texture = load(diff_path)
			loaded_ph = true
			var nor_path := "res://assets/textures/ph/%s_nor.jpg" % ph_id
			if ResourceLoader.exists(nor_path):
				mat.normal_enabled = true
				mat.normal_texture = load(nor_path)
				mat.normal_scale = normal_strength
			var rough_path := "res://assets/textures/ph/%s_rough.jpg" % ph_id
			if ResourceLoader.exists(rough_path):
				mat.roughness_texture = load(rough_path)
				mat.roughness = 1.0

	if not loaded_ph:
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
