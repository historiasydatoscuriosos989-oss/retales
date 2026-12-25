class_name Hud extends CanvasLayer
var root: Control
var play_ui: Control
var post: ColorRect
var pm: ShaderMaterial
var whiter: ColorRect
var goal_l: Label
var prompt_l: Label
var sub_l: Label
var toast_l: Label
var clock_l: Label
var gauge: Gauge
var slats: Slats
var touch: Touch
var fader: ColorRect
var modal: Control
var player: Player
var sub_t := 0.0
var toast_t := 0.0
var pain_v := 0.0
var last_goal := ""
var hint_shown := false

class Gauge extends Control:
	var b := 100.0; var s := 1.0; var h := 100.0; var n := 0
	func _draw() -> void:
		var y := size.y-58; draw_rect(Rect2(34,y,74,30), Color(Ui.CREAM,.75), false, 2.5); draw_rect(Rect2(110,y+9,5,12), Color(Ui.CREAM,.75))
		for i in 5: if b > i*20+2: draw_rect(Rect2(39+i*13.4,y+5,10.5,20), Color(Ui.CREAM,.9) if b > 20 else Color("#d5422f"))
		draw_string(Ui.txt(true), Vector2(126,y+24), "× %d" % n, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(Ui.CREAM,.8))
		if s < .98: draw_rect(Rect2(34,y+38,150,5), Color(0,0,0,.5)); draw_rect(Rect2(34,y+38,150*s,5), Color(Ui.MUST,.9) if s > .3 else Color("#d5422f"))
		if not Game.touch or true: draw_circle(size/2, 2.2, Color(1,1,1,.42))
class Slats extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size), Color(0,0,0,.0)); var h := size.y/8.0
		for i in 9: draw_rect(Rect2(0,i*h-h*.30,size.x,h*.60), Color(.012,.014,.014,.985)); draw_rect(Rect2(0,i*h+h*.30,size.x,3), Color(.20,.24,.23,.5))
		draw_rect(Rect2(0,0,size.x*.12,size.y), Color(.01,.012,.012)); draw_rect(Rect2(size.x*.88,0,size.x*.12,size.y), Color(.01,.012,.012))

class Touch extends Control:
	var hud: Hud; var mode := "walk"; var stick := -1; var so := Vector2.ZERO; var sp := Vector2.ZERO; var lk := -1; var held := {}; var steer := 0.0; var brake := false; var run_lock := false
	func btns() -> Array:
		var s := size; var u := 1.0
		if mode == "drive": return [["brake",Vector2(s.x-130,s.y-140),74.0],["pause",Vector2(s.x-54,54),34.0]]
		var a := [["use",Vector2(s.x-120,s.y-250),62.0],["run",Vector2(s.x-250,s.y-110),54.0],["crouch",Vector2(s.x-110,s.y-100),50.0],["lamp",Vector2(s.x-262,s.y-238),44.0],["pause",Vector2(s.x-54,54),34.0]]
		if hud.player and hud.player.has_uv: a.append(["uv",Vector2(s.x-190,s.y-355),44.0]); a.append(["flash",Vector2(s.x-70,s.y-385),48.0])
		if Game.batteries > 0 and hud.player and hud.player.battery < 60: a.append(["reload",Vector2(150,s.y-90 if s.y < 0 else 130.0),36.0])
		return a
	func _input(e: InputEvent) -> void:
		if not Game.touch: return
		var off: bool = not is_visible_in_tree() or hud.modal != null or Game.main.screen != null or get_tree().paused or Game.main.busy
		if off and not (e is InputEventScreenTouch and not e.pressed): return   # soltar el dedo se atiende siempre
		if e is InputEventScreenTouch:
			var p: Vector2 = get_global_transform_with_canvas().affine_inverse()*e.position
			if e.pressed:
				for b in btns():
					if p.distance_to(b[1]) < b[2]*1.18:
						held[e.index] = b[0]
						if b[0] == "pause": Game.main.pause()
						elif b[0] == "brake": brake = true
						elif not is_instance_valid(hud.player): pass
						elif b[0] == "run": run_lock = not run_lock; hud.player.touch_run = run_lock
						else: hud.player.act(b[0])
						queue_redraw(); return
				if p.x < size.x*.42 and stick < 0: stick = e.index; so = p; sp = p
				elif lk < 0: lk = e.index
			else:
				if held.get(e.index,"") == "brake": brake = false
				held.erase(e.index)
				if e.index == stick: stick = -1; steer = 0; if hud.player: hud.player.touch_move = Vector2.ZERO
				if e.index == lk: lk = -1
			queue_redraw()
		elif e is InputEventScreenDrag:
			var p: Vector2 = get_global_transform_with_canvas().affine_inverse()*e.position
			if e.index == stick:
				var v := (p-so)/80.0; sp = so+v.limit_length(1)*80; v = v.limit_length(1); steer = v.x
				if hud.player: hud.player.touch_move = v if v.length() > .16 else Vector2.ZERO
				queue_redraw()
			elif e.index == lk and hud.player: hud.player.look += e.relative*.0046*Game.sens
	func _draw() -> void:
		if not Game.touch: return
		var o := so if stick >= 0 else Vector2(170,size.y-160); var q := sp if stick >= 0 else o
		draw_arc(o,82,0,TAU,48,Color(Ui.CREAM,.32),3.0,true); draw_circle(q,36,Color(Ui.CREAM,.24)); draw_arc(q,36,0,TAU,32,Color(Ui.CREAM,.6),2.5,true)
		for b in btns():
			var on: bool = b[0] in held.values() or (b[0] == "run" and run_lock) or (hud.player and ((b[0] == "uv" and hud.player.uv_on) or (b[0] == "crouch" and hud.player.crouching) or (b[0] == "lamp" and hud.player.lamp_on)))
			var hot: bool = b[0] == "use" and hud.prompt_l.text != ""; draw_circle(b[1],b[2],Color(Ui.RED,.72) if hot else Color(.05,.04,.04,.42)); draw_arc(b[1],b[2],0,TAU,40,Color(Ui.CREAM,.95 if on or hot else .42),3.0,true); icon(b[0],b[1],b[2]*.5,Color(Ui.CREAM,1.0 if on or hot else .8))
	func icon(k: String, c: Vector2, r: float, col: Color) -> void:
		var L := func(a,b): draw_line(c+a*r,c+b*r,col,r*.16,true)
		match k:
			"use":   # mano
				for i in 4: L.call(Vector2(-.42+i*.28,.1),Vector2(-.5+i*.33,-.78+absf(i-1.5)*.16))
				L.call(Vector2(-.45,.35),Vector2(-.9,-.05)); draw_circle(c+Vector2(0,.38)*r,r*.5,col)
			"run": draw_circle(c+Vector2(.32,-.82)*r,r*.2,col); L.call(Vector2(.2,-.55),Vector2(-.1,.1)); L.call(Vector2(-.1,.1),Vector2(.35,.4)); L.call(Vector2(.35,.4),Vector2(.2,.95)); L.call(Vector2(-.1,.1),Vector2(-.4,.5)); L.call(Vector2(-.4,.5),Vector2(-.9,.5)); L.call(Vector2(.15,-.45),Vector2(.6,-.1)); L.call(Vector2(.15,-.45),Vector2(-.4,-.3))
			"crouch": L.call(Vector2(-.6,-.55),Vector2(0,.0)); L.call(Vector2(0,0),Vector2(.6,-.55)); L.call(Vector2(-.6,.1),Vector2(0,.65)); L.call(Vector2(0,.65),Vector2(.6,.1))
			"lamp": draw_colored_polygon(PackedVector2Array([c+Vector2(-.9,-.16)*r,c+Vector2(0,-.16)*r,c+Vector2(.3,-.42)*r,c+Vector2(.3,.42)*r,c+Vector2(0,.16)*r,c+Vector2(-.9,.16)*r]),col); L.call(Vector2(.55,0),Vector2(.95,0)); L.call(Vector2(.5,-.4),Vector2(.85,-.6)); L.call(Vector2(.5,.4),Vector2(.85,.6))
			"uv": draw_string(Ui.txt(true),c+Vector2(-r*.72,r*.42),"UV",HORIZONTAL_ALIGNMENT_CENTER,r*1.44,int(r*1.2),Color("#b79bff"))
			"flash": draw_colored_polygon(PackedVector2Array([c+Vector2(.2,-.95)*r,c+Vector2(-.55,.15)*r,c+Vector2(-.05,.15)*r,c+Vector2(-.2,.95)*r,c+Vector2(.55,-.2)*r,c+Vector2(.05,-.2)*r]),col)
			"pause": L.call(Vector2(-.3,-.5),Vector2(-.3,.5)); L.call(Vector2(.3,-.5),Vector2(.3,.5))
			"reload": draw_rect(Rect2(c-Vector2(.6,.35)*r,Vector2(1.1,.7)*r),col,false,r*.14); L.call(Vector2(-.3,0),Vector2(.25,0)); L.call(Vector2(0,-.24),Vector2(0,.24))
			"brake": draw_string(Ui.txt(true),c+Vector2(-r*1.6,r*.25),"FRENO",HORIZONTAL_ALIGNMENT_CENTER,r*3.2,int(r*.8),col)

func _init() -> void:
	layer = 5; process_mode = Node.PROCESS_MODE_ALWAYS
	var pl := CanvasLayer.new(); pl.layer = 1; add_child(pl); post = ColorRect.new(); pm = Mats.shader("post"); post.material = pm; Ui.full(post); post.mouse_filter = Control.MOUSE_FILTER_IGNORE; pl.add_child(post)
	root = Control.new(); root.theme = Ui.theme(); Ui.full(root); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root)
	play_ui = Control.new(); Ui.full(play_ui); play_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(play_ui)
	slats = Slats.new(); Ui.full(slats); slats.visible = false; slats.mouse_filter = Control.MOUSE_FILTER_IGNORE; play_ui.add_child(slats)
	whiter = Ui.rect(Color(1,1,1,0)); play_ui.add_child(whiter)
	gauge = Gauge.new(); Ui.full(gauge); gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE; play_ui.add_child(gauge)
	goal_l = Ui.label("",26,Ui.CREAM,null,HORIZONTAL_ALIGNMENT_LEFT); place(goal_l,0,0,0.6,0,30,24,0,120)
	prompt_l = Ui.label("",28,Ui.CREAM,Ui.txt(true)); place(prompt_l,.2,.62,.8,.62,0,0,0,50)
	toast_l = Ui.label("",25,Ui.MUST,Ui.txt(true)); place(toast_l,.2,.17,.8,.17,0,0,0,70)
	sub_l = Ui.label("",27); place(sub_l,.18,.78,.82,.78,0,0,0,110)
	clock_l = Ui.label("",52,Color("#ff5a3c"),Ui.big()); place(clock_l,.3,0,.7,0,0,20,0,80)
	for l in [goal_l,prompt_l,toast_l,sub_l,clock_l]: l.add_theme_color_override("font_outline_color",Color(0,0,0,.85)); l.add_theme_constant_override("outline_size",8); play_ui.add_child(l)
	touch = Touch.new(); touch.hud = self; Ui.full(touch); touch.mouse_filter = Control.MOUSE_FILTER_IGNORE; play_ui.add_child(touch)
	fader = Ui.rect(Color.BLACK); root.add_child(fader); play_ui.visible = false
func place(c: Control, al: float, at: float, ar: float, ab: float, l: float, t: float, r: float, b: float) -> void: c.anchor_left = al; c.anchor_top = at; c.anchor_right = ar; c.anchor_bottom = ab; c.offset_left = l; c.offset_top = t; c.offset_right = r; c.offset_bottom = b
func goal(t: String) -> void:
	if t == last_goal: return
	last_goal = t; goal_l.text = t; goal_l.modulate = Color(1.6,1.3,.6); create_tween().tween_property(goal_l,"modulate",Color(1,1,1,.82),1.6)
func prompt(t: String) -> void:
	var s := t if t == "" or Game.touch else "E   " + t
	if prompt_l.text != s: prompt_l.text = s; touch.queue_redraw()
func toast(t: String, s := 3.0) -> void: toast_l.text = t; toast_t = s
func sub(who: String, t: String, s: float) -> void: sub_l.text = who + "\n" + t; sub_t = s
func tape(id: int) -> void:
	var v: Dictionary = Game.main.voices["cinta%d" % id]; Sfx.voice("cinta%d" % id, 3.0); sub(v.n, v.t, maxf(6.0, v.t.length()*.078)); toast("Cinta %d de 10" % Game.tapes.size())
func status(b: float, s: float, h: float) -> void:
	if absf(gauge.b-b) > .5 or absf(gauge.s-s) > .005 or gauge.n != Game.batteries: gauge.b = b; gauge.s = s; gauge.n = Game.batteries; gauge.queue_redraw()
func clock(t: float) -> void: clock_l.text = "%d" % ceili(maxf(0,t)) if t >= 0 else ""
func fx(fear: float, hurt: float, uv: float, d: float) -> void:
	pain_v = maxf(0, pain_v-d*1.3); var f: float = pm.get_shader_parameter("fear") if pm.get_shader_parameter("fear") != null else 0.0
	pm.set_shader_parameter("fear", lerpf(f,fear,1-exp(-4*d))); pm.set_shader_parameter("hurt", clampf(hurt*.8+pain_v,0,1)); pm.set_shader_parameter("uv_on", uv)
func pain(a: float) -> void: pain_v = a
func white(a: float) -> void: whiter.color.a = a
func hiding(on: bool) -> void: slats.visible = on
func unlock_tools() -> void: touch.queue_redraw()
func _process(d: float) -> void:
	whiter.color.a = maxf(0, whiter.color.a-d*1.5); toast_t -= d; toast_l.modulate.a = clampf(toast_t*2,0,1); sub_t -= d; sub_l.modulate.a = clampf(sub_t*2,0,1)
func fade(a: float, s := .8) -> void: var t := create_tween(); t.tween_property(fader,"color:a",a,s); await t.finished
# ---------- paneles ----------
func open_modal() -> VBoxContainer:
	modal = Control.new(); Ui.full(modal); root.add_child(modal); modal.add_child(Ui.rect(Color(.02,.015,.012,.78))); var c := CenterContainer.new(); Ui.full(c); modal.add_child(c); var v := VBoxContainer.new(); v.add_theme_constant_override("separation",18); v.alignment = BoxContainer.ALIGNMENT_CENTER; c.add_child(v); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; return v
func close_modal() -> void:
	if not modal: return   # sin esto, el navegador se queda con el raton atrapado en el menu
	modal.queue_free(); modal = null
	if not Game.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func keypad(code: String, ok: Callable) -> void:
	var v := open_modal(); var st := {"s":""}; var disp := Ui.label("– – – –",54,Color("#7dffb0"),Ui.txt(true)); v.add_child(disp); var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation",10); g.add_theme_constant_override("v_separation",10); v.add_child(g)
	var press := func(k: String) -> void:
		if k == "×": st.s = st.s.left(-1); Sfx.play("beep",-8,.8)
		else:
			st.s += k; Sfx.play("beep",-6,1.0+int(k)*.02)
		var a := []; for i in 4: a.append(st.s[i] if i < st.s.length() else "–")
		disp.text = " ".join(a)
		if st.s.length() == 4:
			if st.s == code: Sfx.play("ok"); close_modal(); ok.call()
			else: Sfx.play("error"); st.s = ""; if player: player.noise(9.0)
	for k in ["1","2","3","4","5","6","7","8","9","×","0"]: g.add_child(Ui.Patch.new(k, press.bind(k), Color("#3a3431"), 96, 72))
	v.add_child(Ui.Patch.new("Dejarlo", close_modal, Ui.RED, 308, 58))
func simon(done: Callable) -> void:
	var v := open_modal(); v.add_child(Ui.label("Repite la nana",38,Ui.CREAM,Ui.big())); var info := Ui.label("Escucha…",26,Ui.MUST,Ui.txt(true)); v.add_child(info); var h := HBoxContainer.new(); h.add_theme_constant_override("separation",12); v.add_child(h); var song := [0,1,3,2,1]; var st := {"n":3,"i":0,"lock":true}; var bs := []; var cols := ["#8f2a22","#b0762a","#6d7a34","#2f6a70","#5b3a6e"]
	st.live = true; v.tree_exiting.connect(func(): st.live = false)
	var light := func(i: int) -> void:
		if not st.live: return
		Sfx.play("mb%d" % i, 2.0); bs[i].modulate = Color(2.1,2.0,1.7); create_tween().tween_property(bs[i],"modulate",Color.WHITE,.45)
	var show_seq := func() -> void:
		st.lock = true; info.text = "Escucha…"; await get_tree().create_timer(.7).timeout
		for q in st.n:
			if not st.live: return
			light.call(song[q]); await get_tree().create_timer(.62).timeout
		if not st.live: return
		st.i = 0; st.lock = false; info.text = "Ahora tú"
	for i in 5:
		var b := Ui.Patch.new("", Callable(), Color(cols[i]), 108, 190); bs.append(b); h.add_child(b)
		b.pressed.connect(func():
			if st.lock: return
			light.call(i)
			if i != song[st.i]: Sfx.play("error",-6); info.text = "No era así"; if player: player.noise(12)
			if i != song[st.i]: st.lock = true; await get_tree().create_timer(.6).timeout; if st.live: show_seq.call()
			if st.lock: return
			st.i += 1
			if st.i >= st.n:
				st.n += 1; st.lock = true
				if st.n <= 5: show_seq.call(); return
				await get_tree().create_timer(.7).timeout
				if st.live: close_modal(); done.call(true))
	v.add_child(Ui.Patch.new("Dejarlo", close_modal, Color("#3a3431"), 240, 58)); show_seq.call()
