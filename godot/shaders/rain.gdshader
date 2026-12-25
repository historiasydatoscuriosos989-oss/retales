shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform vec3 cam = vec3(0.0);
uniform vec3 vel = vec3(0.0);
varying float fa;
void vertex(){
	vec3 o = INSTANCE_CUSTOM.xyz; float box = 22.0;
	vec3 fall = vec3(1.2,-17.0-4.0*INSTANCE_CUSTOM.w,0.6);
	vec3 p = o*box + fall*TIME; p = mod(p-cam+box*0.5, box)-box*0.5+cam;
	vec3 dir = normalize(fall-vel);
	vec3 side = normalize(cross(dir, p-CAMERA_POSITION_WORLD));
	vec3 w = p + dir*VERTEX.y*(0.55+length(vel)*0.018) + side*VERTEX.x*0.009;
	VERTEX = (inverse(MODEL_MATRIX)*vec4(w,1.0)).xyz;
	fa = smoothstep(0.6,2.5,distance(p,CAMERA_POSITION_WORLD))*smoothstep(11.0,6.0,distance(p,CAMERA_POSITION_WORLD));
}
void fragment(){ ALBEDO = vec3(0.50,0.56,0.66)*0.30*fa*(1.0-abs(UV.y-0.5)*2.0); }
