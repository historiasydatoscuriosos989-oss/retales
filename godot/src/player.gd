class_name Player extends CharacterBody3D
var lvl: Level
var hud: Hud
var cam: Camera3D
var rig: Node3D
var spot: SpotLight3D
var fill: OmniLight3D
var flash_l: OmniLight3D
var lamp_on := true
var uv_on := false
var has_uv := false
var has_flash := false
var battery := 100.0
var health := 100.0
var stamina := 1.0
var crouching := false
var hidden_in := {}
var hidden_yaw := 0.0
var dead := false
var frozen := false
var busy := 0.0
var pitch := 0.0
var bob := 0.0
var step_i := 0
var step_kind := "tile"
var shake := 0.0
var sway := Vector2.ZERO
var look := Vector2.ZERO        # acumulado del raton o del dedo
var killer: Creature
var kill_t := 0.0
var flash_cd := 0.0
var eye_h := 1.62
var tired := false
var near_k := 1.0
var wall_d := 6.0
var soft := false      # el navegador no deja capturar el raton: se mira igual, sin captura
var ask_t := -1.0
var beat := 0.0
var col_s: CollisionShape3D
var touch_move := Vector2.ZERO
var touch_run := false

func _ready() -> void:
	collision_layer = 2; collision_mask = 1; floor_snap_length = .3
	col_s = CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = .3; c.height = 1.7; col_s.shape = c; col_s.position.y = .86; add_child(col_s)
	cam = Camera3D.new(); cam.fov = 72; cam.near = .04; cam.far = 90; cam.position.y = eye_h; add_child(cam); cam.make_current()
	rotation.y = lvl.check_yaw
	rig = Node3D.new(); cam.add_child(rig); rig.position = Vector3(.25,-.22,-.5); rig.scale = Vector3.ONE*.82
	var fl := MeshInstance3D.new(); fl.mesh = Props.get_mesh("flashlight"); rig.add_child(fl); var h := Geo.bin_node("hand"); h.rotation = Vector3(0,0,0); rig.add_child(h)
	for m in [fl,h]: m.layers = 2; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spot = SpotLight3D.new(); cam.add_child(spot); spot.position = Vector3(.12,-.12,-.1); spot.spot_range = 24; spot.spot_angle = 40; spot.spot_angle_attenuation = .55; spot.spot_attenuation = .85; spot.light_energy = 9; spot.light_color = Color(1,.93,.80); spot.shadow_enabled = Game.quality > 0; spot.shadow_bias = .04; spot.light_volumetric_fog_energy = .8; spot.light_cull_mask = 1; spot.light_projector = cookie() if Game.fancy() else null
	fill = OmniLight3D.new(); cam.add_child(fill); fill.position = Vector3(.1,.1,-.3); fill.omni_range = 6.5; fill.light_energy = .22; fill.light_color = Color(1,.9,.78)
	flash_l = OmniLight3D.new(); cam.add_child(flash_l); flash_l.omni_range = 16; flash_l.light_energy = 0; flash_l.position.z = -.4
	if lvl.idx >= 2: has_uv = true; has_flash = true
static var ck: ImageTexture
static func cookie() -> Texture2D:   # huella irregular de una linterna vieja
	if ck == null:
		var im := Image.create(256,256,false,Image.FORMAT_RGB8)
		for y in 256: for x in 256:
			var d := Vector2(x-128,y-128).length()/128.0; var v := 1.0-smoothstep(.72,1.0,d); v *= .55+.45*exp(-d*d*7.0)+.16*exp(-pow((d-.52)*14.0,2))-.10*exp(-pow((d-.36)*16.0,2)); im.set_pixel(x,y,Color(v,v*.99,v*.96))
		ck = ImageTexture.create_from_image(im)
	return ck

func _unhandled_input(e: InputEvent) -> void:
	if dead or frozen or hud.modal: return
	if e is InputEventMouseMotion and not Game.touch and (soft or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED): look += e.relative*.0021*Game.sens
	elif e is InputEventMouseButton and e.pressed and not Game.touch:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not soft: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; ask_t = .7
		elif e.button_index == MOUSE_BUTTON_LEFT: act("use")
		elif e.button_index == MOUSE_BUTTON_RIGHT: act("uv")
	for a in ["use","lamp","uv","flash","crouch","reload"]: if e.is_action_pressed(a) and not e.is_echo(): act(a)
func act(a: String) -> void:
	if dead or frozen or busy > 0 or hud.modal: return
	match a:
		"use":
			if hidden_in: unhide(); return
			var t := lvl.best(); if t: lvl.use(t)
		"lamp": lamp_on = not lamp_on; Sfx.play("click",-3)
		"uv": if has_uv: uv_on = not uv_on; lamp_on = true; Sfx.play("click",-3,1.3)
		"crouch": crouching = not crouching
		"reload": if Game.batteries > 0 and battery < 95: reload()
		"flash": flash()
func reload() -> void: Game.batteries -= 1; battery = 100.0; Sfx.play("locked",-5,1.4); hud.toast("Pilas nuevas. Te quedan %d" % Game.batteries)
func flash() -> void:
	if not has_flash or flash_cd > 0 or hidden_in: return
	if battery < 22: Sfx.play("locked",-6,1.6); hud.toast("Batería insuficiente para el flash"); return
	battery -= 22; flash_cd = 3.5; flash_l.light_energy = 26; Sfx.play("flash",1); hud.white(.75); kick(.3)
	var r := lvl.retales
	if r and r.visible:
		var v := r.global_position+Vector3(0,1.6,0)-cam.global_position
		if v.normalized().dot(-cam.global_basis.z) > .5 and lvl.clear_line(global_position, r.global_position): r.flashed(global_position)
	noise(14)
func noise(r: float) -> void: if lvl.retales and lvl.retales.visible: lvl.retales.hear(global_position, r)
func kick(a: float) -> void: shake = maxf(shake, a) if Game.shake else 0.0
func hide_in(t: Dictionary) -> void: hidden_in = t; velocity = Vector3.ZERO; busy = .35; col_s.disabled = true; Sfx.play("door",-8,1.7); global_position = t["in"]; rotation.y = t.yaw+PI; hidden_yaw = rotation.y; pitch = 0; lamp_on = false; hud.hiding(true)
func unhide() -> void: global_position = hidden_in.out; hidden_in = {}; busy = .3; col_s.disabled = false; Sfx.play("door",-8,1.7); hud.hiding(false)
func hurt(a: float) -> void:
	health -= a; kick(1.2); hud.pain(1.0)
	if health <= 0: die(null)
func die(k: Creature) -> void:
	if dead: return
	dead = true; killer = k; kill_t = 0; hidden_in = {}; hud.hiding(false); Sfx.chase(false); Sfx.play("scare",3); Game.deaths += 1; hud.close_modal()
	if k: k.set_state(Creature.SCRIPT); k.anim = "lunge"
func revive(p: Vector3, yaw: float) -> void:
	dead = false; killer = null; health = 100; stamina = 1; battery = maxf(battery, 45); global_position = p; rotation = Vector3(0,yaw,0); pitch = 0; cam.rotation = Vector3.ZERO; velocity = Vector3.ZERO; col_s.disabled = false; crouching = false; lamp_on = true; frozen = false; busy = 0

func _physics_process(d: float) -> void:
	busy = maxf(0, busy-d); flash_cd = maxf(0, flash_cd-d)
	if dead or frozen or hidden_in or busy > 0 or hud.modal: velocity = Vector3.ZERO; return
	var i := Input.get_vector("left","right","up","down"); if touch_move.length() > .1: i = touch_move
	var want: bool = (Input.is_action_pressed("run") or touch_run) and i.y < -.2 and not crouching
	if tired and stamina > .3: tired = false
	var run := want and not tired and i.length() > .3
	stamina = clampf(stamina+(-d/6.5 if run else d/7.0), 0, 1); if stamina <= 0: tired = true;
	var wet: bool = lvl.water != null and lvl.water.position.y > .12
	var v := (1.35 if crouching else (4.9 if run else 2.75))*(.86 if wet else 1.0)
	var w := global_basis*Vector3(i.x,0,i.y)*v
	velocity.x = lerpf(velocity.x, w.x, 1-exp(-11*d)); velocity.z = lerpf(velocity.z, w.z, 1-exp(-11*d)); velocity.y = 0 if is_on_floor() else velocity.y-9.8*d
	move_and_slide()
	var sp := Vector2(velocity.x,velocity.z).length(); var ob := int(bob); bob += sp*d/(1.0 if run else (.62 if crouching else .78))*.62
	if int(bob) != ob and sp > .4:
		step_i = (step_i+1+randi()%2)%4; Sfx.play("step_%s%d" % [step_kind, step_i], -20 if crouching else (-3 if run else -9), randf_range(.92,1.08))
		var base := 2.2 if crouching else (17.0 if run else 7.0); noise(base*(1.35 if wet and not crouching else 1.0))

func _process(d: float) -> void:
	if ask_t > 0:
		ask_t -= d
		if ask_t <= 0 and Game.web and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: soft = true; hud.toast("Mueve el ratón para mirar; llévalo al borde para seguir girando",4.0)
	if soft and not Game.touch and not dead and not frozen and not hud.modal:
		var mp := get_viewport().get_mouse_position()/get_viewport().get_visible_rect().size
		if mp.x < .08: look.x -= d*1.9
		elif mp.x > .92: look.x += d*1.9
	if look != Vector2.ZERO and not dead and not frozen:
		rotation.y -= look.x; pitch = clampf(pitch-look.y*(-1 if Game.invert else 1), -1.45, 1.45); sway = (sway+look*.35).limit_length(.12); look = Vector2.ZERO
		if hidden_in: rotation.y = hidden_yaw+clampf(angle_difference(hidden_yaw, rotation.y), -.55,.55); pitch = clampf(pitch,-.4,.4)
	sway = sway.lerp(Vector2.ZERO, 1-exp(-9*d)); shake = maxf(0, shake-d*1.6)
	eye_h = lerpf(eye_h, .92 if crouching else 1.62, 1-exp(-9*d)); var sp := Vector2(velocity.x,velocity.z).length(); var am := clampf(sp/4.0,0,1.2); var t := lvl.time
	if dead:
		kill_t += d
		if killer:
			var fwd := -global_basis.z; var dir := (killer.global_position-global_position); dir.y = 0
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x,-dir.z), 1-exp(-16*d)); killer.face(global_position, 1.0); killer.jaw = minf(1.25, killer.jaw+d*5); var dst := lerpf(2.1,1.18,clampf(kill_t*3.2,0,1)); killer.global_position = global_position+dir.normalized()*dst if dir.length() > .01 else killer.global_position; killer.sk.position.y = lerpf(killer.sk.position.y,-.42,.3)
			cam.position = Vector3(0,1.62,0)+Vector3(randf()-.5,randf()-.5,0)*.05; cam.rotation = Vector3(.22+randf()*.03,0,sin(kill_t*37)*.05); cam.fov = lerpf(cam.fov, 58, 1-exp(-6*d)); spot.light_energy = 3.5; spot.visible = true
		else: cam.position.y = lerpf(cam.position.y,.25,1-exp(-3*d)); cam.rotation.z = lerpf(cam.rotation.z,1.1,1-exp(-3*d))
		return
	cam.position = Vector3(cos(bob*PI)*.022*am, eye_h+absf(sin(bob*PI))*.05*am+sin(t*1.3)*.006, 0); var sh := shake*shake*.03; cam.rotation = Vector3(pitch+randf_range(-1,1)*sh, randf_range(-1,1)*sh, -cos(bob*PI)*.006*am+randf_range(-1,1)*sh); cam.fov = lerpf(cam.fov, 72+(sp-2.75)*2.2 if sp > 3 else 72.0, 1-exp(-5*d))
	rig.position = rig.position.lerp(Vector3(.25-sway.x*.5+cos(bob*PI)*.012*am, (-.215 if lamp_on else -.48)+sway.y*.5-absf(sin(bob*PI))*.014*am+sin(t*1.3+.6)*.003, -.5+clampf(1.05-wall_d,0,.42)), 1-exp(-14*d)); rig.rotation = Vector3(-sway.y*1.4+.02,.16-sway.x*1.6,.0); rig.visible = not hidden_in
	health = minf(100, health+d*4.0)
	if lamp_on: battery = maxf(0, battery-d*(.72 if uv_on else .42))
	if battery <= 0 and Game.batteries > 0: reload()
	var e := 0.0; if lamp_on: e = 1.0 if battery > 15 else (.5+.3*sin(t*21)*sin(t*13) if battery > 0 else .12)
	var r := lvl.retales; var rd := 99.0; if r and r.visible and r.state != Creature.STILL: rd = r.global_position.distance_to(global_position)
	if rd < 7 and sin(t*41)*sin(t*17) > .3: e *= .45
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position-cam.global_basis.z*6.0, 1)); near_k = lerpf(near_k, clampf(cam.global_position.distance_to(hit.position)/5.0,.07,1.0) if hit else 1.0, 1-exp(-6*d)); wall_d = cam.global_position.distance_to(hit.position) if hit else 6.0
	spot.visible = e > 0; spot.light_energy = (6.4 if not uv_on else 7.0)*e*near_k; spot.light_color = Color(1,.93,.80) if not uv_on else Color(.36,.16,1.0); fill.light_energy = .5*e*clampf(near_k*1.6,.2,1.0); fill.light_color = spot.light_color; flash_l.light_energy = lerpf(flash_l.light_energy, 0, 1-exp(-9*d)); spot.rotation = Vector3(-sway.y*.6,-sway.x*.6,0)
	var fear := clampf(1.0-rd/11.0,0,1) if rd < 11 else 0.0; if r and r.visible and r.state == Creature.CHASE: fear = maxf(fear,.35)
	hud.fx(fear, 1.0-health/100.0, 1.0 if uv_on and lamp_on else 0.0, d)
	beat -= d; if (fear > .15 or health < 60) and beat <= 0: beat = lerpf(1.05,.5,fear); Sfx.play("heart", lerpf(-16,-3,maxf(fear,1-health/100)))
	hud.status(battery, stamina, health); hud.prompt("Salir de la taquilla" if hidden_in else ("" if frozen or busy > 0 else prompt()))
func prompt() -> String: var b := lvl.best(); return lvl.label_of(b) if b else ""
