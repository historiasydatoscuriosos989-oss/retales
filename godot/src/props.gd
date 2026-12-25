class_name Props
# Atrezo modelado por codigo. Cada uno se construye una vez y se reutiliza.
static var cache := {}
static func get_mesh(k: String) -> ArrayMesh:
	if not cache.has(k): var g := Geo.new(); (load("res://src/props.gd") as GDScript).call("p_" + k, g); cache[k] = g.mesh()
	return cache[k]
const MET := "metal#7f8a86"
const DK := "metal#4a4f50"
static func p_desk(g: Geo) -> void:
	g.box("wood", Vector3(1.7,.05,.85), Vector3(0,.76,0), Vector3.ZERO, .015, 1.0)
	for x in [-.62,.62]:
		g.box(MET, Vector3(.4,.7,.75), Vector3(x,.38,0))
		for i in 3: g.box(MET, Vector3(.35,.2,.02), Vector3(x,.15+i*.225,.385)); g.box("plain#b9b4a4:0.25:0.9", Vector3(.12,.018,.02), Vector3(x,.17+i*.225,.405), Vector3.ZERO, .005)
	g.box("plain#2a2623:0.5", Vector3(.42,.3,.34), Vector3(-.35,.94,-.12), Vector3(0,14,0), .04); g.box("glass#7fa093", Vector3(.33,.24,.01), Vector3(-.307,.95,.055), Vector3(0,14,0), .004); g.box("plain#0a100e:0.12", Vector3(.33,.24,.01), Vector3(-.31,.95,.048), Vector3(0,14,0), .004)
	g.box("plain#d8cfb8:0.9", Vector3(.21,.012,.3), Vector3(.2,.792,.1), Vector3(0,-18,0), .001); g.box("plain#c9bfa6:0.9", Vector3(.21,.006,.3), Vector3(.27,.788,.02), Vector3(0,21,0), .001)
	g.lathe("plain#7a2f26:0.3", [Vector2(0,0),Vector2(.036,0),Vector2(.04,.09),Vector2(.035,.09),Vector2(.032,.01),Vector2(0,.01)], Vector3(.6,.785,.22), Vector3.ZERO, 16); g.ring("plain#7a2f26:0.3", .025,.006, Vector3(.65,.83,.22), Vector3(90,0,0), 12, 6)
static func p_table(g: Geo) -> void:
	g.box("wood", Vector3(1.8,.06,1.0), Vector3(0,.74,0), Vector3.ZERO, .02, .8)
	for x in [-.8,.8]: for z in [-.4,.4]: g.box("wood#9a8a7a", Vector3(.08,.72,.08), Vector3(x,.36,z), Vector3.ZERO, .01)
	g.box("wood#9a8a7a", Vector3(1.6,.09,.04), Vector3(0,.66,.4)); g.box("wood#9a8a7a", Vector3(1.6,.09,.04), Vector3(0,.66,-.4))
	g.lathe("plain#a9a69b:0.25", [Vector2(0,0),Vector2(.08,0),Vector2(.13,.025),Vector2(.125,.03),Vector2(.07,.008),Vector2(0,.008)], Vector3(-.4,.77,.1), Vector3.ZERO, 20); g.cyl("glass#9fb0a6", .035,.04,.12, Vector3(.35,.83,-.2)); g.box("plain#b9ae93:0.9", Vector3(.3,.004,.2), Vector3(.2,.773,.2), Vector3(0,31,0), .001)
static func p_chair(g: Geo) -> void:
	g.box("wood#b08a66", Vector3(.42,.03,.42), Vector3(0,.45,0), Vector3(2,0,0), .012, 1.4); g.box("wood#b08a66", Vector3(.42,.2,.025), Vector3(0,.82,-.22), Vector3(-10,0,0), .01, 1.4)
	for x in [-.18,.18]: g.pipe(DK, Vector3(x,0,.2), Vector3(x,.44,.18), .013); g.pipe(DK, Vector3(x,0,-.22), Vector3(x,.46,-.17), .013); g.pipe(DK, Vector3(x,.46,-.17), Vector3(x,.92,-.25), .013); g.pipe(DK, Vector3(x,.2,.19), Vector3(x,.2,-.195), .009)
static func p_shelf(g: Geo) -> void:
	for x in [-.85,.85]: for z in [-.24,.24]: g.box(DK, Vector3(.045,2.1,.045), Vector3(x,1.05,z), Vector3.ZERO, .004)
	for i in 4:
		g.box(MET, Vector3(1.75,.03,.54), Vector3(0,.18+i*.6,0), Vector3.ZERO, .006); var x := -.68
		while x < .7:
			var w := .22+fposmod(sin(i*7.3+x*19.0)*43.7,1.0)*.2; var h := .16+fposmod(sin(i*3.1+x*31.0)*91.7,1.0)*.26; var kind := int(fposmod(sin(i*5.1+x*11.0)*57.3,1.0)*4)
			if kind == 0: g.cyl("plain#6b6f5e:0.45:0.4", w*.42,w*.42,h, Vector3(x+w*.4,.195+i*.6+h*.5,0)); g.cyl("plain#a34a32:0.7", w*.425,w*.425,h*.5, Vector3(x+w*.4,.195+i*.6+h*.5,0))
			elif kind < 3: g.box("wood#c9a67a" if kind == 1 else "fabric#a88a62", Vector3(w*.9,h,.38), Vector3(x+w*.45,.195+i*.6+h*.5,0), Vector3(0,(kind-1)*9-4,0), .01, 1.1); g.box("plain#d6cdb4:0.9", Vector3(w*.4,h*.35,.004), Vector3(x+w*.45,.195+i*.6+h*.5,.2), Vector3(0,(kind-1)*9-4,0), .001)
			x += w+.04
static func p_crates(g: Geo) -> void:
	var f := func(p: Vector3, s: float, r: float) -> void:
		var o := g.tf; g.tf = Geo.X(p, Vector3(0,r,0)); g.box("wood", Vector3(s*.94,s*.94,s*.94), Vector3(0,s/2,0), Vector3.ZERO, .005, .8)
		for y in [.05,.95]: for a in [0,90]: g.box("wood#c9b79a", Vector3(s,s*.1,.03), Geo.X(Vector3.ZERO,Vector3(0,a,0))*Vector3(0,s*y,s*.485), Vector3(0,a,0), .004); g.box("wood#c9b79a", Vector3(s,s*.1,.03), Geo.X(Vector3.ZERO,Vector3(0,a,0))*Vector3(0,s*y,-s*.485), Vector3(0,a,0), .004)
		for x in [-.45,.45]: for z in [-.485,.485]: g.box("wood#c9b79a", Vector3(s*.1,s,.03), Vector3(s*x,s*.5,s*z), Vector3.ZERO, .004)
		g.box("wood#c9b79a", Vector3(s*1.2,s*.1,.025), Vector3(0,s*.5,s*.485), Vector3(0,0,42), .004); g.tf = o
	f.call(Vector3(-.4,0,-.25), .85, 6); f.call(Vector3(.52,0,-.1), .7, -14); f.call(Vector3(-.3,.85,-.2), .62, 24); f.call(Vector3(.2,0,.62), .5, 35)
static func p_locker(g: Geo) -> void:
	for x in [-.31,.31]:
		g.box("metal#5d7a78", Vector3(.6,2.05,.03), Vector3(x,1.06,-.3)); g.box("metal#5d7a78", Vector3(.6,.03,.62), Vector3(x,2.08,0)); g.box("metal#5d7a78", Vector3(.6,.1,.62), Vector3(x,.05,0))
		for s in [-.295,.295]: g.box("metal#5d7a78", Vector3(.02,2.05,.62), Vector3(x+s,1.06,0))
		g.box("metal#6c8a87", Vector3(.555,1.95,.022), Vector3(x,1.08,.3), Vector3.ZERO, .008)
		for i in 6: g.box("plain#050606:1", Vector3(.3,.012,.005), Vector3(x,1.66+i*.045,.313), Vector3.ZERO, .001); g.box("metal#6c8a87", Vector3(.32,.02,.02), Vector3(x,1.683+i*.045,.318), Vector3(35,0,0), .003)
		g.box("plain#c7c2b4:0.25:0.9", Vector3(.03,.15,.03), Vector3(x+.2,1.08,.325), Vector3.ZERO, .008); g.box("plain#d8d0b4:0.6", Vector3(.12,.05,.004), Vector3(x,1.95,.313), Vector3.ZERO, .001)
static func p_pillar(g: Geo) -> void:
	g.box("concrete#c9c2b4", Vector3(.62,8,.62), Vector3(0,4,0), Vector3.ZERO, .05); g.box("concrete#8f8a80", Vector3(.8,.22,.8), Vector3(0,.11,0), Vector3.ZERO, .03)
	for i in 4: g.box("plain#b08a1c:0.6" if i % 2 == 0 else "plain#15130f:0.6", Vector3(.635,.14,.635), Vector3(0,.95+i*.14,0), Vector3.ZERO, .05)
static func p_barrel(g: Geo) -> void:
	for q in [[Vector3(-.36,0,-.2),"metal#8a4a34"],[Vector3(.36,0,-.1),"metal#4d6a72"],[Vector3(.02,0,.44),"metal#8a7a34"]]:
		g.lathe(q[1], [Vector2(0,.01),Vector2(.28,.01),Vector2(.295,.03),Vector2(.285,.05),Vector2(.285,.29),Vector2(.3,.31),Vector2(.285,.33),Vector2(.285,.58),Vector2(.3,.6),Vector2(.285,.62),Vector2(.285,.86),Vector2(.297,.88),Vector2(.28,.9),Vector2(.27,.87),Vector2(0,.87)], q[0], Vector3.ZERO, 22); g.cyl(DK, .03,.03,.03, q[0]+Vector3(.15,.88,.05))
static func p_machine(g: Geo) -> void:
	g.box("metal#6f7d62", Vector3(1.7,1.1,1.2), Vector3(0,.6,0), Vector3.ZERO, .04); g.box(DK, Vector3(1.85,.12,1.35), Vector3(0,.06,0)); g.box("metal#6f7d62", Vector3(.9,.9,.8), Vector3(-.3,1.6,-.1), Vector3.ZERO, .05)
	g.cyl(DK, .16,.16,1.3, Vector3(.5,1.75,-.2)); g.cyl(MET, .24,.24,.12, Vector3(.5,2.4,-.2)); g.ring("plain#8c2a20:0.45", .24,.022, Vector3(.5,1.3,.66), Vector3(90,0,0)); g.pipe(MET, Vector3(.5,1.3,.55), Vector3(.5,1.3,.68), .03)
	for a in 3: g.pipe("plain#8c2a20:0.45", Vector3(.5,1.3,.66), Vector3(.5+cos(a*TAU/3)*.24,1.3+sin(a*TAU/3)*.24,.66), .013)
	g.box("plain#1a1c1b:0.4", Vector3(.62,.42,.03), Vector3(-.3,1.68,.31), Vector3.ZERO, .01)
	for i in 3: g.lathe("plain#d9d2bb:0.4", [Vector2(0,0),Vector2(.07,0),Vector2(.07,.012),Vector2(0,.012)], Vector3(-.49+i*.19,1.75,.32), Vector3(90,0,0), 18); g.box("plain#a02018:0.4", Vector3(.006,.055,.004), Vector3(-.49+i*.19+.012,1.765,.336), Vector3(0,0,-30+i*37), .001); g.ball("glow#ff3a20:1.6" if i == 1 else "plain#30312c:0.2", .02, Vector3(-.49+i*.19,1.58,.33), Vector3.ONE, 8)
	for i in 5: g.box("plain#0a0a0a:1", Vector3(.5,.02,.01), Vector3(-.4,.4+i*.09,.602), Vector3.ZERO, .002)
	g.pipe("metal#8a5a3c", Vector3(-.7,1.9,-.3), Vector3(-.7,8,-.3), .07); g.ring(MET, .08,.025, Vector3(-.7,2.6,-.3))
static func p_conveyor(g: Geo) -> void:
	g.box("plain#16171a:0.85", Vector3(2.0,.05,.95), Vector3(0,.86,0), Vector3.ZERO, .01)
	for z in [-.52,.52]: g.box("metal#a08a3a", Vector3(2.0,.18,.06), Vector3(0,.84,z)); 
	for x in [-.8,.8]: for z in [-.48,.48]: g.box(DK, Vector3(.07,.78,.07), Vector3(x,.39,z))
	for i in 7: g.cyl(MET, .05,.05,.98, Vector3(-.86+i*.287,.80,0), Vector3(90,0,0), 10)
static func p_cot(g: Geo) -> void:
	for x in [-.42,.42]: for z in [-.85,.85]: g.pipe("plain#b7b2a2:0.45:0.3", Vector3(x,0,z), Vector3(x,.95,z), .022); g.ball("plain#a8862e:0.3:0.8", .034, Vector3(x,.97,z), Vector3.ONE, 10)
	for z in [-.85,.85]:
		for y in [.4,.88]: g.pipe("plain#b7b2a2:0.45:0.3", Vector3(-.42,y,z), Vector3(.42,y,z), .017)
		for i in 6: g.pipe("plain#b7b2a2:0.45:0.3", Vector3(-.3+i*.12,.4,z), Vector3(-.3+i*.12,.88,z), .009)
	g.box("fabric#b9b09a", Vector3(.8,.16,1.66), Vector3(0,.46,0), Vector3.ZERO, .06, 2.0); g.box("fabric#7a4238", Vector3(.84,.07,1.0), Vector3(.01,.55,.33), Vector3(1.5,2,0), .03, 2.0); g.box("fabric#d2cab4", Vector3(.56,.1,.34), Vector3(0,.58,-.6), Vector3(4,7,0), .045, 2.0)
static func p_sofa(g: Geo) -> void:
	g.box("fabric#6d3a30", Vector3(1.8,.28,.8), Vector3(0,.28,0), Vector3.ZERO, .05, 1.6); g.box("fabric#6d3a30", Vector3(1.8,.6,.22), Vector3(0,.66,-.34), Vector3(-8,0,0), .08, 1.6)
	for x in [-.42,.42]: g.box("fabric#7a4236", Vector3(.8,.17,.64), Vector3(x,.48,.06), Vector3(0,x*4,x*3), .07, 1.6)
	for x in [-.9,.9]: g.box("fabric#6d3a30", Vector3(.2,.58,.82), Vector3(x,.39,0), Vector3.ZERO, .08, 1.6)
	for x in [-.8,.8]: for z in [-.32,.32]: g.cyl("wood", .03,.022,.12, Vector3(x,.06,z))
static func p_plant(g: Geo) -> void:
	g.lathe("plain#7a4a34:0.85", [Vector2(0,0),Vector2(.17,0),Vector2(.24,.38),Vector2(.27,.38),Vector2(.27,.44),Vector2(.23,.44),Vector2(.22,.38),Vector2(0,.38)], Vector3.ZERO, Vector3.ZERO, 20)
	for i in 13: var a := i*2.4; var h := .75+fmod(i*.37,.6); g.pipe("plain#4a3c22:0.95", Vector3(0,.38,0), Vector3(cos(a)*.2,h,sin(a)*.2), .008, 5); g.box("plain#4e4426:0.95", Vector3(.05,.004,.42), Vector3(cos(a)*.34,h-.08,sin(a)*.34), Vector3(38+fmod(i*17,30),90-rad_to_deg(a),0), .001)
static func p_vending(g: Geo) -> void:
	g.box("metal#8c3a30", Vector3(1.0,1.95,.8), Vector3(0,1.0,0), Vector3.ZERO, .04); g.box("plain#0b0d0e:0.1", Vector3(.62,1.2,.02), Vector3(-.12,1.2,.4), Vector3.ZERO, .004); g.box("glow#ffd9a0:0.7", Vector3(.9,.2,.02), Vector3(0,1.86,.4), Vector3.ZERO, .006)
	for r in 4: for c in 4: g.cyl(["plain#8a3b2c:0.3","plain#a8842c:0.3","plain#3c6a70:0.3"][(r+c)%3], .035,.035,.13, Vector3(-.35+c*.155,.74+r*.28,.415))
	g.box("plain#0a0a0a:0.6", Vector3(.62,.16,.03), Vector3(-.12,.34,.4)); g.box("plain#c9c3b0:0.3:0.7", Vector3(.14,.3,.03), Vector3(.35,1.2,.405))
static func p_sink(g: Geo) -> void:
	g.box("plain#c4c2b6:0.12", Vector3(.62,.16,.46), Vector3(0,.82,-.05), Vector3.ZERO, .05); g.box("plain#3a342a:0.5", Vector3(.46,.01,.3), Vector3(0,.905,-.03), Vector3.ZERO, .002); g.cyl("plain#c4c2b6:0.12", .09,.07,.75, Vector3(0,.38,-.1)); g.pipe("plain#b8b8b0:0.2:0.95", Vector3(0,.9,-.22), Vector3(0,1.08,-.2), .014); g.pipe("plain#b8b8b0:0.2:0.95", Vector3(0,1.08,-.2), Vector3(0,1.05,-.05), .014)
	g.box("plain#6a746f:0.06:0.95", Vector3(.6,.8,.012), Vector3(0,1.62,-.26)); g.box("wood", Vector3(.68,.05,.03), Vector3(0,2.03,-.26)); g.box("wood", Vector3(.68,.05,.03), Vector3(0,1.21,-.26))
static func p_toilet(g: Geo) -> void:
	g.lathe("plain#c4c2b6:0.12", [Vector2(0,0),Vector2(.13,0),Vector2(.1,.2),Vector2(.2,.38),Vector2(.21,.41),Vector2(.15,.41),Vector2(.1,.3),Vector2(0,.28)], Vector3(0,0,.05), Vector3.ZERO, 22); g.box("plain#c4c2b6:0.12", Vector3(.42,.38,.18), Vector3(0,.62,-.22), Vector3.ZERO, .04); g.box("plain#4a3a2c:0.4", Vector3(.38,.42,.025), Vector3(0,.62,-.1), Vector3(-12,0,0), .012)
	for x in [-.85,.85]: g.box("panel", Vector3(.04,1.9,1.6), Vector3(x,1.1,.1), Vector3.ZERO, .006)
static func p_carousel(g: Geo) -> void:
	g.cyl("wood#b5473a", 1.5,1.5,.18, Vector3(0,.09,0), Vector3.ZERO, 32); g.cyl("plain#a8862e:0.35:0.7", .11,.11,2.5, Vector3(0,1.3,0)); g.lathe("fabric#a8483a", [Vector2(1.6,2.3),Vector2(1.6,2.42),Vector2(.1,2.9),Vector2(0,2.9)], Vector3.ZERO, Vector3.ZERO, 32, 2.0); g.lathe("wood", [Vector2(1.58,2.32),Vector2(0,2.34)], Vector3.ZERO, Vector3.ZERO, 32)
	for i in 5:
		var a := TAU*i/5; var p := Vector3(cos(a)*1.05,0,sin(a)*1.05); var y := .72+.14*sin(i*2.1); g.pipe("plain#a8862e:0.35:0.7", p, p+Vector3(0,2.3,0), .02); var o := g.tf; g.tf = Geo.X(p+Vector3(0,y,0), Vector3(0,-rad_to_deg(a),0)); var c: String = ["plain#cfc4a8:0.4","plain#5c7f86:0.4","plain#b5786a:0.4"][i%3]
		g.ball(c, .17, Vector3.ZERO, Vector3(.75,.8,1.6)); g.ball(c, .09, Vector3(0,.26,.34), Vector3(.7,.8,1.5)); g.pipe(c, Vector3(0,.05,.2), Vector3(0,.26,.28), .065)
		for s in [-1,1]: g.pipe(c, Vector3(.06*s,-.08,.18), Vector3(.06*s,-.28,.28), .026); g.pipe(c, Vector3(.06*s,-.08,-.18), Vector3(.06*s,-.3,-.24), .026); g.ball("plain#050505:0.1", .014, Vector3(.058*s,.29,.38), Vector3.ONE, 8)
		g.box("fabric#7a2f2a", Vector3(.2,.03,.22), Vector3(0,.135,-.02), Vector3.ZERO, .012, 2); g.tf = o
	for i in 16: var a := TAU*i/16; g.ball("glow#ffcf80:1.2" if i % 3 else "plain#4a4438:0.2", .03, Vector3(cos(a)*1.6,2.36,sin(a)*1.6), Vector3.ONE, 8)
static func p_pedestal(g: Geo) -> void:
	g.cyl("concrete#c9c2b4", .95,.9,.16, Vector3(0,.08,0), Vector3.ZERO, 32); g.cyl("wood#a86a4a", .8,.8,.34, Vector3(0,.32,0), Vector3.ZERO, 32); g.cyl("plain#a8862e:0.3:0.8", .84,.84,.05, Vector3(0,.5,0), Vector3.ZERO, 32); g.box("plain#a8862e:0.3:0.8", Vector3(.6,.18,.02), Vector3(0,.32,.8))
static func p_battery(g: Geo) -> void: g.cyl("plain#a8862e:0.3:0.6", .028,.028,.1, Vector3(0,.05,0)); g.cyl("plain#161412:0.35", .0285,.0285,.06, Vector3(0,.04,0)); g.cyl("plain#c9c9c0:0.2:0.9", .01,.01,.012, Vector3(0,.106,0), Vector3.ZERO, 10); g.cyl("plain#a8862e:0.3:0.6", .028,.028,.1, Vector3(.065,.028,.03), Vector3(90,30,0)); g.cyl("plain#161412:0.35", .0285,.0285,.06, Vector3(.06,.028,.025), Vector3(90,30,0))
static func p_tape(g: Geo) -> void:
	g.box("plain#b5ab90:0.45", Vector3(.105,.014,.066), Vector3(0,.008,0), Vector3.ZERO, .004); g.box("plain#8c2f26:0.7", Vector3(.09,.002,.034), Vector3(0,.0155,-.006), Vector3.ZERO, .0005)
	for x in [-.021,.021]: g.cyl("plain#0e0d0c:0.5", .008,.008,.003, Vector3(x,.0165,-.004), Vector3.ZERO, 10)
static func p_note(g: Geo) -> void: g.box("plain#cfc3a2:0.95", Vector3(.2,.003,.28), Vector3(0,.004,0), Vector3(0,9,0), .0005); for i in 9: g.box("plain#3a3228:0.95", Vector3(.15-fmod(i*.031,.05),.0006,.004), Vector3(-.004,.006,-.1+i*.024), Vector3(0,9,0), .0001)
static func p_fuse(g: Geo) -> void: g.cyl("glass#d0c49a", .022,.022,.1, Vector3(0,.03,0), Vector3(0,0,90)); g.cyl("plain#b8762e:0.25:0.9", .025,.025,.03, Vector3(-.055,.03,0), Vector3(0,0,90)); g.cyl("plain#b8762e:0.25:0.9", .025,.025,.03, Vector3(.055,.03,0), Vector3(0,0,90)); g.pipe("glow#ffb050:1.5", Vector3(-.045,.03,0), Vector3(.045,.03,0), .002, 5)
static func p_key(g: Geo) -> void: g.ring("plain#b8862e:0.25:0.95", .024,.005, Vector3(0,.008,-.04)); g.pipe("plain#b8862e:0.25:0.95", Vector3(0,.008,-.016), Vector3(0,.008,.055), .005); g.box("plain#b8862e:0.25:0.95", Vector3(.02,.005,.008), Vector3(.011,.008,.048), Vector3.ZERO, .001); g.box("plain#b8862e:0.25:0.95", Vector3(.014,.005,.007), Vector3(.009,.008,.034), Vector3.ZERO, .001); g.box("fabric#8c2f26", Vector3(.03,.004,.05), Vector3(.02,.006,-.08), Vector3(0,25,0), .001, 3)
static func p_uvlamp(g: Geo) -> void: g.box("plain#1c1b1f:0.4", Vector3(.12,.07,.2), Vector3(0,.04,0), Vector3.ZERO, .015); g.cyl("glow#7a3cff:3", .035,.035,.01, Vector3(0,.045,.102), Vector3(90,0,0)); g.box("plain#b0a890:0.4", Vector3(.08,.03,.1), Vector3(0,.085,-.02), Vector3.ZERO, .01)
static func p_cylinder(g: Geo) -> void:
	g.cyl("plain#b8862e:0.22:0.95", .03,.03,.12, Vector3(0,.035,0), Vector3(0,0,90), 20)
	for i in 40: var a := i*2.399; g.ball("plain#e0c070:0.2:0.9", .0035, Vector3(-.05+fmod(i*.0173,.1),.035+cos(a)*.031,sin(a)*.031), Vector3.ONE, 5)
static func p_can(g: Geo) -> void: g.box("metal#9c3326", Vector3(.3,.38,.16), Vector3(0,.2,0), Vector3.ZERO, .03); g.pipe("metal#9c3326", Vector3(-.09,.42,0), Vector3(.05,.42,0), .014); g.cyl(DK, .03,.03,.05, Vector3(.11,.41,0)); g.box("plain#d8c078:0.6", Vector3(.16,.12,.004), Vector3(0,.2,.081))
static func p_fusebox(g: Geo) -> void:
	g.box("metal#6c7a70", Vector3(.8,1.1,.2), Vector3(0,1.45,0), Vector3.ZERO, .02); g.box("plain#101211:0.7", Vector3(.66,.95,.02), Vector3(0,1.45,.095))
	for i in 3: g.box("plain#4a3a2c:0.4", Vector3(.14,.3,.05), Vector3(-.2+i*.2,1.6,.115)); g.box("plain#b8762e:0.3:0.9", Vector3(.05,.03,.03), Vector3(-.2+i*.2,1.72,.145)); g.box("plain#b8762e:0.3:0.9", Vector3(.05,.03,.03), Vector3(-.2+i*.2,1.48,.145))
	for i in 5: g.box("plain#1b1b1b:0.3", Vector3(.07,.1,.04), Vector3(-.24+i*.12,1.16,.115))
	g.box("metal#6c7a70", Vector3(.04,1.06,.76), Vector3(-.42,1.45,.45), Vector3(0,-12,0)); g.box("plain#c8a01c:0.6", Vector3(.005,.24,.24), Vector3(-.36,1.6,.46), Vector3(45,-12,0), .001)
	for x in [-.2,0,.2]: g.pipe("plain#1a1a1a:0.6", Vector3(x,2.0,0), Vector3(x,8,-.04), .02)
static func p_leverbase(g: Geo) -> void: g.box("metal#a08a3a", Vector3(.34,.6,.14), Vector3(0,1.25,0), Vector3.ZERO, .02); g.box("plain#0c0c0c:0.8", Vector3(.06,.42,.02), Vector3(0,1.25,.07)); g.ball("glow#ff3018:3", .025, Vector3(.11,1.48,.08), Vector3.ONE, 10); g.pipe(DK, Vector3(0,1.55,0), Vector3(0,8,-.03), .03)
static func p_leverarm(g: Geo) -> void: g.pipe("plain#b8b8b0:0.25:0.9", Vector3.ZERO, Vector3(0,0,.3), .014); g.cyl("plain#9c2a1c:0.35", .026,.03,.13, Vector3(0,0,.33), Vector3(90,0,0))
static func p_valvebase(g: Geo) -> void:
	g.pipe("metal#8a5a3c", Vector3(0,0,-.05), Vector3(0,8,-.05), .12, 16); g.ring(MET, .13,.035, Vector3(0,.95,-.05)); g.ring(MET, .13,.035, Vector3(0,1.55,-.05)); g.cyl(MET, .1,.1,.2, Vector3(0,1.25,.06), Vector3(90,0,0)); g.pipe(MET, Vector3(0,1.25,.1), Vector3(0,1.25,.24), .022)
static func p_wheel(g: Geo) -> void:
	g.ring("plain#8c2a20:0.4", .2,.02, Vector3.ZERO, Vector3(90,0,0), 28); g.cyl("plain#8c2a20:0.4", .045,.045,.05, Vector3.ZERO, Vector3(90,0,0))
	for a in 5: g.pipe("plain#8c2a20:0.4", Vector3.ZERO, Vector3(cos(a*TAU/5)*.2,sin(a*TAU/5)*.2,0), .012)
static func p_keypad(g: Geo) -> void:
	g.box("plain#3a3d3c:0.4:0.5", Vector3(.24,.36,.07), Vector3(0,1.35,0), Vector3.ZERO, .015); g.box("plain#04140c:0.1", Vector3(.17,.06,.01), Vector3(0,1.47,.036)); g.box("glow#38ff90:0.8", Vector3(.1,.012,.002), Vector3(-.02,1.47,.042), Vector3.ZERO, .0005)
	for r in 4: for c in 3: g.box("plain#b8b4a6:0.5", Vector3(.042,.042,.016), Vector3(-.056+c*.056,1.40-r*.054,.038), Vector3.ZERO, .006)
static func p_musicbox(g: Geo) -> void:
	g.box("wood#8a3a30", Vector3(1.2,.8,.7), Vector3(0,.4,0), Vector3.ZERO, .03, 1.0); g.box("plain#a8862e:0.3:0.8", Vector3(1.26,.05,.76), Vector3(0,.8,0)); g.box("wood#8a3a30", Vector3(1.2,.7,.06), Vector3(0,1.17,-.34), Vector3(-10,0,0), .02, 1.0); g.box("fabric#6d1f1c", Vector3(1.08,.58,.02), Vector3(0,1.17,-.3), Vector3(-10,0,0), .01, 2)
	for i in 4: g.box("plain#1c1310:0.8", Vector3(.2,.03,.12), Vector3(-.42+i*.28,.83,.12)); g.box("plain#a8862e:0.3:0.8", Vector3(.02,.07,.14), Vector3(-.53+i*.28,.86,.12))
	for x in [-.55,.55]: g.box("plain#a8862e:0.3:0.8", Vector3(.12,.12,.74), Vector3(x,.06,0), Vector3.ZERO, .02)
static func p_furnace(g: Geo) -> void:
	g.box("brick", Vector3(3.4,8,1.0), Vector3(0,4,-.5), Vector3.ZERO, .03); g.box("metal#5a4a40", Vector3(2.5,2.9,.3), Vector3(0,1.5,.05), Vector3.ZERO, .05); g.box("plain#030202:1", Vector3(1.9,2.2,.05), Vector3(0,1.3,.2))
	for x in [-1.02,1.02]: g.box("metal#6a5a4c", Vector3(.22,2.5,.4), Vector3(x,1.35,.16), Vector3.ZERO, .04); for i in 5: g.ball(DK, .035, Vector3(x,.35+i*.5,.37), Vector3.ONE, 8)
	g.box("metal#6a5a4c", Vector3(2.26,.26,.42), Vector3(0,2.6,.16), Vector3.ZERO, .04)
	for i in 6: g.box(DK, Vector3(.05,2.1,.05), Vector3(-.8+i*.32,1.3,.24)); g.box("glow#ff5a14:2.2", Vector3(.28,.05,.1), Vector3(-.8+i*.32,.24,.2), Vector3(0,i*20,0), .01)
	for x in [-1.3,1.3]: g.pipe("metal#8a5a3c", Vector3(x,0,.15), Vector3(x,8,.15), .11, 14)
static func p_doorleaf(g: Geo) -> void:   # bisagra en x=0
	g.box("panel", Vector3(1.16,2.22,.055), Vector3(.58,1.12,0), Vector3.ZERO, .008, .6); g.box("plain#a8862e:0.3:0.8", Vector3(1.0,.22,.062), Vector3(.58,.2,0)); g.box("metal#6c7a70", Vector3(.42,.52,.062), Vector3(.58,1.62,0)); g.box("plain#10181a:0.08", Vector3(.34,.44,.068), Vector3(.58,1.62,0), Vector3.ZERO, .004)
	for z in [-1,1]: g.pipe("plain#b8b8b0:0.22:0.9", Vector3(1.05,1.05,0), Vector3(1.05,1.05,.07*z), .012); g.pipe("plain#b8b8b0:0.22:0.9", Vector3(1.06,1.05,.07*z), Vector3(.94,1.05,.07*z), .011)
static func p_metaldoor(g: Geo) -> void:
	g.box("metal#8a5648", Vector3(1.16,2.22,.08), Vector3(.58,1.12,0), Vector3.ZERO, .012); for y in [.35,1.12,1.9]: g.box("metal#6a4438", Vector3(1.1,.09,.11), Vector3(.58,y,0)); for i in 5: g.ball(DK, .02, Vector3(.12+i*.23,y,.058), Vector3.ONE, 7); g.ball(DK, .02, Vector3(.12+i*.23,y,-.058), Vector3.ONE, 7)
	g.box("plain#c8a01c:0.6", Vector3(.3,.3,.086), Vector3(.58,1.55,0), Vector3(0,0,45), .002)
	for z in [-1,1]: g.pipe("plain#b8b8b0:0.22:0.9", Vector3(1.02,.95,.09*z), Vector3(1.02,1.25,.09*z), .015)
static func p_flashlight(g: Geo) -> void:
	g.lathe("plain#23262a:0.32:0.7", [Vector2(0,-.13),Vector2(.026,-.13),Vector2(.029,-.12),Vector2(.027,-.1),Vector2(.027,.06),Vector2(.029,.07),Vector2(.043,.11),Vector2(.046,.115),Vector2(.046,.15),Vector2(.041,.152)], Vector3.ZERO, Vector3(-90,0,0), 26); g.lathe("plain#d8d8d0:0.05:1", [Vector2(.041,.151),Vector2(.012,.118)], Vector3.ZERO, Vector3(-90,0,0), 24); g.cyl("glow#fff0d0:6", .012,.012,.004, Vector3(0,0,-.121), Vector3(90,0,0), 12)
	for i in 9: g.ring("plain#17191c:0.5:0.5", .0272,.0016, Vector3(0,0,.085-i*.014), Vector3(90,0,0), 20, 5)
	g.box("plain#8c2a20:0.4", Vector3(.012,.008,.026), Vector3(0,.029,-.035), Vector3.ZERO, .003)
static func p_tubelamp(g: Geo) -> void: g.box("plain#c8c6ba:0.5", Vector3(1.3,.07,.22), Vector3(0,-.04,0), Vector3.ZERO, .01); for x in [-.62,.62]: g.box("plain#8a887e:0.5", Vector3(.04,.06,.2), Vector3(x,-.1,0))
static func p_pendant(g: Geo) -> void: g.lathe("metal#50685f", [Vector2(.34,-.02),Vector2(.3,.05),Vector2(.12,.2),Vector2(.06,.24),Vector2(.05,.34),Vector2(0,.34)], Vector3.ZERO, Vector3.ZERO, 24); g.lathe("plain#d8d2c0:0.35", [Vector2(.055,.2),Vector2(.115,.19),Vector2(.29,.045),Vector2(.335,-.02)], Vector3.ZERO, Vector3.ZERO, 24); g.pipe("plain#111111:0.7", Vector3(0,.33,0), Vector3(0,4,0), .008, 6)
static func p_hang(g: Geo) -> void: g.pipe("plain#1a1613:0.9", Vector3(0,0,0), Vector3(0,6,0), .006, 5); g.ring("plain#b8b8b0:0.25:0.9", .03,.006, Vector3(0,-.02,0), Vector3(90,0,0), 12, 5)
static func p_rubble(g: Geo) -> void:
	for i in 13: var a := i*2.4; var r := .12+fmod(i*.137,.75); var s := .03+fmod(i*.071,.13); g.box("concrete#b0a898" if i % 3 else "wood", Vector3(s*1.5,s*.7,s), Vector3(cos(a)*r,s*.3,sin(a)*r), Vector3(i*31,i*57,i*13), .008)
static func p_papers(g: Geo) -> void:
	for i in 7: g.box("plain#bfb496:0.95", Vector3(.21,.002,.29), Vector3(cos(i*2.4)*.1*i,.004+i*.0015,sin(i*2.4)*.1*i), Vector3(0,i*53,0), .0004)
