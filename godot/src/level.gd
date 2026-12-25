class_name Level extends Node3D
# Construye el nivel a partir del mapa y lleva su logica: objetos, puertas, luces, sustos y objetivos.
signal finished
signal died
const S := 2.0
const SOLID := "TKBLPRMVWQGJEUZOSA"
const MODEL := {"T":"table","K":"shelf","B":"crates","L":"locker","P":"pillar","R":"barrel","M":"machine","V":"conveyor","W":"cot","Q":"sofa","G":"plant","E":"vending","U":"sink","Z":"toilet","O":"carousel"}
var idx := 0
var D: Dictionary
var W := 0
var Hh := 0
var grid: Array = []
var astar := AStarGrid2D.new()
var player: Player
var retales: Creature
var hud: Hud
var things: Array = []        # objetos con los que se interactua
var lamps: Array = []
var dolls: Array = []
var uvmarks: Array = []
var ways: Array = []
var doors := {}
var flags := {}
var count := {}
var start := Vector3.ZERO
var check := Vector3.ZERO
var check_yaw := 0.0
var power := true
var water: MeshInstance3D
var env: Environment
var time := 0.0
var shadow_t := 0.0
var timer := -1.0
var events := []
var furnaces: Array = []
var statue: Creature
var carousel: Node3D
var body: StaticBody3D
var ending := false
var rng := RandomNumberGenerator.new()
var ghost_t := 0.0
var scare_t := 26.0

func C(x: int, z: int) -> String: return grid[z][x] if z >= 0 and z < Hh and x >= 0 and x < W else " "
func open(x: int, z: int) -> bool: return not (C(x,z) in ["#"," ","A"])
func P(x: float, z: float, y := 0.0) -> Vector3: return Vector3(x*S+S/2, y, z*S+S/2)
func cell(p: Vector3) -> Vector2i: return Vector2i(floori(p.x/S), floori(p.z/S))

func setup(i: int, h: Hud) -> void:
	idx = i; hud = h; D = Levels.L[i]; rng.seed = 40+i
	grid = D.map.duplicate(); W = grid[0].length(); Hh = grid.size(); power = i != 0
	body = StaticBody3D.new(); add_child(body)
	environment(); shell(); astar.region = Rect2i(0,0,W,Hh); astar.cell_size = Vector2(S,S); astar.offset = Vector2(S/2,S/2); astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; astar.update()
	for z in Hh: for x in W: entity(x, z, C(x,z))
	for e in D.get("extra", []): thing(e[0], e[1], e[2])
	details(); dust()
	player = Player.new(); player.lvl = self; player.hud = hud; add_child(player); player.global_position = start; check = start
	player.step_kind = D.step
	if i in [1,3,4]:
		retales = Creature.new(); retales.lvl = self; add_child(retales); retales.visible = false; retales.caught.connect(on_caught); retales.position = far_way(start)
		if i == 3: retales.chase_v = 4.0; retales.patrol_v = 1.4
		if i == 4: retales.chase_v = 3.9
	refresh_solid()
	if Game.lite: lighten()
	Sfx.ambience(D.amb, -7.0, "rain_roof" if D.rain else ("fire" if i == 4 else ""), -13.0)

func lighten() -> void:   # en el movil no se dibuja lo que queda lejos, a oscuras
	for m in find_children("*","MeshInstance3D",true,false):
		if retales and retales.is_ancestor_of(m) or statue and statue.is_ancestor_of(m) or player.is_ancestor_of(m) or m == water or not m.mesh: continue
		var s: float = m.mesh.get_aabb().size.length(); m.visibility_range_end = 40.0 if s > 6.0 else (20.0 if s > 1.6 else 13.0)
	for l in find_children("*","OmniLight3D",true,false): if l.omni_range < 1.5 and not (retales and retales.is_ancestor_of(l)) and not player.is_ancestor_of(l): l.visible = false
func environment() -> void:
	env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.42,.47,.56) if idx != 4 else Color(.6,.42,.34); env.ambient_light_energy = .20 if Game.fancy() else .34
	env.tonemap_mode = Environment.TONE_MAPPER_AGX if Game.fancy() else Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 1.5 if Game.fancy() else 1.25
	env.glow_enabled = Game.quality > 0; env.glow_intensity = .7; env.glow_bloom = .04; env.glow_hdr_threshold = 1.0
	env.fog_enabled = true; env.fog_light_color = D.fog; env.fog_light_energy = .35; env.fog_density = .022
	env.ssao_enabled = Game.quality > 0; env.ssao_radius = 1.1; env.ssao_intensity = 2.6
	if Game.fancy():
		env.ssr_enabled = Game.quality > 1; env.ssr_max_steps = 48; env.ssil_enabled = Game.quality > 1; env.volumetric_fog_enabled = Game.quality > 0; env.volumetric_fog_density = .013; env.volumetric_fog_albedo = Color(.8,.78,.74); env.volumetric_fog_length = 34; env.volumetric_fog_ambient_inject = .15; env.fog_density = .008
	var w := WorldEnvironment.new(); w.environment = env; add_child(w)

# ---------- arquitectura ----------
func ao(x: float, z: float) -> float:   # sombra de contacto precalculada junto a los muros
	var best := 9.0; var cx := floori(x/S); var cz := floori(z/S)
	for dz in range(-1,2): for dx in range(-1,2):
		if not open(cx+dx, cz+dz): var qx := clampf(x, (cx+dx)*S, (cx+dx+1)*S); var qz := clampf(z, (cz+dz)*S, (cz+dz+1)*S); best = minf(best, Vector2(x-qx, z-qz).length())
	return lerpf(.38, 1.0, smoothstep(-.1, 1.1, best))*macro(x, z)
var fnl := FastNoiseLite.new()
func macro(x: float, z: float) -> float: return 1.0+.30*fnl.get_noise_2d(x*7.0, z*7.0)-.05   # rompe la repeticion de la textura
func shell() -> void:
	var H: float = D.h; var K := 5; var ys: Array = [0.0,.35,1.15,H-.55,H]
	for kz in range(0, Hh, K): for kx in range(0, W, K):
		var g := Geo.new(); var any := false
		for z in range(kz, mini(kz+K,Hh)): for x in range(kx, mini(kx+K,W)):
			if not open(x,z): continue
			any = true; var o := Vector3(x*S,0,z*S); var sub := [0.0,.35,1.65,2.0]
			for a in 3: for b in 3:
				var x0: float = o.x+sub[a]; var x1: float = o.x+sub[a+1]; var z0: float = o.z+sub[b]; var z1: float = o.z+sub[b+1]
				var c := []; var u := []
				for q in [Vector2(x0,z0),Vector2(x1,z0),Vector2(x1,z1),Vector2(x0,z1)]: var v := ao(q.x,q.y); c.append(Color(v,v,v)); u.append(q*(.27 if D.floor.begins_with("concrete") else .5))
				g.quad(D.floor, Vector3(x0,0,z0),Vector3(x1,0,z0),Vector3(x1,0,z1),Vector3(x0,0,z1), u, c, Vector3.UP); g.quad(D.ceil, Vector3(x0,H,z0),Vector3(x1,H,z0),Vector3(x1,H,z1),Vector3(x0,H,z1), u, c, Vector3.DOWN)
			for d in [[1,0],[-1,0],[0,1],[0,-1]]:
				if open(x+d[0], z+d[1]): continue
				var n := Vector3(-d[0],0,-d[1]); var t := Vector3(-n.z,0,n.x); var m := o+Vector3(1,0,1)-n*1.0
				var el := 1.0 if not open(x+int(-t.x), z+int(-t.z)) else 0.0; var er := 1.0 if not open(x+int(t.x), z+int(t.z)) else 0.0
				for a in 3: for b in 4:
					var s0: float = sub[a]-1.0; var s1: float = sub[a+1]-1.0; var y0: float = ys[b]; var y1: float = ys[b+1]; var c := []; var u := []; var pt := []
					for q in [Vector2(s0,y0),Vector2(s1,y0),Vector2(s1,y1),Vector2(s0,y1)]:
						var v := lerpf(.42,1.0,smoothstep(0,.9,q.y))*lerpf(.55,1.0,smoothstep(0,.9,H-q.y))*lerpf(1.0-.5*el,1.0,smoothstep(0,.7,q.x+1.0))*lerpf(1.0-.5*er,1.0,smoothstep(0,.7,1.0-q.x))
						var w: Vector3 = m+t*q.x+Vector3(0,q.y,0); v *= macro(w.x+w.y*1.7, w.z-w.y); pt.append(w); c.append(Color(v,v,v)); u.append(Vector2(w.dot(t)*.5,-q.y*.5))
					g.quad(D.low if D.low != "" and b < 2 else D.wall, pt[0],pt[1],pt[2],pt[3], u, c, n)
				var yaw := rad_to_deg(atan2(n.x,n.z)); var trim := "wood#6a5a4a" if D.low != "" else "concrete#77716a"
				g.box(trim, Vector3(2.0,.16,.04), m+n*.02+Vector3(0,.08,0), Vector3(0,yaw,0), .008)
				if D.low != "": g.box(trim, Vector3(2.0,.07,.05), m+n*.025+Vector3(0,1.17,0), Vector3(0,yaw,0), .015); g.box(trim, Vector3(2.0,.12,.1), m+n*.05+Vector3(0,H-.06,0), Vector3(0,yaw,0), .02)
				elif idx != 3 and (x+z) % 2 == 0: g.box("metal#5a4e44", Vector3(.16,H,.12), m+n*.06+Vector3(0,H/2,0), Vector3(0,yaw,0), .01)
				if idx in [1,3,4]:   # tuberias a lo largo de los muros
					for k in 2: g.pipe("metal#8a6a50" if k else "metal#66747a", m+n*(.16+k*.02)-t+Vector3(0,H-.45-k*.24,0), m+n*(.16+k*.02)+t+Vector3(0,H-.45-k*.24,0), .07-k*.02, 10)
					if (x*3+z) % 3 == 0: g.box(Props.DK, Vector3(.06,.5,.24), m+n*.12+Vector3(0,H-.56,0), Vector3(0,yaw,0))
			if D.lamp == "pendant" and x % 4 == 0: g.box("metal#5a4e44", Vector3(.2,.34,2.0), P(x,z,H-.18), Vector3.ZERO, .01)
		if any: add_child(g.node())
	# colisiones: tramos horizontales de muro + suelo
	for z in Hh:
		var x := 0
		while x < W:
			if C(x,z) in ["#"," ","A"]:
				var x0 := x
				while x < W and C(x,z) in ["#"," ","A"]: x += 1
				coll(Vector3((x-x0)*S, 8, S), Vector3((x0+x)*S/2, 4, z*S+S/2))
			else: x += 1
	coll(Vector3(W*S,1,Hh*S), Vector3(W*S/2,-.5,Hh*S/2))
	var pr := ReflectionProbe.new(); pr.size = Vector3(W*S,H+2,Hh*S); pr.position = Vector3(W*S/2,H*.5,Hh*S/2); pr.interior = true; pr.box_projection = false; pr.intensity = .6; pr.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; pr.max_distance = 40
	if Game.quality > 0: add_child(pr); pr.origin_offset = P(cell_free().x, cell_free().y, 1.6)-pr.position
	if D.has("water"):
		water = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(W*S,Hh*S); water.mesh = pm; water.position = Vector3(W*S/2,D.water,Hh*S/2); water.material_override = Mats.shader("water", {"noise_tex": load("res://tex/noise.png")}); water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(water)
func cell_free() -> Vector2i:
	var c := Vector2i(W/2,Hh/2)
	for r in 8: for z in range(-r,r+1): for x in range(-r,r+1):
		if C(c.x+x,c.y+z) in [".","l","b"]: return c+Vector2i(x,z)
	return c
func coll(sz: Vector3, p: Vector3, parent: Node = null) -> CollisionShape3D:
	var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = sz; c.shape = b; c.position = p; (parent if parent else body).add_child(c); return c
func mesh_at(k: String, p: Vector3, yaw := 0.0, parent: Node = null) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = Props.get_mesh(k); m.position = p; m.rotation.y = yaw; (parent if parent else self).add_child(m); return m
func wall_dir(x: int, z: int) -> Vector3:   # normal del muro mas cercano (apunta hacia dentro)
	for d in [[0,-1],[-1,0],[1,0],[0,1]]:
		if not open(x+d[0],z+d[1]): return Vector3(-d[0],0,-d[1])
	return Vector3.ZERO
func yaw_of(n: Vector3) -> float: return atan2(n.x,n.z)

# ---------- objetos ----------
func entity(x: int, z: int, c: String) -> void:
	var e: Dictionary = D.e
	if e.has(c) and not e[c].is_empty(): thing(x,z,e[c]); return
	if c == "." or c == "#" or c == " ": return
	var p := P(x,z); var n := wall_dir(x,z); var yaw := yaw_of(n) if n != Vector3.ZERO else rng.randi()%4*PI/2
	match c:
		"s": start = p; check_yaw = -PI/2 if idx == 2 else 0.0
		"w": ways.append(p)
		"l","b","o": lamp(x,z,c)
		"D": door(x,z,{})
		"k": things.append({"t":"battery","p":p+Vector3(.3,.02,.2),"node":mesh_at("battery", p+Vector3(.3,.01,.2)),"l":"Coger pilas"})
		"p": mesh_at("papers", p, rng.randf()*6)
		"r": mesh_at("rubble", p, rng.randf()*6)
		"H":
			var q := p+Vector3(rng.randf_range(-.3,.3),2.35,0); mesh_at("hang", q); var m := Geo.bin_node("plush%d" % (rng.randi()%3)); m.position = q-Vector3(0,.62,0); m.scale = Vector3.ONE*1.35; add_child(m)
		"d": doll(p)
		"J":
			for i in 9: var m := Geo.bin_node("plush%d" % (rng.randi()%3)); var a := i*2.4; var r := .08+.075*i; m.position = p+Vector3(cos(a)*r, .02+(.34 if i < 3 else 0.0), sin(a)*r); m.rotation = Vector3(rng.randf_range(-.5,.3),rng.randf()*6,rng.randf_range(-.6,.6)); m.scale = Vector3.ONE*rng.randf_range(1.0,1.7); add_child(m)
			coll(Vector3(1.2,1,1.2), p+Vector3(0,.5,0))
		"A":
			var dn := Vector3(0,0,1) if z == 0 else Vector3(-1,0,0); var f := mesh_at("furnace", p+dn*1.02, yaw_of(dn))
			var li := OmniLight3D.new(); li.light_color = Color(1,.36,.1); li.light_energy = 2.2; li.omni_range = 9; li.position = p+dn*2.0+Vector3(0,1.1,0); add_child(li)
			furnaces.append({"node":f,"p":p+dn*2.2,"n":dn,"light":li,"used":false,"on":0.0,"fx":flame(p+dn*1.2+Vector3(0,.8,0),dn)})
		_:
			if MODEL.has(c):
				if c == "V": yaw = 0.0
				if c == "P" or c == "O": yaw = 0
				var back: float = {"K":.68,"L":.66,"U":.7,"Z":.62,"E":.58,"Q":.52,"T":.0 if idx != 0 else .0}.get(c,0.0)
				if c == "T" and idx == 0 and rng.randf() < .7:
					mesh_at("desk", p, yaw); mesh_at("chair", p+Basis(Vector3.UP,yaw)*Vector3(.2,0,.75), yaw+PI+rng.randf_range(-.6,.6))
				else:
					var m := mesh_at(MODEL[c], p-n*back, yaw)
					if c == "O": carousel = m
					if c == "T" and idx == 2: mesh_at("chair", p+Vector3(.4,0,.72), PI+rng.randf_range(-.5,.5)); mesh_at("chair", p+Vector3(-.5,0,-.7), rng.randf_range(-.5,.5))
				var sz: Vector3 = {"T":Vector3(1.75,.8,.95),"K":Vector3(1.8,2,.6),"P":Vector3(.8,7,.8),"W":Vector3(1,.8,1.9),"Q":Vector3(1.9,.9,.85),"G":Vector3(.6,1,.6),"E":Vector3(1,2,.8),"V":Vector3(2,1,1.1),"O":Vector3(3,3,3),"U":Vector3(.6,1,.5),"L":Vector3(1.25,2.1,.65)}.get(c, Vector3(1.6,1.6,1.4))
				var q := coll(sz, p-n*back+Vector3(0,sz.y/2,0)); q.rotation.y = yaw
				if c == "L": things.append({"t":"locker","p":p-n*.4+Vector3(0,1.2,0),"in":p-n*.24,"out":p+n*1.1,"yaw":yaw,"l":"Esconderte"})

func lamp(x: int, z: int, c: String) -> void:
	var H: float = D.h; var p := P(x,z,H); var L := {"p":p,"kind":c,"seed":rng.randf()*100,"on":true,"lv":1.0,"broken":false}; var gm := StandardMaterial3D.new(); gm.emission_enabled = true; gm.emission = D.light; gm.albedo_color = Color(.5,.48,.42); L.mat = gm
	var bulb := MeshInstance3D.new(); bulb.material_override = gm; bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var li: Light3D; var e := 1.0
	if D.lamp == "tube":
		mesh_at("tubelamp", p); var cm := CylinderMesh.new(); cm.top_radius = .02; cm.bottom_radius = .02; cm.height = 1.18; bulb.mesh = cm; bulb.rotation.z = PI/2; bulb.position = p-Vector3(0,.1,0); li = OmniLight3D.new(); li.omni_range = 8.5; li.omni_attenuation = 1.25; li.position = p-Vector3(0,.35,0); e = 2.0
	elif D.lamp == "bulb":
		var sm := SphereMesh.new(); sm.radius = .055; sm.height = .13; bulb.mesh = sm; bulb.position = p-Vector3(0,.32,0); var g := Geo.new(); g.pipe("plain#111111:0.7", Vector3.ZERO, Vector3(0,-.25,0), .007); g.cyl(Props.DK, .06,.05,.09, Vector3(0,-.25,0))
		for i in 6: var a := TAU*i/6; g.pipe(Props.DK, Vector3(cos(a)*.06,-.24,sin(a)*.06), Vector3(cos(a)*.075,-.42,sin(a)*.075), .003, 5)
		g.ring(Props.DK, .075,.004, Vector3(0,-.42,0)); var m := g.node(); m.position = p; add_child(m); li = OmniLight3D.new(); li.omni_range = 7.5; li.omni_attenuation = 1.3; li.position = p-Vector3(0,.5,0); e = 1.6
	else:
		var y := H-2.4; mesh_at("pendant", Vector3(p.x,y,p.z)); var sm := SphereMesh.new(); sm.radius = .07; sm.height = .15; bulb.mesh = sm; bulb.position = Vector3(p.x,y+.08,p.z); li = SpotLight3D.new(); li.spot_range = 11; li.spot_angle = 62; li.spot_angle_attenuation = .8; li.spot_attenuation = .9; li.position = Vector3(p.x,y-.02,p.z); li.rotation.x = -PI/2; e = 9.0
		var cone := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = .3; cm.bottom_radius = 2.7; cm.height = y; cm.cap_top = false; cm.cap_bottom = false; cm.radial_segments = 28; cone.mesh = cm; cone.position = Vector3(p.x,y/2,p.z); var sh := Mats.shader("cone", {"tint":D.light,"power":.05 if Game.fancy() else .13}); cone.material_override = sh; cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(cone); L.cone = sh
	li.light_color = D.light; li.light_energy = e; li.light_volumetric_fog_energy = 1.4; li.distance_fade_enabled = true; li.distance_fade_begin = 24; li.distance_fade_length = 8; li.shadow_bias = .06; li.shadow_blur = 1.6; li.light_size = .06 if Game.fancy() else 0.0; add_child(bulb); add_child(li); L.li = li; L.e = e; L.bulb = bulb; lamps.append(L)

func dim(m: String) -> String:   # las piezas de la puerta no llevan sombra de contacto: se igualan al muro
	var a := m.split("#"); var rest := a[1].substr(6) if a.size() > 1 else ""; var c := Color(a[1].substr(0,6)) if a.size() > 1 else Color.WHITE
	return a[0]+"#"+(c*Color(.72,.72,.72)).to_html(false)+rest
func door(x: int, z: int, e: Dictionary) -> void:
	var ew := not open(x,z-1) and not open(x,z+1); var p := P(x,z); var yaw := PI/2 if ew else 0.0; var H: float = D.h; var g := Geo.new(); var fr := "wood#5a4a3c" if D.low != "" else "metal#5a4e44"
	for s in [-1,1]: g.box(dim(D.wall), Vector3(.4,H,.26), Vector3(s*.82,H/2,0), Vector3.ZERO, .004); g.box(fr, Vector3(.08,2.32,.34), Vector3(s*.62,1.16,0), Vector3.ZERO, .012)
	g.box(dim(D.wall), Vector3(2,H-2.3,.26), Vector3(0,2.3+(H-2.3)/2,0), Vector3.ZERO, .004); g.box(fr, Vector3(1.32,.09,.34), Vector3(0,2.32,0), Vector3.ZERO, .012)
	var m := g.node(); m.position = p; m.rotation.y = yaw; add_child(m)
	for s in [-1,1]: var q := coll(Vector3(.4,8,.3), p+Basis(Vector3.UP,yaw)*Vector3(s*.82,4,0)); q.rotation.y = yaw
	var hinge := Node3D.new(); hinge.position = p+Basis(Vector3.UP,yaw)*Vector3(-.58,0,0); hinge.rotation.y = yaw; add_child(hinge); mesh_at("metaldoor" if e.get("metal",false) or D.low == "" else "doorleaf", Vector3.ZERO, 0, hinge)
	var ab := AnimatableBody3D.new(); ab.sync_to_physics = false; hinge.add_child(ab); var cs := coll(Vector3(1.16,2.3,.08), Vector3(.58,1.15,0), ab)
	var o := {"t":"door","p":p+Vector3(0,1.2,0),"hinge":hinge,"yaw":yaw,"open":false,"cs":cs,"c":Vector2i(x,z),"l":"Abrir","e":e,"locked":e.has("key") or e.has("code") or e.has("flag") or e.has("never")}
	things.append(o); doors[Vector2i(x,z)] = o

func thing(x: int, z: int, e: Dictionary) -> void:
	var p := P(x,z); var n := wall_dir(x,z); var yaw := yaw_of(n); var w := p-n*.98
	match e.t:
		"item","tape":
			var k: String = "tape" if e.t == "tape" else e.m; var y := 0.0
			if e.t == "tape" and Game.tapes.has(e.id): return
			# se apoyan en un cajon pequeno junto al muro
			var g := Geo.new(); g.box("wood", Vector3(.62,.5,.46), Vector3(0,.25,0), Vector3.ZERO, .012, .9); g.box("wood#8a7a66", Vector3(.68,.05,.52), Vector3(0,.52,0), Vector3.ZERO, .012, .9); g.box("plain#a8862e:0.3:0.8", Vector3(.1,.02,.02), Vector3(0,.34,.24)); var b := g.node(); b.position = p-n*.68; b.rotation.y = yaw; add_child(b); y = .55; var qp := p-n*.66
			var c := coll(Vector3(.68,.56,.52), b.position+Vector3(0,.28,0)); c.rotation.y = yaw
			var node := mesh_at(k, qp+Vector3(0,y,0), yaw+.3); node.scale = Vector3.ONE*1.5
			var gl := OmniLight3D.new(); gl.light_color = Color(1,.8,.5); gl.light_energy = .16; gl.omni_range = 1.1; gl.position = Vector3(0,.3,0); node.add_child(gl)
			things.append({"t":e.t,"p":qp+Vector3(0,y,0),"node":node,"e":e,"l":"Escuchar cinta" if k == "tape" else "Coger " + e.n})
		"fusebox": mesh_at("fusebox", w+n*.1, yaw); things.append({"t":"fusebox","p":w+n*.2+Vector3(0,1.4,0),"l":"Cuadro eléctrico","w":w+n*.1,"yaw":yaw})
		"lever","flever":
			mesh_at("leverbase", w+n*.07, yaw); var a := mesh_at("leverarm", w+n*.14+Vector3(0,1.25,0), yaw); a.rotation.x = -.9; things.append({"t":e.t,"p":w+n*.2+Vector3(0,1.3,0),"arm":a,"e":e,"l":"Activar " + e.n if e.has("n") else "Encender el horno","cd":0.0,"used":false})
		"valve":
			mesh_at("valvebase", w+n*.12, yaw); var h := mesh_at("wheel", w+n*.38+Vector3(0,1.25,0), yaw); things.append({"t":"valve","p":w+n*.4+Vector3(0,1.25,0),"arm":h,"l":"Cerrar la válvula","hold":0.0,"used":false})
		"musicbox": mesh_at("musicbox", p, 0.0); coll(Vector3(1.2,1.2,.7), p+Vector3(0,.6,0)); things.append({"t":"musicbox","p":p+Vector3(0,.9,.2),"l":"Caja de música"})
		"uv":
			var lb := label(e.x, 190, Color(.62,.45,1.0)); lb.shaded = false; lb.modulate.a = 0.0; uvmarks.append(lb)
			if n != Vector3.ZERO: lb.position = w+n*.03+Vector3(0,1.6,0); lb.rotation.y = yaw
			else: lb.position = p+Vector3(0,.02,0); lb.rotation.x = -PI/2
		"statue":
			mesh_at("pedestal", p); coll(Vector3(1.7,1,1.7), p+Vector3(0,.5,0)); statue = Creature.new(); statue.anim = "wave"; statue.position = p+Vector3(0,.52,0); add_child(statue); statue.breath.stop()
		"door": door(x,z,e); if e.has("code"): keypad(x,z)
		"exit":
			door(x,z,e.merged({"metal":true})); var d: Dictionary = doors[Vector2i(x,z)]; d.exit = true
			var s := label("SALIDA", 60, Color(.3,1,.55)); var inn := Vector3(-1,0,0) if x == W-1 else Vector3(0,0,-1); if idx == 3 or idx == 2: inn = Vector3(0,0,-1)
			s.position = p+inn*.2+Vector3(0,2.62,0); s.rotation.y = yaw_of(inn); s.shaded = false; var sl := OmniLight3D.new(); sl.light_color = Color(.2,1,.45); sl.light_energy = .5; sl.omni_range = 3.5; sl.position = p+inn*.6+Vector3(0,2.5,0); add_child(sl)
func keypad(x: int, z: int) -> void:
	for s in [-1,1]: var q := P(x,z)+Vector3(s*.82, 0, -.2); mesh_at("keypad", q, PI); var r := P(x,z)+Vector3(s*.82,0,.2); mesh_at("keypad", r, 0)
func label(tx: String, size: int, c: Color) -> Label3D:
	var l := Label3D.new(); l.text = tx; l.font = load("res://font/bowlby-one-latin-400-normal.woff2"); l.font_size = size; l.outline_size = 0; l.pixel_size = .002; l.modulate = c; l.shaded = true; l.double_sided = false; l.alpha_cut = Label3D.ALPHA_CUT_DISABLED; add_child(l); return l
func doll(p: Vector3) -> void:
	var n := Node3D.new(); n.position = p; n.rotation.y = rng.randf()*6; add_child(n); var ms := []
	for i in 3: var m := Geo.bin_node("doll%d" % i); m.scale = Vector3.ONE*1.25; m.visible = i == 0; n.add_child(m); ms.append(m)
	dolls.append({"n":n,"m":ms,"home":p,"act":false,"path":PackedVector3Array(),"pi":0,"re":0.0,"cd":0.0,"seen":true,"v":2.6+dolls.size()*.12})
func flame(p: Vector3, n: Vector3) -> CPUParticles3D:
	var f := CPUParticles3D.new(); f.emitting = false; f.amount = 70; f.lifetime = .7; f.position = p; f.direction = n; f.spread = 14; f.initial_velocity_min = 5; f.initial_velocity_max = 9; f.gravity = Vector3(0,3,0); f.scale_amount_min = .5; f.scale_amount_max = 1.3; f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; f.emission_box_extents = Vector3(.7,.5,.7)
	var q := QuadMesh.new(); q.size = Vector2(.8,.8); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.albedo_texture = Level.soft(); m.albedo_color = Color(2.2,.75,.2); q.material = m; f.mesh = q; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := Gradient.new(); g.set_color(0, Color(1,1,.8,.9)); g.set_color(1, Color(.5,.05,0,0)); f.color_ramp = g; add_child(f); return f
static var soft_t: GradientTexture2D
static func soft() -> GradientTexture2D:
	if soft_t == null: soft_t = GradientTexture2D.new(); soft_t.fill = GradientTexture2D.FILL_RADIAL; soft_t.fill_from = Vector2(.5,.5); soft_t.fill_to = Vector2(1,.5); soft_t.width = 64; soft_t.height = 64; var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1,1,1,0)); soft_t.gradient = g
	return soft_t
var motes: CPUParticles3D
func dust() -> void:
	motes = CPUParticles3D.new(); motes.amount = 90 if Game.quality else 40; motes.lifetime = 7; motes.preprocess = 7; motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; motes.emission_box_extents = Vector3(6,1.6,6); motes.gravity = Vector3(0,-.012 if idx != 4 else .35,0); motes.initial_velocity_max = .09; motes.spread = 180; motes.local_coords = false
	var q := QuadMesh.new(); q.size = Vector2(.013,.013); var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.albedo_texture = Level.soft(); m.albedo_color = Color(1,.95,.85,.8)
	if idx == 4: m.emission_enabled = true; m.emission = Color(1,.35,.08); m.emission_energy_multiplier = 3
	q.material = m; motes.mesh = q; motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(motes)

func details() -> void:   # rotulos, manchas y marcas en los muros
	var signs: Array = [[[2,5,"DIRECCIÓN"],[8,5,"ALMACÉN"],[12,5,"PERSONAL"],[16,5,"CUADRO ELÉCTRICO"],[23,5,"ASEOS"]],[[4,10,"TALLER DE COSTURA"],[22,9,"CABINA DE CONTROL"]],[[3,6,"SIESTA"],[10,6,"JUEGOS"],[17,6,"COMEDOR"],[24,6,"PRUEBAS"]],[],[]][idx]
	for s in signs: var l := label(s[2], 52, Color(.80,.72,.52)); l.position = Vector3(s[0]*S+1, 2.62, s[1]*S+.05); l.outline_size = 0; l.shaded = true
	var words: Array = [["¿DÓNDE ESTÁ?"],["NOS COSE A TODOS","NO CORRAS"],["NO PARPADEES","JUEGA CON NOSOTROS"],["OYE EL AGUA","DESPACIO"],["PERDÓNAME, ALBA"]][idx]; var k := 0
	for z in range(1,Hh-1): for x in range(1,W-1):
		if k < words.size() and C(x,z) == "." and wall_dir(x,z) != Vector3.ZERO and rng.randf() < .035 and not near_thing(P(x,z)):
			var n := wall_dir(x,z); var l := label(words[k], 88, Color(.30,.035,.025)); l.position = P(x,z)-n*.965+Vector3(0,1.75,0); l.rotation = Vector3(0,yaw_of(n),rng.randf_range(-.07,.07)); k += 1
	if idx == 0:   # logotipo del vestibulo
		var l := label("JUGUETES VALDEMAR", 130, Color(.72,.52,.22)); l.position = P(13,8,2.75)+Vector3(0,0,-.95); l.width = 3000
func near_thing(p: Vector3) -> bool:
	for t in things: if Vector2(t.p.x-p.x,t.p.z-p.z).length() < 1.6: return true
	return false

# ---------- navegacion ----------
func refresh_solid() -> void:
	for z in Hh: for x in W:
		var c := C(x,z); var s: bool = c in ["#"," ","A"] or (c in SOLID and not (D.e.has(c) and not D.e[c].is_empty() and D.e[c].t != "statue")) or c == "O" or (D.e.has(c) and D.e[c].get("t","") in ["statue","musicbox"])
		if doors.has(Vector2i(x,z)) and doors[Vector2i(x,z)].locked: s = true
		astar.set_point_solid(Vector2i(x,z), s)
func find_path(a: Vector3, b: Vector3) -> PackedVector3Array:
	var ca := cell(a); var cb := nearest_free(cell(b)); var out := PackedVector3Array()
	if not astar.region.has_point(ca): return out
	if astar.is_point_solid(ca): ca = nearest_free(ca)
	var ids := astar.get_id_path(ca, cb, true)
	for i in range(1, ids.size()): out.append(P(ids[i].x,ids[i].y))
	return out
func nearest_free(c: Vector2i) -> Vector2i:
	for r in 6: for z in range(-r,r+1): for x in range(-r,r+1):
		var q := c+Vector2i(x,z)
		if astar.region.has_point(q) and not astar.is_point_solid(q): return q
	return c
func clear_line(a: Vector3, b: Vector3) -> bool:
	var n := int(a.distance_to(b)/.35)+1
	for i in range(1,n):
		var c := cell(a.lerp(b, float(i)/n)); var k := C(c.x,c.y)
		if k in ["#"," ","A","K","E","O"] or (doors.has(c) and not doors[c].open): return false
	return true
func random_way(from: Vector3, near: Vector3) -> Vector3:
	var w := ways.filter(func(q): return q.distance_to(from) > 3.0)
	if w.is_empty(): return from
	if randf() < .45: w.sort_custom(func(a,b): return a.distance_to(near) < b.distance_to(near)); return w[mini(randi()%3, w.size()-1)]
	return w.pick_random()
func near_cell(p: Vector3, r: int) -> Vector3: var c := nearest_free(cell(p)+Vector2i(randi_range(-r,r),randi_range(-r,r))); return P(c.x,c.y)
func far_way(p: Vector3) -> Vector3:
	var best := p; var bd := -1.0
	for w in ways: if w.distance_to(p) > bd: bd = w.distance_to(p); best = w
	return best
func creature_door(p: Vector3) -> void:
	var c := cell(p)
	if doors.has(c) and not doors[c].open and not doors[c].locked: swing(doors[c], true, retales.global_position); Sfx.at("slam", doors[c].p, self, 3.0)
func swing(d: Dictionary, on: bool, from: Vector3, quick := false) -> void:
	d.open = on; d.l = "Cerrar" if on else "Abrir"; var lo: Vector3 = d.hinge.global_transform.affine_inverse()*from; var a := 0.0
	if on: a = -1.75 if (lo.z if not d.has("a") else 0.0) < 0 else 1.75
	var h: Node3D = d.hinge; d.cs.set_deferred("disabled", true); var t := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); t.tween_property(h, "rotation:y", d.yaw+a, .18 if quick else .75)
	if not on: t.tween_callback(func(): d.cs.disabled = false)

# ---------- interaccion ----------
func best() -> Dictionary:
	var cam := player.cam; var o := cam.global_position; var f := -cam.global_basis.z; var b := {}; var bs := 0.0
	for t in things:
		if t.t == "door" and t.open and (t.p as Vector3).distance_to(o) < 1.0: continue
		var v: Vector3 = t.p-o
		if t.t == "door": v.y = clampf(v.y, -.1, .1)   # pegado a la puerta basta con mirarla de frente
		var dist := v.length(); if dist > 2.7: continue
		var dot := f.dot(v/maxf(dist,.01)); var s := dot-dist*.09
		if dot > .70 and s > bs and t.get("used",false) == false and (t.t == "door" or clear_line(o, t.p-(t.p-o).normalized()*.7)): bs = s; b = t
	return b
func label_of(t: Dictionary) -> String:
	if t.t == "fusebox": return "Poner fusible (%d de 3)" % count.get("puestos",0) if count.get("fusible",0) > count.get("puestos",0) else "Faltan fusibles (%d de 3)" % count.get("puestos",0)
	if t.t == "musicbox": return "Tocar la caja de música" if count.get("cilindro",0) >= 4 else "Faltan cilindros (%d de 4)" % count.get("cilindro",0)
	return t.l
func use(t: Dictionary) -> void:
	match t.t:
		"door": use_door(t)
		"item":
			count[t.e.id] = count.get(t.e.id,0)+1; take(t); hud.toast("Has cogido: " + t.e.n); set_check(); on_item(t.e.id)
		"battery": Game.batteries += 1; take(t); hud.toast("Pilas: %d" % Game.batteries)
		"tape": Game.tapes[t.e.id] = true; Game.save(); take(t); hud.tape(t.e.id); on_flag("tape")
		"fusebox":
			var n: int = count.get("puestos",0)
			if count.get("fusible",0) > n:
				count.puestos = n+1; var m := mesh_at("fuse", t.w+Basis(Vector3.UP,t.yaw)*Vector3(-.2+n*.2,1.57,.17)); m.basis = Basis.from_euler(Vector3(0,t.yaw,0))*Basis.from_euler(Vector3(0,0,PI/2)); m.scale = Vector3.ONE*1.6; Sfx.play("lever"); player.kick(.3)
				if n+1 == 3: on_flag("power")
			else: Sfx.play("locked")
		"locker": player.hide_in(t)
		"lever": t.used = true; pull(t); on_flag(t.e.flag)
		"valve":
			t.used = true; Sfx.at("valve", t.p, self, 2.0); create_tween().tween_property(t.arm, "rotation:z", 9.0, 2.0); player.busy = 2.0; count.valve = count.get("valve",0)+1; retales.hear(t.p, 26.0); set_check(); hud.toast("Válvulas cerradas: %d de 4" % count.valve); create_tween().tween_property(water, "position:y", D.water*(1.0-count.valve*.24), 3.0)
			if count.valve == 4: on_flag("drained")
			update_goal()
		"musicbox":
			if count.get("cilindro",0) < 4: Sfx.play("locked")
			else: hud.simon(func(ok): if ok: on_flag("song"))
		"flever":
			if t.cd > 0: Sfx.play("locked"); return
			fire(t)
func take(t: Dictionary) -> void: Sfx.play("pickup" if t.t != "tape" else "click", -4); t.node.queue_free(); things.erase(t)
func pull(t: Dictionary) -> void: Sfx.at("lever", t.p, self, 3.0); create_tween().set_trans(Tween.TRANS_BACK).tween_property(t.arm, "rotation:x", .9, .35); player.kick(.4)
func use_door(d: Dictionary) -> void:
	var e: Dictionary = d.e
	if d.has("exit") and not d.locked:
		if not ending: ending = true; Sfx.play("door"); player.frozen = true; finished.emit()
		return
	if d.locked:
		if e.has("key") and count.get(e.key,0) > 0: d.locked = false; hud.toast("Has abierto con la " + "llave"); refresh_solid()
		elif e.has("code"): hud.keypad(e.code, func(): d.locked = false; refresh_solid(); swing(d, true, player.global_position); Sfx.play("door"); set_check(); update_goal()); return
		else: Sfx.play("locked"); hud.toast(e.get("never", e.get("msg","Cerrada."))); return
	swing(d, not d.open, player.global_position); Sfx.at("door", d.p, self, 0.0); player.noise(6.0)
func unlock_exit() -> void:
	for c in doors: if doors[c].has("exit") : doors[c].locked = false; doors[c].l = "Salir"
	refresh_solid()
func set_check() -> void: check = player.global_position; check.y = 0; check_yaw = player.rotation.y

func on_item(id: String) -> void:
	if id == "uv":
		player.has_uv = true; player.has_flash = true; hud.unlock_tools(); hud.toast("Luz ultravioleta y flash. La luz enseña lo que han escrito; el flash lo aturde.", 6.0); later(2.5, func(): release(); Sfx.play("metal_far", 4.0))
	if id == "cilindro": for d in dolls: d.v += .22
	if id == "cilindro" and count.cilindro == 1: Sfx.voice("pa4"); hud.sub("Los Pequeños", "¿Juegas con nosotros? No cierres los ojos.", 4.5)
	update_goal()
func release() -> void:
	if retales == null: return
	retales.visible = true; retales.position = far_way(player.global_position); retales.set_state(Creature.PATROL); retales.breath.play()
func on_flag(f: String) -> void:
	flags[f] = true
	match f:
		"power":
			set_check(); Sfx.play("power"); for l in lamps: l.on = false
			later(1.6, func():
				power = true; for l in lamps: l.on = true
				Sfx.play("bulb"); unlock_exit(); statue.queue_free(); statue = null; later(1.2, func(): Sfx.voice("pa2"); hud.sub("Megafonía","Atención. La mascota no está en su pedestal.",6.0)); later(7.5, func(): Sfx.play("metal_far",2.0); ghost_t = 1.0))
		"lift": set_check(); unlock_exit(); later(.8, func(): Sfx.voice("pa3"); hud.sub("Megafonía","Montacargas en marcha. Diríjanse a la salida del almacén.",5.5)); later(1.5, func(): retales.hear(player.global_position, 99.0))
		"song": set_check(); unlock_exit(); Sfx.play("nana", -2.0); for d in dolls: d.v += .9; d.act = true
		"drained":
			Sfx.play("drain", 2.0); unlock_exit(); create_tween().tween_property(water, "position:y", -.1, 5.0); later(4.0, func(): player.step_kind = "concrete"; retales.hear(player.global_position, 99.0); hud.toast("El agua ha bajado. Ya no te tapa el ruido a ti… ni a él.",5.0))
		"dead":
			retales.anim = "fall"; retales.set_state(Creature.SCRIPT); retales.breath.stop(); create_tween().tween_property(retales, "jaw", .5, 2.0); set_check(); refresh_solid(); timer = 75.0
			for c in doors: if doors[c].e.get("flag","") == "dead": doors[c].locked = false
			unlock_exit(); refresh_solid(); later(1.5, func(): Sfx.voice("pa5"); hud.sub("Megafonía","Peligro. Sobrepresión en los hornos. Evacuen la fábrica.",6.0); Sfx.ambience("alarm",-11.0,"fire",-8.0)); env.ambient_light_color = Color(1,.3,.2)
	update_goal()
func fire(t: Dictionary) -> void:
	var f: Dictionary = furnaces[t.e.i]; pull(t); t.cd = 5.0; later(4.4, func(): if not t.used: t.arm.rotation.x = -.9)
	Sfx.at("flame", f.p, self, 6.0); f.fx.emitting = true; f.on = 2.0; later(2.0, func(): f.fx.emitting = false); player.kick(.5)
	if retales.visible and retales.global_position.distance_to(f.p) < 3.9:
		t.used = true; f.used = true; retales.burned += 1; retales.say("scare", 4.0); retales.stun = 4.2; retales.set_state(Creature.STUN); retales.chase_v += .28; retales.mat.set_shader_parameter("burn", retales.burned*.32); hud.toast(["","Ha ardido. Quedan dos hornos.","Queda un horno.",""][retales.burned],4.0)
		if retales.burned >= 3: later(1.2, func(): on_flag("dead"))
		update_goal()
	else: hud.toast("No estaba delante de la boca. Atráelo hasta el fuego.",3.5)
func goal() -> String:
	match idx:
		0:
			if flags.has("power"): return "Sal por la puerta este del pasillo"
			var n: int = count.get("fusible",0); return "Da la luz: busca fusibles (%d de 3)" % n if n < 3 else "Pon los fusibles en el cuadro eléctrico"
		1:
			if flags.has("lift"): return "Corre al montacargas, al sureste"
			if not count.has("uv"): return "Busca algo útil en el taller"
			for c in doors: if doors[c].e.has("code") and doors[c].locked: return "Encuentra las 4 cifras con la luz ultravioleta y abre la cabina"
			return "Enciende el montacargas desde la cabina"
		2:
			if flags.has("song"): return "Sal por la puerta de la caja de música"
			var n: int = count.get("cilindro",0); return "Busca los cilindros musicales (%d de 4)" % n if n < 4 else "Toca la nana en la caja de música"
		3: return "Escapa por la compuerta del sur" if flags.has("drained") else "Cierra las válvulas (%d de 4) sin que te oiga" % count.get("valve",0)
		4: return "¡Corre! Sal de la fábrica" if flags.has("dead") else "Atrae a Retales a la boca de un horno y tira de su palanca (%d de 3)" % (retales.burned if retales else 0)
	return ""
func update_goal() -> void: hud.goal(goal())
func later(s: float, f: Callable) -> void: events.append([time+s, f])

func on_caught() -> void:
	if player.dead: return
	player.die(retales); died.emit()
func respawn() -> void:
	player.revive(check, check_yaw)
	if retales and retales.visible and not flags.has("dead"): retales.position = far_way(check); retales.anim = "idle"; retales.state = Creature.STILL; retales.set_state(Creature.PATROL)
	for d in dolls: d.n.position = d.home; d.act = false
	if timer >= 0: timer = 75.0

func _physics_process(d: float) -> void:
	time += d
	for e in events.duplicate():
		if time >= e[0]: events.erase(e); e[1].call()
	if player.dead: return
	for i in dolls.size(): tick_doll(dolls[i], d)
	if idx == 3 and retales.state == Creature.STILL and time > 7.0: release(); Sfx.play("metal_far", 3.0)
	if idx == 4:
		if retales.state == Creature.STILL and not flags.has("dead") and time > 4.0: release(); retales.last_seen = player.global_position; retales.lost = 5.0; retales.set_state(Creature.CHASE)
		for t in things: if t.t == "flever": t.cd = maxf(0.0, t.cd-d)
	if timer >= 0 and not ending:
		timer -= d; hud.clock(timer)
		if fmod(timer, 6.0) < d: Sfx.play("boom", -4.0); player.kick(1.2)
		if timer <= 0: player.die(null); died.emit()
	# susto del pasillo: Retales quieto al fondo; al acercarte ya no esta
	if ghost_t > 0 and idx == 0 and player.global_position.z < 14.0:
		if retales == null: retales = Creature.new(); add_child(retales); retales.breath.stop(); retales.position = P(24 if player.global_position.x < 26 else 1, 5); retales.face(player.global_position, 1.0); retales.state = Creature.STILL; Sfx.play("swell",-3.0)
		ghost_t += d
		if ghost_t > 9.0 or retales.global_position.distance_to(player.global_position) < 11.0: ghost_t = 0.0; Sfx.play("sting"); for l in lamps: l.on = false
		if ghost_t == 0.0: later(.5, func(): retales.queue_free(); retales = null); later(.9, func(): for l in lamps: l.on = true)
	scare_t -= d
	if scare_t < 0:
		scare_t = rng.randf_range(24,50); var p := near_cell(player.global_position, 6); Sfx.at(["metal_far","door","mstep0","bulb","giggle0" if idx == 2 else "metal_far"].pick_random(), p, self, 1.0)
		if rng.randf() < .35: for l in lamps: if l.p.distance_to(player.global_position) < 9.0: l.dip = 1.2

func tick_doll(o: Dictionary, d: float) -> void:
	var n: Node3D = o.n; var pp := player.global_position; var dist := n.global_position.distance_to(pp); o.cd = maxf(0.0, o.cd-d)
	if not o.act:
		if time > 14.0 and dist < 7.0 and clear_line(n.global_position, pp): o.act = true
		else: return
	var cam := player.cam; var v := n.global_position+Vector3(0,.5,0)-cam.global_position
	var seen: bool = cam.is_position_in_frustum(n.global_position+Vector3(0,.5,0)) and clear_line(cam.global_position, n.global_position) and dist < 20.0
	if seen or player.hidden_in:
		if not o.seen: o.seen = true; for i in 3: o.m[i].visible = i == (2 if dist < 3.5 else 1)
		return
	if o.seen: o.seen = false; if randf() < .5: Sfx.at("scurry", n.global_position, self, 2.0)
	if o.cd > 0 or player.busy > 1.0 or hud.modal: return
	o.re -= d
	if o.re <= 0: o.path = find_path(n.global_position, pp); o.pi = 0; o.re = .5
	var tg: Vector3 = pp if o.pi >= o.path.size() else o.path[o.pi]; var c := cell(n.global_position+(tg-n.global_position).normalized())
	if doors.has(c) and not doors[c].open: return
	var to := tg-n.global_position; to.y = 0
	if to.length() < .3: o.pi += 1
	n.global_position += to.normalized()*minf(o.v*d, to.length()); n.rotation.y = atan2(pp.x-n.global_position.x, pp.z-n.global_position.z)
	if dist < .85: o.cd = 6.0; o.act = false; n.position = o.home; Sfx.play("giggle%d" % (randi()%2), 2.0); Sfx.play("sting",-3.0); player.hurt(34.0); if player.dead: died.emit()

func _process(d: float) -> void:
	if player == null: return
	var pp := player.cam.global_position; motes.global_position = pp
	for l in lamps:
		var k := 1.0; var s: float = l.seed; var kind: String = l.kind
		if not l.on: k = 0.0
		elif not power: k = 0.0 if kind != "b" else .26
		if kind == "b" and k > 0: var n := sin(time*13+s)*sin(time*7.3+s*2)*sin(time*31+s); k *= .15 if n > .42 or fmod(time+s,9.0) < .16 else 1.0
		if l.get("dip",0.0) > 0: l.dip -= d; k *= .1 if sin(time*50+s) > -.3 else 1.0
		if retales and retales.visible and retales.state != Creature.STILL and retales.global_position.distance_to(l.p) < 6.5 and idx != 4: k *= .25 if sin(time*37+s)*sin(time*23) > .1 else .9
		if timer >= 0: k *= .3+.7*maxf(0.0,sin(time*5.0)); l.li.light_color = Color(1,.18,.1)
		l.lv = lerpf(l.lv, k, 1-exp(-30*d)); l.li.light_energy = l.e*l.lv; l.li.visible = l.lv > .02 and l.get("near",true); l.mat.emission_energy_multiplier = 7.0*l.lv
		if not power and kind == "b": l.li.light_color = Color(1,.32,.2); l.mat.emission = Color(1,.3,.18)
		elif power and timer < 0: l.li.light_color = D.light; l.mat.emission = D.light
		if l.has("cone"): l.cone.set_shader_parameter("power", (.05 if Game.fancy() else .13)*l.lv)
	shadow_t -= d
	if shadow_t < 0:   # solo proyectan sombra las lamparas mas cercanas
		shadow_t = .4; var a := lamps.duplicate(); a.sort_custom(func(x,y): return x.p.distance_squared_to(pp) < y.p.distance_squared_to(pp)); var mx: int = [0,2,6][Game.quality]
		for i in a.size(): a[i].li.shadow_enabled = i < mx; a[i].near = i < 4 or not Game.lite
	for m in uvmarks:
		var v: Vector3 = m.global_position-pp; var on: float = clampf((player.cam.global_basis.z*-1).dot(v.normalized())*6.0-4.6,0,1)*clampf(3.0-v.length()*.3,0,1) if player.uv_on and player.lamp_on else 0.0; m.modulate.a = lerpf(m.modulate.a, on, 1-exp(-8*d))
	if carousel: carousel.rotation.y += d*(.12 if not flags.has("song") else 1.6)
	if water: water.material_override.set_shader_parameter("player", player.global_position); water.material_override.set_shader_parameter("ripple", clampf(player.velocity.length()*.5,0,1.4))
	for f in furnaces: f.on = maxf(0.0, f.on-d); f.light.light_energy = (12.0 if f.on > 0 else 2.2)*(.8+.2*sin(time*11+f.p.x)*sin(time*17)); f.light.omni_range = 14.0 if f.on > 0 else 9.0
