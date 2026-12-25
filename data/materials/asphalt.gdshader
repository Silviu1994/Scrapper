shader_type spatial;
render_mode diffuse_burley;

uniform sampler2D aggregate : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// World coordinates keep the grain continuous from one square to the next.
	float wash = texture(aggregate, world_xz * 0.051).r - 0.64;
	float grain = texture(aggregate, world_xz * 0.9).r - 0.64;
	ALBEDO = vec3(0.095, 0.095, 0.098) * (1.0 + 0.5 * wash + 0.9 * grain);
	ROUGHNESS = 0.93;
	SPECULAR = 0.2;
}
