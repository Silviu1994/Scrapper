shader_type spatial;

#include "res://data/materials/furniture_dirt.gdshaderinc"

uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 ivory : source_color = vec3(0.94, 0.87, 0.74);
varying vec3 cloth;

void vertex() {
	cloth = VERTEX;
	dirt_point = furniture_dirt_point(VERTEX, mat3(MODEL_MATRIX));
}

// Band widths are in metres. Soften subpixel threads as the player backs away.
float ribbon(float distance_to_line, float width, float feather) {
	return 1.0 - smoothstep(width - feather, width + feather, abs(distance_to_line));
}

void fragment() {
	vec2 p = cloth.xy;
	float belt = ribbon(cloth.z, 0.009, max(fwidth(cloth.z), 0.0005));
	vec3 base = mix(ivory, vec3(0.34, 0.24, 0.15), 0.45 * belt);
	vec3 braid = mix(ivory, vec3(0.16, 0.09, 0.04), 0.65);
	// Double warp, single weft. Keep the wale and mottling with the load.
	vec2 yarn = (p + cloth.z * vec2(0.74, 0.55)) * vec2(220.0, 306.0);
	vec2 fade = 1.0 - smoothstep(vec2(0.20), vec2(0.56), fwidth(yarn));
	float twill = dot(sin(yarn * 6.2831853) * fade, vec2(0.075, 0.11));
	float speck = texture(wear, p * vec2(2.45, 5.2)).r - 0.5;
	float wash = texture(wear, p * 0.8).r - 0.5;
	vec3 dye = mix(base, braid, COLOR.g) * COLOR.r * (1.0 + twill + 0.27 * speck + 0.21 * wash);
	float roughness = 0.93;
	ALBEDO = furniture_soiled(dye, dirt_point, roughness);
	ROUGHNESS = roughness;
	SPECULAR = 0.19;
}
