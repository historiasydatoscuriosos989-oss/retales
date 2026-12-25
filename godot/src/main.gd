extends Node
# Flujo: plataforma -> menu -> carretera -> 5 niveles -> huida -> final
var hud: Hud
var stage: Node
var voices: Dictionary
var screen: Control
var paused := false
var stage_i := -1      # 0 carretera, 1..5 niveles, 6 huida
var busy := false
const STAGES := ["La carretera","El vestíbulo","La línea de montaje","La guardería","El sótano inundado","El horno","La huida"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Game.main = self; voices = JSON.parse_string(FileAccess.get_file_as_string("res://voices.json"))
	hud = Hud.new(); add_child(hud); get_window().size_changed.connect(fit); fit()
	for a in OS.get_cmdline_user_args(): if a.begins_with("--test") and ResourceLoader.exists("res://test/bot.gd"): var t: Node = load("res://test/bot.gd").new(); t.main = self; add_child(t); return
	pick()
var remake := Callable()
var was_wide := true
func fit() -> void:
	if screen and remake.is_valid() and wide() != was_wide: remake.call_deferred()
	was_wide = wide(); var z := get_window().size; get_window().content_scale_size = Vector2i(720,1280) if z.y > z.x else Vector2i(1280,720)
func show_screen(back := .0, again := Callable()) -> VBoxContainer:
	remake = again
	if screen: screen.queue_free()
	screen = Control.new(); Ui.full(screen); hud.root.add_child(screen); if back > 0: screen.add_child(Ui.rect(Color(.045,.032,.026,back)))
	var c := CenterContainer.new(); Ui.full(c); screen.add_child(c); var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation",16); c.add_child(v); return v
func clear_screen() -> void: if screen: screen.queue_free(); screen = null
func wide() -> bool: return get_window().size.x >= get_window().size.y

class Device extends Ui.Patch:   # tarjeta grande con dibujo del dispositivo
	var kind := ""
	func _draw() -> void:
		super(); var c := Vector2(size.x/2,size.y*.40); var col := Ui.CREAM
		if kind == "movil":
			draw_rect(Rect2(c-Vector2(82,46),Vector2(164,92)),col,false,5); draw_circle(c+Vector2(-48,12),17,Color(col,.35)); draw_arc(c+Vector2(-48,12),17,0,TAU,28,col,3); draw_circle(c+Vector2(-43,8),7,col)
			for p in [Vector2(48,20),Vector2(58,-8),Vector2(30,-2)]: draw_circle(c+p,8,col)
		else:
			draw_rect(Rect2(c+Vector2(-88,-52),Vector2(112,74)),col,false,5); draw_line(c+Vector2(-32,22),c+Vector2(-32,40),col,5); draw_rect(Rect2(c+Vector2(-92,44),Vector2(124,16)),col); draw_arc(c+Vector2(66,14),20,PI,TAU,20,col,5); draw_line(c+Vector2(46,14),c+Vector2(46,40),col,5); draw_line(c+Vector2(86,14),c+Vector2(86,40),col,5); draw_arc(c+Vector2(66,40),20,0,PI,20,col,5); draw_line(c+Vector2(66,0),c+Vector2(66,14),col,5)
		draw_string(Ui.big(),Vector2(0,size.y-52),"Móvil" if kind == "movil" else "Ordenador",HORIZONTAL_ALIGNMENT_CENTER,size.x,34,col); draw_string(Ui.txt(),Vector2(0,size.y-24),"Controles en pantalla" if kind == "movil" else "Teclado y ratón",HORIZONTAL_ALIGNMENT_CENTER,size.x,23,Color(col,.8))
func pick() -> void:
	hud.fader.color.a = 0; var v := show_screen(1.0,pick); v.add_child(Ui.label("¿Dónde vas a jugar?",50,Ui.CREAM,Ui.big())); v.add_child(Ui.label("Mejor con auriculares y a oscuras.",26,Color(Ui.CREAM,.75))); var b: BoxContainer = HBoxContainer.new() if wide() else VBoxContainer.new(); b.add_theme_constant_override("separation",26); b.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(b)
	for k in ["movil","ordenador"]: var d := Device.new("",func(): choose(k == "movil"),Ui.RED if k == "movil" else Color("#2c4a4e"),330,250); d.kind = k; b.add_child(d)

func choose(t: bool) -> void:
	Game.touch = t
	if t and (Game.web or OS.has_feature("mobile")): Game.phone()
	menu()
func menu() -> void:
	busy = false; paused = false; get_tree().paused = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; hud.play_ui.visible = false; hud.close_modal(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; var v := show_screen(1.0); v.add_child(Ui.label("Cosiendo…",34,Ui.CREAM,Ui.big())); hud.fader.color.a = 0
	await wipe(); var l := Level.new(); stage = l; add_child(l); l.setup(0,hud); l.power = true; l.player.frozen = true; l.player.rig.visible = false; l.player.lamp_on = false; hud.goal(""); hud.prompt("")
	for q in l.lamps: q.kind = "l" if q.kind != "b" or q.seed > 30 else "b"
	l.player.global_position = l.P(12,13.2); l.player.cam.fov = 60; var cam := Camera3D.new(); cam.fov = 46; l.add_child(cam); cam.make_current(); cam.set_script(null)
	var target := l.statue.global_position+Vector3(0,2.05,0); var tw := l.create_tween().set_loops(); var side := 1.15 if wide() else 0.0
	cam.position = target+Vector3(side,-.35,4.1); cam.look_at(target+Vector3(-side*.9 if wide() else 0.0,.0 if wide() else -.7,0)); tw.tween_property(cam,"position",target+Vector3(side+.25,-.5,3.5),9.0).set_trans(Tween.TRANS_SINE); tw.tween_property(cam,"position",target+Vector3(side,-.35,4.1),9.0).set_trans(Tween.TRANS_SINE)
	var kl := SpotLight3D.new(); l.add_child(kl); kl.position = target+Vector3(-1.6,1.1,2.6); kl.look_at(target); kl.light_energy = 7; kl.spot_angle = 26; kl.spot_range = 9; kl.light_color = Color(1,.78,.52); kl.shadow_enabled = Game.quality > 0; var rl := OmniLight3D.new(); l.add_child(rl); rl.position = target+Vector3(1.3,.6,-1.3); rl.light_color = Color(.35,.55,1); rl.light_energy = 2.2; rl.omni_range = 4
	menu_ui()
func menu_ui() -> void:
	var v := show_screen(0.0,menu_ui); var cc: Control = v.get_parent(); if wide(): cc.anchor_right = .46
	else: cc.anchor_top = .34
	v.add_child(Ui.label("RETALES",84,Ui.CREAM,Ui.big())); v.add_child(Ui.label("Todo lo que se pierde, se cose.",27,Ui.MUST,Ui.txt(true)))
	if Game.started and Game.chapter > 0: v.add_child(Ui.Patch.new("Continuar: "+STAGES[Game.chapter],func(): go(Game.chapter),Ui.RED,360))
	v.add_child(Ui.Patch.new("Nueva partida",func(): Game.new_game(); go(0),Ui.RED if Game.chapter == 0 else Color("#3a3431"),360))
	if Game.chapter > 0 or not Game.keeps: v.add_child(Ui.Patch.new("Capítulos",chapters,Color("#3a3431"),360))
	v.add_child(Ui.Patch.new("Controles",controls.bind(menu_ui),Color("#3a3431"),360)); v.add_child(Ui.Patch.new("Ajustes",settings.bind(menu_ui),Color("#3a3431"),360))
func chapters() -> void:
	var v := show_screen(.86,chapters); v.add_child(Ui.label("Capítulos",44,Ui.CREAM,Ui.big())); var g := GridContainer.new(); g.columns = 2 if wide() else 1; g.add_theme_constant_override("h_separation",14); g.add_theme_constant_override("v_separation",12); v.add_child(g)
	for i in 7: var b := Ui.Patch.new(STAGES[i],func(): go(i),Color("#2c4a4e"),320); b.disabled = Game.keeps and i > Game.chapter; g.add_child(b)
	if not Game.keeps: v.add_child(Ui.label("Este navegador no guarda la partida al cerrar, así que tienes todos los capítulos abiertos.",22,Color(Ui.CREAM,.7)))
	v.add_child(Ui.label("Cintas encontradas: %d de 10" % Game.tapes.size(),26,Ui.MUST)); v.add_child(Ui.Patch.new("Volver",menu_ui,Ui.RED,240))
func controls(back: Callable) -> void:
	var v := show_screen(.9,controls.bind(back)); v.add_child(Ui.label("Controles",44,Ui.CREAM,Ui.big())); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation",34); g.add_theme_constant_override("v_separation",7); v.add_child(g)
	var L := [["Mover","Dedo en la mitad izquierda"],["Mirar","Arrastra en la derecha"],["Usar o coger","Botón de la mano"],["Correr / agacharse","Botones de abajo a la derecha"],["Linterna, UV y flash","Botones de arriba a la derecha"],["Conducir","Izquierda para girar; el coche acelera solo"]] if Game.touch else [["Mover","W A S D"],["Mirar","Ratón"],["Usar o coger","E o clic izquierdo"],["Correr","Mayús"],["Agacharse","C" if Game.web else "Ctrl o C"],["Linterna","F"],["Luz ultravioleta","R o clic derecho"],["Flash (aturde)","Q"],["Cambiar pilas","B"],["Pausa","Esc o P"]]
	for r in L:
		for i in 2: var l := Ui.label(r[i],25,Ui.CREAM if i else Ui.MUST,Ui.txt(i == 0),HORIZONTAL_ALIGNMENT_LEFT if i else HORIZONTAL_ALIGNMENT_RIGHT); l.autowrap_mode = TextServer.AUTOWRAP_OFF; g.add_child(l)
	v.add_child(Ui.Patch.new("Volver",back,Ui.RED,240))
func settings(back: Callable) -> void:
	var v := show_screen(.9,settings.bind(back)); v.add_child(Ui.label("Ajustes",44,Ui.CREAM,Ui.big())); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation",28); g.add_theme_constant_override("v_separation",12); v.add_child(g)
	var row := func(t: String, c: Control) -> void: var l := Ui.label(t,26,Ui.CREAM,Ui.txt(true),HORIZONTAL_ALIGNMENT_LEFT); l.autowrap_mode = TextServer.AUTOWRAP_OFF; g.add_child(l); g.add_child(c)
	row.call("Volumen",Ui.Slide.new(Game.vol,0,1,func(x): Game.vol = x; Game.apply())); row.call("Sensibilidad",Ui.Slide.new(Game.sens,.3,2.5,func(x): Game.sens = x))
	var tog := func(names: Array, get_i: Callable, set_i: Callable) -> Button: var b := Ui.Patch.new(names[get_i.call()],Callable(),Color("#2c4a4e"),260,54); b.pressed.connect(func(): set_i.call((get_i.call()+1)%names.size()); b.text = names[get_i.call()]; b.queue_redraw(); Game.apply()); return b
	row.call("Gráficos",tog.call(["Bajos","Medios","Altos"],func(): return Game.quality,func(i): Game.quality = i; Game.q_set = true)); row.call("Invertir mirada",tog.call(["No","Sí"],func(): return int(Game.invert),func(i): Game.invert = bool(i))); row.call("Temblor de cámara",tog.call(["No","Sí"],func(): return int(Game.shake),func(i): Game.shake = bool(i)))
	v.add_child(Ui.label("Los gráficos se aplican del todo al cargar el siguiente capítulo.",20,Color(Ui.CREAM,.6))); v.add_child(Ui.Patch.new("Volver",func(): Game.save(); back.call(),Ui.RED,240))
func pause() -> void:
	if busy or stage_i < 0 or hud.modal: return
	paused = not paused; get_tree().paused = paused
	if paused: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; pause_ui()
	else: clear_screen(); if not Game.touch and stage is Level: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func pause_ui() -> void:
	var v := show_screen(.82,pause_ui); v.add_child(Ui.label("En pausa",48,Ui.CREAM,Ui.big())); v.add_child(Ui.label("Cintas: %d de 10" % Game.tapes.size(),26,Ui.MUST)); v.add_child(Ui.Patch.new("Seguir",pause,Ui.RED,320)); v.add_child(Ui.Patch.new("Controles",controls.bind(pause_ui),Color("#3a3431"),320)); v.add_child(Ui.Patch.new("Ajustes",settings.bind(pause_ui),Color("#3a3431"),320)); v.add_child(Ui.Patch.new("Salir al menú",func(): stage_i = -1; menu(),Color("#3a3431"),320))
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		if hud.modal: hud.close_modal()
		else: pause()
	elif e is InputEventMouseButton and e.pressed and not Game.touch and not paused and stage_i > 0 and not screen and not hud.modal and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
var locked := false
var free_t := 0.0
var fn := 0
var ft := 0.0
func tune() -> void:   # quita efectos caros
	if not stage: return
	for w in stage.find_children("*","WorldEnvironment",true,false):
		if Game.auto_k > 0: w.environment.ssao_enabled = false
		if Game.auto_k > 1: w.environment.glow_enabled = false
	Game.apply()
func auto(d: float) -> void:   # mide fotogramas por segundo jugando y baja la calidad si hace falta
	if not (Game.web or OS.has_feature("mobile")) or busy or paused or screen or not stage or d > .5: fn = 0; ft = 0.0; return
	fn += 1; ft += d
	if ft < 3.0: return
	if fn/ft < 36.0 and Game.auto_k < 3: Game.auto_k += 1; tune()
	fn = 0; ft = 0.0
func _process(d: float) -> void:   # en el navegador, Esc suelta el raton sin avisar: se pausa
	auto(d)
	if Game.touch or not Game.web: return
	var playing: bool = stage is Level and stage_i > 0 and not busy and not paused and not screen and not hud.modal
	var now := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var soft: bool = playing and stage.player.soft
	if playing and locked and not now and not soft: pause()
	free_t = free_t+d if playing and not now and not soft else 0.0
	if free_t > .8: free_t = -4.0; hud.toast("Haz clic en la pantalla para mirar con el ratón",3.5)
	locked = now and playing
func wipe() -> void:
	if stage: stage.queue_free(); stage = null; Mats.cache.clear(); Props.cache.clear(); Geo.bins.clear(); Drive.pine = null
	Sfx.silence(); hud.player = null; hud.touch.steer = 0; hud.clock(-1); hud.goal(""); hud.prompt(""); hud.hiding(false); hud.sub_t = 0; hud.fx(0,0,0,9); await get_tree().process_frame; await get_tree().process_frame; await get_tree().process_frame

func go(i: int) -> void:
	if busy: return
	busy = true; stage_i = i; paused = false; get_tree().paused = false; Game.chapter = maxi(Game.chapter,i); Game.started = true; Game.save(); await hud.fade(1.0,.5)
	var v := show_screen(1.0); v.add_child(Ui.label(STAGES[i],58,Ui.CREAM,Ui.big())); v.add_child(Ui.label("Capítulo %d de 7" % (i+1),27,Ui.MUST,Ui.txt(true))); v.add_child(Ui.label(Levels.TIPS[i%5],26,Color(Ui.CREAM,.75))); hud.fader.color.a = 0; await wipe(); var t0 := Time.get_ticks_msec()
	if i == 0 or i == 6:
		var d := Drive.new(); stage = d; add_child(d); d.setup(hud,i == 6,Game.tapes.size() >= 10); hud.touch.mode = "drive"; d.finished.connect(arrive if i == 0 else end); d.died.connect(dead); hud.goal("Conduce hasta la fábrica" if i == 0 else "¡Pisa a fondo!"); hud.gauge.visible = false
	else:
		var l := Level.new(); stage = l; add_child(l); hud.touch.mode = "walk"; hud.touch.run_lock = false; l.setup(i-1,hud); hud.player = l.player; l.finished.connect(func(): next(i+1)); l.died.connect(dead); hud.gauge.visible = true; l.update_goal(); if not Game.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if i == 1: l.later(2.0,func(): Sfx.play("slam"); l.player.kick(.6)); l.later(4.0,func(): Sfx.voice("pa1"); hud.sub("Megafonía","Bienvenidos a Juguetes Valdemar. Por favor, no se separen de su grupo.",6.0))
	var left := 2.4-(Time.get_ticks_msec()-t0)/1000.0; if left > 0: await get_tree().create_timer(left).timeout
	hud.fader.color.a = 1; clear_screen(); hud.play_ui.visible = true; busy = false; hud.fade(0.0,1.2); tune()
	if stage is Level and stage.player.dead: dead()
func arrive() -> void: await get_tree().create_timer(1.2).timeout; next(1)
func next(i: int) -> void: go(i)
func dead() -> void:
	if busy: return
	busy = true; 
	if stage is Drive: hud.goal(""); Sfx.play("scare",3); hud.pain(1.0)
	await get_tree().create_timer(1.5).timeout; hud.fader.color = Color(.12,.0,.0,0); await hud.fade(1.0,.35); hud.fader.color = Color(.0,.0,.0,1); Sfx.silence(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; hud.fx(0,0,0,9)
	var v := show_screen(1.0); v.add_child(Ui.label("Ya eres parte de él",54,Ui.CREAM,Ui.big())); v.add_child(Ui.label(Levels.TIPS[randi()%5],27,Color(Ui.CREAM,.75))); v.add_child(Ui.Patch.new("Volver a intentarlo",retry,Ui.RED,330)); v.add_child(Ui.Patch.new("Salir al menú",func(): stage_i = -1; menu(),Color("#3a3431"),330))
func retry() -> void:
	busy = false
	if stage is Drive: go(stage_i); return
	var l: Level = stage; clear_screen(); l.respawn(); Sfx.ambience(l.D.amb,-7.0,"alarm" if l.timer >= 0 else ("rain_roof" if l.D.rain else ("fire" if l.idx == 4 else "")),-13.0); if not Game.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.fader.color = Color(0,0,0,1); hud.fade(0.0,.9)
func end() -> void:
	busy = true; hud.goal(""); var good := Game.tapes.size() >= 10; await get_tree().create_timer(9.0 if good else 6.0).timeout; await hud.fade(1.0,2.5); hud.play_ui.visible = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Sfx.silence(); Sfx.play("nana" if good else "giggle1",-4)
	var v := show_screen(1.0); v.add_child(Ui.label("La nana" if good else "Amanece",58,Ui.CREAM,Ui.big()))
	var t := "Se quedó quieto en mitad de la carretera, con la cabeza ladeada, escuchando. Levantó una mano. Era el mismo gesto con el que Alba se despedía de ti cada noche. No volvió a moverse. Tú tampoco volviste a tener miedo de esa canción." if good else "Has salido. La fábrica arde detrás y la radio, por fin, calla. Entonces ves algo en el asiento de atrás: una muñeca pequeña, con los ojos vacíos. Solo se mueve cuando no la miras."
	var l := Ui.label(t,29,Color(Ui.CREAM,.9)); l.custom_minimum_size.x = 760 if wide() else 600; v.add_child(l); v.add_child(Ui.label("Cintas: %d de 10     Muertes: %d" % [Game.tapes.size(),Game.deaths],27,Ui.MUST,Ui.txt(true)))
	if not good: v.add_child(Ui.label("Hay otro final para quien encuentre las diez cintas.",24,Color(Ui.CREAM,.7)))
	v.add_child(Ui.Patch.new("Volver al menú",func(): stage_i = -1; busy = false; menu(),Ui.RED,320))
