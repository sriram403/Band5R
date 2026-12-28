shader_type canvas_item;

// The paper map: the valley's picture from above, under cloud where nobody has been.
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D cloud : filter_linear, repeat_disable;   // 1 = clear
uniform bool has_picture = false;
uniform vec2 centre = vec2(0.5);
uniform float zoom = 1.0;
uniform float wide = 1.0;      // the sheet's width over its height

float hash(vec2 p) {
	// whole numbers only: the sine kind gave neighbours different values and the cloud square edges
	uvec2 q = uvec2(ivec2(p) + 4096) * uvec2(1597334673u, 3812015801u);
	uint h = (q.x ^ q.y) * 1597334673u;
	return float(h >> 8u) / 16777215.0;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float puffs(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.0, 9.0);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 u = centre + (UV - 0.5) * vec2(wide, 1.0) / zoom;
	vec3 land = has_picture ? texture(picture, u).rgb : vec3(0.86);
	vec2 drift = vec2(TIME * 0.02, TIME * 0.008);
	float thick = puffs(u * 14.0 + drift);
	vec2 wobble = vec2(puffs(u * 45.0 + drift), puffs(u * 45.0 + 31.0 - drift)) - 0.5;
	float open = smoothstep(0.25, 0.75, texture(cloud, u + wobble * 0.016).r);
	// only a guess of dark and light comes through the cloud
	vec3 guess = has_picture ? textureLod(picture, u, 6.0).rgb : vec3(0.86);
	vec3 white = mix(vec3(0.70, 0.71, 0.73), vec3(0.97), smoothstep(0.25, 0.7, thick));
	COLOR = vec4(mix(mix(white, guess, 0.10), land, open), 1.0);
}
