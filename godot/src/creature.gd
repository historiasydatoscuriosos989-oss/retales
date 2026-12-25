class_name Creature extends Node3D
# Retales: esqueleto animado por codigo + inteligencia (patrulla, oye, ve, persigue, busca).
signal caught
enum {STILL, PATROL, INVESTIGATE, CHASE, SEARCH, STUN, SCRIPT}
var sk: Skeleton3D
var mi: MeshInstance3D
var mat: ShaderMaterial
var b := {}
var cur := {}
var t := 0.0
var speed := 0.0
var anim := "idle"
var jaw := 0.0
var eye: OmniLight3D
var eye_m: StandardMaterial3D
# IA
var lvl: Node3D
var state := STILL
var path := PackedVector3Array()
var pi := 0
var target := Vector3.ZERO
var last_seen := Vector3.ZERO
var lost := 0.0
var wait := 0.0
var stun := 0.0
var patrol_v := 1.5
var chase_v := 4.05
var repath := 0.0
var step_acc := 0.0
var step_i := 0
var growl_t := 4.0
var burned := 0
var snd: AudioStreamPlayer3D
var breath: AudioStreamPlayer3D
var steps: AudioStreamPlayer3D

func _init() -> void:
	sk = Skeleton3D.new(); add_child(sk)
	var parents := {"spine":"hips","chest":"spine","neck":"chest","head":"neck","jaw":"head","earL1":"head","earL2":"earL1","earR1":"head","earR2":"earR1"}
	for s in ["L","R"]:
		parents["arm"+s] = "chest"; parents["fore"+s] = "arm"+s; parents["hand"+s] = "fore"+s; parents["leg"+s] = "hips"; parents["shin"+s] = "leg"+s; parents["foot"+s] = "shin"+s
		for k in 4: parents["f%da%s" % [k,s]] = "hand"+s; parents["f%db%s" % [k,s]] = "f%da%s" % [k,s]
	var org := {}
	for l in FileAccess.get_file_as_string("res://mesh/retales_bones.txt").split("\n", false):
		var f := l.split(" "); var o := Vector3(float(f[1]), float(f[2]), float(f[3])); var i := sk.add_bone(f[0]); b[f[0]] = i; org[f[0]] = o
		cur[f[0]] = Vector3.ZERO
	for n in b:
		var off: Vector3 = org[n]
		if parents.has(n): sk.set_bone_parent(b[n], b[parents[n]]); off -= org[parents[n]]
		sk.set_bone_rest(b[n], Transform3D(Basis(), off)); sk.set_bone_pose_position(b[n], off)
	mi = Geo.bin_node("retales"); mat = Mats.cloth().duplicate(); mi.material_override = mat
	sk.add_child(mi); mi.skin = sk.create_skin_from_rest_transforms(); mi.skeleton = NodePath("..")
	mi.extra_cull_margin = 2.0
	# ojos: un boton y una cuenca con algo dentro
	var hd := BoneAttachment3D.new(); sk.add_child(hd); hd.bone_name = "head"
	var o: Vector3 = org["head"]; var g := Geo.new()
	g.tf = Geo.X(Vector3(-.115,2.4,.292) - o, Vector3(82,-22,0))
	g.lathe("plain#0c0a0a:0.12", [Vector2(0,0),Vector2(.05,0),Vector2(.053,.006),Vector2(.049,.014),Vector2(.036,.011),Vector2(0,.010)], Vector3.ZERO, Vector3.ZERO, 22)
	for a in 4: g.cyl("plain#000000:1", .0065, .0065, .004, Vector3(cos(a*PI/2+.78)*.016,.011,sin(a*PI/2+.78)*.016), Vector3.ZERO, 8)
	g.box("plain#5a1512:0.9", Vector3(.036,.004,.005), Vector3(0,.0145,0), Vector3(0,45,0), .001); g.box("plain#5a1512:0.9", Vector3(.036,.004,.005), Vector3(0,.016,0), Vector3(0,-45,0), .001)
	g.tf = Geo.X(Vector3(.115,2.4,.262) - o); g.ball("plain#4a4034:0.12", .033, Vector3.ZERO, Vector3.ONE, 16)
	hd.add_child(g.node())
	eye_m = StandardMaterial3D.new(); eye_m.emission_enabled = true; eye_m.emission = Color(1,.62,.25); eye_m.emission_energy_multiplier = 2.5; eye_m.albedo_color = Color.BLACK
	var ir := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = .0145; sm.height = .02; ir.mesh = sm; ir.material_override = eye_m; ir.position = Vector3(.115,2.4,.291) - o; hd.add_child(ir)
	eye = OmniLight3D.new(); eye.light_color = Color(1,.6,.28); eye.light_energy = .12; eye.omni_range = 1.2; eye.position = Vector3(.115,2.4,.36) - o; hd.add_child(eye)
	for p in ["snd","breath","steps"]:
		var a := AudioStreamPlayer3D.new(); a.position.y = 1.8; a.unit_size = 5.0; a.max_distance = 34.0; a.bus = "Master"; add_child(a); set(p, a)
	breath.unit_size = 2.6

func _ready() -> void:
	breath.stream = Sfx.s("breath")
	pose(0.0, true)

func say(n: String, v := 0.0) -> void: snd.stream = Sfx.s(n); snd.volume_db = v; snd.play()

# ---------- animacion ----------
func pose(d: float, snap := false) -> void:
	t += d; var P := {}
	var br := sin(t*1.7); var tw := (1.0 if fmod(t*0.37, 1.0) > 0.93 else 0.0) * sin(t*43.0)
	P["chest"] = Vector3(3+br*1.5,0,0); P["head"] = Vector3(6+br, sin(t*.4)*6, 12+sin(t*.6)*3+tw*5); P["jaw"] = Vector3(jaw*34,0,0)
	P["earL1"] = Vector3(sin(t*1.3)*3,0,-4+sin(t*.9)*3); P["earL2"] = Vector3(sin(t*1.3-1)*6,0,-6); P["earR1"] = Vector3(sin(t*1.1)*3,0,4); P["earR2"] = Vector3(sin(t*1.1-1)*8,0,6)
	for s in ["L","R"]:
		var q := 1.0 if s == "L" else -1.0
		P["arm"+s] = Vector3(-4+br,0,-24*q); P["fore"+s] = Vector3(-10,0,-10*q); P["hand"+s] = Vector3(0,0,4*q)
		for k in 4: P["f%da%s" % [k,s]] = Vector3(0,0,-8*q+sin(t*2+k)*3); P["f%db%s" % [k,s]] = Vector3(0,0,-16*q)
		P["leg"+s] = Vector3.ZERO; P["shin"+s] = Vector3.ZERO; P["foot"+s] = Vector3.ZERO
	var hy := 0.0; var rate := 14.0
	if anim == "walk" or anim == "run":
		var run := anim == "run"; var f: float = step_acc * PI; var A := 44.0 if run else 27.0
		for s in ["L","R"]:
			var q := 1.0 if s == "L" else -1.0; var w := sin(f + (0.0 if s == "L" else PI)); var c := cos(f + (0.0 if s == "L" else PI))
			P["leg"+s] = Vector3(-w*A - (10 if run else 0),0,0); P["shin"+s] = Vector3(maxf(0.0, c)*(78 if run else 48)+6,0,0); P["foot"+s] = Vector3(-w*12,0,0)
			if run:
				P["arm"+s] = Vector3(-86 + w*16, 6*q, -38*q); P["fore"+s] = Vector3(-26+w*8,0,10*q); P["hand"+s] = Vector3(22,0,0)
				for k in 4: P["f%da%s" % [k,s]] = Vector3(-26+k*6,0,(k-1.5)*9*q); P["f%db%s" % [k,s]] = Vector3(-34+sin(t*17+k)*9,0,0)
			else: P["arm"+s] = Vector3(w*17-6,0,-25*q); P["fore"+s] = Vector3(-14-maxf(0.0,-w)*14,0,-9*q)
		P["spine"] = Vector3(16 if run else 7, sin(f)*6, 0); P["chest"] = Vector3(14 if run else 6, -sin(f)*9, sin(f)*3); P["neck"] = Vector3(-14 if run else -4,0,0)
		P["head"] = Vector3(-18 if run else 0, sin(f)*4, (sin(t*9)*9 if run else 14.0+sin(t*.7)*6)+tw*6); hy = absf(cos(f))*(.09 if run else .045) - (.10 if run else .05); rate = 22.0
	elif anim == "stun":
		P["spine"] = Vector3(18,0,sin(t*30)*2); P["head"] = Vector3(28,sin(t*26)*9,0)
		for s in ["L","R"]: var q := 1.0 if s == "L" else -1.0; P["arm"+s] = Vector3(-112,30*q,-52*q); P["fore"+s] = Vector3(-74,0,-26*q)
	elif anim == "lunge":
		P["spine"] = Vector3(20,0,0); P["neck"] = Vector3(-10,0,0); P["head"] = Vector3(-12+sin(t*61)*5,sin(t*47)*7,sin(t*53)*9); rate = 30.0
		for s in ["L","R"]:
			var q := 1.0 if s == "L" else -1.0; P["arm"+s] = Vector3(-96,34*q,-22*q); P["fore"+s] = Vector3(-34,0,-26*q)
			for k in 4: P["f%da%s" % [k,s]] = Vector3(-18+sin(t*31+k)*8,0,(k-1.5)*13*q); P["f%db%s" % [k,s]] = Vector3(-40,0,0)
	elif anim == "wave":   # estatua del vestibulo
		P["head"] = Vector3(0,0,8); P["armR"] = Vector3(-8,0,-96); P["foreR"] = Vector3(-14,0,-34); P["armL"] = Vector3(-4,0,-22)
	elif anim == "fall":
		P["spine"] = Vector3(48,0,8); P["chest"] = Vector3(26,0,6); P["head"] = Vector3(34,0,16); hy = -.62; rate = 2.2
		for s in ["L","R"]: var q := 1.0 if s == "L" else -1.0; P["leg"+s] = Vector3(-72,10*q,6*q); P["shin"+s] = Vector3(126,0,0); P["arm"+s] = Vector3(-40,0,-20*q)
	elif anim == "calm":
		P["head"] = Vector3(14,0,22+sin(t*.8)*6); P["neck"] = Vector3(8,0,0)
	var k := 1.0 if snap else 1.0-exp(-rate*d)
	for n in P: cur[n] = cur[n].lerp(P[n], k); sk.set_bone_pose_rotation(b[n], Quaternion.from_euler(cur[n]*PI/180.0))
	sk.position.y = lerpf(sk.position.y, hy, k)
	eye_m.emission_energy_multiplier = 0.0 if anim in ["wave","fall"] else (4.0 if anim in ["run","lunge"] else 1.8); eye.light_energy = eye_m.emission_energy_multiplier*.045
	eye.light_color = Color(1,.25,.1) if anim in ["run","lunge"] else Color(1,.6,.28); eye_m.emission = eye.light_color

# ---------- inteligencia ----------
func set_state(s: int) -> void:
	if state == s: return
	var old := state; state = s; repath = 0.0; path = PackedVector3Array(); wait = 0.0
	if s == CHASE and old != STUN: say("roar"); Sfx.chase(true)
	if s != CHASE and s != STUN: Sfx.chase(false)
	if s in [PATROL, INVESTIGATE, SEARCH, CHASE] and not breath.playing: breath.play()

func hear(p: Vector3, loud: float) -> void:
	if state in [STILL, SCRIPT, STUN, CHASE] or lvl == null: return
	if global_position.distance_to(p) < loud: target = p; set_state(INVESTIGATE); wait = .5; path = PackedVector3Array(); repath = 0.0

func flashed(from: Vector3) -> bool:
	if state in [STILL, SCRIPT] or global_position.distance_to(from) > 10.0: return false
	stun = 3.4; set_state(STUN); say("growl2", 4.0); return true

func _physics_process(d: float) -> void:
	if d > .1: d = .1
	if state == STILL or state == SCRIPT or lvl == null: pose(d); return
	var pl: Player = lvl.player; var pp := pl.global_position; var dist := global_position.distance_to(pp)
	growl_t -= d
	if growl_t < 0 and state != STUN: growl_t = randf_range(5,11) if state != CHASE else randf_range(2,4); say("growl%d" % (randi()%3), 2.0)
	var v := 0.0; jaw = move_toward(jaw, 1.0 if state == CHASE or state == STUN else .12, d*3)
	var sees := can_see(pl, dist)
	match state:
		STUN:
			anim = "stun"; stun -= d
			if stun <= 0: set_state(CHASE if not pl.hidden_in else SEARCH); last_seen = pp
			pose(d); return
		PATROL:
			v = patrol_v
			if path.is_empty():
				wait -= d; v = 0
				if wait <= 0: go(lvl.random_way(global_position, pp)); wait = randf_range(1.5,4)
		INVESTIGATE:
			v = patrol_v*1.55; wait -= d
			if wait > 0: v = 0; face(target, d*3)
			elif path.is_empty() and repath == 0.0: go(target); repath = 1.0
			elif path.is_empty(): set_state(SEARCH); lost = 5.0
		SEARCH:
			lost -= d; v = patrol_v*1.3
			if path.is_empty():
				wait -= d; v = 0; rotation.y += sin(t*1.4)*d*1.1
				if wait <= 0: go(lvl.near_cell(last_seen, 4)); wait = 1.3
			if lost <= 0: set_state(PATROL)
		CHASE:
			v = chase_v
			if sees and not pl.hidden_in: last_seen = pp; lost = 2.6
			elif not pl.hidden_in: lost -= d; last_seen = pp if lost > 1.2 else last_seen
			else: lost -= d*1.4
			repath -= d
			if repath <= 0: go(last_seen); repath = .3
			if lost <= 0: set_state(SEARCH); lost = 9.0
			if pl.hidden_in and sees and dist < 2.3: grab(); return
	if sees and state != CHASE: last_seen = pp; lost = 2.6; set_state(CHASE)
	if not pl.hidden_in and dist < 1.25 and not pl.dead: grab(); return
	# puertas
	var ahead := global_position + global_basis.z*1.3
	lvl.creature_door(ahead)
	speed = lerpf(speed, v, 1-exp(-7*d)); move(d)
	anim = "run" if state == CHASE else ("walk" if speed > .25 else "idle"); pose(d)

func grab() -> void:
	set_state(SCRIPT); breath.stop(); caught.emit()

func can_see(pl: Player, dist: float) -> bool:
	if pl.dead: return false
	if pl.hidden_in: return state == CHASE and lost > 1.9 and dist < 3.2   # solo si te ha visto entrar de cerca
	var r := 13.0 if pl.lamp_on else 9.5
	if pl.crouching: r *= .6
	if state == CHASE: r = 22.0
	if dist > r: return false
	var to := pl.global_position - global_position; to.y = 0
	if state != CHASE and dist > 2.2 and global_basis.z.angle_to(to) > deg_to_rad(62): return false
	return lvl.clear_line(global_position, pl.global_position)

func go(p: Vector3) -> void: path = lvl.find_path(global_position, p); pi = 0
func face(p: Vector3, k: float) -> void:
	var to := p - global_position
	if Vector2(to.x,to.z).length() > .05: rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(k,0,1))
func move(d: float) -> void:
	if pi >= path.size(): path = PackedVector3Array(); return
	var p := path[pi]; var to := p - global_position; to.y = 0; var st := speed*d
	if state == CHASE and pi >= path.size()-1 and lvl.clear_line(global_position, lvl.player.global_position): p = lvl.player.global_position; to = p-global_position; to.y = 0
	if to.length() <= maxf(st, .25): pi += 1
	if to.length() > .01: global_position += to.normalized()*minf(st, to.length()); face(p, d*7)
	walk_steps(st)
func walk_steps(dist: float) -> void:
	var o := int(step_acc); step_acc += dist/(1.5 if anim == "run" else .95)
	if int(step_acc) != o: step_i = (step_i+1)%3; steps.stream = Sfx.s("mstep%d" % step_i); steps.volume_db = 5.0 if anim == "run" else 0.0; steps.pitch_scale = randf_range(.9,1.08); steps.play()
