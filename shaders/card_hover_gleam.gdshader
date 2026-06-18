shader_type canvas_item;
render_mode blend_add, unshaded;

uniform vec4 gleam_color : source_color = vec4(1.0, 0.72, 0.22, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.98, 0.78, 1.0);
uniform float hover_strength : hint_range(0.0, 1.5) = 0.0;
uniform vec2 pointer_uv = vec2(0.5, 0.5);
uniform float edge_width : hint_range(0.01, 0.22) = 0.065;
uniform float hotspot_size : hint_range(0.04, 0.36) = 0.15;
uniform float sweep_width : hint_range(0.015, 0.18) = 0.052;
uniform float prism_strength : hint_range(0.0, 1.0) = 0.0;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 uv = UV;
	vec4 source = texture(TEXTURE, uv);
	vec2 pointer = clamp(pointer_uv, vec2(0.02), vec2(0.98));

	float edge_dist = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	float edge_mask = 1.0 - smoothstep(0.0, edge_width, edge_dist);

	vec2 edge_point = pointer;
	float nearest = pointer.x;
	edge_point.x = 0.0;
	if (1.0 - pointer.x < nearest) {
		nearest = 1.0 - pointer.x;
		edge_point = vec2(1.0, pointer.y);
	}
	if (pointer.y < nearest) {
		nearest = pointer.y;
		edge_point = vec2(pointer.x, 0.0);
	}
	if (1.0 - pointer.y < nearest) {
		edge_point = vec2(pointer.x, 1.0);
	}

	vec2 hotspot_delta = (uv - edge_point) / max(hotspot_size, 0.001);
	float hotspot = exp(-dot(hotspot_delta, hotspot_delta));

	vec2 sweep_normal = normalize(vec2(0.78, -0.62));
	vec2 sweep_falloff = normalize(vec2(0.62, 0.78));
	float sweep_axis = dot(uv - pointer, sweep_normal);
	float sweep_side = abs(dot(uv - pointer, sweep_falloff));
	float sweep = exp(-pow(sweep_axis / max(sweep_width, 0.001), 2.0));
	sweep *= 1.0 - smoothstep(0.08, 0.38, sweep_side);

	float corner = 0.0;
	corner = max(corner, exp(-dot((uv - vec2(0.0, 0.0)) / 0.16, (uv - vec2(0.0, 0.0)) / 0.16)));
	corner = max(corner, exp(-dot((uv - vec2(1.0, 0.0)) / 0.16, (uv - vec2(1.0, 0.0)) / 0.16)));
	corner = max(corner, exp(-dot((uv - vec2(0.0, 1.0)) / 0.16, (uv - vec2(0.0, 1.0)) / 0.16)));
	corner = max(corner, exp(-dot((uv - vec2(1.0, 1.0)) / 0.16, (uv - vec2(1.0, 1.0)) / 0.16)));

	float rim = edge_mask * (0.16 + hotspot * 1.35 + sweep * 0.62 + corner * hotspot * 0.55);
	float texture_mask = source.a * smoothstep(0.08, 0.55, source.a);
	float alpha = clamp(rim * hover_strength * opacity * texture_mask, 0.0, 1.0);

	vec3 prism = 0.5 + 0.5 * cos(6.28318 * (vec3(0.0, 0.33, 0.66) + uv.x * 0.65 + uv.y * 0.42));
	vec3 accent = mix(gleam_color.rgb, prism, prism_strength * (0.35 + hotspot * 0.65));
	vec3 color = mix(accent, core_color.rgb, clamp(hotspot * 0.72 + sweep * 0.35, 0.0, 1.0));

	COLOR = vec4(color, alpha);
}
