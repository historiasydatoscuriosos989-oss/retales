shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float power = 0.1;
void fragment(){
	float f = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float v = pow(1.0-UV.y, 1.6);
	float near = smoothstep(0.3,2.2,-VERTEX.z);
	ALBEDO = tint.rgb*pow(f,1.8)*v*power*near;
}
