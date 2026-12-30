#include "res://data/materials/salvage_rust.gdshaderinc"

uniform vec4 furniture_dirt = vec4(0.0);
varying vec3 dirt_point;

// Keep the scale in metres while leaving translation and rotation out of the pattern.
vec3 furniture_dirt_point(vec3 vertex, mat3 pose) {
	return vertex * vec3(length(pose[0]), length(pose[1]), length(pose[2])) + furniture_dirt.xyz;
}

vec3 furniture_soiled(vec3 base, vec3 point, inout float roughness) {
	if (furniture_dirt.w <= 0.0) {
		return base;
	}
	mat2 turn = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82));
	vec2 broad = turn * (point.xz + point.y * vec2(0.47, 0.68));
	vec2 fine = point.xy + point.z * vec2(-0.54, 0.83);
	vec2 warp = vec2(rust_noise(fine * 13.0 + vec2(3.2, 1.7)),
		rust_noise(turn * fine * 19.0 + vec2(8.9, 6.2))) - 0.5;
	vec2 mottled = broad + warp * 0.075;
	float cloud = rust_noise(mottled * 5.3 + vec2(5.8, 2.6)) * 0.65
		+ rust_noise(turn * fine * 9.1 + warp * 0.6 + vec2(0.6, 8.3)) * 0.35;
	float flecks = rust_noise(mottled * 32.0 + vec2(1.7, 4.8));
	float grit = rust_noise(turn * fine * 76.0 + vec2(2.1, 3.8));
	float stain = smoothstep(0.55, 0.82, cloud + (flecks - 0.5) * 0.18 + (grit - 0.5) * 0.12);
	float dust = smoothstep(0.34, 0.73, cloud) * (0.25 + 0.30 * grit);
	vec3 earth = mix(base * vec3(0.42, 0.34, 0.25), vec3(0.105, 0.071, 0.042), 0.52);
	vec3 powder = mix(base, vec3(0.42, 0.33, 0.24), 0.50);
	roughness = mix(roughness, 0.96, max(dust, stain) * furniture_dirt.w);
	return mix(mix(base, powder, dust * furniture_dirt.w), earth, stain * furniture_dirt.w * 0.78);
}
