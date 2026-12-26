shader_type spatial;
// Arena floor: light pool in the middle, darker toward the walls, so drones read
// against it instead of washing out into a flat white plane.
uniform vec3 c_center : source_color = vec3(0.78, 0.84, 0.89);
uniform vec3 c_mid : source_color = vec3(0.60, 0.69, 0.77);
uniform vec3 c_edge : source_color = vec3(0.34, 0.43, 0.52);

void fragment() {
	float d = clamp(length(UV - vec2(0.5)) * 1.9, 0.0, 1.0);
	vec3 col = mix(c_center, c_mid, smoothstep(0.0, 0.55, d));
	col = mix(col, c_edge, smoothstep(0.45, 1.0, d));
	ALBEDO = col;
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
}
