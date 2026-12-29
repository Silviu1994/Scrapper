shader_type spatial;

#include "res://data/materials/salvage_rust.gdshaderinc"

uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color;
uniform vec3 half_size;
uniform vec3 center;
uniform bool steel;
uniform bool corroded;
uniform bool pressed;
uniform bool cylindrical;
uniform bool small_part;
uniform float opening_y;
uniform float opening;
varying vec3 local;
varying vec3 face_normal;

void vertex() {
	local = VERTEX - center;
	face_normal = NORMAL;
}

void fragment() {
	// Distance to the second nearest box plane gives a continuous scuffed rim.
	vec3 d = half_size - abs(local);
	float edge = min(max(d.x, d.y), max(d.z, min(d.x, d.y)));
	float radial = length(local.xy - vec2(0.0, opening_y));
	if (opening > 0.0) {
		edge = min(abs(radial - opening), abs(length(local.xy) - half_size.x + 0.004));
	}
	// Axial housings use a circular rim instead of the box silhouette.
	if (cylindrical) {
		edge = max(d.y, half_size.x - length(local.xz));
	}
	vec2 p = local.xy + local.z * vec2(0.61, 0.84) + half_size.xy;
	float grain = texture(wear, p * 2.4).r - 0.5;
	float stain = texture(wear, p * 0.8).r - 0.5;
	float brush = texture(wear, p * vec2(1.7, 16.0)).r - 0.5;
	float scale = steel ? 0.005 : 0.006;
	if (small_part) {
		scale = min(scale, max(0.00055, max(half_size.x, half_size.y) * 0.034));
	}
	float border = 1.0 - smoothstep(0.0, scale * 4.0, edge);
	vec3 base = tint * (1.0 + grain * 0.4 + stain * 0.49 + brush * (steel ? 0.25 : 0.08));
	base *= 1.0 - border * 0.17;
	// Three stamped channels with a dark upper edge and a rolled lower lip.
	if (pressed && face_normal.z > 0.9) {
		vec2 q = local.xy;
		q.x -= clamp(round(q.x / 0.19), -1.0, 1.0) * 0.19;
		q.y -= clamp(q.y, -0.126, 0.126);
		float groove = length(q) - 0.033;
		float slope = 1.0 - smoothstep(0.0, 0.009, abs(groove));
		base *= 1.0 - 0.1 * (1.0 - smoothstep(-0.006, 0.0, groove))
			- slope * (0.12 + 0.29 * dot(q / max(length(q), 0.001), vec2(-0.6, 0.8)));
	}
	float bevel = 1.0 - smoothstep(0.0, min(0.003, scale * 0.7), edge);
	ALBEDO = base + bevel * 0.095;
	METALLIC = steel ? 0.42 : 0.055;
	ROUGHNESS = clamp((steel ? 0.39 : 0.54) + stain * 0.45 - bevel * 0.1, 0.22, 0.92);
	if (corroded) {
		float pitting;
		float bare;
		float oxide;
		vec3 corrosion = rust_surface(wear, local, face_normal, border, pitting, bare, oxide);
		ALBEDO = mix(mix(ALBEDO, vec3(0.31, 0.28, 0.24), bare), corrosion, oxide);
		METALLIC = mix(mix(METALLIC, 0.66, bare), 0.08, oxide);
		ROUGHNESS = mix(mix(ROUGHNESS, 0.48, bare), 0.82 + pitting * 0.12, oxide);
	}
	SPECULAR = 0.4;
}
