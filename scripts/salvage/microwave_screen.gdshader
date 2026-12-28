shader_type spatial;
render_mode cull_disabled, shadows_disabled;

void fragment() {
	vec2 rim = abs((UV - 0.5) * vec2(0.436, 0.270)) - vec2(0.186, 0.103);
	if (length(max(rim, vec2(0.0))) > 0.032) {
		discard;
	}
	vec2 cell = UV * vec2(51.0, 32.0);
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	if (length(fract(cell) - 0.5) < 0.438) {
		discard;
	}
	ALBEDO = vec3(0.035, 0.030, 0.026);
	METALLIC = 0.55;
	ROUGHNESS = 0.6;
}
