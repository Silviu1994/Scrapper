shader_type spatial;

#define HOUSE_SURFACE_DIRT
#include "res://data/materials/furniture_dirt.gdshaderinc"

uniform vec4 honey : source_color = vec4(0.65, 0.41, 0.23, 1.0);
uniform vec4 grain_color : source_color = vec4(0.40, 0.23, 0.13, 1.0);
uniform bool vertical_grain = false;
uniform bool wood_grain = true;
uniform float base_roughness = 0.65;
uniform float metalness = 0.0;
uniform float gloss = 0.5;

void vertex() {
	dirt_point = furniture_dirt_point(VERTEX, mat3(MODEL_MATRIX));
	house_dirt_point = house_surface_point(VERTEX, NORMAL);
}

void fragment() {
	float streaks = 0.0;
	if (wood_grain) {
		vec2 grain = vertical_grain ? UV.yx : UV;
		float warp = sin(grain.x * 17.0 + grain.y * 11.0) * 1.65;
		warp += sin(grain.x * 5.0 - grain.y * 26.0) * 2.2;
		float bands = sin(grain.y * 129.0 + warp) * 0.5 + 0.5;
		float pores = sin(grain.y * 391.0 + warp * 3.2) * 0.5 + 0.5;
		streaks = pow(bands, 4.0) * 0.23 + pow(pores, 12.0) * 0.075;
	}
	float roughness = base_roughness + streaks * 0.25;
	vec3 base = furniture_soiled(mix(honey.rgb, grain_color.rgb, streaks), dirt_point, roughness);
	ALBEDO = house_surface_soil(base, house_dirt_point, roughness);
	ROUGHNESS = roughness;
	METALLIC = metalness;
	SPECULAR = gloss;
}
