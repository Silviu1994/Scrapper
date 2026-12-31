shader_type spatial;
render_mode diffuse_burley;

uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 light : source_color;
uniform vec3 dark : source_color;
uniform bool tiles;
uniform bool weathered;

#include "res://data/materials/salvage_rust.gdshaderinc"

varying vec2 metres;

void vertex() {
	metres = VERTEX.xz * vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
}

float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float stain = texture(wear, metres * 0.21).r - 0.5;
	float scuff = texture(wear, metres * 1.3).r - 0.5;
	vec2 size = tiles ? vec2(0.5) : vec2(2.0, 0.16);
	vec2 at = metres / size;
	if (!tiles) {
		at.x += hash(vec2(floor(at.y), 3.0)); // Boards end at different places.
	}
	vec2 cell = floor(at);
	float pick = tiles ? mod(cell.x + cell.y, 2.0) : hash(cell) * 0.75;
	vec3 base = mix(light, dark, pick);
	if (!tiles) {
		base *= 1.0 + 0.22 * (texture(wear, metres * vec2(0.5, 7.0) + cell * 0.37).r - 0.5);
	}
	// Joints fade out with distance so the floor does not flicker.
	vec2 pixel = max(fwidth(metres), vec2(0.001));
	vec2 gap = abs(fract(at + 0.5) - 0.5) * size;
	vec2 cut = (1.0 - smoothstep(vec2(0.0), 0.003 + pixel, gap)) * min(vec2(1.0), 0.005 / pixel);
	base *= (1.0 + 0.3 * stain + 0.16 * scuff) * (1.0 - 0.5 * max(cut.x, cut.y));
	float roughness = clamp((tiles ? 0.5 : 0.62) + 0.4 * stain, 0.35, 0.9);
	if (weathered) {
		float cloud = rust_noise(metres * 1.15 + vec2(3.2, 8.9));
		float grit = rust_noise(metres * 26.0 + vec2(6.7, 3.4));
		float dust = smoothstep(0.47, 0.80, cloud + 0.23 * scuff) * (0.18 + 0.19 * grit);
		vec3 powder = mix(base * 0.78, vec3(0.39, 0.30, 0.20), 0.68);
		base = mix(base, powder, dust);
		roughness = mix(roughness, 0.94, dust);
	}
	ALBEDO = base;
	ROUGHNESS = roughness;
	SPECULAR = 0.3;
}
