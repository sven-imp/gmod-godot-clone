shader_type spatial;
render_mode cull_back, diffuse_lambert;

uniform sampler2D albedo_texture;
uniform sampler2D normal_texture;
uniform sampler2D roughness_texture;
uniform sampler2D ao_texture;
uniform vec2 uv_scale = vec2(48.0, 48.0);
uniform float wind_strength = 0.018;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 albedo = texture(albedo_texture, uv).rgb;
	vec3 normal_map = texture(normal_texture, uv).xyz * 2.0 - 1.0;
	float roughness = texture(roughness_texture, uv).r;
	float ao = texture(ao_texture, uv).r;

	float broad_noise = sin((uv.x + uv.y) * 0.35) * 0.5 + 0.5;
	float blade_noise = hash21(floor(uv * 2.0));
	float wind = sin(TIME * 1.2 + uv.x * 0.18 + uv.y * 0.11);
	albedo *= mix(0.82, 1.10, blade_noise);
	albedo += vec3(0.015, 0.035, 0.005) * broad_noise;
	albedo += vec3(0.018, 0.028, 0.008) * wind * wind_strength;

	ALBEDO = albedo;
	NORMAL_MAP = normal_map;
	ROUGHNESS = roughness;
	AO = ao;
}
