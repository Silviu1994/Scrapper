// Shared by ferrous enamel, exposed steel and the shaped laundry pressings.
float rust_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float rust_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 blend = fract(p);
	blend = blend * blend * (3.0 - 2.0 * blend);
	return mix(
		mix(rust_hash(cell), rust_hash(cell + vec2(1.0, 0.0)), blend.x),
		mix(rust_hash(cell + vec2(0.0, 1.0)), rust_hash(cell + 1.0), blend.x),
		blend.y);
}

vec3 rust_surface(sampler2D wear_map, vec3 p, vec3 face, float rim,
		out float pits, out float exposed_metal, out float oxide) {
	// Large corrosion starts in islands; progressively smaller flakes tear up their edges.
	vec2 q = vec2(p.x + p.z * 0.84, p.y + p.z * 0.39);
	vec2 r = vec2(p.z - p.x * 0.68, p.y - p.x * 0.37);
	vec2 patch = q * vec2(6.1, 6.7) + vec2(2.83, 4.12);
	float island = rust_noise(patch) * 0.72 + rust_noise(r * 6.7 - 3.19) * 0.28;
	float lobe = rust_noise(q * 24.0 + vec2(8.7, 0.5));
	float chip = rust_noise(r * 76.0 + vec2(9.1, 0.3));
	float flake = texture(wear_map, q * 1.9 + vec2(0.77, 0.41)).r;
	float grain = texture(wear_map, r * 2.8 + vec2(0.28, 0.74)).r;
	// Sources above the sample bleed down in broken, narrow traces.
	vec2 run = vec2(q.x * 89.0, p.y * 4.5 + p.z * 2.7);
	float drip = rust_noise(run + vec2(3.35, 0.70));
	float above = rust_noise(patch + vec2(0.0, 0.72));
	float vertical = 1.0 - smoothstep(0.15, 0.8, abs(normalize(face).y));
	float streak = smoothstep(0.56, 0.81, drip)
		* smoothstep(0.72, 0.89, max(above, rim)) * vertical;
	float damage = island + (lobe - 0.5) * 0.22 + (chip - 0.5) * 0.19
		+ (flake - 0.5) * 0.42 + rim * 0.09;
	float pixel = min(fwidth(damage) * 0.42, 0.022);
	oxide = max(smoothstep(0.790 - pixel, 0.820 + pixel, damage), streak * 0.19);
	// Scattered slivers of bare metal between lifting paint and oxide.
	exposed_metal = smoothstep(0.770, 0.811, damage)
		* smoothstep(0.34, 0.68, chip * 0.52 + flake * 0.48) * 0.73;
	pits = smoothstep(0.51, 0.68, grain * 0.65 + chip * 0.35);
	vec3 red_earth = vec3(0.159, 0.060, 0.031);
	vec3 umber = vec3(0.054, 0.022, 0.016);
	float hue = clamp(lobe * 0.32 + chip * 0.45 + flake * 0.23, 0.0, 1.0);
	vec3 rust = mix(umber, red_earth, hue);
	return mix(rust, vec3(0.025, 0.012, 0.008), pits * 0.83);
}
