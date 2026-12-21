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
