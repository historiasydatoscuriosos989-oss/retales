extends Node
var cache := {}
var pool: Array[AudioStreamPlayer] = []
var amb: AudioStreamPlayer
var amb2: AudioStreamPlayer
var mus: AudioStreamPlayer
var vox: AudioStreamPlayer
var heart: AudioStreamPlayer
var chasing := false
const LOOPS := ["rain","rain_roof","chase","engine","breath","fire","alarm","hum"]
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for n in ["amb","amb2","mus","vox","heart"]: var p := AudioStreamPlayer.new(); add_child(p); set(n, p)
func s(n: String) -> AudioStream:
	if not cache.has(n):
		var a: AudioStreamOggVorbis = load("res://snd/%s.ogg" % n)
		a.loop = n in LOOPS or n.begins_with("amb_"); cache[n] = a
	return cache[n]
func play(n: String, v := 0.0, p := 1.0) -> void:
	for q in pool:
		if not q.playing: q.stream = s(n); q.volume_db = v; q.pitch_scale = p; q.play(); return
func at(n: String, pos: Vector3, parent: Node, v := 0.0, p := 1.0) -> void:
	var a := AudioStreamPlayer3D.new(); parent.add_child(a); a.global_position = pos; a.stream = s(n); a.volume_db = v; a.pitch_scale = p; a.unit_size = 5; a.max_distance = 40; a.finished.connect(a.queue_free); a.play()
func ambience(n: String, v := -8.0, n2 := "", v2 := -14.0) -> void:
	for q in [[amb,n,v],[amb2,n2,v2]]:
		if q[1] == "": q[0].stop()
		else: q[0].stream = s(q[1]); q[0].volume_db = q[2]; q[0].play()
func voice(n: String, v := 2.0) -> void: vox.stream = s("v_" + n); vox.volume_db = v; vox.play()
func chase(on: bool) -> void:
	if on == chasing: return
	chasing = on
	if on: mus.stream = s("chase"); mus.volume_db = -5; mus.play()
	else: var t := create_tween(); t.tween_property(mus, "volume_db", -50.0, 2.2); t.tween_callback(func(): if not chasing: mus.stop())
func silence() -> void:
	chasing = false
	for q in [amb,amb2,mus,vox,heart]: q.stop()
