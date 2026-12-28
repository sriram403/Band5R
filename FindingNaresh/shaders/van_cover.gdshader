shader_type spatial;
// The van's fitted cover from outside: grey canvas, a dark hem with a cord through eyelets, two straps, sewn seams.
// `pull` 0..1 slides its front edge back over the van; what is pulled off gathers at that edge.
render_mode cull_back, diffuse_toon, specular_disabled;

uniform vec4 cloth : source_color = vec4(0.40, 0.41, 0.44, 1.0);
uniform vec4 hem : source_color = vec4(0.12, 0.12, 0.14, 1.0);
uniform float pull = 0.0;
uniform float z0 = -4.2;
uniform float z1 = 3.5;

varying vec3 at;

void vertex() {
	at = VERTEX;
	float edge = mix(z0, z1, pull);
	if (VERTEX.z < edge) {
		VERTEX.z = edge + (VERTEX.z - edge) * 0.05;
		VERTEX.x *= 1.0 + 0.03 * sin(at.z * 9.0) * step(0.001, pull);
	}
}

void fragment() {
	vec3 c = cloth.rgb;
	float seam = min(abs(at.z + 2.62), min(abs(at.z + 0.55), abs(at.z - 1.55)));
	c *= mix(0.72, 1.0, smoothstep(0.006, 0.014, seam));
	float strap = min(abs(at.z + 1.6), abs(at.z - 0.55));
	c = mix(hem.rgb, c, smoothstep(0.030, 0.034, strap));
	float low = step(at.y, 0.70);
	c = mix(c, hem.rgb, low);
	vec2 eye = vec2(fract((at.z + at.x) / 0.32) * 0.32 - 0.16, at.y - 0.645);
	c = mix(c, vec3(0.86), step(length(eye), 0.020));
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
