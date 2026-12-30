// The van's cover comes off a roller on the roof and falls from the top to the bottom, on all sides at once, lying
// against the van the whole way (the heights and depths are VanCover's own). `pull` 1 = wound up, 0 = all the way down.
uniform float pull = 0.0;

float cover_edge() {
	return mix(3.50, 0.50, 1.0 - pull);
}

// how far forward / back the van reaches at this height
float cover_front(float y) {
	if (y < 1.60) return -4.12;
	if (y < 1.86) return mix(-4.12, -3.45, (y - 1.60) / 0.26);
	if (y < 2.00) return mix(-3.45, -3.24, (y - 1.86) / 0.14);
	if (y < 2.86) return mix(-3.24, -3.08, (y - 2.00) / 0.86);
	if (y < 3.14) return mix(-3.08, -2.62, (y - 2.86) / 0.28);
	return mix(-2.62, -2.15, clamp((y - 3.14) / 0.26, 0.0, 1.0));
}

float cover_back(float y) {
	if (y < 2.80) return 3.45;
	if (y < 2.95) return mix(3.45, 3.05, (y - 2.80) / 0.15);
	return mix(3.05, 2.55, clamp((y - 2.95) / 0.45, 0.0, 1.0));
}

vec3 cover_drop(vec3 v) {
	float edge = cover_edge();
	float down = 1.0 - pull;
	if (v.y < edge) {
		// what has not come down yet hangs gathered at the edge, a soft roll of cloth
		float left = edge - v.y;
		float roll = min(left, 0.55);
		float side = 1.32 * (1.0 - 0.22 * sqrt(clamp((edge - 2.72) / 0.71, 0.0, 1.0)));
		float puff = 0.07 * sin(roll / 0.55 * 3.14159) + 0.02 * sin(v.z * 7.0 + v.x * 5.0);
		vec2 held = vec2(clamp(v.x, -side, side), clamp(v.z, cover_front(edge), cover_back(edge)));
		vec2 out_way = vec2(smoothstep(side - 0.35, side, abs(held.x)) * sign(held.x), 0.0);
		out_way.y = smoothstep(0.25, 0.0, held.y - cover_front(edge)) * -1.0 + smoothstep(0.25, 0.0, cover_back(edge) - held.y);
		v.xz = held + out_way * puff;
		v.y = edge - roll * 0.10 + 0.03 * sin(v.z * 3.1 + v.x * 2.0) * step(0.001, pull);
	}
	v.x *= smoothstep(0.0, 0.14, down);      // out of the roller first
	return v;
}
