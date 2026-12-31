uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 paint : source_color;
uniform bool box_face;
uniform bool use_instance_finish;
#ifdef SHREDDER_CLIP
uniform vec4 clip_plane;
#endif

#define HOUSE_SURFACE_DIRT
#include "res://data/materials/salvage_rust.gdshaderinc"
#ifdef SALVAGE_RUST
instance uniform float rust_seed = 0.0;
varying vec3 rust_position;
varying vec3 rust_normal;
#endif

varying flat vec4 finish;
varying vec2 surface;
varying vec2 extent;
varying vec2 corner;
varying vec3 axis_u;
varying vec3 axis_v;

void vertex() {
	house_dirt_point = house_surface_point(VERTEX, NORMAL);
#ifdef SALVAGE_RUST
	// Remove orientation and translation while keeping physical dimensions,
	// including the size supplied by a MultiMesh instance.
	mat3 pose = mat3(MODEL_MATRIX);
	// Only explicit MultiMeshes have stable instance slots. Ordinary meshes
	// can change draw batches as the view changes.
	float seed = rust_seed + (use_instance_finish ? float(INSTANCE_ID) * 0.037 : 0.0);
	rust_position = VERTEX * vec3(length(pose[0]), length(pose[1]), length(pose[2]))
		+ vec3(seed, 0.0, seed * 0.61);
	rust_normal = NORMAL;
#endif
	// Instance colors arrive as sRGB; the uniform is already linear.
#ifdef VERTEX_FINISH
	// Merged meshes carry each colour and finish on their corners.
	finish = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
#else
	finish = use_instance_finish ? vec4(pow(INSTANCE_CUSTOM.rgb, vec3(2.2)), INSTANCE_CUSTOM.a) : paint;
#endif
	// Map in object space so the hand tool and moving parts carry their scratches.
	vec3 u = abs(NORMAL.x) > 0.5 ? vec3(0,0,1) : vec3(1,0,0);
	vec3 v = abs(NORMAL.y) > 0.5 ? vec3(0,0,1) : vec3(0,1,0);
	axis_u = mat3(MODELVIEW_MATRIX) * u;
	axis_v = mat3(MODELVIEW_MATRIX) * v;
	vec2 p = vec2(dot(VERTEX,u), dot(VERTEX,v));
	corner = sign(p);
	extent = abs(p) * vec2(length(axis_u), length(axis_v));
	// Box dimensions above include MultiMesh instance transforms.
	vec2 offset = fract(vec2(0.738,0.453) * (extent.x + extent.y * 1.7));
	surface = box_face ? corner * extent / 1.7 + offset : UV * vec2(3.0,1.8);
	if (box_face && max(extent.x,extent.y) < 0.09) {
		surface = corner * extent * 8.0 + offset;
	}
}

void fragment() {
#ifdef SHREDDER_CLIP
	if (dot(clip_plane, INV_VIEW_MATRIX * vec4(VERTEX, 1.0)) < 0.0) {
		discard;
	}
#endif
	// Alpha stores enamel, steel, rubber or glass in four discrete steps.
	bool steel = finish.a > 0.17 && finish.a < 0.5;
	bool rubber = finish.a > 0.5 && finish.a < 0.83;
	bool glass = finish.a > 0.83;
	vec2 dist = (1.0 - abs(corner)) * extent;
	float width = clamp(min(extent.x, extent.y) * 0.18, 0.001, 0.024);
	float grain = texture(wear, surface).r - 0.5;
	float patina = texture(wear, surface * 0.37 + 0.23).r - 0.5;
	float brush = texture(wear, surface * vec2(0.52, 4.0)).r - 0.5;
	float variation = 0.25 * grain + 0.28 * patina + (steel ? 0.28 : 0.06) * brush;
	// Reserve headroom on light enamel for sunlight and workshop lamps.
	float enamel = smoothstep(0.52, 0.95, max(finish.r, max(finish.g, finish.b)));
	vec3 base = finish.rgb * (1.0 + variation - enamel * 0.115);
	float edge = 0.0;
	if (box_face) {
		// Subpixel highlights fade into the panel at distance. Keep the
		// bevel tied to physical dimensions on both boxes and instanced parts.
		vec2 pixel = max(fwidth(corner) * extent, vec2(0.00001));
		vec2 rim = (1.0 - smoothstep(vec2(0.0), vec2(width) + pixel * 0.5, dist))
			* clamp(vec2(width) / pixel, vec2(0.0), vec2(1.0));
		edge = max(rim.x, rim.y);
		vec2 bevel = rim * sign(corner);
		NORMAL = normalize(NORMAL + 0.78 * (bevel.x * normalize(axis_u) + bevel.y * normalize(axis_v)));
		float border = 1.0 - smoothstep(0.0, 0.12, min(dist.x, dist.y));
		base *= 1.0 - 0.115 * border * smoothstep(0.04, 0.25, min(extent.x, extent.y));
	}
	// A satin finish with small abrasions concentrated on exposed edges.
	float wear_mask = edge * smoothstep(0.07, 0.25, -grain - 0.3 * patina);
	if (!rubber && !glass) {
		base = mix(base, vec3(0.57, 0.55, 0.49), wear_mask * 0.46);
		base += vec3(0.06, 0.066, 0.07) * edge;
	}
	float rough = steel ? 0.44 : 0.54;
	ROUGHNESS = clamp(rough + 0.34 * patina + 0.12 * brush - 0.105 * edge, 0.32, 0.78);
	METALLIC = steel ? 0.51 : 0.055 + wear_mask * 0.26;
	SPECULAR = 0.32;
	if (rubber) {
		ROUGHNESS = 0.86;
		METALLIC = 0.0;
		SPECULAR = 0.16;
	} else if (glass) {
		float elevation = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).y;
		float horizon = smoothstep(-0.48, 0.48, elevation);
		base = mix(finish.rgb * 0.76, vec3(0.32, 0.475, 0.55), horizon * 0.85);
		ROUGHNESS = 0.18;
		METALLIC = 0.0;
		SPECULAR = 0.58;
	}
#ifdef SALVAGE_RUST
	float pitting;
	float bare;
	float oxide;
	vec3 corrosion = rust_surface(wear, rust_position, rust_normal, edge, pitting, bare, oxide);
	base = mix(base, vec3(0.31, 0.28, 0.24), bare);
	base = mix(base, corrosion, oxide);
	METALLIC = mix(mix(METALLIC, 0.66, bare), 0.08, oxide);
	ROUGHNESS = mix(mix(ROUGHNESS, 0.48, bare), 0.82 + pitting * 0.12, oxide);
#endif
	float finish_roughness = ROUGHNESS;
	ALBEDO = house_surface_soil(base, house_dirt_point, finish_roughness);
	ROUGHNESS = finish_roughness;
}
