shader_type spatial;
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stony : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stony_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
#include "res://deneme/ortak.gdshaderinc"
uniform bool live=false;
varying vec3 wp; varying vec3 wn;
void vertex(){
	if(live){ vec2 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; const float e=0.11; VERTEX.y=height(p);
		NORMAL=normalize(vec3(height(p-vec2(e,0.0))-height(p+vec2(e,0.0)),2.0*e,height(p-vec2(0.0,e))-height(p+vec2(0.0,e)))); }
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
// Duz zeminde tek, egimde uc yonden doku okur.
vec3 tri(sampler2D t, vec3 p, vec3 w, vec3 dx, vec3 dy){
	vec3 c=textureGrad(t,p.xz,dx.xz,dy.xz).rgb*w.y;
	if(w.x>0.01) c+=textureGrad(t,p.zy,dx.zy,dy.zy).rgb*w.x;
	if(w.z>0.01) c+=textureGrad(t,p.xy,dx.xy,dy.xy).rgb*w.z;
	return c;
}
vec3 trin(sampler2D t, vec3 p, vec3 w, vec3 n, float s, vec3 dx, vec3 dy){
	vec2 y=(textureGrad(t,p.xz,dx.xz,dy.xz).xy*2.0-1.0)*s; vec3 r=n+vec3(y.x,0.0,-y.y)*w.y;
	if(w.x>0.01){ vec2 x=(textureGrad(t,p.zy,dx.zy,dy.zy).xy*2.0-1.0)*s; r+=vec3(0.0,-x.y,x.x)*w.x; }
	if(w.z>0.01){ vec2 z=(textureGrad(t,p.xy,dx.xy,dy.xy).xy*2.0-1.0)*s; r+=vec3(z.x,-z.y,0.0)*w.z; }
	return normalize(r);
}
void fragment(){
	vec3 n=normalize(wn); vec3 w=pow(abs(n),vec3(4.0)); w/=(w.x+w.y+w.z);
	float big=texture(noise,wp.xz*0.05).r, mid=texture(noise,wp.xz*0.31).r;
	float depth=-wp.y;
	float g=1.0-smoothstep(0.02,0.10,depth+(mid-0.5)*0.12);
	vec2 rd=road(wp.xz); float mane=rd.x*(1.0-0.55*(1.0-rd.y)*smoothstep(0.45,0.6,mid)); g*=1.0-mane;
	float st=clamp(smoothstep(0.35,0.65,mid*0.6+big*0.4+smoothstep(0.5,2.2,depth)*0.35)*(0.35+0.65*n.y),0.0,1.0);
	vec3 dx=dFdx(wp), dy=dFdy(wp); vec3 col=vec3(0.0), nn=n;
	if(g<0.995){
		vec3 a=tri(soil,wp*0.42,w,dx*0.42,dy*0.42)*vec3(0.95,0.86,0.76); vec3 b=tri(stony,wp*0.5,w,dx*0.5,dy*0.5)*vec3(0.95,0.74,0.56);
		col=mix(a,b,st)*mix(0.62,1.0,smoothstep(0.0,0.35,depth))*mix(1.0,0.72,smoothstep(1.0,3.5,depth))*(0.8+0.4*big);
		col=mix(col,col*mix(1.75,1.15,rd.y)*vec3(1.0,0.97,0.9),rd.x);
		nn=normalize(mix(trin(soil_n,wp*0.42,w,n,1.1,dx*0.42,dy*0.42),trin(stony_n,wp*0.5,w,n,1.2,dx*0.5,dy*0.5),st));
	}
	if(g>0.005){
		vec3 gc=textureGrad(grass,wp.xz*0.35,dx.xz*0.35,dy.xz*0.35).rgb*vec3(0.24,0.36,0.11)*(0.7+0.6*big); col=mix(col,gc,g);
		vec2 q=(textureGrad(grass_n,wp.xz*0.35,dx.xz*0.35,dy.xz*0.35).xy*2.0-1.0)*0.8; nn=normalize(mix(nn,normalize(n+vec3(q.x,0.0,-q.y)),g));
	}
	ALBEDO=col;
	NORMAL=normalize((VIEW_MATRIX*vec4(nn,0.0)).xyz);
	ROUGHNESS=mix(0.93,0.82,smoothstep(1.2,2.2,depth)); SPECULAR=0.25;
}
