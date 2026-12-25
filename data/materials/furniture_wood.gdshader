shader_type spatial;

uniform vec4 honey : source_color = vec4(0.65, 0.41, 0.23, 1.0);
uniform vec4 grain_color : source_color = vec4(0.40, 0.23, 0.13, 1.0);
uniform bool vertical_grain = false;

void fragment() {
	vec2 grain = vertical_grain ? UV.yx : UV;
	float warp = sin(grain.x * 17.0 + grain.y * 11.0) * 1.65;
	warp += sin(grain.x * 5.0 - grain.y * 26.0) * 2.2;
	float bands = sin(grain.y * 129.0 + warp) * 0.5 + 0.5;
	float pores = sin(grain.y * 391.0 + warp * 3.2) * 0.5 + 0.5;
	float streaks = pow(bands, 4.0) * 0.23 + pow(pores, 12.0) * 0.075;
	ALBEDO = mix(honey.rgb, grain_color.rgb, streaks);
	ROUGHNESS = 0.65 + streaks * 0.25;
}
