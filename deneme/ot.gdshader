shader_type spatial;
render_mode cull_disabled;
#include "res://deneme/ortak.gdshaderinc"
void vertex(){
	vec3 o=MODEL_MATRIX[3].xyz; float d=cell_d(ivec2(floor(o.xz+50.0)));
	float sd = d>0.001 ? 1.0 : soft(o.xz);
	float patchy=smoothstep(0.22,0.42,textureLod(bump_map,o.xz/37.0,0.0).r);
	float k=(1.0-smoothstep(0.01,0.09,sd))*patchy*mix(0.65,1.2,textureLod(bump_map,o.zx/23.0,0.0).g);
	k*=1.0-smoothstep(0.1,0.6,road(o.xz).x);
	vec3 w=(MODEL_MATRIX*vec4(VERTEX*k,1.0)).xyz;
	float sway=VERTEX.y*VERTEX.y*k; w.x+=sin(TIME*1.7+o.x*0.6+o.z*0.4)*sway*0.7; w.z+=cos(TIME*1.3+o.z*0.7)*sway*0.4;
	if(k<0.02) w=vec3(o.x,-60.0,o.z); else w.y+=height(o.xz)-0.01;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.0)).xyz;
}
void fragment(){ ALBEDO=pow(COLOR.rgb,vec3(1.0)); ROUGHNESS=0.75; SPECULAR=0.3; BACKLIGHT=vec3(0.12,0.16,0.03); }
