shader_type spatial;

uniform vec4 clip_plane;
uniform vec4 color : source_color = vec4(0.54, 0.53, 0.50, 1.0);
uniform sampler2D albedo_texture : source_color, hint_default_white;
uniform float roughness = 0.52;
uniform float metallic = 0.12;
uniform bool unshaded = false;

void fragment() {
	if (dot(clip_plane, INV_VIEW_MATRIX * vec4(VERTEX, 1.0)) < 0.0) {
		discard;
	}
	vec3 base = color.rgb * texture(albedo_texture, UV).rgb;
	ALBEDO = unshaded ? vec3(0.0) : base;
	EMISSION = unshaded ? base : vec3(0.0);
	ROUGHNESS = roughness;
	METALLIC = metallic;
}
