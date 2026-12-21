uniform sampler2D depth_map : filter_nearest, repeat_disable;
uniform sampler2D bump_map : filter_linear, repeat_enable;
float cell_d(ivec2 c){ return (c.x<0||c.y<0||c.x>99||c.y>99) ? 0.0 : texelFetch(depth_map,c,0).r; }
float soft(vec2 p){
	vec2 g=p+50.0+(textureLod(bump_map,p/16.0,0.0).rg-0.5)*0.6; ivec2 c=ivec2(floor(g)); float s=0.0, ws=0.0;
	for(int j=-2;j<=2;j++) for(int i=-2;i<=2;i++){
		vec2 d=vec2(c)+vec2(float(i),float(j))+0.5-g; float w=exp(-dot(d,d)/0.5); s+=w*cell_d(c+ivec2(i,j)); ws+=w; }
	return s/ws;
}
float height(vec2 p){
	float d=soft(p); if(d<0.0005) return 0.0;
	vec2 n=textureLod(bump_map,p/11.0,0.0).ba-0.5;
	return -d+min(d,1.0)*(n.x*0.34+n.y*0.12);
}

// Toprak yol: kapıdan dükkânların önünden geçip ufka gider. x: yolun gücü, y: tekerlek izi.
float seg_d(vec2 p, vec2 a, vec2 b, inout float side){
	vec2 ab=b-a; float t=clamp(dot(p-a,ab)/dot(ab,ab),0.0,1.0); side=dot(p-a,normalize(vec2(-ab.y,ab.x))); return length(p-a-ab*t);
}
vec2 road(vec2 p){
	if(p.y<49.5 || abs(p.x)>90.0) return vec2(0.0);
	vec2 q=p+(textureLod(bump_map,p/19.0,0.0).rg-0.5)*1.6;
	float best=1e6, off=0.0, sd=0.0, d;
	vec2 k[6]=vec2[](vec2(4.0,49.0),vec2(4.1,61.0),vec2(3.4,68.0),vec2(-0.2,78.0),vec2(-8.0,95.0),vec2(-30.0,150.0));
	for(int i=0;i<5;i++){ d=seg_d(q,k[i],k[i+1],sd); if(d<best){ best=d; off=abs(sd); } }
	float edge=(textureLod(bump_map,p/2.7,0.0).a-0.5)*0.9;
	return vec2((1.0-smoothstep(1.25,1.85,best+edge))*smoothstep(49.6,51.0,p.y), smoothstep(0.34,0.12,abs(off-0.72)));
}
