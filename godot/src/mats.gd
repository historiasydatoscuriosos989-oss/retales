class_name Mats
# Materiales por nombre: "tile", "metal#5a6b60" (tenido), "plain#222222:0.4:0.0" (color:rugosidad:metal), "glow#ffcc88:4" (emisivo)
const TEX := ["tile","concrete","plaster","panel","brick","subway","metal","wallpaper","ceiling","fabric","wood","asphalt","ground","bark"]
static var cache := {}

static func m(k: String) -> Material:
	if cache.has(k): return cache[k]
	var a := k.split("#"); var name := a[0]
	var rest := a[1].split(":") if a.size() > 1 else PackedStringArray()
	var s := StandardMaterial3D.new()
	s.vertex_color_use_as_albedo = true
	if rest.size(): s.albedo_color = Color(rest[0])
	if name in TEX:
		s.albedo_texture = load("res://tex/%s_c.png" % name)
		s.normal_enabled = true
		s.normal_texture = load("res://tex/%s_n.png" % name)
		s.normal_scale = 1.0
		s.roughness_texture = load("res://tex/%s_r.png" % name)
		s.roughness = 1.0
		s.metallic_specular = 0.5
		if name == "metal": s.metallic = 0.55
		if name in ["wood", "fabric"]: s.metallic_specular = 0.3
	elif name == "plain":
		s.roughness = float(rest[1]) if rest.size() > 1 else 0.6
		s.metallic = float(rest[2]) if rest.size() > 2 else 0.0
	elif name == "glow":
		s.emission_enabled = true; s.emission = Color(rest[0]); s.emission_energy_multiplier = float(rest[1])
		s.albedo_color = Color(rest[0]) * 0.4
	elif name == "glass":
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color = Color(rest[0], 0.22); s.roughness = 0.05; s.metallic_specular = 0.9
	cache[k] = s
	return s

static func shader(path: String, params := {}) -> ShaderMaterial:
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/%s.gdshader" % path)
	for p in params: s.set_shader_parameter(p, params[p])
	return s

static func cloth() -> ShaderMaterial:
	if not cache.has("_cloth"): cache["_cloth"] = shader("cloth", {"tex": load("res://tex/fabric_c.png")})
	return cache["_cloth"]
