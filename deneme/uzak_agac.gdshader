shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 look;
void vertex(){
	vec3 o=MODEL_MATRIX[3].xyz; vec3 d=CAMERA_POSITION_WORLD-o; d.y=0.0; d=normalize(d); look=d;
	vec3 r=vec3(d.z,0.0,-d.x); float s=length(MODEL_MATRIX[1].xyz);
	vec3 w=o+(r*VERTEX.x+vec3(0.0,1.0,0.0)*VERTEX.y+d*VERTEX.z)*s;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.0)).xyz;
}
void fragment(){
	vec4 c=texture(tex,UV); ALBEDO=c.rgb; ALPHA=c.a; ALPHA_SCISSOR_THRESHOLD=0.35;
	vec3 r=vec3(look.z,0.0,-look.x);
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(look*0.6+r*(UV.x-0.5)*1.6+vec3(0.0,0.55,0.0)),0.0)).xyz);
	ROUGHNESS=0.95; SPECULAR=0.1; BACKLIGHT=vec3(0.08,0.10,0.05);
}
