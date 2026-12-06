shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque_pass;

uniform vec4 fire_color : source_color = vec4(1.0, 0.38, 0.06, 0.92);
uniform vec4 smoke_color : source_color = vec4(0.12, 0.10, 0.08, 0.72);
uniform float time_seed : hint_range(0.0, 10.0) = 0.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec3 p = normalize(VERTEX) * (3.0 + progress * 2.0);
	float noise = hash31(floor(p * 7.0 + time_seed));
	float rim = pow(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 2.2);
	vec4 col = mix(fire_color, smoke_color, smoothstep(0.30, 0.82, progress));
	col.rgb *= 1.5 + noise * 1.4 + rim * 1.8;
	ALBEDO = col.rgb;
	EMISSION = col.rgb * (2.5 - progress * 1.2);
	ALPHA = col.a * (1.0 - smoothstep(0.45, 1.0, progress)) * (0.65 + rim * 0.35);
}
