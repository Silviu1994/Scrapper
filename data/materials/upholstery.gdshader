shader_type spatial;

#include "res://data/materials/furniture_dirt.gdshaderinc"

uniform vec3 cloth : source_color;
uniform vec3 piping : source_color;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;

// Local metres keep the weave attached as the load turns. Warp and weft
// wrap across the upholstered edges instead of stretching with the fill.
varying vec3 local_point;
varying vec3 local_normal;

void vertex() {
	local_point = VERTEX;
	local_normal = NORMAL;
	dirt_point = furniture_dirt_point(VERTEX, mat3(MODEL_MATRIX));
}

void fragment() {
	vec3 n = abs(normalize(local_normal));
	vec2 p = local_point.xy + local_point.z * n.xy;
	// Fine two-tone twill and wider flecks. Fade unresolved threads out.
	vec2 threads = p * vec2(310.0, 360.0);
	vec2 fade = 1.0 - smoothstep(vec2(0.18), vec2(0.55), fwidth(threads));
	vec2 weave = sin(threads * 6.2831853) * fade;
	float grain = texture(wear, p * vec2(2.4, 5.2)).r - 0.5;
	float worn = texture(wear, p * 0.7).r - 0.5;
	// Vertex red is compression shading. Green picks out the cord.
	vec3 dye = mix(cloth, piping, COLOR.g);
	float fibre = 0.09 * weave.x + 0.11 * weave.y + 0.26 * grain + 0.16 * worn;
	float nap = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 base = dye * COLOR.r * (1.0 + fibre) + nap * (dye + vec3(0.06)) * 0.28;
	float roughness = 0.93;
	ALBEDO = furniture_soiled(base, dirt_point, roughness);
	ROUGHNESS = roughness;
	SPECULAR = 0.22;
}
