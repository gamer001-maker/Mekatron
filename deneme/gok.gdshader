shader_type sky;
// Gökyüzü fotoğrafını günün saatine göre renklendirir, güneşi ve ufuk ışığını ekler.
uniform sampler2D pano : source_color, filter_linear, repeat_enable;
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_color = vec3(1.0);
uniform vec3 tint = vec3(1.0);
uniform vec3 cloud_tint = vec3(1.0);
uniform vec3 glow_color = vec3(1.0, 0.5, 0.2);
uniform float glow = 0.0;
uniform float dim = 1.0;

void sky() {
	vec3 c = texture(pano, SKY_COORDS).rgb;
	float hi = max(c.r, max(c.g, c.b));
	float cloud = 1.0 - smoothstep(0.18, 0.5, (hi - min(c.r, min(c.g, c.b))) / max(hi, 0.001));
	float up = max(EYEDIR.y, 0.0);
	vec2 flat_dir = normalize(EYEDIR.xz + vec2(0.0001));
	float side = 0.5 + 0.5 * dot(flat_dir, normalize(sun_dir.xz + vec2(0.0001)));
	c *= mix(tint, cloud_tint, cloud);
	float band = exp(-up * 9.0) * mix(0.25, 1.0, pow(side, 3.0)) + exp(-up * 4.0) * 0.12 * pow(side, 6.0);
	c = mix(c, glow_color * (0.35 + 0.65 * hi), clamp(band * glow, 0.0, 0.85));
	c += glow_color * band * glow * 0.35;
	float d = max(dot(EYEDIR, sun_dir), 0.0);
	float open = 1.0 - 0.6 * cloud;
	c += sun_color * (pow(d, 24.0) * 0.10 + pow(d, 350.0) * 0.5) * open;
	if (!AT_CUBEMAP_PASS) {
		c += sun_color * smoothstep(0.99982, 0.99993, d) * 14.0 * open;
	}
	COLOR = c * dim;
}
