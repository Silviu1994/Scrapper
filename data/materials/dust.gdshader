shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest;
// The inside of the truck, as boxes in its own coordinates.
uniform mat4 to_truck;
uniform vec3 inside_from[3];
uniform vec3 inside_to[3];
const float SOFT_END = 0.7; // Metres over which a puff thins out in front of anything solid.
const float SOFT_WALL = 0.4; // And beside the truck.
// Seen along the ground, depth alone still leaves a line: the foot of a puff thins out by height too.
const float SOFT_GROUND = 0.5; // Metres above the desert floor, which is at height 0.

// How far a point in the world is outside the truck: nothing or less within it.
float outside_truck(vec3 world) {
	vec3 at = (to_truck * vec4(world, 1.0)).xyz;
	float nearest = 1e6;
	for (int i = 0; i < 3; i++) {
		vec3 past = max(inside_from[i] - at, at - inside_to[i]);
		nearest = min(nearest, length(max(past, vec3(0.0))) + min(max(past.x, max(past.y, past.z)), 0.0));
	}
	return nearest;
}
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV*2.0-1.0;
	float density = smoothstep(0.33,0.68,texture(clouds,UV*0.58).r);
	float fade = 1.0 - smoothstep(0.0,1.0,dot(p,p));
	ALBEDO = vec3(1.0,0.72,0.45);
	// What is seen behind the puff, in view space.
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.0-1.0, textureLod(depth_map, SCREEN_UV, 0.0).r, 1.0);
	seen.xyz /= seen.w;
	// Nothing is left of a puff that has blown into the truck. What lies behind it does not matter: a
	// puff in the open still drifts in front of a window or a doorway.
	vec3 here = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float clear = smoothstep(0.0, SOFT_WALL, outside_truck(here));
	float soft = smoothstep(0.0, SOFT_END, VERTEX.z - seen.z) * smoothstep(0.0, SOFT_GROUND, here.y);
	ALPHA = COLOR.a * density * fade * 0.24 * smoothstep(1.0,5.0,-VERTEX.z) * soft * clear;
}
