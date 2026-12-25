shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 player = vec3(0.0);
uniform float ripple = 0.0;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float hh(vec2 p){
	float a = texture(noise_tex,p*0.11+TIME*vec2(0.012,0.009)).r + texture(noise_tex,p*0.23-TIME*vec2(0.015,0.006)).r*0.6;
	float d = length(p-player.xz);
	return a*0.45 + sin(d*9.0-TIME*9.0)*exp(-d*0.9)*0.10*ripple;
}
void fragment(){
	float e = 0.05; float h0 = hh(wp.xz);
	vec3 n = normalize(vec3(h0-hh(wp.xz+vec2(e,0.0)), e*1.7, h0-hh(wp.xz+vec2(0.0,e))));
	NORMAL = normalize((VIEW_MATRIX*vec4(n,0.0)).xyz);
	float f = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	ALBEDO = mix(vec3(0.020,0.036,0.024), vec3(0.075,0.095,0.066), h0);
	ROUGHNESS = 0.13; SPECULAR = 0.95; ALPHA = mix(0.66,0.95,f);
}
