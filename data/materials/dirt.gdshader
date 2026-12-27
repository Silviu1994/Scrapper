shader_type spatial;
render_mode diffuse_burley;

uniform sampler2D aggregate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 earth : source_color;
uniform vec3 trodden : source_color;
uniform vec3 pebble : source_color;
uniform vec4 home_pose;

varying vec2 world_xz;

void vertex() {
	// Everything is drawn from world coordinates, so the pieces of ground meet without a seam.
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

vec2 scatter(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.xx + p.yz) * p.zy);
}

// Smooth noise that never repeats within the plot.
float cloud(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(scatter(cell).x, scatter(cell + vec2(1.0, 0.0)).x, f.x),
			mix(scatter(cell + vec2(0.0, 1.0)).x, scatter(cell + vec2(1.0)).x, f.x), f.y);
}

void fragment() {
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float patches = cloud(turn * world_xz * 0.21) * 0.65 + cloud(world_xz * 0.67) * 0.35;
	float broad = cloud(turn * world_xz * 0.055 + 17.3);
	// Two turned and unequal samples, so the texture's own tile never shows.
	float grain = texture(aggregate, turn * world_xz * 0.47).r - 0.64;
	float grit = texture(aggregate, world_xz * 1.73 + patches * 0.3).r - 0.64;
	float crumbs = texture(aggregate, turn * world_xz * 4.3).r - 0.64;
	vec3 base = earth * (0.68 + 0.64 * patches) * (0.88 + 0.24 * broad) * (1.0 + 0.8 * grain + 0.9 * grit + 0.5 * crumbs);
	// Packed paler where the ground is walked, more so around the workshop's ramp.
	float near_home = 1.0 - smoothstep(4.0, 11.0, length(world_xz - home_pose.xy));
	float worn = max(smoothstep(0.52, 0.78, broad + 0.25 * (patches - 0.5)), near_home * 0.8);
	base = mix(base, trodden * (1.0 + 0.5 * grit), worn * 0.7);
	// Small stones strewn about, one here and there in a grid too fine and ragged to read.
	vec2 spot = world_xz / 0.34;
	vec2 cell = floor(spot);
	vec2 chance = scatter(cell);
	vec2 at = 0.25 + 0.5 * scatter(cell + 71.0);
	float size = 0.03 + 0.1 * chance.y * chance.y;
	float far_off = max(fwidth(spot.x), fwidth(spot.y));
	vec2 offset = (fract(spot) - at) * vec2(1.0, 1.0 + chance.y * 0.5);
	// Knocked about, so no stone is round.
	float reach = length(offset) * (0.65 + 0.7 * cloud(spot * 7.0));
	float stone = step(0.7, chance.x) * (1.0 - smoothstep(size - far_off, size + far_off, reach));
	float shade = step(0.7, chance.x) * (1.0 - smoothstep(size, size + 0.06 + far_off, length(offset - vec2(0.04, 0.04))));
	float fade = 1.0 - smoothstep(0.12, 0.5, far_off);
	base *= 1.0 - 0.28 * shade * (1.0 - stone) * fade;
	base = mix(base, pebble * (0.6 + 0.8 * scatter(cell + 19.0).x + 0.8 * grit), stone * fade * 0.9);
	// The ground covers the desert floor, including its soft track shadow.
	vec2 delta = world_xz - home_pose.xy;
	vec2 crawler = vec2(dot(delta, vec2(home_pose.w, -home_pose.z)), dot(delta, home_pose.zw));
	float contact = length(max(abs(crawler) - vec2(3.43, 5.57), vec2(0.0)));
	base *= 0.38 + 0.62 * smoothstep(0.0, 1.15, contact);
	ALBEDO = base;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
