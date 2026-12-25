class_name Geo
# Modelador por codigo: acumula piezas biseladas por material y devuelve una sola malla.
var parts := {}
var uvs := 0.5
var tint := Color.WHITE
var tf := Transform3D()
static var seed_i := 0

func _p(mat: String) -> Dictionary:
	if not parts.has(mat): parts[mat] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
	return parts[mat]

static func X(p := Vector3.ZERO, r := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(r * PI / 180.0), p)

func box(mat: String, size: Vector3, p := Vector3.ZERO, r := Vector3.ZERO, bev := 0.012, uvk := 0.0) -> Geo:
	var t := tf * X(p, r); var h := size * 0.5; var b: float = min(bev, min(h.x, min(h.y, h.z)) * 0.49)
	var d := _p(mat); var base: int = d.v.size(); var k := uvk if uvk > 0.0 else uvs
	seed_i += 1; var off := Vector2(fmod(seed_i * 0.377, 1.0), fmod(seed_i * 0.619, 1.0))
	for c in 8:
		var s := Vector3(1 if c & 1 else -1, 1 if c & 2 else -1, 1 if c & 4 else -1)
		for a in 3:
			var q := (h - Vector3(b, b, b)) * s; q[a] = h[a] * s[a]
			var n := Vector3.ZERO; n[a] = s[a]
			d.v.append(t * q); d.n.append((t.basis * n).normalized()); d.c.append(tint)
			var uv := Vector2(q.z, -q.y) if a == 0 else (Vector2(q.x, q.z) if a == 1 else Vector2(q.x, -q.y))
			d.u.append(uv * k + off)
	for a in 3:
		var b1: int = 1 << ((a + 1) % 3); var b2: int = 1 << ((a + 2) % 3)
		for s in 2:
			var c0: int = (1 << a) * s
			_quad(d, base + c0 * 3 + a, base + (c0 | b1) * 3 + a, base + (c0 | b1 | b2) * 3 + a, base + (c0 | b2) * 3 + a, s == 1)
		for s1 in 2: for s2 in 2:   # biseles
			var e := b1 * s1 + b2 * s2; var A := (a + 1) % 3; var B := (a + 2) % 3; var o: int = 1 << a
			_quad(d, base + e * 3 + A, base + (e | o) * 3 + A, base + (e | o) * 3 + B, base + e * 3 + B, (s1 ^ s2) == 1)
	for c in 8:
		var par: bool = ((c & 1) + ((c >> 1) & 1) + ((c >> 2) & 1)) % 2 == 1
		_tri(d, base + c * 3, base + c * 3 + 1, base + c * 3 + 2, par)
	return self

func _tri(d: Dictionary, a: int, b: int, c: int, flip: bool) -> void:
	if flip: d.i.append_array([a, c, b])
	else: d.i.append_array([a, b, c])
func _quad(d: Dictionary, a: int, b: int, c: int, e: int, flip: bool) -> void:
	_tri(d, a, b, c, flip); _tri(d, a, c, e, flip)

func lathe(mat: String, prof: Array, p := Vector3.ZERO, r := Vector3.ZERO, seg := 16, uvk := 1.0) -> Geo:
	# prof: puntos (radio, altura) de abajo arriba; se duplican vertices para aristas vivas
	var t := tf * X(p, r); var d := _p(mat)
	for j in prof.size() - 1:
		var a: Vector2 = prof[j]; var b: Vector2 = prof[j + 1]; var base: int = d.v.size(); var sl := Vector2(b.y - a.y, a.x - b.x).normalized()
		for i in seg + 1:
			var g := TAU * i / seg; var cs := cos(g); var sn := sin(g)
			for q in [a, b]:
				d.v.append(t * Vector3(q.x * cs, q.y, q.x * sn)); d.n.append((t.basis * Vector3(cs * sl.x, sl.y, sn * sl.x)).normalized()); d.c.append(tint)
				d.u.append(Vector2(float(i) / seg * max(1.0, round(TAU * max(a.x, b.x) * uvk)), -q.y * uvk) if absf(sl.x) > 0.3 else Vector2(q.x * cs, q.x * sn) * uvk)
		for i in seg: _quad(d, base + i * 2, base + i * 2 + 2, base + i * 2 + 3, base + i * 2 + 1, false)
	return self

func cyl(mat: String, r1: float, r2: float, h: float, p := Vector3.ZERO, r := Vector3.ZERO, seg := 14) -> Geo:
	var b: float = min(0.01, h * 0.2)
	return lathe(mat, [Vector2(0, -h/2), Vector2(r1 - b, -h/2), Vector2(r1, -h/2 + b), Vector2(r2, h/2 - b), Vector2(max(r2 - b, 0.0), h/2), Vector2(0, h/2)], p, r, seg)

func ball(mat: String, r: float, p := Vector3.ZERO, sc := Vector3.ONE, seg := 14) -> Geo:
	var pr := []; var n := int(seg * 0.6)
	for i in n + 1: var a := -PI/2 + PI * i / n; pr.append(Vector2(cos(a) * r, sin(a) * r))
	var old := tf; tf = tf * Transform3D(Basis.from_scale(sc), p); lathe(mat, pr, Vector3.ZERO, Vector3.ZERO, seg); tf = old
	return self

func ring(mat: String, R: float, r: float, p := Vector3.ZERO, rot := Vector3.ZERO, seg := 24, sides := 8) -> Geo:
	var t := tf * X(p, rot); var d := _p(mat); var base: int = d.v.size()
	for i in seg + 1: for j in sides + 1:
		var a := TAU * i / seg; var b := TAU * j / sides; var o := Vector3(cos(a), 0, sin(a)); var n := o * cos(b) + Vector3.UP * sin(b)
		d.v.append(t * (o * R + n * r)); d.n.append((t.basis * n).normalized()); d.c.append(tint); d.u.append(Vector2(float(i) / seg * 6, float(j) / sides))
	for i in seg: for j in sides: var q := base + i * (sides + 1) + j; _quad(d, q, q + sides + 1, q + sides + 2, q + 1, false)
	return self

func pipe(mat: String, a: Vector3, b: Vector3, r: float, seg := 10) -> Geo:
	var dir := b - a; var L := dir.length(); var y := dir / L; var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
	var old := tf; tf = tf * Transform3D(Basis(x, y, x.cross(y)), a); lathe(mat, [Vector2(r, 0), Vector2(r, L)], Vector3.ZERO, Vector3.ZERO, seg, 1.0); tf = old
	return self

func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, e: Vector3, uv: Array, col: Array, n: Vector3) -> Geo:
	var d := _p(mat); var i: int = d.v.size()
	d.v.append_array([a, b, c, e]); d.u.append_array(uv); d.c.append_array(col); d.n.append_array([n, n, n, n])
	d.i.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	return self

func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	for k in parts:
		var d: Dictionary = parts[k]; var ar := []; ar.resize(Mesh.ARRAY_MAX)
		# orienta cada triangulo segun su normal (Godot: frente en sentido horario)
		var ix: PackedInt32Array = d.i; var v: PackedVector3Array = d.v; var n: PackedVector3Array = d.n
		for t in range(0, ix.size(), 3):
			var a := ix[t]; var b := ix[t + 1]; var c := ix[t + 2]
			if (v[b] - v[a]).cross(v[c] - v[a]).dot(n[a] + n[b] + n[c]) > 0.0: ix[t + 1] = c; ix[t + 2] = b
		ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = n; ar[Mesh.ARRAY_TEX_UV] = d.u; ar[Mesh.ARRAY_COLOR] = d.c; ar[Mesh.ARRAY_INDEX] = ix
		if k.begins_with("plain") or k.begins_with("glow") or k.begins_with("glass"): m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		else:
			var st := SurfaceTool.new(); st.create_from_arrays(ar); st.generate_tangents(); st.commit(m)
		m.surface_set_material(m.get_surface_count() - 1, Mats.m(k))
	return m

func node() -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = mesh(); return i

# ---------- mallas esculpidas (.bin) ----------
static var bins := {}
static func load_bin(name: String) -> ArrayMesh:
	if bins.has(name): return bins[name]
	var b := FileAccess.get_file_as_bytes("res://mesh/%s.bin" % name); var nv := b.decode_s32(0); var ni := b.decode_s32(4); var sk := b.decode_s32(8); var o := 12
	var ar := []; ar.resize(Mesh.ARRAY_MAX)
	var pf := b.slice(o, o + nv * 12).to_float32_array(); o += nv * 12
	var nf := b.slice(o, o + nv * 12).to_float32_array(); o += nv * 12
	var v := PackedVector3Array(); var n := PackedVector3Array(); v.resize(nv); n.resize(nv)
	for i in nv: v[i] = Vector3(pf[i*3], pf[i*3+1], pf[i*3+2]); n[i] = Vector3(nf[i*3], nf[i*3+1], nf[i*3+2])
	ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = n
	ar[Mesh.ARRAY_COLOR] = b.slice(o, o + nv * 16).to_color_array(); o += nv * 16
	ar[Mesh.ARRAY_INDEX] = b.slice(o, o + ni * 4).to_int32_array(); o += ni * 4
	if sk: ar[Mesh.ARRAY_BONES] = b.slice(o, o + nv * 16).to_int32_array(); o += nv * 16; ar[Mesh.ARRAY_WEIGHTS] = b.slice(o, o + nv * 16).to_float32_array()
	ar[Mesh.ARRAY_CUSTOM0] = pf; ar[Mesh.ARRAY_CUSTOM1] = nf
	var fl := (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, fl); m.surface_set_material(0, Mats.cloth())
	bins[name] = m
	return m
static func bin_node(name: String) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = load_bin(name); return i
