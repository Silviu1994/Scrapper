shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV*2.0-1.0;
	float density = smoothstep(0.33,0.68,texture(clouds,UV*0.58).r);
	float fade = 1.0 - smoothstep(0.0,1.0,dot(p,p));
	ALBEDO = vec3(1.0,0.72,0.45);
	ALPHA = COLOR.a * density * fade * 0.24 * smoothstep(1.0,5.0,-VERTEX.z);
}
