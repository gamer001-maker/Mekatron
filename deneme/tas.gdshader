shader_type spatial;
#include "res://deneme/ortak.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 lp; varying flat vec3 tint;
void vertex(){
	vec3 o=MODEL_MATRIX[3].xyz; float sd=soft(o.xz); lp=VERTEX*0.35+o; float r=fract(sin(dot(o.xz,vec2(12.9,78.2)))*43758.5);
	tint=mix(vec3(0.62,0.55,0.48),vec3(0.36,0.27,0.2),r);
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; if(sd<0.12) w=vec3(o.x,-60.0,o.z); else w.y+=height(o.xz);
	VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.0)).xyz;
}
void fragment(){ float g=dot(texture(tex,lp.xz+lp.y*0.7).rgb,vec3(0.6)); ALBEDO=tint*(0.22+g*0.95)*0.6; ROUGHNESS=0.9; SPECULAR=0.25; }
