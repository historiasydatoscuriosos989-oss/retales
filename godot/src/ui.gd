class_name Ui
const INK := Color("#120f0d")
const CREAM := Color("#e8d6ad")
const RED := Color("#8f2a22")
const MUST := Color("#d09a30")
static var th: Theme
static func big() -> Font: return load("res://font/bowlby-one-latin-400-normal.woff2")
static func txt(b := false) -> Font: return load("res://font/barlow-condensed-latin-%d-normal.woff2" % (700 if b else 500))
static func theme() -> Theme:
	if th: return th
	th = Theme.new(); th.default_font = txt(); th.default_font_size = 24; th.set_color("font_color","Label",CREAM)
	return th
static func label(t: String, size := 24, c := CREAM, f: Font = null, al := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", f if f else txt()); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); l.add_theme_color_override("font_outline_color", Color(.04,.03,.025,.85)); l.add_theme_constant_override("outline_size", 8); l.horizontal_alignment = al; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if t.length() > 40 or t == "" else TextServer.AUTOWRAP_OFF; if t.length() > 40: l.custom_minimum_size.x = 600
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
static func full(c: Control) -> Control: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); return c
static func rect(c: Color) -> ColorRect: var r := ColorRect.new(); r.color = c; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; full(r); return r

class Patch extends Button:   # boton con forma de retal cosido
	var base := RED
	var k := 0.0
	func _init(t := "", f: Callable = Callable(), c := RED, w := 300.0, h := 62.0) -> void:
		text = t; base = c; custom_minimum_size = Vector2(w,h); focus_mode = Control.FOCUS_ALL; size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		for s in ["normal","hover","pressed","focus","disabled"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
		add_theme_font_override("font", Ui.txt(true)); add_theme_font_size_override("font_size", 28)
		for s in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]: add_theme_color_override(s, Color(0,0,0,0))
		if f.is_valid(): pressed.connect(func(): Sfx.play("click",-2); f.call())
	func _process(d: float) -> void: var g := 1.0 if (is_hovered() and not Game.touch) or has_focus() else 0.0; if absf(k-g) > .01: k = lerpf(k,g,1-exp(-14*d)); queue_redraw()
	func _draw() -> void:
		var c := base.lerp(base.lightened(.22), k); var s := size; var pts := PackedVector2Array([Vector2(3,1),Vector2(s.x-2,4),Vector2(s.x-5,s.y-2),Vector2(1,s.y-4)])
		if disabled: c = Color(.16,.14,.13)
		draw_colored_polygon(PackedVector2Array([pts[0]+Vector2(3,5),pts[1]+Vector2(3,5),pts[2]+Vector2(3,5),pts[3]+Vector2(3,5)]), Color(0,0,0,.5)); draw_colored_polygon(pts, c)
		var q := [Vector2(10,8),Vector2(s.x-9,11),Vector2(s.x-12,s.y-9),Vector2(8,s.y-11)]
		for i in 4: draw_dashed_line(q[i], q[(i+1)%4], Color(CREAM,.45+.5*k), 2.0, 9.0, true)
		if text != "": draw_string(Ui.txt(true), Vector2(0,s.y*.5+9), text, HORIZONTAL_ALIGNMENT_CENTER, s.x, 28, Color(CREAM,.35 if disabled else 1.0))
class Slide extends HSlider:
	func _init(v: float, a: float, b: float, f: Callable) -> void:
		min_value = a; max_value = b; step = .01; value = v; custom_minimum_size = Vector2(260,44); value_changed.connect(f)
