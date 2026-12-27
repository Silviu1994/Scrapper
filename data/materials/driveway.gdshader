shader_type spatial;
render_mode diffuse_burley;

uniform sampler2D aggregate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color;
uniform vec3 sand : source_color;

varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// Pale concrete: only a fine grain and a faint haze of dust. Hard patches would read as stains.
	float grain = texture(aggregate, world_xz * 0.8).r - 0.64;
	float wash = textureLod(aggregate, world_xz * 0.02, 3.0).r - 0.64;
	ALBEDO = mix(tint * (1.0 + 0.3 * grain), sand, clamp(0.12 + 0.35 * wash, 0.0, 0.25));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
