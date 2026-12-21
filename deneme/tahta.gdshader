shader_type spatial;
// Tek tek tahtalar. COLOR.r: kenar asinmasi, COLOR.g: camur, COLOR.b: tahtanin kendi tonu
uniform int axis = 0;
uniform vec3 base : source_color = vec3(0.46, 0.33, 0.21);
uniform sampler2D bump_map : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p;
varying vec3 n;

void vertex() {
	p = VERTEX;
	n = NORMAL;
}

void fragment() {
	vec3 q = axis == 0 ? p.xyz : (axis == 1 ? p.yxz : p.zxy);
	vec3 m = abs(axis == 0 ? n.xyz : (axis == 1 ? n.yxz : n.zxy));
	float t = COLOR.b * 7.3;
	float across = m.y > m.z ? q.z : q.y;
	vec2 uv = vec2(q.x * 0.035 + t, across * 1.5 + t * 3.1);
	float warp = texture(bump_map, vec2(q.x * 0.07 + t, across * 0.35 + t)).r;
	float a = texture(bump_map, uv + vec2(0.0, warp * 0.10)).a;
	float b = texture(bump_map, uv * vec2(2.0, 3.7) + 0.3).a;
	float big = texture(bump_map, vec2(q.x * 0.16 + t * 2.0, across * 0.5 + t)).g;
	float line = 0.5 + 0.5 * sin((across * 1.6 + warp * 0.22 + t) * 170.0);
	float g = a * 0.5 + b * 0.3 + line * 0.2;
	vec3 col = base * mix(0.62, 1.3, g) * mix(0.72, 1.2, COLOR.b);
	// gunes ve yagmurla griye donmus yerler
	col = mix(col, vec3(dot(col, vec3(0.34))) * vec3(1.22, 1.14, 1.03), smoothstep(0.42, 0.66, big) * 0.6);
	float crack = smoothstep(0.36, 0.28, a) * smoothstep(0.42, 0.6, warp + big * 0.3);
	col *= 1.0 - 0.5 * crack;
	// kesik uclar koyu
	col *= mix(1.0, 0.62, step(0.8, m.x));
	col = mix(col, col * 1.25, COLOR.r * 0.6);
	float k = smoothstep(0.35, 0.8, COLOR.g * 0.95 + (b - 0.5) * 0.7) * 0.85;
	ALBEDO = mix(col, vec3(0.17, 0.10, 0.06), k);
	ROUGHNESS = 0.78 + 0.18 * g;
	SPECULAR = 0.3;
}
