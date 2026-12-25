shader_type spatial;
uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 strata_offset;
uniform vec4 home_pose = vec4(0.0,7.5,0.0,1.0);
varying vec2 ground;
// XY stores the distance from the road and the longitudinal coordinate.
vec2 highway(vec2 p) {
	vec2 delta = p - vec2(-42.0, clamp(p.y, 5.5, 645.5));
	float end_z = p.y < 325.5 ? 5.5 : 645.5;
	vec2 spur = p - vec2(clamp(p.x, -42.0, 0.0), end_z);
	return dot(spur,spur) < dot(delta,delta) ? vec2(length(spur),p.x) : vec2(length(delta),p.y);
}
void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}
void fragment() {
	vec2 p = ground;
	vec3 broad = texture(soil, p*0.043).rgb;
	vec3 gravel = texture(soil, p*0.31 + broad.r*0.006).rgb;
	vec3 grit = texture(soil, vec2(p.x+p.y, p.x-p.y)*0.64).rgb;
	vec3 sand = mix(gravel, grit, 0.36) * (0.36 + broad.r);
	// Wind-swept mineral beds break up the repeating gravel at driving scale.
	float strata = texture(soil, p*0.0016 + strata_offset).r;
	float north = smoothstep(100.0,550.0,p.y + 170.0*(strata-0.5));
	sand *= mix(vec3(1.0,0.95,0.94),vec3(0.75,0.86,1.05),north);
	sand *= 0.68 + 0.62*strata;
	float salt = smoothstep(0.58,0.73,strata + gravel.r*0.06);
	sand = mix(sand, sand*vec3(1.18,1.46,1.73), salt);

	vec2 road = highway(p);
	float track = abs(road.x - 2.85);
	float imprint = 1.0 - smoothstep(0.48,0.72,track+grit.r*0.08);
	float tread = smoothstep(0.12,0.24,abs(fract(road.y*2.5 + 0.12*track + gravel.r*0.12)-0.5));
	float roadbed = 1.0 - smoothstep(4.85,6.65,road.x + broad.r*0.65 + grit.r*0.35);
	sand *= mix(vec3(1.0),vec3(0.49,0.55,0.65),roadbed);
	sand *= 1.0 - imprint * (0.22 + tread*0.36) * smoothstep(0.24,0.65,broad.r);
	float edge = 1.0 - smoothstep(0.08,0.17,abs(road.x-4.55));
	float dash = 1.0 - smoothstep(0.085,0.17,road.x);
	dash *= step(0.64,fract(road.y/8.0));
	float paint = max(edge,dash)*smoothstep(0.27,0.61,gravel.r + grit.r*0.2);
	sand = mix(sand,vec3(0.88,0.67,0.39),paint*0.77);
	// Contact shadow follows the crawler's actual tracks.
	vec2 hull = abs(p - (p.y > 320.0 ? vec2(0,629) : vec2(0.72,-10.5)));
	float wreck = length(max(hull - vec2(6.6,2.35), vec2(0.0)));
	vec2 offset = p - home_pose.xy;
	vec2 local = vec2(dot(offset, vec2(home_pose.w, -home_pose.z)), dot(offset, home_pose.zw));
	float home = length(max(abs(local) - vec2(3.0,5.55), vec2(0.0)));
	sand *= 0.37 + 0.63*smoothstep(0.05,1.65,min(wreck,home));
	ALBEDO = sand;
	ROUGHNESS = 0.94;
	SPECULAR = 0.12;
}
