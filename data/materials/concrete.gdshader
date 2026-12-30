shader_type spatial;
render_mode diffuse_burley;

// Poured concrete in square slabs, drawn from world coordinates.
uniform sampler2D aggregate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tone : source_color;
uniform float joint = 4.0;
uniform vec4 home_pose;

varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float scatter(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float cloud(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(scatter(cell), scatter(cell + vec2(1.0, 0.0)), f.x),
			mix(scatter(cell + vec2(0.0, 1.0)), scatter(cell + vec2(1.0)), f.x), f.y);
}

void fragment() {
	float grain = texture(aggregate, world_xz * 0.83).r - 0.64;
	float crumbs = texture(aggregate, world_xz * 3.7).r - 0.64;
	float broad = cloud(world_xz * 0.23) * 0.65 + cloud(world_xz * 0.91) * 0.35;
	// Each slab was poured on its own day.
	float pour = scatter(floor(world_xz / joint));
	vec3 base = tone * (0.93 + 0.12 * pour) * (0.9 + 0.2 * broad) * (1.0 + 0.3 * grain + 0.25 * crumbs);
	vec2 off = abs(fract(world_xz / joint - 0.5) - 0.5) * joint;
	float wide = max(fwidth(world_xz.x), fwidth(world_xz.y));
	float seam = 1.0 - smoothstep(0.012, 0.012 + wide, min(off.x, off.y));
	base *= 1.0 - 0.42 * seam;
	// The truck's own frame: across it and along it.
	vec2 delta = world_xz - home_pose.xy;
	vec2 truck = vec2(dot(delta, vec2(home_pose.w, -home_pose.z)), dot(delta, home_pose.zw));
	// Tyre tracks up to where it stands, and a few drips under it.
	float track = exp(-pow((abs(truck.x) - 2.75) / 0.28, 2.0));
	base *= 1.0 - 0.16 * track * (0.5 + cloud(world_xz * 1.9));
	base *= 1.0 - 0.3 * smoothstep(0.7, 0.85, cloud(world_xz * 2.3)) * (1.0 - smoothstep(1.0, 3.0, length(truck)));
	float contact = length(max(abs(truck) - vec2(3.43, 5.57), vec2(0.0)));
	base *= 0.55 + 0.45 * smoothstep(0.0, 1.15, contact);
	ALBEDO = base;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
}
