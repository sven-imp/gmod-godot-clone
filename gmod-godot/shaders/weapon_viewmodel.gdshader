shader_type spatial;
render_mode cull_back, depth_test_disabled, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.18, 0.20, 0.23, 1.0);
uniform vec4 accent_color : source_color = vec4(0.25, 0.65, 1.0, 1.0);
uniform float metallic : hint_range(0.0, 1.0) = 0.5;
uniform float roughness : hint_range(0.0, 1.0) = 0.45;
uniform float emission_strength : hint_range(0.0, 10.0) = 0.0;
uniform float wear_strength : hint_range(0.0, 1.0) = 0.25;
uniform float pattern_scale : hint_range(1.0, 64.0) = 18.0;

float procedural_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5453123);
	float b = fract(sin(dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7))) * 43758.5453123);
	float c = fract(sin(dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7))) * 43758.5453123);
	float d = fract(sin(dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7))) * 43758.5453123);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	float noise = procedural_noise(UV * pattern_scale);
	float edge_wear = smoothstep(0.72, 0.96, noise);
	float panel = smoothstep(0.46, 0.54, sin((UV.x + UV.y) * pattern_scale * 0.55));

	vec3 albedo = mix(base_color.rgb, accent_color.rgb, panel * 0.12);
	albedo = mix(albedo, vec3(0.68, 0.70, 0.72), edge_wear * wear_strength);

	ALBEDO = albedo;
	METALLIC = metallic;
	ROUGHNESS = mix(roughness, 0.22, edge_wear * wear_strength);
	ALPHA = base_color.a;

	if (emission_strength > 0.0) {
		EMISSION = accent_color.rgb * emission_strength;
	}
}
