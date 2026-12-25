shader_type spatial;
// Tela, porcelana y piel: triplanar en la pose de reposo, para que el tejido no resbale al animar.
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float scale = 3.2;
uniform float wet = 0.0;
uniform float burn = 0.0;
varying vec3 rp;
varying vec3 rn;
void vertex(){ rp = CUSTOM0.xyz; rn = CUSTOM1.xyz; }
float h3(vec3 p){ return fract(sin(dot(floor(p), vec3(12.99,78.23,37.7)))*43758.5); }
void fragment(){
	vec3 w = pow(abs(normalize(rn)), vec3(5.0)); w /= w.x+w.y+w.z;
	vec3 q = rp*scale;
	vec3 t = texture(tex,q.zy).rgb*w.x + texture(tex,q.xz).rgb*w.y + texture(tex,q.xy).rgb*w.z;
	vec3 big = texture(tex,q.xy*0.23+q.z*0.1).rgb;
	float id = COLOR.a*10.0;
	vec3 c = pow(COLOR.rgb, vec3(1.95)); c = mix(vec3(dot(c,vec3(0.33))), c, 0.74);
	float hgt = dot(t, vec3(0.33));
	float rough = 0.95;
	float cloth = 1.0;
	if (id > 0.5 && id < 1.5) c *= mix(0.45, 1.25, smoothstep(0.45,0.55, fract((rp.x+rp.y*0.35)*26.0)));
	else if (id > 1.5 && id < 2.5) c *= mix(0.55,1.0,step(0.5,fract(rp.y*17.0)))*mix(0.6,1.25,step(0.5,fract((rp.x+rp.z)*17.0)));
	else if (id > 2.5 && id < 3.5) { vec2 g = fract(vec2(rp.x+rp.z,rp.y)*21.0)-0.5; c = mix(c*1.7+0.03, c, smoothstep(0.2,0.25,length(g))); }
	if (id > 5.5 && id < 6.5) { rough = 0.28; cloth = 0.25; }
	else if (id > 6.5 && id < 7.8) { rough = 0.42; cloth = 0.35; }
	else if (id > 7.8 && id < 8.6) { rough = 0.3; cloth = 0.0; }
	else if (id > 8.6) { rough = 0.2; cloth = 0.05; }
	c *= mix(vec3(1.0), t*1.5, cloth) * mix(1.0, 0.55+big.r*0.75, 0.8*cloth+0.2);
	float ember = smoothstep(0.55,0.95,fract(sin(dot(floor(rp*60.0),vec3(3.1,7.7,5.3)))*91.7)) ;
	c = mix(c, vec3(0.012,0.010,0.009), burn*0.92);
	EMISSION = vec3(3.0,0.55,0.06)*ember*burn*(0.5+0.5*sin(TIME*5.0+rp.y*30.0))*0.8;
	ALBEDO = c;
	ROUGHNESS = mix(rough, 0.25, wet*0.7);
	SPECULAR = 0.35;
	RIM = 0.25*cloth; RIM_TINT = 0.7;
	// relieve sin tangentes (Mikkelsen)
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	float hx = dFdx(hgt), hy = dFdy(hgt);
	vec3 r1 = cross(dy, NORMAL), r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 gr = sign(det)*(hx*r1 + hy*r2);
	NORMAL = normalize(abs(det)*NORMAL - gr*0.0007*cloth*smoothstep(7.0,1.5,-VERTEX.z));
}
