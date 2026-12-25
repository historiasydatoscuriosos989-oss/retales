shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear;
uniform float fear = 0.0;
uniform float hurt = 0.0;
uniform float uv_on = 0.0;
uniform float grain = 0.055;
float rnd(vec2 p){ vec3 q = fract(vec3(p.xyx)*0.1031); q += dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); }
void fragment(){
	vec2 uv = SCREEN_UV; vec2 d = uv-0.5; float r2 = dot(d,d);
	float tear = step(0.985, rnd(vec2(floor(uv.y*90.0), floor(TIME*14.0))))*fear*0.02;
	uv.x += tear*(rnd(vec2(TIME,uv.y))-0.5)*2.0;
	vec2 ca = d*r2*(0.010+0.05*fear+0.03*hurt);
	vec3 c = vec3(texture(scr,uv+ca).r, texture(scr,uv).g, texture(scr,uv-ca).b);
	float l = dot(c,vec3(0.3,0.59,0.11));
	c = mix(vec3(l),c,1.0-0.45*fear);
	c = mix(c, c*vec3(0.8,0.72,1.18), uv_on*0.6);
	c *= 1.0-smoothstep(0.12,0.62,r2)*(0.72+0.25*fear);
	c = mix(c, vec3(0.30,0.01,0.01)*(0.4+l), hurt*smoothstep(0.02,0.42,r2)*0.85);
	float g = rnd(uv*vec2(1920.0,1080.0)+fract(TIME)*100.0)-0.5;
	c += g*(grain+0.10*fear)*(1.0-0.6*l);
	COLOR = vec4(c,1.0);
}
