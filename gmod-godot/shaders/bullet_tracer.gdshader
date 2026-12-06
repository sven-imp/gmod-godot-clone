shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, unshaded;


uniform vec4 tracer_color : source_color = vec4(1.0, 0.78, 0.32, 1.0);
uniform float tracer_width : hint_range(0.0, 1.0) = 0.55;
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float center = 1.0 - abs(UV.x - 0.5) * 2.0;
	float tail = pow(clamp(UV.y, 0.0, 1.0), 1.4);
	float pulse = 0.55 + 0.45 * sin(progress * 18.8496);
	float edge = mix(0.45, 1.0, tracer_width);
	vec3 col = tracer_color.rgb * (2.2 + edge * 2.8);
	ALBEDO = col;
	EMISSION = col * (1.8 + pulse);
	ALPHA = tracer_color.a * tail * (0.45 + center * 0.55) * (1.0 - progress);
}
