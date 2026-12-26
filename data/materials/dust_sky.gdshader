shader_type sky;

float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973));
	v += dot(v,v.yzx + 33.33);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void sky() {
	float y = max(EYEDIR.y, 0.0);
	float sun = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	// A soft mineral haze near the yard gives way to blue at altitude.
	vec3 horizon = vec3(0.91, 0.805, 0.685);
	vec3 sky_color = mix(horizon, vec3(0.435, 0.671, 0.785), smoothstep(0.015, 0.35, y));
	sky_color = mix(sky_color, vec3(0.14, 0.345, 0.545), smoothstep(0.24, 0.95, y));
	vec2 p = EYEDIR.xz / (0.18 + y) * vec2(1.3, 2.8) + vec2(3.2, 1.83);
	float clouds = 0.0;
	float weight = 0.52;
	for (int i=0; i<5; i++) {
		clouds += weight * noise(p);
		p = mat2(vec2(1.68, 1.27), vec2(-1.27, 1.68)) * p;
		weight *= 0.49;
	}
	float cover = smoothstep(0.455, 0.72, clouds) * smoothstep(0.04, 0.25, y);
	vec3 vapor = mix(vec3(1.0, 0.928, 0.824), vec3(0.675, 0.731, 0.796), smoothstep(0.57, 0.85, clouds));
	sky_color = mix(sky_color, vapor, cover * 0.8);
	sky_color += vec3(1.0, 0.75, 0.45) * (0.18 * pow(sun, 8.0) + 0.42 * pow(sun, 90.0));
	// Keep the solar disc out of specular reflections. The directional
	// light already supplies that highlight on metal.
	if (!AT_CUBEMAP_PASS) {
		sky_color += vec3(1.0, 0.93, 0.79) * smoothstep(0.99976, 0.99984, sun);
	}
	// The palette above is written in sRGB.
	COLOR = pow(mix(vec3(0.25, 0.225, 0.205), sky_color, smoothstep(-0.23, 0.0, EYEDIR.y)), vec3(2.2));
}
