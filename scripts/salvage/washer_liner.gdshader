shader_type spatial;
render_mode cull_disabled;

// Stamped holes with a raised lip. Fade the pattern before it aliases.
void fragment() {
	vec2 cell = UV * vec2(36.0, 28.0);
	vec2 pixel = fwidth(cell);
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	vec2 hole = fract(cell) - 0.5;
	float radius = length(hole);
	float detail = 1.0 - smoothstep(0.2, 0.85, max(pixel.x, pixel.y));
	float lip = 1.0 - smoothstep(0.01, 0.055, abs(radius - 0.25));
	float relief = 1.0 + detail * (lip * hole.y * 1.7 - 0.66 * (1.0 - smoothstep(0.16, 0.21, radius)));
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = vec3(0.36, 0.425, 0.44) * relief;
	EMISSION = vec3(0.042, 0.058, 0.06) * relief;
	METALLIC = 0.45;
	ROUGHNESS = 0.39;
}
