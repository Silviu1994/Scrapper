shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 tint : source_color;

void fragment() {
	// Trace panel edges at a consistent screen width and light curved rims.
	vec2 border = min(UV, 1.0 - UV) / max(fwidth(UV), vec2(0.00001));
	float edge = 1.0 - smoothstep(0.5, 1.7, min(border.x, border.y));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = tint;
	ALPHA = 0.10 + 0.68 * max(edge, rim);
}
