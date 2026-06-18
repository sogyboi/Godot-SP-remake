shader_type canvas_item;

uniform vec4 petal_color : source_color = vec4(1.0, 0.82, 0.88, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.28;
uniform float density : hint_range(2.0, 24.0) = 11.0;
uniform float fall_speed : hint_range(0.01, 0.25) = 0.06;
uniform float sway_amount : hint_range(0.0, 0.2) = 0.055;
uniform float petal_size : hint_range(0.008, 0.05) = 0.018;

float hash12(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

mat2 rotate2d(float angle) {
	float s = sin(angle);
	float c = cos(angle);
	return mat2(vec2(c, -s), vec2(s, c));
}

float petal_shape(vec2 uv) {
	vec2 primary = uv / vec2(0.72, 1.08);
	float main_body = 1.0 - smoothstep(0.72, 0.98, length(primary));
	vec2 side = (uv - vec2(0.0, -0.36)) / vec2(0.44, 0.44);
	float lower_lobe = 1.0 - smoothstep(0.55, 0.82, length(side));
	float notch = smoothstep(0.0, 0.48, uv.y + abs(uv.x) * 0.42);
	return clamp(max(main_body, lower_lobe) * notch, 0.0, 1.0);
}

float petal_layer(vec2 uv, float cells, float time_scale, float size_scale, float alpha_scale) {
	vec2 grid_uv = uv * cells;
	vec2 cell_id = floor(grid_uv);
	vec2 local = fract(grid_uv) - 0.5;
	float layer_alpha = 0.0;

	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 neighbor = vec2(float(x), float(y));
			vec2 id = cell_id + neighbor;
			float seed = hash12(id + vec2(13.7, 8.3) * time_scale);
			float seed_b = hash12(id + vec2(41.3, 17.9));
			float seed_c = hash12(id + vec2(79.2, 61.4));

			float vertical = fract(seed + TIME * fall_speed * (0.65 + seed_b * 0.85) * time_scale);
			float horizontal = seed_b - 0.5;
			float sway = sin(TIME * (0.75 + seed_c * 0.9) + seed * 6.28318) * sway_amount;
			vec2 center = vec2(
				horizontal * 0.9 + sway,
				0.75 - vertical * 2.1
			);

			vec2 petal_uv = local - neighbor - center;
			float angle = seed_c * 6.28318 + sin(TIME * (0.55 + seed_b * 0.4) + seed * 6.28318) * 0.45;
			petal_uv = rotate2d(angle) * petal_uv;

			float size = petal_size * size_scale * mix(0.75, 1.35, seed_b);
			float shape = petal_shape(petal_uv / size);
			float tint = mix(0.84, 1.08, seed_c);
			layer_alpha += shape * tint * alpha_scale;
		}
	}

	return layer_alpha;
}

void fragment() {
	vec2 uv = UV;
	float alpha = 0.0;
	alpha += petal_layer(uv + vec2(0.0, TIME * 0.012), density, 1.0, 1.0, 1.0);
	alpha += petal_layer(uv * vec2(1.08, 1.0) + vec2(0.17, 0.11), density * 0.72, 0.82, 1.32, 0.7);
	alpha = clamp(alpha * opacity, 0.0, 1.0);

	vec3 color = petal_color.rgb;
	color *= 0.94 + sin(uv.y * 8.0 + TIME) * 0.02;
	COLOR = vec4(color, alpha);
}
