shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D mirror_texture : source_color;
uniform float reflectivity : hint_range(0.0, 1.0) = 0.88;

void fragment() {
	vec2 uv = vec2(1.0 - UV.x, UV.y);
	vec4 reflected = texture(mirror_texture, uv);
	vec3 tint = mix(reflected.rgb, vec3(0.72, 0.82, 0.86), 0.12);
	ALBEDO = mix(vec3(0.10, 0.16, 0.18), tint, reflectivity);
}
