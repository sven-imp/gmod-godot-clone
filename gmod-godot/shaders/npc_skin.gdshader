shader_type spatial;
render_mode diffuse_burley, specular_schlick_grazier;

uniform vec4 base_color : source_color = vec4(0.42, 0.48, 0.26, 1.0);
uniform float roughness = 0.78;
uniform float bump_strength = 0.65;

float surface_bump(vec3 p) {
	float bands = sin(p.y * 38.0) * sin(p.x * 29.0 + p.z * 17.0);
	return bands * bump_strength;
}

void fragment() {
	vec3 albedo = base_color.rgb;
	float bump = surface_bump(VERTEX);
	albedo *= 0.94 + clamp(bump, -0.12, 0.12);
	ALBEDO = albedo;
	ROUGHNESS = roughness;
	METALLIC = 0.0;
	NORMAL = normalize(NORMAL + vec3(bump * 0.08, bump * 0.12, bump * 0.08));
}
