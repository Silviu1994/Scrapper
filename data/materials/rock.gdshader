shader_type spatial;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
varying vec3 world_pos;

void vertex() {
	// Break up the circular rims without separating the vertices of each cap.
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	float fracture = sin(p.x*3.13+p.z)*cos(p.z*1.72+p.y);
	VERTEX.xz *= 1.0 + 0.26*fracture;
	VERTEX.y += (sin(p.x*1.41+p.z)+0.4*fracture)*0.12;
	world_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec3 face = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	NORMAL = dot(face,NORMAL) < 0.0 ? -face : face;
	vec3 wt = pow(abs((INV_VIEW_MATRIX * vec4(NORMAL,0.0)).xyz),vec3(4.0));
	wt /= max(dot(wt,vec3(1.0)),0.01);
	vec3 coord = world_pos * vec3(0.23,0.51,0.23);
	float stone_value = texture(stone,coord.xy).r*wt.z + texture(stone,coord.xz).r*wt.y + texture(stone,coord.zy).r*wt.x;
	float seam = sin(world_pos.y*4.5+0.32*world_pos.x+stone_value*2.7);
	ALBEDO = tint * (0.36 + stone_value) * (0.88+0.12*seam) * smoothstep(-0.49,0.46,world_pos.y);
	ROUGHNESS = 0.96;
	SPECULAR = 0.09;
}
