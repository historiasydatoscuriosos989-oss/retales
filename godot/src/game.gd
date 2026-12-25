extends Node
# Estado global: ajustes, progreso, plataforma.
var touch := false
var tapes := {}
var chapter := 0        # etapa mas lejana alcanzada
var started := false
var quality := 2        # 0 baja, 1 media, 2 alta
var sens := 1.0
var vol := 0.9
var invert := false
var shake := true
var items := {}
var batteries := 1
var deaths := 0
var web := OS.has_feature("web")
var keeps := OS.is_userfs_persistent()   # falso si el navegador bloquea el almacenamiento
var lite := false      # modo movil: texturas a la mitad, sin sombras, pocas luces a la vez
var q_set := false     # el jugador ha elegido la calidad a mano
var auto_k := 0      # bajadas automaticas de calidad si va lento
var main: Node
const PATH := "user://retales.cfg"
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	quality = 1 if web or OS.has_feature("mobile") else 2
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		for k in ["chapter","started","quality","sens","vol","invert","shake","deaths","q_set"]: set(k, c.get_value("g", k, get(k)))
		for t in c.get_value("g", "tapes", []): tapes[t] = true
	var acts := {"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN],"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"run":[KEY_SHIFT],"crouch":[KEY_CTRL,KEY_C],"use":[KEY_E],"lamp":[KEY_F],"uv":[KEY_R],"flash":[KEY_Q],"pause":[KEY_ESCAPE,KEY_P],"reload":[KEY_B],"brake":[KEY_SPACE]}
	if web: acts.crouch = [KEY_C]   # Ctrl+W cerraria la pestana
	for a in acts:
		InputMap.add_action(a)
		for k in acts[a]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
	apply()
func save() -> void:
	var c := ConfigFile.new()
	for k in ["chapter","started","quality","sens","vol","invert","shake","deaths","q_set"]: c.set_value("g", k, get(k))
	c.set_value("g", "tapes", tapes.keys()); c.save(PATH)
func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(vol, .0001)))
	var vp := get_viewport()
	vp.scaling_3d_scale = [.6, .8, 1.0][quality] if (web or OS.has_feature("mobile")) else [.67, .85, 1.0][quality]
	vp.scaling_3d_scale *= [1.0,.8,.66,.5][auto_k]
	vp.msaa_3d = Viewport.MSAA_DISABLED if quality == 0 or auto_k > 0 else Viewport.MSAA_2X
	vp.positional_shadow_atlas_size = [1024, 2048, 4096][quality]
func phone() -> void:
	lite = true
	if not q_set: quality = 0
	apply()
func fancy() -> bool: return RenderingServer.get_current_rendering_method() == "forward_plus"
func new_game() -> void: tapes = {}; chapter = 0; started = true; items = {}; batteries = 1; deaths = 0; save()
