class_name Drive extends Node3D
# Carretera de noche bajo la lluvia. escape=false: llegada; escape=true: huida con Retales detras.
signal finished
signal died
var escape := false
var good := false
var hud: Hud
var car: Node3D
var wheels: Array = []
var cam: Camera3D
var s := 0.0
var v := 0.0
var lat := 0.0
var yaw := 0.0
var L := 950.0
var eng: AudioStreamPlayer
var rain: ShaderMaterial
var env: Environment
var sun: DirectionalLight3D
var bolt := 6.0
var bolt_l := 0.0
var time := 0.0
var retales: Creature
var rs := -26.0
var obst: Array = []
var over := false
var brake_m: StandardMaterial3D
var said := 0
var shake := 0.0
var bot := false
var calm := false
var rear: Camera3D

func c(q: float) -> Vector3: return Vector3(26*sin(q*.0105)+11*sin(q*.027+1.0)-11*sin(1.0), 2.6*sin(q*.009)+1.1*sin(q*.023), -q)
func fr(q: float) -> Transform3D: var a := c(q-.6); var b := c(q+.6); var z := -(b-a).normalized(); var x := Vector3.UP.cross(z).normalized(); return Transform3D(Basis(x,z.cross(x),z), c(q))
func gh(q: float, l: float) -> float: var a := absf(l); return -.05-.35*smoothstep(3.9,6.5,a)*(1-smoothstep(7,10,a))+smoothstep(8,40,a)*(5.0+4.0*sin(q*.03+l*.1))+.3*sin(q*.21+l*.7)*smoothstep(5,9,a)

func setup(h: Hud, esc: bool, gd := false) -> void:
	hud = h; escape = esc; good = gd; L = 1500.0 if esc else 950.0
	env = Environment.new(); var sky := Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(.008,.011,.02); sm.sky_horizon_color = Color(.03,.038,.055) if not esc else Color(.06,.05,.06); sm.ground_bottom_color = Color(.005,.006,.008); sm.ground_horizon_color = Color(.02,.026,.036); sky.sky_material = sm; env.background_mode = Environment.BG_SKY; env.sky = sky; env.set_meta("sm",sm)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.36,.44,.62); env.ambient_light_energy = .30; env.tonemap_mode = Environment.TONE_MAPPER_AGX if Game.fancy() else Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 1.5; env.glow_enabled = Game.quality > 0; env.glow_intensity = .8; env.glow_bloom = .05
	env.fog_enabled = true; env.fog_light_color = Color(.07,.085,.12); env.fog_density = .016; env.ssao_enabled = Game.quality > 0
	if Game.fancy(): env.volumetric_fog_enabled = Game.quality > 0; env.volumetric_fog_density = .02; env.volumetric_fog_length = 60; env.fog_density = .008; env.ssr_enabled = Game.quality > 1
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	sun = DirectionalLight3D.new(); sun.rotation = Vector3(-.7,2.4,0); sun.light_color = Color(.55,.66,.95); sun.light_energy = .24; add_child(sun)
	road(); trees(); furniture(); car = build_car(); add_child(car)
	cam = Camera3D.new(); cam.fov = 66; cam.far = 260; add_child(cam); cam.make_current(); make_rain()
	eng = AudioStreamPlayer.new(); eng.stream = Sfx.s("engine"); eng.volume_db = -13; add_child(eng); eng.play()
	if esc:
		mirror(); var bk := SpotLight3D.new(); bk.position = Vector3(0,1.0,2.3); bk.rotation = Vector3(.03,PI,0); bk.light_color = Color(1,.16,.08); bk.light_energy = 14; bk.spot_range = 34; bk.spot_angle = 34; bk.spot_attenuation = .6; car.add_child(bk)
		retales = Creature.new(); add_child(retales); retales.state = Creature.SCRIPT; retales.anim = "run"; retales.jaw = 1.0; retales.breath.play(); v = 9.0; Sfx.ambience("rain",-9); Sfx.chase(true)
	else: Sfx.ambience("rain",-7,"nana",-12); v = 11.0
	s = 8.0; place_car(1.0); cam_to(1.0)

func mirror() -> void:   # retrovisor: segunda camara mirando hacia atras
	var cl := CanvasLayer.new(); cl.layer = 4; add_child(cl); var svc := SubViewportContainer.new(); svc.stretch = true; svc.mouse_filter = Control.MOUSE_FILTER_IGNORE; var fr0 := Panel.new(); var sb := StyleBoxFlat.new(); sb.bg_color = Color(.02,.02,.022); sb.set_corner_radius_all(16); fr0.add_theme_stylebox_override("panel",sb); fr0.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(fr0)
	fr0.anchor_left = .5; fr0.anchor_right = .5; fr0.offset_left = -236; fr0.offset_right = 236; fr0.offset_top = 14; fr0.offset_bottom = 154; fr0.add_child(svc); svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); svc.offset_left = 9; svc.offset_top = 9; svc.offset_right = -9; svc.offset_bottom = -9; svc.pivot_offset = Vector2(227,61); svc.scale.x = -1
	var sv := SubViewport.new(); sv.size = Vector2i(454,122); sv.world_3d = get_world_3d(); svc.add_child(sv); rear = Camera3D.new(); rear.fov = 30; rear.far = 120; sv.add_child(rear); rear.current = true
func road() -> void:
	var lats := [-60.0,-40.0,-26.0,-16.0,-10.0,-7.5,-6.0,-4.6,-3.9]; var q0 := -40.0
	while q0 < L+160:
		var g := Geo.new(); var st := 4.0
		for i in 10:
			var a := q0+i*st; var b := a+st; var ta := fr(a); var tb := fr(b); var half := lats+lats.map(func(x): return -x) ; half.sort()
			for j in half.size()-1:
				var l0: float = half[j]; var l1: float = half[j+1]; var rd := l0 > -3.95 and l1 < 3.95
				if rd:
					for m in 4:
						var x0 := -3.9+m*1.95; var x1 := x0+1.95; var h0 := .06*(1-pow(x0/3.9,2)); var h1 := .06*(1-pow(x1/3.9,2)); var w := Color.WHITE
						g.quad("asphalt", ta*Vector3(x0,h0,0),ta*Vector3(x1,h1,0),tb*Vector3(x1,h1,0),tb*Vector3(x0,h0,0),[Vector2(x0*.3,a*.3),Vector2(x1*.3,a*.3),Vector2(x1*.3,b*.3),Vector2(x0*.3,b*.3)],[w,w,w,w],Vector3.UP)
				else:
					var p := []; for z in [[a,l0,ta],[a,l1,ta],[b,l1,tb],[b,l0,tb]]: p.append(z[2]*Vector3(z[1],gh(z[0],z[1]),0))
					var n: Vector3 = (p[1]-p[0]).cross(p[3]-p[0]).normalized(); if n.y < 0: n = -n
					var w := Color.WHITE; g.quad("ground",p[0],p[1],p[2],p[3],[Vector2(l0*.33,a*.33),Vector2(l1*.33,a*.33),Vector2(l1*.33,b*.33),Vector2(l0*.33,b*.33)],[w,w,w,w],n)
			for x in [-3.55,3.55]: g.quad("plain#b8b4a4:0.45",ta*Vector3(x-.06,.035,0),ta*Vector3(x+.06,.035,0),tb*Vector3(x+.06,.035,0),tb*Vector3(x-.06,.035,0),[Vector2(),Vector2(),Vector2(),Vector2()],[Color.WHITE,Color.WHITE,Color.WHITE,Color.WHITE],Vector3.UP)
			if i % 2 == 0: g.quad("plain#b8b4a4:0.45",ta*Vector3(-.06,.075,0),ta*Vector3(.06,.075,0),tb*Vector3(.06,.075,0),tb*Vector3(-.06,.075,0),[Vector2(),Vector2(),Vector2(),Vector2()],[Color.WHITE,Color.WHITE,Color.WHITE,Color.WHITE],Vector3.UP)
		add_child(g.node()); q0 += 40.0
static var pine: ArrayMesh
func pine_mesh() -> ArrayMesh:
	if pine: return pine
	var g := Geo.new(); g.lathe("bark",[Vector2(.26,-1),Vector2(.17,2.5),Vector2(.03,11)],Vector3.ZERO,Vector3.ZERO,9,.8); pine = g.mesh(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 4; var i := 0
	for k in 15:
		var y := 1.7+k*.63; var ln := lerpf(3.3,.55,pow(k/14.0,.85))
		for a in 6:
			var an := a*TAU/6+k*.7+r.randf()*.5; var d := Vector3(cos(an),0,sin(an)); var sd := Vector3(-d.z,0,d.x); var l := ln*r.randf_range(.8,1.15); var dr := -.32*l-r.randf()*.25; var base := Vector3(0,y+r.randf()*.4,0); var sh := r.randf_range(.65,1.15); var n := (Vector3.UP*.8+d*.6).normalized()
			for q in [[0,-1,0,0],[0,1,0,1],[1,1,1,1],[1,-1,1,0]]: st.set_color(Color(sh,sh,sh)); st.set_uv(Vector2(q[2],q[3])); st.set_normal(n); st.add_vertex(base+d*(l*q[0])+sd*(q[1]*l*.30)+Vector3(0,dr*q[0]-absf(q[1])*.10*l,0))
			st.add_index(i); st.add_index(i+1); st.add_index(i+2); st.add_index(i); st.add_index(i+2); st.add_index(i+3); i += 4
	st.commit(pine); pine.surface_set_material(1, Mats.shader("needles",{"tex":load("res://tex/needles.png")})); return pine
func trees() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 9; var dens: float = [.45,.8,1.25][Game.quality]; var q0 := -30.0
	while q0 < L+150:
		var n := int(60*dens*.62); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = pine_mesh(); mm.instance_count = n
		for i in n:
			var q := q0+r.randf()*60; var sd := 1 if r.randf() < .5 else -1; var l := sd*(8.6+pow(r.randf(),1.5)*32); if q > L-46 and not escape and absf(l) < 30: l = sd*(30+r.randf()*18)
			var t := fr(q); var sc := r.randf_range(.75,1.6); mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(r.randf_range(-.05,.05),r.randf()*TAU,r.randf_range(-.05,.05))).scaled(Vector3(sc,sc*r.randf_range(.95,1.25),sc)), t*Vector3(l,gh(q,l)-.2,0)))
		var m := MultiMeshInstance3D.new(); m.multimesh = mm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; m.visibility_range_end = 150; add_child(m); q0 += 60
func furniture() -> void:
	var g := Geo.new(); var q := 0.0
	while q < L+60:
		for x in [-4.6,4.6]: g.tf = fr(q)*Transform3D(Basis(),Vector3(x,-.1,0)); g.box("plain#b8b6aa:0.6",Vector3(.12,1.0,.1),Vector3(0,.5,0),Vector3.ZERO,.02); g.box("plain#101010:0.6",Vector3(.125,.2,.105),Vector3(0,.82,0)); g.box("glow#ff9a40:0.6" if x > 0 else "glow#d8d8d0:0.5",Vector3(.06,.12,.115),Vector3(0,.82,0),Vector3.ZERO,.004)
		q += 25.0
	q = 20.0
	while q < L+60: # postes de la luz con cable
		g.tf = fr(q)*Transform3D(Basis(),Vector3(7.4,-.4,0)); g.cyl("bark",.14,.1,8,Vector3(0,4,0)); g.box("wood",Vector3(1.7,.1,.1),Vector3(0,7.5,0)); g.tf = Transform3D()
		for x in [-.7,.7]:
			var a := fr(q)*Vector3(7.4+x,7.2,0); var b := fr(q+40)*Vector3(7.4+x,7.2,0); var pv := a
			for i in range(1,7): var w := i/6.0; var p := a.lerp(b,w)-Vector3(0,1.1*4*w*(1-w),0); g.pipe("plain#0a0a0a:0.8",pv,p,.018,4); pv = p
		q += 40.0
	add_child(g.node()); g = Geo.new()
	if not escape:
		for w in [[250.0,"JUGUETES\nVALDEMAR\n1 km"],[610.0,"CARRETERA\nCORTADA"]]: sign_at(w[0],w[1])
		factory(L+16)
	else:
		var r := RandomNumberGenerator.new(); r.seed = 21; q = 130.0; var side := 1.0
		while q < L-120:
			side = -side if r.randf() < .72 else side; var x := side*r.randf_range(1.5,2.2); var t := fr(q); var k := r.randi()%3
			if k == 0: var m := MeshInstance3D.new(); m.mesh = Props.get_mesh("crates"); m.transform = t*Transform3D(Basis(Vector3.UP,r.randf()*6),Vector3(x,.04,0)); add_child(m)
			elif k == 1: var m := MeshInstance3D.new(); m.mesh = Props.get_mesh("barrel"); m.transform = t*Transform3D(Basis(Vector3.UP,r.randf()*6),Vector3(x,.04,0)); add_child(m)
			else: var h := Geo.new(); h.tf = t; h.lathe("bark",[Vector2(0,0),Vector2(.32,0),Vector2(.22,5.2),Vector2(0,5.2)],Vector3(x+side*2.9,.34,0),Vector3(0,r.randf_range(-14,14),90*side),12,.8); add_child(h.node())
			obst.append({"s":q,"x":x,"w":1.25 if k < 2 else 1.7,"hit":false}); q += r.randf_range(46,74)-q*.008
func sign_at(q: float, t: String) -> void:
	var g := Geo.new(); g.tf = fr(q)*Transform3D(Basis(Vector3.UP,-.25),Vector3(6.0,-.2,0)); for x in [-.9,.9]: g.box("metal",Vector3(.08,2.6,.08),Vector3(x,1.3,0))
	g.box("wood#b9a27a",Vector3(2.4,1.3,.07),Vector3(0,2.1,0)); var m := g.node(); add_child(m); var l := Label3D.new(); l.text = t; l.font = Ui.big(); l.font_size = 60; l.pixel_size = .0042; l.outline_size = 0; l.shaded = true; l.modulate = Color(.30,.06,.05); l.transform = g.tf*Transform3D(Basis(),Vector3(0,2.1,.05)); add_child(l)
func factory(q: float) -> void:
	var t := fr(q); t.basis = Basis(); var g := Geo.new(); g.tf = t; g.uvs = .4
	g.box("brick#c0a89a",Vector3(52,13,12),Vector3(0,6,-14)); g.box("concrete",Vector3(53,.6,12.8),Vector3(0,12.6,-14)); g.box("brick#a8948a",Vector3(9,19,9),Vector3(16,9,-16)); g.lathe("brick",[Vector2(1.7,0),Vector2(1.2,25),Vector2(1.35,25),Vector2(1.35,26),Vector2(0,26)],Vector3(-17,0,-19),Vector3.ZERO,22,.5)
	for f in 2: for i in 13:
		if absf(i-6) < 1.1 and f == 0: continue
		var p := Vector3(-24+i*4.0,3.0+f*4.6,-7.98); g.box("plain#07090b:0.08" if (i*7+f*3)%11 else "glow#ff9a48:0.9",Vector3(2.0,2.7,.08),p,Vector3.ZERO,.01); g.box("concrete#a8a296",Vector3(2.4,.22,.3),p+Vector3(0,-1.5,.05)); g.box("concrete#a8a296",Vector3(2.4,.22,.22),p+Vector3(0,1.5,.05))
		for a in 2: g.box(Props.DK,Vector3(.06,2.7,.07),p+Vector3(-.33+a*.66,0,.05)); g.box(Props.DK,Vector3(2,.06,.07),p+Vector3(0,-.45+a*.9,.05))
	g.box("concrete",Vector3(6.4,.5,3.4),Vector3(0,4.0,-6.6)); for x in [-2.8,2.8]: g.cyl("concrete",.22,.22,4.0,Vector3(x,2,-5.4))
	for x in [-.62,.62]: g.box("panel",Vector3(1.2,2.9,.1),Vector3(x,1.5,-7.95)); g.box("glow#ffb060:1.4",Vector3(.7,1.2,.02),Vector3(x,1.9,-7.88),Vector3.ZERO,.01)
	for i in 3: g.box("concrete",Vector3(5-i*.5,.16,2.6-i*.7),Vector3(0,.08+i*.15,-6.4))
	for sd in [-1,1]:   # verja abierta
		g.box("brick",Vector3(1.0,3.6,1.0),Vector3(sd*4.6,1.7,8)); g.box("concrete",Vector3(1.2,.2,1.2),Vector3(sd*4.6,3.6,8)); for i in 9: g.pipe(Props.DK,Vector3(sd*(4.1-.12*i),.1,8+.36*i),Vector3(sd*(4.1-.12*i),2.8,8+.36*i),.022,6)
		for y in [.35,2.6]: g.pipe(Props.DK,Vector3(sd*4.1,y,8),Vector3(sd*3.1,y,11.0),.03,6)
		for i in 14: g.pipe(Props.DK,Vector3(sd*(5.2+i*1.6),0,8),Vector3(sd*(5.2+i*1.6),2.5,8),.035,6)
		for y in [.3,2.3]: g.pipe(Props.DK,Vector3(sd*5,y,8),Vector3(sd*27,y,8),.03,6)
	add_child(g.node()); var l := Label3D.new(); l.text = "JUGUETES VALDEMAR"; l.font = Ui.big(); l.font_size = 170; l.pixel_size = .0085; l.width = 4000; l.outline_size = 0; l.modulate = Color(2.4,.42,.22); l.position = t*Vector3(0,10.6,-7.9); add_child(l)
	var ol := OmniLight3D.new(); ol.light_color = Color(1,.3,.16); ol.omni_range = 22; ol.light_energy = 3.0; ol.position = t*Vector3(0,9.6,-4); add_child(ol); var o2 := OmniLight3D.new(); o2.light_color = Color(1,.7,.4); o2.omni_range = 13; o2.light_energy = 2.4; o2.position = t*Vector3(0,3.4,-5.4); add_child(o2)
func build_car() -> Node3D:
	var n := Node3D.new(); var g := Geo.new(); var paint := "plain#5a1714:0.16:0.55"; var ch := "plain#c8c8c4:0.12:0.95"; var bl := "plain#0b0c0d:0.55"; var gl := "plain#05080a:0.04:0.3"
	g.box(paint,Vector3(1.72,.40,4.3),Vector3(0,.56,0),Vector3.ZERO,.12); g.box(paint,Vector3(1.62,.20,1.32),Vector3(0,.80,-1.42),Vector3(-3.5,0,0),.08); g.box(paint,Vector3(1.62,.2,.92),Vector3(0,.81,1.64),Vector3(2,0,0),.08); g.box(bl,Vector3(1.6,.2,3.9),Vector3(0,.34,0),Vector3.ZERO,.05)
	# cabina: tronco de piramide
	var cab := func(m: String, k: float, y0: float, y1: float) -> void:
		var b := [Vector3(-.80*k,y0,-.80),Vector3(.80*k,y0,-.80),Vector3(.80*k,y0,1.26),Vector3(-.80*k,y0,1.26)]; var u := [Vector3(-.62*k,y1,-.12),Vector3(.62*k,y1,-.12),Vector3(.62*k,y1,.84),Vector3(-.62*k,y1,.84)]
		for i in 4: var j := (i+1)%4; var nn: Vector3 = (b[j]-b[i]).cross(u[i]-b[i]).normalized(); var mid: Vector3 = (b[i]+b[j])*.5; nn = nn if nn.dot(Vector3(mid.x,0,mid.z-.25)) > 0 else -nn; g.quad(m,b[i],b[j],u[j],u[i],[Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)],[Color.WHITE,Color.WHITE,Color.WHITE,Color.WHITE],nn)
	cab.call(gl,1.0,.86,1.36); g.box(paint,Vector3(1.28,.07,1.02),Vector3(0,1.385,.36),Vector3.ZERO,.03)
	for x in [-1,1]:
		g.pipe(paint,Vector3(x*.80,.87,-.80),Vector3(x*.62,1.38,-.12),.032,8); g.pipe(paint,Vector3(x*.80,.87,1.26),Vector3(x*.62,1.38,.84),.05,8); g.pipe(paint,Vector3(x*.81,.87,.28),Vector3(x*.63,1.37,.36),.035,8)
		g.box(ch,Vector3(.02,.03,3.9),Vector3(x*.865,.62,0),Vector3.ZERO,.006); g.box(ch,Vector3(.02,.03,.16),Vector3(x*.87,.76,.10)); g.box(ch,Vector3(.02,.03,.16),Vector3(x*.87,.76,1.0)); g.box(paint,Vector3(.16,.12,.1),Vector3(x*.95,.95,-.62),Vector3.ZERO,.03)
		for z in [-1.32,1.36]: g.ring(bl,.345,.05,Vector3(x*.80,.34,z),Vector3(0,0,90),26,8)
		g.box("glow#fff2d8:5",Vector3(.34,.14,.03),Vector3(x*.60,.66,-2.15),Vector3.ZERO,.02); g.box("glow#ff8a20:0.6",Vector3(.14,.1,.03),Vector3(x*.80,.66,-2.13),Vector3.ZERO,.02); g.box("glow#e01808:1.1",Vector3(.42,.15,.03),Vector3(x*.58,.68,2.15),Vector3.ZERO,.02)
	g.box(bl,Vector3(.8,.14,.02),Vector3(0,.66,-2.155)); for i in 5: g.box(ch,Vector3(.78,.01,.02),Vector3(0,.61+i*.026,-2.165),Vector3.ZERO,.003)
	for z in [-2.17,2.17]: g.box(ch,Vector3(1.74,.13,.12),Vector3(0,.44,z),Vector3.ZERO,.04)
	g.box("plain#d8d4c0:0.5",Vector3(.5,.11,.01),Vector3(0,.60,2.165)); g.cyl(ch,.03,.03,.16,Vector3(-.5,.27,2.16),Vector3(90,0,0)); g.pipe(bl,Vector3(-.55,.9,1.5),Vector3(-.6,1.75,1.62),.005,5)
	n.add_child(g.node())
	for x in [-1,1]: for z in [-1.32,1.36]:
		var w := Geo.new(); w.lathe("plain#0c0c0d:0.85",[Vector2(.19,-.1),Vector2(.30,-.1),Vector2(.325,-.07),Vector2(.325,.07),Vector2(.30,.1),Vector2(.19,.1)],Vector3.ZERO,Vector3(0,0,-90*x),26); w.lathe(ch,[Vector2(.2,.085),Vector2(.16,.06),Vector2(.07,.10),Vector2(0,.10)],Vector3.ZERO,Vector3(0,0,-90*x),26)
		var m := w.node(); m.position = Vector3(x*.80,.33,z); n.add_child(m); wheels.append(m)
	for x in [-.6,.6]:
		var l := SpotLight3D.new(); l.position = Vector3(x,.68,-2.3); l.rotation = Vector3(-.045,x*-.04,0); l.spot_range = 62; l.spot_angle = 27; l.spot_attenuation = .7; l.light_energy = 20; l.light_color = Color(1,.90,.72); l.shadow_enabled = x > 0 and Game.quality > 0; l.light_volumetric_fog_energy = 1.4; n.add_child(l)
	brake_m = StandardMaterial3D.new(); var rl := OmniLight3D.new(); rl.light_color = Color(1,.08,.03); rl.omni_range = 5; rl.light_energy = .7; rl.position = Vector3(0,.7,2.6); n.add_child(rl); n.set_meta("rl",rl); return n
func make_rain() -> void:
	var n: int = [500,1100,2200][Game.quality]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(1,1); mm.mesh = q; mm.instance_count = n
	for i in n: mm.set_instance_custom_data(i, Color(randf(),randf(),randf(),randf())); mm.set_instance_transform(i, Transform3D())
	var m := MultiMeshInstance3D.new(); m.multimesh = mm; rain = Mats.shader("rain"); m.material_override = rain; m.custom_aabb = AABB(Vector3(-9e3,-9e3,-9e3),Vector3(18e3,18e3,18e3)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)

func place_car(k: float) -> void:
	var t := fr(s); var y := .06*(1-pow(clampf(lat/3.9,-1,1),2)) if absf(lat) < 3.9 else gh(s,lat); car.position = t*Vector3(lat,y,0); var b := t.basis*Basis(Vector3.UP,-yaw)*Basis(Vector3.FORWARD,yaw*v*.006); car.basis = car.basis.orthonormalized().slerp(b.orthonormalized(),k)
func cam_to(k: float) -> void:
	var t := fr(s-6.3); var p := t*Vector3(lat*.72,2.15,0); cam.position = cam.position.lerp(p,k)+Vector3(randf()-.5,randf()-.5,0)*shake*.12; var look := fr(s+9)*Vector3(lat*.55,.9,0)
	if over and calm and retales: look = retales.global_position+Vector3(0,1.6,0)
	cam.look_at(look)
func _physics_process(d: float) -> void:
	time += d; shake = maxf(0,shake-d*2)
	var st := Input.get_axis("left","right"); var gas := Input.is_action_pressed("up"); var br := Input.is_action_pressed("down") or Input.is_action_pressed("brake")
	if Game.touch: st = hud.touch.steer; br = hud.touch.brake; gas = not br
	if bot: gas = true; st = clampf((aim()-lat)*.9-yaw*2.2,-1,1)
	if hud.modal or get_tree().paused: st = 0
	var mx := 25.0 if escape else 23.0; var off := absf(lat) > 4.0
	if over: gas = false; br = not escape or calm; st = clampf(-lat*.3-yaw*2,-1,1)
	v += ((7.5*(1-v/mx) if gas else -1.6)-(13.0 if br else 0.0)-(6.0 if off and v > 7 else 0.0))*d; v = maxf(0.0 if over or not escape else 2.0, v)
	yaw = lerpf(yaw, st*.30*clampf(v/7,0,1), 1-exp(-3.4*d)); var curve := (c(s+3)-c(s)).normalized().cross((c(s)-c(s-3)).normalized()).y
	lat += sin(yaw)*v*d*1.05+curve*v*d*1.9
	if absf(lat) > 6.6: lat = 6.6*signf(lat); if v > 9: v *= .55; shake = 1; Sfx.play("crash",-3)
	if off and v > 6: shake = maxf(shake,.18)
	s += cos(yaw)*v*d
	for o in obst:
		if not o.hit and absf(o.s-s) < 2.2 and absf(o.x-lat) < o.w+.5: o.hit = true; v *= .28; shake = 1.6; Sfx.play("crash",2); hud.pain(.6)
	place_car(1-exp(-12*d)); cam_to(1-exp(-7*d))
	for i in 4: wheels[i].rotation.x -= v*d/.33; wheels[i].rotation.y = -yaw*1.3 if i % 2 == 0 else 0.0
	if rear: rear.global_transform = car.global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3(0,1.45,2.2)); rear.rotation.x = .02
	eng.pitch_scale = .7+v*.036+(.12 if gas else 0.0); car.get_meta("rl").light_energy = 2.6 if br else .7
	rain.set_shader_parameter("cam",cam.global_position); rain.set_shader_parameter("vel",-car.global_basis.z*v)
	bolt -= d; bolt_l = maxf(0,bolt_l-d*3.2)
	if bolt < 0: bolt = randf_range(7,15); bolt_l = 1.0; get_tree().create_timer(randf_range(.4,1.6)).timeout.connect(func(): Sfx.play("thunder",-3))
	sun.light_energy = .24+bolt_l*(1.6 if fmod(bolt_l*9,1.0) > .35 else .5); hud.fx(clampf(1-(s-rs)/16.0,0,.8) if escape and not over else 0.0,0,0,d)
	if not over and escape: chase(d)
	if not escape: tale()
	if not over and s > L-24 and not escape: over = true; hud.goal(""); Sfx.play("swell",-4)
	if over and not escape and v < .3 and not calm: calm = true; finished.emit()
	if not over and escape and s > L: over = true; Sfx.chase(false); finished.emit()
	if over and escape: dawn(d)
func aim() -> float:
	for o in obst: if o.s > s-2 and o.s < s+38: return -signf(o.x)*2.0
	return 1.5
func chase(d: float) -> void:
	var gap := s-rs; var rv := clampf(16.5+(gap-16)*.34, 13.0, 27.0); if time < 3: rv = 9
	rs += rv*d; var t := fr(rs); var x := lerpf(retales.get_meta("x",0.0), lat*.8, 1-exp(-1.6*d)); retales.set_meta("x",x); retales.position = t*Vector3(x,.05,0); retales.rotation.y = lerp_angle(retales.rotation.y,atan2(-t.basis.z.x,-t.basis.z.z),.2); retales.walk_steps(rv*d*.55)
	if good and s > L*.72 and not calm: calm = true; Sfx.chase(false); Sfx.ambience("rain",-12,"nana",0); retales.anim = "calm"; retales.jaw = 0.0; hud.sub("Radio del coche","Suena la nana de Alba. Detrás de ti, los pasos se detienen.",7.0); over = true; finished.emit(); return
	if fmod(time,4.0) < d: retales.say("growl%d" % (randi()%3),6.0)
	hud.goal("¡Pisa a fondo! Retales está a %d metros" % int(maxf(0,gap)))
	if gap < 2.2: over = true; hud.goal(""); died.emit()
func tale() -> void:
	var at := [90.0,330.0,560.0]
	if said < 3 and s > at[said]: hud.sub("",Levels.INTRO[said],7.5); said += 1
func dawn(d: float) -> void:
	var sm: ProceduralSkyMaterial = env.sky.sky_material; var k := 1-exp(-.16*d); sm.sky_top_color = sm.sky_top_color.lerp(Color(.16,.24,.42),k); sm.sky_horizon_color = sm.sky_horizon_color.lerp(Color(1.0,.52,.26),k); sm.ground_horizon_color = sm.ground_horizon_color.lerp(Color(.5,.3,.2),k); env.ambient_light_energy = lerpf(env.ambient_light_energy,.55,k); env.fog_light_color = env.fog_light_color.lerp(Color(.55,.36,.27),k)
	if not calm and v < 12: v = 12
