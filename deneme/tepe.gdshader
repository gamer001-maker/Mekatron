shader_type spatial;
// Uzak tepeler: çimen, koyu orman altı ve yola denk gelen toprak.
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
#include "res://deneme/ortak.gdshaderinc"
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	float a=texture(noise,wp.xz*0.0045).r, b=texture(noise,wp.xz*0.021).g, big=texture(noise,wp.xz*0.05).r;
	vec3 c=texture(grass,wp.xz*0.35).rgb*vec3(0.24,0.36,0.11)*(0.7+0.6*big);
	c=mix(c,c*vec3(1.5,1.15,0.9),smoothstep(0.45,0.65,b)*0.6);
	c=mix(c,vec3(0.022,0.036,0.012),smoothstep(0.42,0.6,a)*smoothstep(100.0,170.0,max(abs(wp.x),abs(wp.z)))*0.7);
	c=mix(c,vec3(0.17,0.115,0.07),road(wp.xz).x*0.85);
	ALBEDO=c; ROUGHNESS=0.95; SPECULAR=0.1;
}
