shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

uniform vec4 smoke_color : source_color = vec4(0.43, 0.46, 0.48, 1.0);
uniform float age = 0.0;
uniform float fade = 1.0;
uniform float time_offset = 0.0;

varying vec3 world_position;


float hash_cell(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}


float value_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 local = fract(p);
	local = local * local * (3.0 - 2.0 * local);
	float a = mix(hash_cell(cell), hash_cell(cell + vec3(1.0, 0.0, 0.0)), local.x);
	float b = mix(hash_cell(cell + vec3(0.0, 1.0, 0.0)), hash_cell(cell + vec3(1.0, 1.0, 0.0)), local.x);
	float c = mix(hash_cell(cell + vec3(0.0, 0.0, 1.0)), hash_cell(cell + vec3(1.0, 0.0, 1.0)), local.x);
	float d = mix(hash_cell(cell + vec3(0.0, 1.0, 1.0)), hash_cell(cell + vec3(1.0, 1.0, 1.0)), local.x);
	return mix(mix(a, b, local.y), mix(c, d, local.y), local.z);
}


void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}


void fragment() {
	vec3 camera_position = CAMERA_POSITION_WORLD;
	vec3 ray_world = normalize(world_position - camera_position);
	mat4 inverse_model = inverse(MODEL_MATRIX);
	vec3 ray_origin = (inverse_model * vec4(camera_position, 1.0)).xyz;
	vec3 ray_direction = normalize((inverse_model * vec4(ray_world, 0.0)).xyz);

	float half_b = dot(ray_origin, ray_direction);
	float discriminant = half_b * half_b - dot(ray_origin, ray_origin) + 1.0;
	if (discriminant <= 0.0) {
		discard;
	}

	float root = sqrt(discriminant);
	float ray_start = max(-half_b - root, 0.0);
	float ray_end = -half_b + root;
	if (ray_end <= ray_start) {
		discard;
	}

	const int STEPS = 18;
	float step_length = (ray_end - ray_start) / float(STEPS);
	float accumulated_alpha = 0.0;
	vec3 accumulated_color = vec3(0.0);
	float flow_time = age * 0.32 + time_offset;

	for (int i = 0; i < STEPS; i++) {
		float distance_along_ray = ray_start + (float(i) + 0.5) * step_length;
		vec3 sample_position = ray_origin + ray_direction * distance_along_ray;
		vec3 volume_shape = sample_position * vec3(0.92, 0.82, 0.92);
		float radial_falloff = 1.0 - smoothstep(0.48, 1.0, length(volume_shape));
		vec3 flow_position = sample_position * 3.1 + vec3(0.0, flow_time * (0.85 + sample_position.y * 0.15), 0.0);
		float broad_noise = value_noise(flow_position);
		vec3 warped_position = flow_position + vec3(broad_noise - 0.5, (broad_noise - 0.5) * 0.4, 0.5 - broad_noise) * 0.7;
		float fine_noise = value_noise(warped_position * 1.85 - vec3(flow_time * 0.35, 0.0, flow_time * 0.2));
		float billows = smoothstep(0.24, 0.72, broad_noise * 0.72 + fine_noise * 0.28);
		float density = radial_falloff * billows * (0.58 + fine_noise * 0.12);
		float sample_alpha = 1.0 - exp(-density * step_length * 2.1);
		sample_alpha *= 1.0 - accumulated_alpha;
		float rim_light = smoothstep(0.45, 0.9, length(volume_shape));
		float light_shading = 0.72 + 0.2 * smoothstep(-0.9, 0.75, sample_position.y) + rim_light * 0.08;
		vec3 sample_color = smoke_color.rgb * (light_shading + (fine_noise - 0.5) * 0.1);
		accumulated_color += sample_color * sample_alpha;
		accumulated_alpha += sample_alpha;
	}

	ALBEDO = accumulated_color / max(accumulated_alpha, 0.001);
	ALPHA = accumulated_alpha * fade * smoke_color.a;
}
