shader_type spatial;
// The van's fitted cover from outside: grey canvas, a dark hem with a cord through eyelets, sewn seams from the roof
// down, snow on top of what has lain there for a while.
render_mode cull_back, diffuse_toon, specular_disabled;
#include "res://shaders/van_cover_drop.gdshaderinc"

uniform vec4 cloth : source_color = vec4(0.44, 0.45, 0.48, 1.0);
uniform vec4 hem : source_color = vec4(0.10, 0.10, 0.12, 1.0);
uniform float snow = 0.0;

varying vec3 at;
varying float up;

void vertex() {
	at = VERTEX;
	up = NORMAL.y;
	VERTEX = cover_drop(VERTEX);
}

void fragment() {
	vec3 c = cloth.rgb;
	float seam = min(min(abs(at.z + 2.62), abs(at.z + 1.1)), min(abs(at.z - 0.55), abs(at.z - 2.2)));
	c *= mix(0.62, 1.0, smoothstep(0.008, 0.018, seam));
	c *= mix(1.0, 0.90, step(0.5, fract(floor((at.z + 6.0) / 1.65) * 0.5)));
	float low = max(cover_edge(), 0.50) + 0.20;
	c = mix(c, hem.rgb, step(at.y, low));
	vec2 eye = vec2(fract((at.z + at.x) / 0.32) * 0.32 - 0.16, at.y - low + 0.07);
	c = mix(c, vec3(0.86), step(length(eye), 0.022));
	float lump = 0.10 * sin(at.x * 5.0 + 2.0 * sin(at.z * 2.1)) + 0.07 * sin(at.z * 7.0 + at.x * 3.0);
	c = mix(c, vec3(0.93, 0.94, 0.97), smoothstep(0.78, 0.82, up + lump) * step(0.02, snow) * step(1.0 - snow, 0.98));
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
