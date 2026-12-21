shader_type spatial;
// COLOR.r: kenar asinmasi, COLOR.g: camur miktari
uniform vec3 base : source_color = vec3(0.85, 0.5, 0.06);
uniform float metal = 0.0;
uniform float rough = 0.42;
uniform float wear = 1.0;
uniform sampler2D bump_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_tex : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 p;
varying vec3 n;

void vertex() {
	p = VERTEX;
	n = NORMAL;
}

vec4 tri(sampler2D t, vec3 q, vec3 w) {
	return texture(t, q.zy) * w.x + texture(t, q.xz) * w.y + texture(t, q.xy) * w.z;
}

void fragment() {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec4 a = tri(bump_map, p * 0.35, w);
	vec4 b = tri(bump_map, p * 1.7 + 3.0, w);
	vec3 col = base * (0.86 + 0.28 * a.r);
	float r = rough + 0.18 * b.g;
	float m = metal;
	// kenarlarda ve seyrek noktalarda boya dokulur
	float chip = smoothstep(0.50, 0.60, b.a * 0.55 + a.b * 0.25 + COLOR.r * 0.25 * wear - 0.12);
	chip = max(chip, smoothstep(0.74, 0.78, b.a) * step(0.56, a.g) * wear);
	vec3 rust = mix(vec3(0.13, 0.10, 0.09), vec3(0.24, 0.095, 0.035), b.r);
	col = mix(col, rust, chip);
	r = mix(r, 0.72, chip);
	m = mix(m, 0.45, chip);
	vec3 mud = tri(mud_tex, p * 0.8, w).rgb * vec3(0.62, 0.50, 0.40);
	float dust = (0.10 + 0.25 * max(n.y, 0.0)) * a.g;
	float k = clamp(dust + smoothstep(0.35, 0.75, COLOR.g * 0.95 + (b.b - 0.5) * 0.7), 0.0, 1.0);
	ALBEDO = mix(col, mud, k);
	ROUGHNESS = mix(r, 0.95, k);
	METALLIC = mix(m, 0.0, k);
	SPECULAR = 0.5;
}
