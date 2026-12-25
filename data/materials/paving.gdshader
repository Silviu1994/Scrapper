shader_type spatial;
render_mode diffuse_burley;

uniform sampler2D aggregate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color;
uniform bool asphalt;
uniform vec4 home_pose;

varying vec2 world_xz;
varying vec2 slab;
varying vec2 half_span;
varying float tone;

void vertex() {
	// MultiMesh stores the slab dimensions in its transform. The two road
	// strips instead carry those dimensions in their mesh vertices.
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	slab = VERTEX.xz * vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	half_span = abs(slab);
	tone = fract(dot(MODEL_MATRIX[3].xz, vec2(0.048, 0.037)));
}

void fragment() {
	// Gentle variation across the yard, with finer aggregate visible up close.
	float wash = texture(aggregate, world_xz * 0.037).r - 0.64;
	vec2 grain_uv = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * world_xz;
	float grain = texture(aggregate, grain_uv * 0.43).r - 0.64;
	vec3 base = tint * (1.0 + 0.28 * wash + 0.37 * grain);
	float roughness = 0.76;
	if (asphalt) {
		// Follow the short axis on both intersecting strips.
		float across = abs(half_span.x < half_span.y ? slab.x : slab.y);
		float shoulder = smoothstep(3.6, 5.0, across + wash * 1.5);
		float track = 1.0 - smoothstep(0.12, 0.84, abs(across - 1.28) + wash * 0.35);
		base *= 1.0 - track * 0.065;
		base += vec3(0.075, 0.057, 0.035) * shoulder;
		roughness = 0.85 - 0.14 * track;
	} else {
		// Shallow saw cuts divide each pour into panels. Filter subpixel
		// joints as the floor recedes to avoid a flickering grid.
		vec2 panel = 2.0 * half_span / round(2.0 * half_span / 5.0);
		vec2 distance_to_cut = abs(fract((slab + half_span) / panel + 0.5) - 0.5) * panel;
		vec2 pixel = max(fwidth(slab), vec2(0.001));
		vec2 cuts = (1.0 - smoothstep(vec2(0.0), 0.014 + pixel, distance_to_cut))
			* min(vec2(1.0), 0.018 / pixel);
		float joint = max(cuts.x, cuts.y);
		vec2 edge = half_span - abs(slab);
		float rim = 1.0 - smoothstep(0.0, 0.16, min(edge.x, edge.y));
		base *= (0.975 + 0.05 * tone) * (1.0 - 0.33 * joint - 0.065 * rim);
		// The slabs cover the desert floor, including its soft track shadow.
		vec2 delta = world_xz - home_pose.xy;
		vec2 crawler = vec2(dot(delta, vec2(home_pose.w, -home_pose.z)), dot(delta, home_pose.zw));
		float contact = length(max(abs(crawler) - vec2(3.43, 5.57), vec2(0.0)));
		base *= 0.38 + 0.62 * smoothstep(0.0, 1.15, contact);
		roughness += 0.13 * joint;
	}
	ALBEDO = base;
	ROUGHNESS = roughness + 0.12 * grain;
	SPECULAR = 0.23;
}
