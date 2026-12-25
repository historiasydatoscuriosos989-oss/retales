class_name Mats
# Materiales por nombre: "tile", "metal#5a6b60" (tenido), "plain#222222:0.4:0.0" (color:rugosidad:metal), "glow#ffcc88:4" (emisivo)
const TEX := ["tile","concrete","plaster","panel","brick","subway","metal","wallpaper","ceiling","fabric","wood","asphalt","ground","bark"]
static var cache := {}

static var small := {}   # se conserva entre niveles
static func tx(n: String) -> Texture2D:
	var p := "res://tex/%s.png" % n
	if not Game.lite: return load(p)
	if not small.has(n):
		var im: Image = (load(p) as Texture2D).get_image()
		if im.is_compressed(): im.decompress()
		if im.get_width() > 512: im.resize(im.get_width()/2,im.get_height()/2,Image.INTERPOLATE_BILINEAR)
		im.generate_mipmaps(); small[n] = ImageTexture.create_from_image(im)
	return small[n]
static func m(k: String) -> Material:
	if cache.has(k): return cache[k]
	var a := k.split("#"); var name := a[0]
	var rest := a[1].split(":") if a.size() > 1 else PackedStringArray()
	var s := StandardMaterial3D.new()
	s.vertex_color_use_as_albedo = true
	if rest.size(): s.albedo_color = Color(rest[0])
	if name in TEX:
		s.albedo_texture = tx("%s_c" % name)
		s.normal_enabled = true
		s.normal_texture = tx("%s_n" % name)
		s.normal_scale = 1.0
		if Game.lite: s.roughness = .8
		else: s.roughness_texture = load("res://tex/%s_r.png" % name); s.roughness = 1.0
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
	if not cache.has("_cloth"): cache["_cloth"] = shader("cloth", {"tex": tx("fabric_c")})
	return cache["_cloth"]
