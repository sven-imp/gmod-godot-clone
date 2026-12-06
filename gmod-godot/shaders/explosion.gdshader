shader_type spatial;


uniform vec4 fire_color : source_color = vec4(1.0, 0.38, 0.06, 0.92);
uniform vec4 smoke_color : source_color = vec4(0.12, 0.10, 0.08, 0.72);
uniform float time_seed : hint_range(0.0, 10.0) = 0.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float fire_intensity : hint_range(0.0, 2.0) = 1.0;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise31(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);

	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));

	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	float nxy0 = mix(nx00, nx10, f.y);
	float nxy1 = mix(nx01, nx11, f.y);
	return mix(nxy0, nxy1, f.z);
}

void vertex() {
	vec3 p = normalize(VERTEX) * 3.0 + vec3(time_seed, -TIME * 0.75, time_seed * 0.37);
	float turbulence = noise31(p * 5.0);
	VERTEX += NORMAL * (turbulence - 0.5) * 0.12 * (1.0 - progress);
}

void fragment() {
	vec3 p = normalize(VERTEX) * (3.0 + progress * 2.0);
	p.y -= TIME * 0.95;
	float noise = noise31(p * 5.5 + vec3(time_seed, 0.0, time_seed * 0.63));
	float fine_noise = noise31(p * 11.0 - vec3(time_seed * 0.31, TIME * 0.4, 0.0));
	float rim = pow(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 2.2);
	float flame = smoothstep(0.18, 0.82, noise * 0.72 + rim * 0.48);
	vec4 hot_core = vec4(1.0, 0.82, 0.24, 0.98);
	vec4 col = mix(hot_core, fire_color, fine_noise);
	col = mix(col, smoke_color, smoothstep(0.20, 0.86, progress));
	col = mix(col, smoke_color, smoothstep(0.48, 0.95, 1.0 - flame) * smoothstep(0.10, 0.70, progress));
	col.rgb *= (1.3 + noise * 1.35 + rim * 1.35) * fire_intensity;
	ALBEDO = col.rgb;
	EMISSION = col.rgb * (3.2 - progress * 1.8) * mix(1.0, 0.35, smoothstep(0.25, 1.0, progress));
	ALPHA = col.a * (1.0 - smoothstep(0.46, 1.0, progress)) * (0.72 + rim * 0.28) * (0.78 + flame * 0.22);
}
