shader_type spatial;
render_mode cull_disabled, unshaded;

uniform vec3 tint = vec3(0.032, 0.085, 0.102);
uniform vec3 reflection_tint = vec3(0.36, 0.51, 0.55);
uniform float smoke = 0.73;

// Faux skylight panes bend around the dome and move as the viewer passes.
void fragment() {
	vec3 local = transpose(mat3(VIEW_MATRIX * MODEL_MATRIX)) * reflect(-VIEW, NORMAL);
	float grazing = pow(1.0 - abs(dot(VIEW, NORMAL)), 3.0);
	float sky = smoothstep(-0.15, 0.75, local.y);
	float pane = (1.0 - smoothstep(0.15, 0.21, abs(abs(local.x) - 0.37)))
		* (1.0 - smoothstep(0.16, 0.22, abs(local.y - 0.35)));
	pane *= smoothstep(0.006, 0.018, abs(local.x - 0.41));
	ALBEDO = tint + reflection_tint * (pane * 0.55 + sky * 0.12 + grazing);
	ALPHA = smoke + 0.17 * grazing + 0.09 * pane;
}
