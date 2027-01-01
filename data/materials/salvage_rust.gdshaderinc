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

// Break up the square noise lattice in the house finishes.
vec2 house_dirt_coords(vec2 p, float scale) {
	vec2 at = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * p * scale;
	vec2 warp = vec2(rust_noise(at * 0.82 + vec2(3.1, 7.3)),
		rust_noise(at * 0.82 + vec2(8.7, 2.6))) - 0.5;
	return at + warp * 1.15;
}

float house_dirt_grain(vec2 at) {
	// Average out the grit once it covers less than a few screen pixels.
	float pixel = max(length(dFdx(at)), length(dFdy(at)));
	return mix(rust_noise(at), 0.5, smoothstep(0.22, 0.8, pixel));
}

vec3 house_ground_soil(vec3 base, vec2 metres, inout float roughness) {
	vec2 warped = house_dirt_coords(metres, 1.15);
	float cloud = rust_noise(warped + vec2(3.2, 8.9)) * 0.77
		+ house_dirt_grain(vec2(warped.y, -warped.x) * 3.3 + vec2(8.1, 2.7)) * 0.23;
	float grit = house_dirt_grain(warped * 22.0 + vec2(6.7, 3.4));
	float deposit = smoothstep(0.33, 0.72, cloud + 0.12 * (grit - 0.5));
	vec3 earth = mix(base * vec3(0.30, 0.24, 0.19), vec3(0.10, 0.065, 0.037), 0.44);
	roughness = mix(roughness, 0.97, deposit * 0.83);
	return mix(base, earth, deposit * 0.81);
}

#ifdef HOUSE_SURFACE_DIRT
uniform vec4 house_dirt_u = vec4(0.0);
uniform vec4 house_dirt_v = vec4(0.0);
// Half width, half height, stable seed and surface type (wall, roof or rug).
uniform vec4 house_dirt = vec4(0.0);
varying vec3 house_dirt_point;

vec3 house_surface_point(vec3 vertex, vec3 normal) {
	vec4 point = vec4(vertex, 1.0);
	return vec3(dot(house_dirt_u, point), dot(house_dirt_v, point),
		dot(normal, cross(house_dirt_u.xyz, house_dirt_v.xyz)));
}

vec3 house_surface_soil(vec3 base, vec3 point, inout float roughness) {
	if (house_dirt.w == 0.0 || (house_dirt.w >= 2.0 && point.z < 0.45)) {
		return base;
	}
	vec2 p = point.xy;
	vec2 noise_at = p + vec2(house_dirt.z, house_dirt.z * 0.37);
	if (house_dirt.w == 3.0) {
		return house_ground_soil(base, noise_at * 1.7, roughness);
	}
	vec2 warped = house_dirt_coords(noise_at, 2.8);
	float cloud = rust_noise(warped) * 0.75
		+ house_dirt_grain(vec2(warped.y, -warped.x) * 3.8 + vec2(6.7, 3.2)) * 0.25;
	float grain = house_dirt_grain(warped * 14.0 + vec2(4.9, 7.1));
	float edge = max(0.0, house_dirt.x - abs(p.x));
	float amount;
	if (house_dirt.w == 1.0) {
		float foot = max(0.0, p.y + house_dirt.y);
		float corner = 1.0 - smoothstep(0.025, 0.26 + cloud * 0.16, edge);
		float grime_height = 0.15 + 0.48 * cloud + corner * 0.32;
		float patches = smoothstep(0.19, 0.70, cloud + 0.04 * grain);
		amount = (1.0 - smoothstep(0.0, grime_height, foot)) * (0.25 + 0.66 * patches);
	} else {
		float lap = max(0.0, house_dirt.y - abs(p.y));
		vec2 runoff = noise_at * vec2(14.0, 1.7) + vec2(warped.y * 0.46, 0.0);
		float runs = house_dirt_grain(runoff);
		float stain = smoothstep(0.19, 0.67, cloud * 0.61 + runs * 0.39);
		float side_seam = 1.0 - smoothstep(0.025, 0.22 + 0.25 * cloud, edge);
		float end_seam = 1.0 - smoothstep(0.035, 0.27 + 0.31 * runs, lap);
		amount = max(side_seam, end_seam) * stain * 0.93;
	}
	amount = clamp(amount * (0.89 + 0.20 * grain), 0.0, 0.96);
	roughness = mix(roughness, 0.93, amount);
	return mix(base, base * vec3(0.42, 0.34, 0.25), amount);
}
#endif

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
