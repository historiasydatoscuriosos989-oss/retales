shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D tex : source_color, filter_linear_mipmap;
void vertex(){ vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; VERTEX.x += sin(TIME*1.7+w.x*0.3+w.y*0.5)*0.05*UV.x; VERTEX.y += sin(TIME*2.3+w.z*0.4)*0.05*UV.x; }
void fragment(){ vec4 c=texture(tex,UV); ALBEDO=c.rgb*COLOR.rgb; ALPHA=c.a; ALPHA_SCISSOR_THRESHOLD=0.4; ROUGHNESS=0.6; SPECULAR=0.3; BACKLIGHT=vec3(0.03,0.05,0.02); if(!FRONT_FACING) NORMAL=-NORMAL; }
