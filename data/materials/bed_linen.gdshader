shader_type spatial;

uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 dye : source_color;
uniform vec3 accent : source_color;
uniform vec3 ivory : source_color = vec3(0.94, 0.87, 0.74);
uniform int piece;
uniform vec2 extent;
varying vec3 cloth;

void vertex() {
	cloth = VERTEX;
}

// Band widths are in metres. Soften subpixel threads as the player backs away.
float ribbon(float distance_to_line, float width, float feather) {
	return 1.0 - smoothstep(width - feather, width + feather, abs(distance_to_line));
}

void fragment() {
	vec2 p = cloth.xy;
	float footprint = max(length(fwidth(p)) * 0.45, 0.0004);
	float foot = p.y + extent.y;
	vec3 base = ivory;
	vec3 braid = accent;
	if (piece == 0) {
		// A wide woven stripe at the foot and two narrow satin edges.
		float y = abs(foot - 0.162);
		base = mix(dye, accent, ribbon(y, 0.045, footprint));
		base = mix(base, ivory, ribbon(y - 0.061, 0.0045, footprint));
		base = mix(base, dye, ribbon(y - 0.034, 0.003, footprint) * 0.80);
	} else if (piece == 1) {
		// The pillowcase opens on its outer end.
		float hem = extent.x - p.x;
		float stripe = ribbon(hem - 0.064, 0.006, footprint) + ribbon(hem - 0.080, 0.002, footprint);
		base = mix(ivory, dye, min(stripe, 1.0) * 0.88);
		braid = mix(ivory, dye, 0.55);
	} else if (piece == 2) {
		base = mix(ivory, dye, ribbon(foot - 0.035, 0.005, footprint));
		base = mix(base, accent, ribbon(foot - 0.048, 0.0025, footprint));
		braid = mix(ivory, dye, 0.26);
	} else {
		float belt = ribbon(cloth.z, 0.009, max(fwidth(cloth.z), 0.0005));
		base = mix(ivory, vec3(0.34, 0.24, 0.15), 0.45 * belt);
		braid = mix(ivory, vec3(0.16, 0.09, 0.04), 0.65);
	}
	// Double warp, single weft. Keep the wale and mottling with the load.
	vec2 yarn = (p + cloth.z * vec2(0.74, 0.55)) * vec2(220.0, 306.0);
	vec2 fade = 1.0 - smoothstep(vec2(0.20), vec2(0.56), fwidth(yarn));
	float twill = dot(sin(yarn * 6.2831853) * fade, vec2(0.075, 0.11));
	float speck = texture(wear, p * vec2(2.45, 5.2)).r - 0.5;
	float wash = texture(wear, p * 0.8).r - 0.5;
	ALBEDO = mix(base, braid, COLOR.g) * COLOR.r * (1.0 + twill + 0.27 * speck + 0.21 * wash);
	ROUGHNESS = 0.93;
	SPECULAR = 0.19;
}
