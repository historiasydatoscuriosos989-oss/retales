extends Node
# Prueba automatica: capturas de cada zona ("--test=shots") o partida completa con la logica real ("--test=play")
var main: Node
var out := OS.get_environment("RETALES_SHOTS")+"/" if OS.has_environment("RETALES_SHOTS") else "user://shots/"
var bad := 0
func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; run()
	if arg("movil","0") == "1": Game.touch = true; Game.phone.call_deferred(); Game.lite = true
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--"+k+"="): return a.split("=")[1]
	return d
func wait(n: int) -> void: for i in n: await get_tree().process_frame
func shot(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(out+n+".jpg",.9)
func run() -> void:
	await wait(2); DirAccess.make_dir_recursive_absolute(out); var m := arg("test","play")
	if m == "shots": await shots(arg("s","all"))
	elif m == "sim": await sim(arg("s","drive"))
	else: await play(int(arg("from","1")), int(arg("to","5")))
	print("FIN fallos=", bad); get_tree().quit(bad)
func level(i: int) -> Level:
	await main.wipe(); var l := Level.new(); main.stage = l; main.add_child(l); l.setup(i,main.hud); main.hud.player = l.player; main.hud.play_ui.visible = true; main.hud.fader.color.a = 0; l.update_goal(); return l
func shots(w: String) -> void:
	var pf := arg("p","")
	if w == "c":
		main.clear_screen(); main.hud.fader.color.a = 0; var n := Node3D.new(); main.add_child(n); var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.05,.05,.06); e.ambient_light_source = 2; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = .25; e.tonemap_mode = 3; we.environment = e; n.add_child(we)
		var k := SpotLight3D.new(); k.position = Vector3(-2,3.6,4); n.add_child(k); k.look_at(Vector3(0,1.4,0)); k.light_energy = 14; k.spot_range = 14; k.spot_angle = 50; k.shadow_enabled = true; var r := OmniLight3D.new(); r.position = Vector3(2,2.6,-2); r.light_color = Color(.5,.65,1); r.light_energy = 3; n.add_child(r)
		var i := 0
		for a in ["idle","run","lunge"]:
			var c := Creature.new(); n.add_child(c); c.position.x = (i-1)*1.9-1.0; c.state = Creature.SCRIPT; c.anim = a; c.set_physics_process(false); c.step_acc = .35; c.jaw = [0.0,.8,1.2][i]; for z in 30: c.pose(.05)
			i += 1
		for j in 3: var d := Geo.bin_node("doll%d" % j); d.position = Vector3(2.4+j*.75,0,.6); d.scale = Vector3.ONE*1.4; n.add_child(d); var p := Geo.bin_node("plush%d" % j); p.position = Vector3(2.5+j*.65,0,1.7); p.scale = Vector3.ONE*1.4; n.add_child(p)
		var cam := Camera3D.new(); n.add_child(cam); cam.make_current(); cam.fov = 42; cam.position = Vector3(.5,1.7,7.2); cam.look_at(Vector3(.4,1.35,0)); await wait(6); await shot(pf+"c0"); cam.position = Vector3(-2.6,2.35,1.5); cam.look_at(Vector3(-2.9,2.3,0)); await wait(4); await shot(pf+"c1"); cam.position = Vector3(3.1,.9,2.3); cam.look_at(Vector3(3.1,.6,.6)); await wait(4); await shot(pf+"c2"); return
	if w in ["all","ui"]: main.pick(); await wait(4); await shot(pf+"pick"); Game.touch = arg("touch","0") == "1"; await main.menu(); await wait(14); await shot(pf+"menu")
	if w == "touch":
		Game.touch = true; main.clear_screen(); var l: Level = await level(1); l.player.has_uv = true; l.power = true; l.player.global_position = l.P(1,2.6); l.player.rotation.y = 0; await wait(10); await shot(pf+"touch"); main.pause_ui(); await wait(4); await shot(pf+"pause"); main.controls(main.pause_ui); await wait(4); await shot(pf+"ctl"); main.settings(main.pause_ui); await wait(4); await shot(pf+"set"); main.clear_screen(); main.hud.keypad("4719",func(): pass); await wait(4); await shot(pf+"key"); main.hud.close_modal(); main.hud.simon(func(_o): pass); await wait(4); await shot(pf+"simon")
	if w in ["all","drive"]:
		for e in [false,true]:
			main.clear_screen(); await main.wipe(); var d := Drive.new(); main.stage = d; main.add_child(d); d.setup(main.hud,e); d.bot = true; main.hud.fader.color.a = 0; main.hud.play_ui.visible = true; main.hud.touch.mode = "drive"; d.s = 170; d.rs = 158; d.v = 14; d.place_car(1); d.cam_to(1); await wait(8); await shot(pf+"drive%d" % int(e))
			if not e: d.s = d.L-30; d.v = 6; d.place_car(1); d.cam_to(1); await wait(6); await shot(pf+"factory")
			else: d.cam.current = false; d.set_physics_process(false); d.cam.current = true; d.cam.position = d.fr(d.rs+5)*Vector3(1.3,1.7,0); d.cam.look_at(d.retales.position+Vector3(0,1.6,0)); await wait(5); await shot(pf+"drive_back")
	var V := {0:[[12,14,0,0],[4,5.2,-1.57,0],[16,3.2,.5,-.1]],1:[[4,14,0,0],[13,9,-.6,.05],[22,4,2.2,-.05]],2:[[2,6.4,-1.3,0],[10,12.6,-.6,0],[17,3.6,.6,-.1]],3:[[8,13,.4,0],[3,8,-1.57,0]],4:[[13,9,.6,.05],[26,6,-1.57,0]]}
	for i in V:
		if w != "all" and w != "l%d" % i: continue
		main.clear_screen(); var l: Level = await level(i); if arg("pow","1") == "1": l.power = true
		for k in V[i].size():
			var q: Array = V[i][k]; l.player.global_position = l.P(q[0],q[1]); l.player.rotation.y = q[2]; l.player.pitch = q[3]
			if i in [1,3] and k == 1 or i == 4 and k == 0: l.retales.visible = true; l.retales.set_physics_process(false); l.retales.position = l.player.global_position-l.player.global_basis.z*4.6+l.player.global_basis.x*.5; l.retales.position.y = 0; l.retales.face(l.player.global_position,1); l.retales.anim = "run"; l.retales.jaw = 1; for z in 20: l.retales.pose(.05)
			await wait(int(arg("n","10"))); await shot(pf+"l%d_%d" % [i,k])
		if i == 1: l.on_caught(); await wait(24); await shot(pf+"death")
func reach(l: Level) -> Dictionary:
	var seen := {}; var st := l.nearest_free(l.cell(l.player.global_position)); var q := [st]; seen[st] = true
	while q:
		var c: Vector2i = q.pop_back()
		for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			var n: Vector2i = c+d
			if not seen.has(n) and l.astar.region.has_point(n) and not l.astar.is_point_solid(n): seen[n] = true; q.append(n)
	return seen
func check(ok: bool, t: String) -> void: print("  ok   " if ok else "  FALLO ", t); if not ok: bad += 1
var fis := false
var secs := 0.0
var film_t := 1.0
var side := 1.0
func step() -> void:
	if main.stage is Level: main.stage.player.health = 100
	await get_tree().physics_frame; secs += 1.0/60
	if arg("film","") != "" and secs >= film_t:
		film_t = secs+float(arg("cada","9")); await shot(arg("film","")+"%03d" % int(secs))
func face(l: Level, p: Vector3) -> void:
	var v := p-l.player.cam.global_position; l.player.rotation.y = atan2(-v.x,-v.z); l.player.pitch = clampf(atan2(v.y,Vector2(v.x,v.z).length()),-1.4,1.4)
func walk_to(l: Level, t: Dictionary, re: Dictionary) -> bool:   # como una persona: andar, abrir puertas, mirar, usar
	var tc := l.cell(t.p); var cs := []
	for dx in range(-1,2): for dz in range(-1,2): if absi(dx)+absi(dz) < 2 and re.has(tc+Vector2i(dx,dz)): cs.append(tc+Vector2i(dx,dz))
	cs.sort_custom(func(a,b): return l.find_path(l.player.global_position,l.P(a.x,a.y)).size() < l.find_path(l.player.global_position,l.P(b.x,b.y)).size())
	for c in cs:
		var goal := l.P(c.x,c.y); var pth := l.find_path(l.player.global_position,goal); var k := 0; var t0 := secs; var last := l.player.global_position; var tl := secs
		while k < pth.size() and secs-t0 < 90:
			if (l.player.global_position-t.p).length() < 2.6 and int(secs*60)%12 == 0:
				face(l,t.p); await get_tree().process_frame; await get_tree().process_frame
				if l.best() == t: l.player.touch_move = Vector2.ZERO; return true
			var q := pth[k]; q.y = l.player.global_position.y; var v := q-l.player.global_position
			if v.length() < .35: k += 1; continue
			l.player.rotation.y = atan2(-v.x,-v.z); l.player.pitch = 0; l.player.touch_move = Vector2(0,-1); await step()
			if secs-tl > .8:
				if last.distance_to(l.player.global_position) < .25:
					var b := l.best()
					if b and b.t == "door" and not b.open and not b.locked: l.use(b); l.player.touch_move = Vector2.ZERO; for z in 50: await step()
					elif secs-t0 > 40: print("  atascado en ",l.player.global_position," hacia ",pth[k]," frozen=",l.player.frozen," busy=",l.player.busy," modal=",l.hud.modal != null," muerto=",l.player.dead," vida=",l.player.health," flags=",l.flags.keys()); break
					else:   # rodear el mueble
						side = -side; l.player.touch_move = Vector2(side,.35); for z in 30+randi()%25: await step()
						l.player.touch_move = Vector2(side*.5,-1); for z in 25: await step()
						if k < pth.size()-1 and l.player.global_position.distance_to(pth[k]) < 1.0: k += 1
				last = l.player.global_position; tl = secs
		l.player.touch_move = Vector2.ZERO; for z in 8: await step()
		face(l,t.p); for z in 6: await step()
		face(l,t.p); await get_tree().process_frame; await get_tree().process_frame
		if l.best() == t: return true
		for z in 90:
			face(l,t.p); l.player.touch_move = Vector2(0,-1); await step(); if z % 10 == 0: await get_tree().process_frame; await get_tree().process_frame
			if l.best() == t: l.player.touch_move = Vector2.ZERO; return true
		l.player.touch_move = Vector2.ZERO
	return false
func play(a: int, b: int) -> void:   # recorre cada nivel usando solo lo alcanzable
	Game.tapes = {}; fis = arg("fisico","0") == "1"
	if fis: Engine.time_scale = 6; Engine.max_physics_steps_per_frame = 60; Engine.physics_ticks_per_second = 360
	for i in range(a-1,b):
		var l: Level = await level(i); print("Nivel ",i+1," ",l.D.name); var done := [false]; l.finished.connect(func(): done[0] = true); l.player.health = 1e9; l.player.frozen = not fis; secs = 0.0; film_t = 1.0; var miss := {}
		for z in l.Hh: for x in l.W: if l.C(x,z) in [".","l","b","o","w","d","k"] and not l.astar.is_point_solid(Vector2i(x,z)): miss[Vector2i(x,z)] = true
		if l.retales: l.retales.caught.disconnect(l.on_caught)
		for r in 60:
			if done[0]: break
			var re := reach(l); for c in re: miss.erase(c)
			var acted := false
			for t in l.things.duplicate():
				if t.t in ["locker"] or t.get("used",false) or (t.t == "door" and not (t.locked or t.has("exit"))): continue
				var near := false; for dx in range(-1,2): for dz in range(-1,2): if absi(dx)+absi(dz) < 2 and re.has(l.cell(t.p)+Vector2i(dx,dz)): near = true
				if not near: continue
				if t.t == "door":
					if t.e.has("code"): if l.flags.has("lift") or not l.player.has_uv: continue
					elif t.e.has("never"): continue
					if t.has("exit") and l.things.any(func(o): return o.t == "tape"): continue
				if t.t == "musicbox":
					if l.count.get("cilindro",0) < 4 or l.flags.has("song"): continue
					l.use(t); check(l.hud.modal != null,"se abre la caja de musica"); await get_tree().create_timer(.05).timeout; l.hud.close_modal(); l.on_flag("song"); acted = true; continue
				if t.t == "fusebox" and (l.count.get("fusible",0) <= l.count.get("puestos",0)): continue
				if t.t == "flever": l.retales.visible = true; l.retales.position = l.furnaces[t.e.i].p; l.retales.position.y = 0; t.cd = 0.0
				if fis:
					var ok: bool = await walk_to(l,t,re)
					if not ok: check(false,"a mano: %s %s en %s; jugador en %s, ve %s" % [t.t,t.get("l",""),l.cell(t.p),l.cell(l.player.global_position),l.best().get("l","nada")]); l.player.global_position = Vector3(t.p.x,0,t.p.z)
					if done[0]: break
				else: l.player.global_position = Vector3(t.p.x,0,t.p.z)
				l.use(t); acted = true; if done[0]: break
				if t.t == "door" and t.e.has("code") and l.hud.modal: for k in t.e.code: press(l.hud.modal,k)
				await wait(2)
			l.time += 4.0; for e in l.events: e[0] -= 0; await wait(3)
			if not acted and r > 14: break
		if fis: print("  andando %.0f s" % secs)
		if not done[0]: print(l.flags,l.count,l.things.filter(func(t): return t.has("exit")).map(func(t): return [t.locked,t.c,l.ending]))
		check(done[0],"se puede terminar"); check(miss.is_empty(),"todo el suelo es accesible %s" % str(miss.keys().slice(0,8))); check(l.things.filter(func(t): return t.t in ["item","tape","valve","battery"] and not t.get("used",false)).is_empty(),"todos los objetos se alcanzan"); check(l.uvmarks.size() == (4 if i == 1 else 0),"marcas UV"); check(l.ways.all(func(p): return reach(l).has(l.cell(p))),"rutas de Retales")
	if a == 1 and b == 5: check(Game.tapes.size() == 10,"diez cintas: %d" % Game.tapes.size())
func press(n: Node, k: String) -> void:
	if n is Button and n.text == k: n.pressed.emit(); return
	for c in n.get_children(): press(c,k)

func until(f: Callable, secs: float) -> float:
	var t := 0.0
	while t < secs and not f.call(): await get_tree().physics_frame; t += 1.0/60
	return t
func sim(w: String) -> void:   # fisica e inteligencia reales, sin graficos, a camara rapida
	Engine.time_scale = 6; Engine.max_physics_steps_per_frame = 60; Engine.physics_ticks_per_second = 360
	if w == "drive":
		for e in [false,true]:
			main.clear_screen(); await main.wipe(); var d := Drive.new(); main.stage = d; main.add_child(d); d.setup(main.hud,e); d.bot = true; var r := {"f":false,"d":false}; d.finished.connect(func(): r.f = true); d.died.connect(func(): r.d = true); var g := [99.0]
			var t := await until(func(): g[0] = minf(g[0], d.s-d.rs); return r.f or r.d, 200); print("  tiempo %.0f s, distancia minima %.0f m, golpes %d" % [t,g[0],d.obst.filter(func(o): return o.hit).size()]); check(r.f and not r.d,"trayecto %s completo" % ("huida" if e else "llegada"))
		main.clear_screen(); await main.wipe(); var q := Drive.new(); main.stage = q; main.add_child(q); q.setup(main.hud,true); var dd := [false]; q.died.connect(func(): dd[0] = true); await until(func(): return dd[0], 60); check(dd[0],"si no conduces, te alcanza")
	if w == "ia":
		var l: Level = await level(1); var p := l.player; var c := l.retales; c.caught.disconnect(l.on_caught); var got := [0]; c.caught.connect(func(): got[0] += 1)
		p.global_position = l.P(1,13.0); c.visible = true; c.position = l.P(21,4); c.set_state(Creature.PATROL); var a := c.position; await until(func(): return c.position.distance_to(a) > 6, 40); check(c.position.distance_to(a) > 6,"patrulla")
		p.global_position = l.P(21,9); c.set_state(Creature.PATROL); c.position = l.P(21,2.0); l.player.crouching = false; c.hear(p.global_position,30); check(c.state == Creature.INVESTIGATE,"oye el ruido"); await until(func(): return c.state == Creature.CHASE,25); check(c.state == Creature.CHASE,"te ve y persigue")
		var ok := c.flashed(p.global_position); check(ok or c.position.distance_to(p.global_position) > 10,"flash"); if ok: check(c.state == Creature.STUN,"aturdido"); await until(func(): return c.state != Creature.STUN,8); check(c.state == Creature.CHASE,"se recupera")
		var t := await until(func(): return got[0] > 0,25); check(got[0] > 0,"te atrapa (%.0f s)" % t)
		c.state = Creature.STILL; c.set_state(Creature.PATROL); c.position = l.P(14,9); var lk: Dictionary = l.things.filter(func(x): return x.t == "locker")[0]; p.global_position = lk.out; p.hide_in(lk); got[0] = 0; c.lost = 0; await until(func(): return got[0] > 0,45); check(got[0] == 0,"la taquilla protege")
		p.unhide(); await get_tree().physics_frame; c.visible = false; c.state = Creature.STILL; p.global_position = l.P(2,13); p.rotation.y = 0; p.busy = 0; p.frozen = false; var o := p.global_position; p.touch_move = Vector2(0,-1); await until(func(): return false,1.2); p.touch_move = Vector2.ZERO; check(o.distance_to(p.global_position) > 1.5 and p.global_position.y < .3,"el jugador anda %.1f m" % o.distance_to(p.global_position))
		p.global_position = l.P(1,13); p.touch_move = Vector2(-1,0); await until(func(): return false,2.0); p.touch_move = Vector2.ZERO; check(l.C(l.cell(p.global_position).x,l.cell(p.global_position).y) != "#","no atraviesa muros")
		var m: Level = await level(2); m.player.global_position = m.P(5,7); m.player.rotation.y = PI/2+PI; var dl: Dictionary = m.dolls.filter(func(x): return x.home.distance_to(m.P(2,7)) < 1)[0]; dl.act = true; var h := m.player.health; await until(func(): return m.player.health < h-10,25); check(m.player.health < h-5,"los Pequenos atacan por la espalda")
	if w == "horno":
		var l: Level = await level(4); var p := l.player; p.global_position = l.P(17,2); await until(func(): return l.retales.visible,8); check(l.retales.visible,"Retales aparece en el horno"); l.retales.caught.disconnect(l.on_caught)
		var n := 0
		for t in l.things.filter(func(x): return x.t == "flever"):
			p.global_position = l.furnaces[t.e.i].p; l.retales.state = Creature.STILL; l.retales.set_state(Creature.CHASE); l.retales.last_seen = p.global_position; l.retales.lost = 9; await until(func(): return l.retales.global_position.distance_to(l.furnaces[t.e.i].p) < 3.4,30); l.use(t); n += 1; check(l.retales.burned == n,"quemadura %d" % n); await until(func(): return false,5)
		check(l.flags.has("dead") and l.timer > 0,"cuenta atras en marcha"); l.player.health = 1e9; var out: Dictionary = l.things.filter(func(x): return x.has("exit"))[0]; var pth := l.find_path(l.P(3,10), out.p); print("  camino de huida %d m, tiempo 75 s" % (pth.size()*2)); check(pth.size() > 10 and pth.size()*2/3.9 < 60,"huida posible")
	if w == "flujo":
		var txt := func() -> String: return "|".join(main.screen.find_children("*","",true,false).filter(func(x): return x is Label or x is Button).map(func(x): return x.text)) if main.screen else ""
		var press := func(t: String) -> bool:
			for b in main.screen.find_children("*","Button",true,false): if b.text == t: b.pressed.emit(); return true
			return false
		Game.touch = arg("touch","0") == "1"; await main.menu(); check(press.call("Nueva partida"),"menu: nueva partida"); await until(func(): return main.stage is Drive and not main.busy,40); check(main.stage is Drive,"empieza la carretera"); main.stage.bot = true
		await until(func(): return main.stage is Level and not main.busy and main.stage_i == 1,140); check(main.stage is Level and main.stage_i == 1,"al llegar se entra en el vestibulo")
		main.pause(); check(get_tree().paused,"pausa"); check(press.call("Seguir") and not get_tree().paused,"seguir")
		await main.go(2); var l: Level = main.stage; l.on_caught(); await until(func(): return main.screen != null and "Ya eres parte" in txt.call(),20); check("Volver a intentarlo" in txt.call(),"pantalla de muerte"); check(press.call("Volver a intentarlo"),"reintentar"); await wait(5); check(not l.player.dead and l.player.health > 99 and main.stage == l and main.screen == null,"sigues donde estabas"); check(Game.deaths > 0,"cuenta muertes")
		for good in [false,true]:
			Game.tapes = {}; if good: for i in 10: Game.tapes["t%d" % i] = true
			main.busy = false; await main.go(6); main.stage.bot = true; await until(func(): return main.screen != null and "Volver al menú" in txt.call(),220); check(("La nana" if good else "Amanece") in txt.call(),"final %s" % ("bueno" if good else "normal")); check(press.call("Volver al menú"),"vuelve al menu"); await until(func(): return "Nueva partida" in txt.call(),20); check("Continuar: La huida" in txt.call(),"continuar disponible")
	if w == "nana":
		await level(2); var won := [0]; var hud: Hud = main.hud; hud.simon(func(_o): won[0] += 1); var song := [0,1,3,2,1]
		var bs: Array = hud.modal.find_children("*","Button",true,false).slice(0,5); var said := func(t: String) -> bool: return hud.modal and hud.modal.find_children("*","Label",true,false).any(func(x): return x.text == t)
		await until(func(): return said.call("Ahora tú"),8); bs[4].pressed.emit(); check(said.call("No era así"),"fallo detectado")
		for n in [3,4,5]:
			await until(func(): return not said.call("Ahora tú"),2); await until(func(): return said.call("Ahora tú"),12)
			for q in n: bs[song[q]].pressed.emit(); await until(func(): return false,.2)
		await until(func(): return won[0] > 0,4); check(won[0] == 1 and hud.modal == null,"nana completa")
		hud.simon(func(_o): won[0] += 1); await until(func(): return false,1.0); hud.close_modal(); await until(func(): return false,4); check(won[0] == 1,"se puede dejar a medias")
	if w == "huecos":   # rejilla de 20 cm con la capsula del jugador y 10 cm de margen
		var i := int(arg("n","0")); var l: Level = await level(i); l.player.frozen = true; l.player.global_position.y = 50; for k in 3: await get_tree().physics_frame
		var sp := l.get_world_3d().direct_space_state; var pq := PhysicsShapeQueryParameters3D.new(); var cs := CapsuleShape3D.new(); cs.radius = .40; cs.height = 1.5; pq.shape = cs; pq.collision_mask = 1; pq.exclude = [l.player.get_rid()]
		for d in l.things.filter(func(x): return x.t == "door"): d.cs.disabled = true
		await get_tree().physics_frame; await get_tree().physics_frame; var G := .2; var free := func(c: Vector2i) -> bool: pq.transform.origin = Vector3(c.x*G,1.05,c.y*G); return sp.intersect_shape(pq,1).is_empty()
		var st: Array = [l.cell(l.start)]
		var a := Vector2i(roundi(l.P(st[0].x,0).x/G),roundi(l.P(0,st[0].y).z/G)); var seen := {a:true}; var q := [a]
		while q:
			var c: Vector2i = q.pop_back()
			for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]: var n: Vector2i = c+d; if not seen.has(n) and l.C(floori(n.x*G/l.S),floori(n.y*G/l.S)) not in ["#"," "]: var f: bool = free.call(n); seen[n] = f; if f: q.append(n)
		var cells := {}; for c in seen: if seen[c]: cells[l.cell(Vector3(c.x*G,0,c.y*G))] = true
		var miss := []; for z in l.Hh: for x in l.W: if l.astar.region.has_point(Vector2i(x,z)) and not l.astar.is_point_solid(Vector2i(x,z)) and not cells.has(Vector2i(x,z)): miss.append("(%d,%d)%s" % [x,z,l.C(x,z)])
		check(miss.is_empty(),"nivel %d: se pasa con holgura a todas las casillas; faltan %s" % [i+1," ".join(miss)])
		for d in l.things.filter(func(x): return x.t == "door"):
			var c := l.cell(d.p); var n := 0; for v in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]: if cells.has(c+v): n += 1
			if n < 2 and not d.has("exit") and not d.e.has("never"): check(false,"puerta %s con un lado tapado" % c)
	if w == "pulsar":   # pulsaciones reales con raton y dedo, cortas y largas
		Engine.time_scale = 1
		for mode in ["raton","dedo"]:
			for hold in [1,6,60]:
				main.pick(); await wait(5); var b: Button = main.screen.find_children("*","Button",true,false)[0]; var hit := [false]; for c in b.pressed.get_connections(): b.pressed.disconnect(c.callable)
				b.pressed.connect(func(): hit[0] = true); var pos: Vector2 = get_viewport().get_final_transform()*(b.get_global_transform_with_canvas()*(b.size/2))
				for down in [true,false]:
					var e: InputEvent
					if mode == "raton": e = InputEventMouseButton.new(); e.button_index = 1; e.position = pos; e.global_position = pos
					else: e = InputEventScreenTouch.new(); e.position = pos
					e.pressed = down; Input.parse_input_event(e); await wait(hold)
				await wait(3); check(hit[0],"%s, %d fotogramas" % [mode,hold])
	if w == "bugs":   # fallos encontrados por jugadores
		var l: Level = await level(3); l.retales.caught.disconnect(l.on_caught); await until(func(): return l.retales.visible,12); check(l.retales.visible and l.retales.state != Creature.STILL,"nivel 4: Retales aparece")
		l = await level(1); var p := l.player; var c := l.retales; c.caught.disconnect(l.on_caught); var got := [0]; c.caught.connect(func(): got[0] += 1)
		var lk: Dictionary = l.things.filter(func(x): return x.t == "locker")[0]; p.global_position = lk.out; c.visible = true; var far := l.find_path(lk.out,l.P(14,9)); c.position = far[mini(2,far.size()-1)]; print("  distancia al esconderse %.1f m" % c.position.distance_to(lk.out)); c.set_state(Creature.CHASE); c.last_seen = lk.out; c.lost = 2.6; p.hide_in(lk); await until(func(): return got[0] > 0,40); check(got[0] == 0,"esconderse a mas de 3 m salva")
		p.unhide(); c.visible = false; c.state = Creature.STILL; p.busy = 0
		Game.touch = true; main.busy = false; main.clear_screen(); main.stage_i = 2; main.hud.play_ui.visible = true; var tc: Hud.Touch = main.hud.touch; tc.mode = "walk"; var xf := get_viewport().get_final_transform()
		var ev := func(i: int, pos: Vector2, down: bool): var e := InputEventScreenTouch.new(); e.index = i; e.position = xf*pos; e.pressed = down; Input.parse_input_event(e)
		var dr := func(i: int, pos: Vector2): var e := InputEventScreenDrag.new(); e.index = i; e.position = xf*pos; Input.parse_input_event(e)
		ev.call(0,Vector2(200,500),true); await wait(4); dr.call(0,Vector2(200,430)); await wait(4); check(p.touch_move.y < -.5,"palanca tactil mueve")
		main.hud.keypad("4719",func(): pass); await wait(3); ev.call(0,Vector2(200,430),false); await wait(4); check(tc.stick == -1 and p.touch_move == Vector2.ZERO,"soltar con un panel abierto suelta la palanca"); main.hud.close_modal(); await wait(3)
		ev.call(1,Vector2(200,500),true); await wait(4); check(tc.stick == 1,"la palanca vuelve a funcionar"); ev.call(1,Vector2(200,500),false); await wait(4)
		main.pause(); var lamp := p.lamp_on; var lb: Array = tc.btns().filter(func(b): return b[0] == "lamp")[0]; ev.call(0,lb[1],true); await wait(4); ev.call(0,lb[1],false); await wait(4); check(p.lamp_on == lamp,"en pausa no se pulsan los botones de juego")
		get_window().size = Vector2i(400,800); await wait(8); check(main.screen != null and main.screen.find_children("*","Button",true,false).all(func(b): return Rect2(Vector2.ZERO,get_viewport().get_visible_rect().size).encloses(b.get_global_rect())),"al girar el movil los botones caben"); main.pause()
	if w == "peso":   # coste de cada zona para el movil
		Engine.time_scale = 1
		if arg("movil","0") == "1": Game.touch = true; Game.phone()
		for i in 7:
			await main.go(i); await wait(12); var R := RenderingServer; print("PESO %d llamadas=%d triangulos=%dk vram=%dMB texturas=%dMB luces=%d escala=%.2f" % [i,R.get_rendering_info(R.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),R.get_rendering_info(R.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)/1000,R.get_rendering_info(R.RENDERING_INFO_VIDEO_MEM_USED)/1048576,R.get_rendering_info(R.RENDERING_INFO_TEXTURE_MEM_USED)/1048576,main.stage.find_children("*","Light3D",true,false).size(),get_viewport().scaling_3d_scale])
	if w == "gordos":
		for i in [0,2]:
			var l: Level = await level(i); var by := {}
			for m in l.find_children("*","MeshInstance3D",true,false):
				if not m.mesh: continue
				var tr := 0; for s in m.mesh.get_surface_count(): var a: Array = m.mesh.surface_get_arrays(s); tr += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[0].size())/3
				var k: String = "%d_%s" % [m.mesh.get_instance_id()%100000,str(m.mesh.get_aabb().size.snapped(Vector3.ONE*.1))]; if not by.has(k): by[k] = [0,0,m.mesh.get_surface_count()]
				by[k][0] += tr; by[k][1] += 1
			var ks := by.keys(); ks.sort_custom(func(a,b): return by[a][0] > by[b][0]); print("GORDO nivel ",i+1," mallas ",by.values().reduce(func(a,b): return a+b[1],0)); for k in ks.slice(0,12): print("GORDO  ",k,"  tri=",by[k][0]," copias=",by[k][1]," superficies=",by[k][2])
